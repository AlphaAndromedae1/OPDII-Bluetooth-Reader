import Combine
import CoreBluetooth
import Foundation
import MetricKit
import Network
import UIKit
import UserNotifications

enum OBDError: LocalizedError {
    case notConnected, busy, timeout

    var errorDescription: String? {
        switch self {
        case .notConnected: return "Not connected"
        case .busy: return "Adapter busy"
        case .timeout: return "No reply from adapter"
        }
    }
}

// BLE link, ELM327 session, polling and debugger actions in one object, so all UI state lives in one place.
final class OBDLink: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    struct Device: Identifiable {
        let id: UUID
        let name: String
        let peripheral: CBPeripheral
    }

    @Published var status = "Starting Bluetooth…" {
        didSet { if status != oldValue { addEvent("Status: \(status)\n") } }  // link changes reach the events log, so a crash keeps them
    }
    @Published var devices: [Device] = []
    @Published var scanning = false
    @Published var attached = false   // a peripheral is connected, even if adapter setup failed
    @Published var connected = false  // adapter setup finished; polling runs
    @Published var busy = false       // an action is queued or running
    @Published var supported: Set<String> = []  // PIDs the car reported in 0100/0120/0140
    @Published var values: [String: Double] = [:]
    @Published var dtcs: [String] = []
    @Published var dtcStatus = ""
    @Published var report: [String] = []  // result of the last debugger action
    @Published var log = ""  // the Debugger's copy of logText; kept up to date only while the Debugger is open, so the main screen isn't redrawn per reply
    private var logText = ""  // the command log, kept whether or not the Debugger is open
    private var logLines = 0  // newlines in logText, so it is trimmed only once it passes twice its cap
    var debuggerOpen = false { didSet { if debuggerOpen { log = logText } } }  // set by DebugView
    @Published var readiness: Readiness?  // last emissions readiness read; nil until it is read
    @Published var readinessNote = ""  // why the readiness isn't shown, when it isn't
    @Published var freezeFrame: [String] = []  // the code that set the freeze frame, then its values
    @Published var reportFile: URL?  // the last HTML report, for sharing from the Debugger

    private var central: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?
    private var wifi: NWConnection?  // a Wi-Fi adapter's TCP link; when set, it carries the session instead of BLE
    // The Wi-Fi adapter's address. Most use 192.168.0.10:35000 on their own network.
    @Published var wifiAddress = UserDefaults.standard.string(forKey: "wifiAddress") ?? "192.168.0.10:35000" {
        didSet { UserDefaults.standard.set(wifiAddress, forKey: "wifiAddress") }
    }
    // On while an adapter is saved, until the user taps Disconnect. Keeps the link to the saved adapter across drops and relaunches.
    private var autoReconnect = UserDefaults.standard.string(forKey: "lastAdapter") != nil
    @Published private(set) var savedAdapter: String? = UserDefaults.standard.string(forKey: "lastAdapterName")  // named on the Reconnect and Forget buttons
    @Published private(set) var dropCount = 0  // unexpected drops this session: not the user's Disconnect, not Bluetooth switched off
    private var fullCheckReport: [String] = []  // kept for the HTML report; `report` is overwritten by the next Debugger action
    private var writeChar: CBCharacteristic?
    private var notifyChar: CBCharacteristic?
    private var chars: [CBCharacteristic] = []
    private var servicesLeft = 0
    private var isCAN = false  // from ATDPN, or the protocol the sweep kept
    private var kLine = false  // the protocol is K-line; only then is the one-reply digit sent
    private var lastSupportTry = Date.distantPast  // when the support list was last tried, while it is empty
    private var supportRetryLogged = false  // the first failed retry of a connection is logged once
    private var voltageFromAdapter = false  // module voltage this cycle is the adapter's ATRV reading, not the car's PID 42
    private var voltageFallbackLogged = false  // the first ATRV fallback of a connection is logged once
    private var jobs: [(name: String, run: () async -> Void)] = []  // queued actions; the loop runs them in order, between polls
    private var buffer = ""
    private var monitoring = false  // a monitor (ATMA) is streaming frames: kept out of the log, which they would fill
    private var matcher = ReplyMatcher()  // timed-out commands whose replies may still come
    private var loopID = 0  // each start of the poll loop takes a new number; an older loop stops
    @Published private(set) var engineWarm = false  // coolant has reached 80 °C this connection; cold-engine limits wait until then
    @Published private(set) var fuelLph: Double?  // fuel flow now, litres an hour: the car's own rate, or estimated from airflow
    @Published private(set) var fuelMeasured = false  // true when the car reports its own rate
    @Published private(set) var trip = Parser.Trip()  // fuel and distance since the last reset; kept across reconnects
    @Published private(set) var captures: [String] = []  // a new code's freeze frame and live values, kept across reconnects
    private var seenCodes: Set<String> = []  // codes already captured since the last clear: a reconnect does not capture them again
    private var lastCodeCheck = Date.distantPast  // when the codes were last checked while connected
    private var codeChecks = 0  // checks run on this connection: the first one reports codes already stored
    private var lastFuelTick: Date?  // when the trip last counted; nil after a gap, so the gap adds nothing
    @Published private(set) var run: Parser.TimedRun?  // a timed run armed or in progress, or the last one finished; nil when none
    private var completion: ((Result<String, Error>) -> Void)?
    private var timeoutItem: DispatchWorkItem?
    var liveDataOpen = false  // the Live data screen is showing, so its extra sensors are polled
    @Published var events = ""  // state changes, flagged readings and crash reports; kept longer than the command log
    private var flagged: Set<String> = []  // sensors out of range right now, so each crossing is logged once
    private var silentSince: Date?  // when the car's answers stopped; the poll loop re-runs setup after a while
    private var lastSetup = Date.distantPast  // when the adapter setup last started
    private var awaySince: Date?  // when the app last left the foreground, so its return can say how long it was away
    @Published private var recorder = Recorder()  // each poll cycle adds a CSV row while it is active
    var recording: Bool { recorder.active }
    var rowCount: Int { recorder.rows }
    private let storage: Storage  // files in Caches that survive a crash: this run's log, the last run's log, the last recording
    var recordingFile: URL? { storage.recordingFile }  // shareable once it has rows, including after a relaunch
    private var rowsLostLogged = false  // the "rows not saved" event is logged once per recording
    var previousRun: String { storage.previousRun }  // the last run's events and log, from before this launch
    // Alerts for overheating and low charging, as notifications. Off until switched on; asks for permission then.
    @Published var alertsOn = UserDefaults.standard.bool(forKey: "alerts") {
        didSet {
            UserDefaults.standard.set(alertsOn, forKey: "alerts")
            addEvent("Alerts \(alertsOn ? "on" : "off")\n")
            if alertsOn { requestAlertPermission() }
        }
    }
    // One reply expected per K-line PID request. Read every cycle, so a change takes effect at once. Off to compare recordings.
    @Published var fastPolling = UserDefaults.standard.object(forKey: "fastPolling") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(fastPolling, forKey: "fastPolling")
            addEvent("Fast polling \(fastPolling ? "on" : "off")\n")
        }
    }
    private var lastAlert: [String: Date] = [:]  // when each alert last went out, so one can't repeat every cycle
    private var badSince: [String: Date] = [:]  // when each alert condition began, while it holds
    private var lastTrimVerdict = ""  // the last trim verdict logged, so a change is logged once
    // Generic limits and the J1850 protocols for cars that are not an Acura RSX. Saved as a preference, not a file.
    @Published var genericLimits = UserDefaults.standard.bool(forKey: "genericLimits") {
        didSet {
            UserDefaults.standard.set(genericLimits, forKey: "genericLimits")
            addEvent("Limits set to \(genericLimits ? "generic" : "RSX")\n")
        }
    }

    override init() {
        storage = Storage(dir: Storage.defaultDirectory)  // moves the last run's log aside before this run writes
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
        MXMetricManager.shared.add(self)  // crash reports from earlier runs arrive in CrashReports.swift
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(wentToBackground), name: UIApplication.didEnterBackgroundNotification, object: nil)
        center.addObserver(self, selector: #selector(cameToForeground), name: UIApplication.willEnterForegroundNotification, object: nil)
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        addEvent("App \(version) started; \(genericLimits ? "generic" : "RSX") limits\n")
    }

    // Screen lock or switching apps. iOS can suspend the app here, so the events show where any missing rows began and ended.
    @objc private func wentToBackground() {
        awaySince = Date()
        addEvent("Went to the background\(recordingClock())\n")
    }

    @objc private func cameToForeground() {
        let away = awaySince.map { " after \(Int(Date().timeIntervalSince($0))) s" } ?? ""
        awaySince = nil
        addEvent("Back in the foreground\(away)\(recordingClock())\n")
    }

    // The recording's clock, so each event lines up with the CSV's time_s column.
    private func recordingClock() -> String {
        guard let t = recorder.elapsed(now: Date().timeIntervalSinceReferenceDate) else { return "" }
        return " (recording at \(Int(t)) s)"
    }

    // MARK: UI actions

    func toggleScan() {
        if scanning {
            central.stopScan()
            scanning = false
            status = "Scan stopped"
        } else if central.state == .poweredOn {
            devices = []
            central.scanForPeripherals(withServices: nil)
            scanning = true
            status = "Scanning…"
        } else {
            status = "Turn on Bluetooth and allow it for this app in Settings"
        }
    }

    func connect(_ p: CBPeripheral) {
        UserDefaults.standard.set(p.identifier.uuidString, forKey: "lastAdapter")  // the adapter to return to after a drop or a relaunch
        savedAdapter = p.name ?? "adapter"
        UserDefaults.standard.set(savedAdapter, forKey: "lastAdapterName")
        autoReconnect = true
        open(p, status: "Connecting…")
    }

    // The user's own Disconnect: no retries until they connect again.
    func disconnect() {
        if wifi != nil { reset("Disconnected"); return }
        autoReconnect = false
        if let p = connectedPeripheral { central.cancelPeripheralConnection(p) }
    }

    // Connects to the saved adapter after a drop, when Bluetooth comes back, or at launch. A pending connect waits until the adapter is in range.
    @discardableResult
    private func reconnectLast() -> Bool {
        guard autoReconnect, !attached, central.state == .poweredOn,
              let id = UserDefaults.standard.string(forKey: "lastAdapter").flatMap({ UUID(uuidString: $0) }),
              let p = central.retrievePeripherals(withIdentifiers: [id]).first else { return false }
        open(p, status: "Reconnecting to \(p.name ?? "the adapter")…")
        return true
    }

    // The Reconnect button: the same as a drop's retry, but it can be pressed at any time.
    func reconnectSaved() {
        guard central.state == .poweredOn else {
            status = "Turn on Bluetooth and allow it for this app in Settings"
            return
        }
        autoReconnect = true
        if !reconnectLast() { status = "Could not find the saved adapter. Scan for it." }
    }

    // Forgets the saved adapter and the protocol that worked with it: no automatic reconnect until another adapter is connected.
    func forgetAdapter() {
        autoReconnect = false
        for key in ["lastAdapter", "lastAdapterName", "lastProtocol"] { UserDefaults.standard.removeObject(forKey: key) }
        savedAdapter = nil
        addEvent("Saved adapter forgotten\n")
    }

    // Wi-Fi adapters: a TCP link to the address above, on the adapter's own network (joined in Settings first).
    // The same ELM327 session runs over it as over BLE. No automatic reconnect: Wi-Fi drops are rare and the network must be joined by hand.
    func connectWiFi() {
        let parts = wifiAddress.trimmingCharacters(in: .whitespaces).split(separator: ":")
        guard parts.count == 2, !parts[0].isEmpty, let port = NWEndpoint.Port(String(parts[1])) else {
            status = "Enter the adapter's address as host:port, such as 192.168.0.10:35000"
            return
        }
        if scanning { central.stopScan(); scanning = false }
        let c = NWConnection(host: NWEndpoint.Host(String(parts[0])), port: port, using: .tcp)
        wifi = c
        attached = true
        status = "Connecting over Wi-Fi…"
        c.stateUpdateHandler = { [weak self] state in
            guard let self, self.wifi === c else { return }  // a closed link's late updates are ignored
            switch state {
            case .ready:
                self.addLog("Wi-Fi link to \(self.wifiAddress)\n")
                self.receiveWiFi(c)
                self.queue("adapter setup") { await self.initAdapter() }
                self.startLoop()
            case .waiting(let error):
                self.status = "Waiting for the adapter (\(error.localizedDescription)). Join its Wi-Fi network in Settings."
            case .failed(let error):
                self.reset("Wi-Fi link failed: \(error.localizedDescription)")
            default:
                break
            }
        }
        c.start(queue: .main)
    }

    private func receiveWiFi(_ c: NWConnection) {
        c.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, isComplete, error in
            guard let self, self.wifi === c else { return }
            if let data, !data.isEmpty { self.received(data) }
            if isComplete || error != nil {
                self.reset(error.map { "Wi-Fi link closed: \($0.localizedDescription)" } ?? "Wi-Fi link closed by the adapter")
            } else {
                self.receiveWiFi(c)
            }
        }
    }

    // One write to the adapter, over Wi-Fi or BLE. False when no link is open.
    private func write(_ text: String) -> Bool {
        let data = Data(text.utf8)
        if let c = wifi {
            c.send(content: data, completion: .contentProcessed { [weak self] error in
                if let error { self?.finish(.failure(error)) }
            })
            return true
        }
        guard let p = connectedPeripheral, let w = writeChar else { return false }
        p.writeValue(data, for: w, type: w.properties.contains(.write) ? .withResponse : .withoutResponse)
        return true
    }

    private func open(_ p: CBPeripheral, status text: String) {
        if scanning { central.stopScan(); scanning = false }
        connectedPeripheral = p
        attached = true
        p.delegate = self
        status = text
        central.connect(p)
    }

    // Starting again replaces the last recording. Stopping keeps its rows for sharing.
    func toggleRecording() {
        recorder.toggle(now: Date().timeIntervalSinceReferenceDate)
        if recorder.active { rowsLostLogged = false; storage.startRecording() } else { storage.endRecording() }
        addEvent(recorder.active ? "Recording started\n" : "Recording stopped: \(recorder.rows) rows\n")
        // Without the support list, MAP and lambda are never polled, so their columns stay blank.
        if recorder.active && supported.isEmpty { addEvent("Support list not read: MAP and lambda columns will be blank\n") }
    }

    // Marks this moment in the recording. The next CSV row carries the mark, and the events log shows the same clock.
    func markMoment() {
        guard recorder.mark() else { return }
        addEvent("Marked a moment\(recordingClock())\n")
    }

    // Drops readings the main screen doesn't show, and logs how many went.
    func closeLiveData() {
        liveDataOpen = false
        let before = values.count
        values = Parser.keepDashboard(values)
        if before > values.count { addEvent("Live data closed: \(before - values.count) readings dropped\n") }
    }

    private func record(_ cycle: [String: Double]) {
        guard let row = recorder.record(cycle, now: Date().timeIntervalSinceReferenceDate) else { return }
        if !storage.appendRecordingRow(row) && !rowsLostLogged {
            rowsLostLogged = true
            addEvent("Rows not saved to the CSV: the file is full (8 MB) or a write failed. The count on screen keeps going\n")
        }
    }

    // The debugger log is capped in memory; the session file on disk has its own cap.
    func addLog(_ text: String) {
        logText += text
        logLines += text.reduce(0) { $1 == "\n" ? $0 + 1 : $0 }
        if logLines > 600 {
            logText = Parser.trimmed(logText, keep: 300)
            logLines = 300
        }
        if debuggerOpen { log = logText }
        storage.logSession(text)
    }

    private static let clock: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    // Events are kept longer than the command log, so a whole drive's flags and state changes stay checkable. Each line has the time.
    func addEvent(_ text: String) {
        let line = OBDLink.clock.string(from: Date()) + " " + text
        events = Parser.trimmed(events + line, keep: 1000)
        storage.logSession(line)
    }

    // Logs once when a reading crosses its limit, and once when it comes back.
    private func checkFlag(_ s: Parser.Sensor, _ v: Double) {
        if s.pid == "05" && v >= 80 { engineWarm = true }
        let bad = Parser.outOfRange(s.pid, v, closedLoop: values["03"] == 2, generic: genericLimits, warm: engineWarm)
        guard bad != flagged.contains(s.pid) else { return }
        if bad { flagged.insert(s.pid) } else { flagged.remove(s.pid) }
        addEvent("\(s.name) \(bad ? "out of range" : "back in range"): \(Parser.format(v, digits: s.digits)) \(s.unit) (\(genericLimits ? "generic" : "RSX") limits)\n")
    }

    // mode "03" stored codes, "07" pending codes, "04" clear codes. Clearing is a write to the car; the UI asks first.
    func request(_ mode: String) {
        dtcStatus = "Working…"
        queue("DTC request \(mode)") { await self.runDTC(mode) }
    }

    func runFullCheck() { queue("full check") { await self.fullCheck() } }
    func runSweep() { queue("protocol sweep") { await self.sweepProtocols() } }
    func runReadiness() { queue("readiness") { await self.readinessRead() } }
    func runFreezeFrame() { queue("freeze frame") { await self.freezeFrameRead() } }
    func runMonitors() { queue("monitor tests") { await self.monitorRead() } }
    func runAdapterTests() { queue("adapter tests") { await self.adapterTests() } }
    func runSensorCheck() { queue("sensor check") { await self.sensorCheck() } }
    func sendRaw(_ cmd: String) { queue("command \(cmd)") { await self.rawCommand(cmd) } }
    func readModule(_ address: String) { queue("module codes \(address)") { await self.moduleRead(address) } }
    func watchCAN() { queue("CAN watch") { await self.canWatch() } }
    func probeCAN() { queue("CAN probe") { await self.canProbe() } }
    func listenJ1939() { queue("J1939 listen") { await self.j1939Listen() } }

    // Actions run in order, one at a time, on the polling loop. A second tap queues behind the first instead of replacing it.
    // The name goes to the events log, so a gap in the recording can be matched to the action that caused it.
    private func queue(_ name: String, _ action: @escaping () async -> Void) {
        jobs.append((name: name, run: action))
        busy = true
    }

    // Everything the debugger shows, for sharing with whoever is helping diagnose the problem.
    var exportText: String {
        var lines = ["Status: \(status)", "", "Report:"]
        lines += report
        lines += ["", "Events:", events, "", "Log:", logText]
        if !previousRun.isEmpty { lines += ["", "Previous run (from before this launch):", previousRun] }
        return lines.joined(separator: "\n")
    }

    // MARK: Central

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        guard wifi == nil else { return }  // a Wi-Fi link doesn't depend on Bluetooth
        guard c.state == .poweredOn else {
            // iOS may not call didDisconnect when Bluetooth is switched off, so reset here as well.
            scanning = false
            status = "Turn on Bluetooth and allow it for this app in Settings"
            if attached { reset("Bluetooth turned off") }
            return
        }
        status = "Scan for your adapter"
        reconnectLast()  // Bluetooth on, or the app launched: go straight back to the saved adapter
    }

    func centralManager(_ c: CBCentralManager, didDiscover p: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        // Named devices only: unnamed BLE gadgets would bury the adapter in the list.
        guard let name = p.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String),
              !devices.contains(where: { $0.id == p.identifier }) else { return }
        devices.append(Device(id: p.identifier, name: name, peripheral: p))
    }

    func centralManager(_ c: CBCentralManager, didConnect p: CBPeripheral) {
        status = "Finding services…"
        p.discoverServices(nil)
    }

    func centralManager(_ c: CBCentralManager, didFailToConnect p: CBPeripheral, error: Error?) {
        reset("Could not connect: \(error?.localizedDescription ?? "unknown error")")
        // Tried again after a pause, so a refusal does not turn into a fast loop.
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.reconnectLast() }
    }

    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        let unexpected = autoReconnect  // the user's own Disconnect has already turned this off
        reset(error.map { "Disconnected: \($0.localizedDescription)" } ?? "Disconnected")
        if unexpected {
            dropCount += 1
            if alertsOn { alert("link", "Lost the link to the adapter. The app keeps trying to reconnect.") }
        }
        reconnectLast()  // does nothing when the user asked for the disconnect
    }

    private func reset(_ message: String) {
        finish(.failure(OBDError.notConnected))
        attached = false
        connected = false
        if recording { addEvent("Recording ended by the link: \(rowCount) rows kept\n") }
        recorder.stop()  // its rows stay on disk for sharing
        storage.endRecording()
        flagged = []
        silentSince = nil
        matcher.reset()
        engineWarm = false
        supported = []
        isCAN = false
        kLine = false
        supportRetryLogged = false
        voltageFromAdapter = false
        voltageFallbackLogged = false
        values = [:]
        fuelLph = nil
        fuelMeasured = false
        lastFuelTick = nil
        run = nil  // a run can't carry over a dropped link: its speed samples would have a gap
        lastTrimVerdict = ""
        badSince = [:]  // an alert condition from before the drop must not carry over and fire on reconnect
        dtcs = []
        dtcStatus = ""
        codeChecks = 0  // the next check is the first on the new connection
        monitoring = false
        fullCheckReport = []  // these belong to the car just disconnected
        readiness = nil
        readinessNote = ""
        freezeFrame = []
        jobs = []
        busy = false
        connectedPeripheral = nil
        wifi?.cancel()
        wifi = nil
        writeChar = nil
        notifyChar = nil
        chars = []
        status = message
    }

    // MARK: Peripheral discovery

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        addLog("Services: \((p.services ?? []).map { $0.uuid.uuidString }.joined(separator: ", "))\n")
        // GAP, GATT and device-info have no ELM channel, and their indicate characteristics confuse the pick.
        let skip: Set<CBUUID> = [CBUUID(string: "1800"), CBUUID(string: "1801"), CBUUID(string: "180A")]
        let services = (p.services ?? []).filter { !skip.contains($0.uuid) }
        chars = []
        servicesLeft = services.count
        if services.isEmpty {
            status = "Adapter exposes no usable services"
            return
        }
        services.forEach { p.discoverCharacteristics(nil, for: $0) }
    }

    func peripheral(_ p: CBPeripheral, didDiscoverCharacteristicsFor s: CBService, error: Error?) {
        chars += s.characteristics ?? []
        servicesLeft -= 1
        if servicesLeft == 0 { pickChannels(p) }
    }

    private func pickChannels(_ p: CBPeripheral) {
        let writes = chars.filter { !$0.properties.intersection([.write, .writeWithoutResponse]).isEmpty }
        let notifies = chars.filter { !$0.properties.intersection([.notify, .indicate]).isEmpty }
        // Prefer a notify/write pair in the same service (e.g. FFF1 + FFF2); one characteristic may do both (FFE1).
        let n = notifies.first { c in writes.contains { $0.service?.uuid == c.service?.uuid } } ?? notifies.first
        let w = writes.first { $0.service?.uuid == n?.service?.uuid } ?? writes.first
        guard let n, let w else {
            status = "No notify/write characteristic found on this adapter"
            return
        }
        writeChar = w
        notifyChar = n
        addLog("Notify \(n.uuid.uuidString), write \(w.uuid.uuidString)\n")
        p.setNotifyValue(true, for: n)
    }

    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor c: CBCharacteristic, error: Error?) {
        if let error, c === notifyChar {
            status = "Could not open the adapter channel: \(error.localizedDescription)"
            return
        }
        guard c === notifyChar, c.isNotifying, !connected, !jobs.contains(where: { $0.name == "adapter setup" }) else { return }
        queue("adapter setup") { await self.initAdapter() }
        startLoop()
    }

    func peripheral(_ p: CBPeripheral, didWriteValueFor c: CBCharacteristic, error: Error?) {
        if let error { finish(.failure(error)) }
    }

    // MARK: Command channel

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let data = c.value else { return }
        received(data)
    }

    // Adapter output from either link, gathered until the '>' prompt ends a reply.
    private func received(_ data: Data) {
        // Not String(data:encoding:.ascii): one stray byte from a clone would drop the chunk holding '>'.
        let text = String(decoding: data, as: UTF8.self)
        if !monitoring { addLog(text) }
        buffer += text
        guard text.contains(">") else { return }  // the buffer never holds an earlier '>': each one resets it
        monitoring = false  // the monitor's prompt ends its frames: the replies that follow are logged again
        let reply = buffer
        buffer = ""
        if matcher.answer() { finish(.success(reply)) }
    }

    // Sends one command and resolves with the reply text up to the '>' prompt. One command in flight.
    @MainActor
    func send(_ cmd: String, timeout: Double) async throws -> String {
        // A command that timed out may still get its reply. Wait for it, so it can't be taken for this command's reply.
        // Up to 8 s: a late reply usually comes within a few seconds, so the longer wait costs little.
        var waited = 0.0
        while matcher.owed > 0 && waited < 8 {
            try? await Task.sleep(nanoseconds: 50_000_000)
            waited += 0.05
        }
        if matcher.owed > 0 {
            // Still nothing: the adapter dropped it. Carry on rather than wait forever.
            addEvent("No reply to an earlier command: carrying on\n")
            matcher.reset()
        }
        guard completion == nil else { throw OBDError.busy }
        guard wifi != nil || (connectedPeripheral != nil && writeChar != nil) else { throw OBDError.notConnected }
        return try await withCheckedThrowingContinuation { cont in
            completion = { result in
                switch result {
                case .success(let text): cont.resume(returning: text)
                case .failure(let error): cont.resume(throwing: error)
                }
            }
            buffer = ""
            addLog("> \(cmd)\n")
            let item = DispatchWorkItem { [weak self] in self?.timedOut() }
            timeoutItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout, execute: item)
            _ = write(cmd + "\r")
        }
    }

    // The command got no reply in time. Its reply may still come, so the matcher keeps count of it.
    private func timedOut() {
        guard completion != nil else { return }
        matcher.timedOut()
        finish(.failure(OBDError.timeout))
    }

    // Resolves the pending command exactly once: the reply, a timeout, or a failure.
    private func finish(_ result: Result<String, Error>) {
        timeoutItem?.cancel()
        timeoutItem = nil
        guard let done = completion else { return }
        completion = nil
        done(result)
    }

    // Like send, but turns errors into text so debugger steps can keep going.
    @MainActor
    private func ask(_ cmd: String, timeout: Double = 5) async -> String {
        do {
            return try await send(cmd, timeout: timeout)
        } catch {
            return "error: \(error.localizedDescription)"
        }
    }

    // MARK: Session

    @MainActor
    private func initAdapter() async {
        lastSetup = Date()
        lastSupportTry = Date()  // the first retry waits 15 s, the same as the first query's wait
        do {
            let info = await ask("ATI", timeout: 3)  // logged so the adapter's version is in every events log
            addEvent("Adapter: \(Parser.text(info))\n")
            for cmd in ["ATZ", "ATE0", "ATL0", "ATH0"] {
                _ = try await send(cmd, timeout: 5)
            }
            // The protocol that last answered is tried first, which skips the car's search. If it does not answer, search as before.
            var reply = ""
            if let saved = UserDefaults.standard.string(forKey: "lastProtocol") {
                _ = await ask("ATSP" + saved, timeout: 5)
                reply = await ask("0100", timeout: 8)
            }
            if Parser.pidBytes(reply, pid: "00") == nil {
                _ = try await send("ATSP0", timeout: 5)
                // First query makes the adapter search for the car's protocol; it can take ~10 s.
                reply = try await send("0100", timeout: 15)
            }
            let dpn = try await send("ATDPN", timeout: 3)
            setProtocol(dpn)
            if Parser.pidBytes(reply, pid: "00") != nil, let n = Parser.protocolNumber(dpn) {
                UserDefaults.standard.set(String(n, radix: 16, uppercase: true), forKey: "lastProtocol")
            }
            connected = true
            lastCodeCheck = Date()  // the first code check comes a minute later, once the readings are in
            if Parser.pidBytes(reply, pid: "00") != nil {
                await loadSupported()
                status = "Connected"
            } else {
                status = "Connected, but the car did not answer 0100: \(Parser.hint(reply) ?? "no reply"). Turn the ignition on."
            }
        } catch {
            // Disconnecting during setup also throws; keep the "Disconnected" message in that case.
            if attached { status = "Adapter setup failed: \(error.localizedDescription)" }
        }
    }

    // Reads the support list again while it is empty. A car that answers 0100 only once its engine runs gets its full list, and the status clears.
    @MainActor
    private func retrySupport() async {
        _ = await ask("0100", timeout: 15)  // same wait as setup: the adapter may need ~10 s to find the protocol
        await loadSupported()
        guard !supported.isEmpty else {
            if !supportRetryLogged {
                supportRetryLogged = true
                addEvent("Support list not read yet: trying again every 15 s\(recordingClock())\n")
            }
            return
        }
        setProtocol(await ask("ATDPN", timeout: 3))
        addEvent("Support list read: \(supported.count) PIDs\n")
        status = "Connected"
    }

    // The protocol from ATDPN. Sets what polling and the monitor checks use, and says in the events log which mode is in use.
    private func setProtocol(_ dpn: String) {
        isCAN = Parser.isCAN(dpn)
        kLine = Parser.isKLine(dpn)
        let mode = isCAN ? "CAN, one request per PID" : !kLine ? "protocol not known, plain requests" : fastPolling ? "K-line, one reply expected per request" : "K-line, adapter timer per request"
        addEvent("Protocol: \(Parser.text(dpn)); polling: \(mode)\n")
    }

    // Runs queued jobs first, then polls sensors while connected. Only this loop sends commands.
    // A cycle that got answers goes straight on to its next command: with the screen locked, the adapter's reply is
    // what wakes the app (bluetooth-central), and a timer would let iOS suspend it before the next command goes out.
    private func startLoop() {
        loopID += 1
        let id = loopID
        Task { @MainActor in
            while self.attached && id == self.loopID {
                var answered = false
                if !self.jobs.isEmpty {
                    let job = self.jobs.removeFirst()
                    self.addEvent("Started \(job.name)\(self.recordingClock())\n")
                    await job.run()
                    self.addEvent("Finished \(job.name)\(self.recordingClock())\n")
                    self.silentSince = nil  // silence during the action doesn't count toward re-running setup
                    self.busy = !self.jobs.isEmpty
                } else if self.connected {
                    if self.supported.isEmpty && Date().timeIntervalSince(self.lastSupportTry) >= 15 && !(self.run.map { !$0.done } ?? false) {
                        self.lastSupportTry = Date()
                        await self.retrySupport()
                    }
                    // Stored and pending codes once a minute, not while recording or a timed run, so a new code is captured.
                    if !self.recording && !(self.run.map { !$0.done } ?? false) && Date().timeIntervalSince(self.lastCodeCheck) >= 60 {
                        self.lastCodeCheck = Date()
                        await self.codeCheck()
                    }
                    // Only the sensors pollable() picks. Unsupported PIDs are skipped so each doesn't cost a timeout every cycle.
                    var cycle: [String: Double] = [:]  // this cycle's readings, for a recording row
                    var readings: [(sensor: Parser.Sensor, v: Double?)] = []  // applied together below, so the screen redraws once a cycle
                    let cycleStart = Date()
                    for s in Parser.sensors where self.connected && self.jobs.isEmpty && id == self.loopID && self.pollable(s.pid) {
                        let raw = try? await self.send(Parser.pollCommand(s.pid, fast: self.fastPolling && self.kLine), timeout: 2)
                        let bytes = raw.flatMap { Parser.pidBytes($0, pid: s.pid) }
                        let v = bytes.flatMap(s.decode)
                        readings.append((sensor: s, v: v))
                        cycle[s.pid] = v
                    }
                    for (s, v) in readings {
                        self.values[s.pid] = v  // nil removes the value, so the row shows "—"
                        if let v { self.checkFlag(s, v) }
                    }
                    // A job queued mid-cycle cuts it short: its partial readings are not a row, and not silence.
                    // The next pass runs the job, or this loop has been replaced.
                    if !self.jobs.isEmpty || id != self.loopID {
                        answered = true
                    } else {
                        // The car may not report PID 42 (module voltage). The adapter's reading (ATRV) stands in, as the sensor check does.
                        // Not during a timed run, which polls only speed and rpm.
                        if cycle["42"] == nil && !(self.run.map { !$0.done } ?? false) {
                            self.values["42"] = Parser.voltage(await self.ask("ATRV", timeout: 2))
                            self.voltageFromAdapter = true
                            if !self.voltageFallbackLogged {
                                self.voltageFallbackLogged = true
                                self.addEvent("PID 42 not answered: module voltage from the adapter (ATRV); alerts use only PID 42\n")
                            }
                        } else if cycle["42"] != nil {
                            self.voltageFromAdapter = false
                        }
                        // Derived readings come only from a whole cycle, so a run or trip sample can't use a stale speed.
                        self.updateFuel(at: Date())
                        self.checkAlerts()
                        self.checkTrim()
                        self.updateRun(at: Date())
                        // A cycle with no answer at all (NO DATA, timeouts or misaligned replies) means the adapter may be stuck; setup again.
                        if cycle.isEmpty {
                            let since = self.silentSince ?? cycleStart
                            self.silentSince = since
                            let silent = Date().timeIntervalSince(since)
                            if Parser.setupDue(silentFor: silent, sinceSetup: Date().timeIntervalSince(self.lastSetup)) {
                                self.addEvent("No answers from the car for \(Int(silent)) s: running adapter setup again\n")
                                self.silentSince = nil
                                // shortcut: setup sends ATSP0, so a protocol the sweep found is lost; keep it if a sweep-only car needs it.
                                self.queue("adapter setup") { await self.initAdapter() }
                            }
                        } else {
                            self.silentSince = nil
                        }
                        if self.recording { self.record(cycle) }
                        answered = !cycle.isEmpty
                    }
                } else if Date().timeIntervalSince(self.lastSetup) >= 15 {
                    // Setup never finished, for example after a silent first reply. Try again, so the link doesn't stay dead until a reconnect.
                    self.addEvent("Adapter setup did not finish: trying again\n")
                    self.queue("adapter setup") { await self.initAdapter() }
                }
                // A pass with no answers waits, so a car with no sensors to poll can't spin this loop.
                if !answered { try? await Task.sleep(nanoseconds: 100_000_000) }
            }
        }
    }

    // Which sensors each poll cycle asks for; the rule itself is Parser.shouldPoll.
    private func pollable(_ pid: String) -> Bool {
        Parser.shouldPoll(pid, supported: supported, liveDataOpen: liveDataOpen, recording: recording, timing: run.map { !$0.done } ?? false)
    }

    // Fuel flow for this cycle, and the trip total. The trip counts only when speed and a flow reading both came in.
    private func updateFuel(at now: Date) {
        var air = values["10"]
        // No airflow sensor (the RSX): estimate it from manifold pressure, rpm and intake temperature. Other cars' engine size is unknown, so they get none.
        if air == nil, !genericLimits, let map = values["0B"], let iat = values["0F"], let rpm = values["0C"] {
            air = Parser.speedDensityAirflow(map: map, iat: iat, rpm: rpm)
        }
        let flow = Parser.fuelFlow(rate: values["5E"], airflow: air)
        fuelLph = flow?.lph
        fuelMeasured = flow?.measured ?? false
        guard let f = flow, let kmh = values["0D"] else { lastFuelTick = nil; return }
        if let last = lastFuelTick { trip.add(lph: f.lph, kmh: kmh, seconds: now.timeIntervalSince(last)) }
        lastFuelTick = now
    }

    func resetTrip() {
        trip = Parser.Trip()
        lastFuelTick = nil
    }

    // A run waits for the car to move from a standstill, then times itself from speed readings. Stopping or finishing is logged.
    func startRun() {
        run = Parser.TimedRun()
        // A run polls only speed and rpm, so every other reading would go stale: drop them until the normal cycle refreshes them.
        values = values.filter { $0.key == "0C" || $0.key == "0D" }
        addEvent("Timed run armed\(recordingClock())\n")
    }

    func stopRun() {
        run = nil
        addEvent("Timed run stopped\n")
    }

    private func updateRun(at now: Date) {
        guard let kmh = values["0D"], let before = run, !before.done else { return }
        var r = before
        r.sample(kmh: kmh, t: now.timeIntervalSinceReferenceDate)
        run = r
        if before.start == nil, r.start != nil { addEvent("Timed run started: moving from a standstill\(recordingClock())\n") }
        if r.done {
            let t100 = Parser.format(r.to100 ?? 0, digits: 1), tq = Parser.format(r.quarter ?? 0, digits: 1)
            let speed = Parser.format(r.quarterKmh ?? 0, digits: 0), every = Parser.format(r.sampleSeconds ?? 0, digits: 2)
            addEvent("Timed run done: 0-100 km/h in \(t100) s; 400 m in \(tq) s at \(speed) km/h. Speed read about every \(every) s\n")
        }
    }

    // Coolant past the overheat rule, or charging low with the engine running. A condition must hold for 20 s before it alerts,
    // so a single reading or the dip right after the engine starts doesn't.
    private func checkAlerts() {
        guard alertsOn else { return }
        let coolant = values["05"]
        let hot = coolant.map { Parser.overheating($0, generic: genericLimits) } ?? false
        if sustained("coolant", hot, for: 20), let c = coolant {
            alert("coolant", "Coolant \(Parser.format(c, digits: 0)) °C: above normal running. Check the cooling system.")
        }
        let volts = voltageFromAdapter ? nil : values["42"]  // the adapter's reading is about 2% out, too rough for an alert: only PID 42 drives it
        let low = volts.map { Parser.chargingLow($0, rpm: values["0C"] ?? 0) } ?? false
        if sustained("charging", low, for: 20), let v = volts {
            alert("charging", "Charging low: \(Parser.format(v, digits: 1)) V with the engine running.")
        }
    }

    // Logs the trim verdict when it changes, so the events show when the computer started adding or taking fuel.
    // Trims are polled only while Live data is open, so this logs only then.
    private func checkTrim() {
        guard engineWarm, values["03"] == 2, let ltft = values["07"], let rpm = values["0C"], let kmh = values["0D"] else { return }
        let verdict = Parser.trimNote(ltft: ltft, rpm: rpm, kmh: kmh)
        let category = verdict.components(separatedBy: ":").first ?? verdict  // "Lean at idle", not the changing number after it
        guard category != lastTrimVerdict, !verdict.hasPrefix("Read at") else { return }
        lastTrimVerdict = category
        addEvent("Trim: \(verdict)\n")
    }

    // True once `bad` has held without a break for `seconds`. A cycle with no reading counts as not bad.
    private func sustained(_ key: String, _ bad: Bool, for seconds: TimeInterval) -> Bool {
        guard bad else { badSince[key] = nil; return false }
        let since = badSince[key] ?? Date()
        badSince[key] = since
        return Date().timeIntervalSince(since) >= seconds
    }

    // Logged every time, so the events show it even when no banner appears (the app in the foreground, or permission off).
    private func alert(_ key: String, _ text: String) {
        if let last = lastAlert[key], Date().timeIntervalSince(last) < 300 { return }
        lastAlert[key] = Date()
        addEvent("Alert: \(text)\n")
        let content = UNMutableNotificationContent()
        content.title = "OBD Scanner"
        content.body = text
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: key, content: content, trigger: nil))
    }

    private func requestAlertPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            Task { @MainActor in
                self.addEvent(granted ? "Notifications allowed\n" : "Notifications not allowed: switch them on in Settings for this app\n")
            }
        }
    }

    @MainActor
    private func runDTC(_ mode: String) async {
        do {
            let raw = try await send(mode, timeout: 6)
            if mode == "04" {
                if Parser.isClearOK(raw) {
                    dtcs = []
                    readiness = nil  // clearing resets the monitors and the freeze frame, so the old values are stale
                    readinessNote = ""
                    freezeFrame = []
                    seenCodes = []  // a code that comes back after a clear is captured again
                    dtcStatus = "Codes cleared"
                } else {
                    // Not confirmed: the codes may still be there, so keep them on screen.
                    dtcStatus = Parser.hint(raw) ?? "Car did not confirm the clear"
                }
                addEvent("Clear codes: \(dtcStatus)\n")
            } else {
                let pending = mode == "07"
                dtcs = Parser.dtcs(raw, isCAN: isCAN, reply: pending ? "47" : "43")
                let kind = pending ? "pending" : "stored"
                // No codes and no answer are different: say why when the car gave no reply.
                dtcStatus = dtcs.isEmpty ? (Parser.hint(raw) ?? "No \(kind) codes") : "\(dtcs.count) \(kind) code(s)"
            }
        } catch {
            dtcStatus = "Error: \(error.localizedDescription)"
        }
    }

    // MARK: Debugger

    // Reads the 0100/0120/0140 bitmaps. Each block is only asked for when the previous bitmap says it exists.
    @MainActor
    private func loadSupported() async {
        var found: Set<String> = []
        var base = 0x00
        while base < 0x60 {
            let pid = String(format: "%02X", base)
            var raw = await ask("01" + pid)
            // One retry: a single lost reply must not hide every PID in the blocks after it.
            if Parser.pidBytes(raw, pid: pid) == nil { raw = await ask("01" + pid) }
            guard let bytes = Parser.pidBytes(raw, pid: pid) else {
                supported = []  // a partial list would mark later PIDs "not supported"; empty means unknown, so poll everything
                return
            }
            found.formUnion(Parser.supported(bytes, base: base))
            let next = String(format: "%02X", base + 0x20)
            if !found.contains(next) { break }
            base += 0x20
        }
        supported = found
    }

    // Adapter identity, voltage, protocol, supported PIDs, VIN, DTC modes, then every sensor.
    @MainActor
    private func fullCheck() async {
        report = ["Full check running…"]
        let info = await ask("ATI")
        report.append("Adapter: " + Parser.text(info))
        let volts = await ask("ATRV")
        if let v = Parser.voltage(volts) {
            let note = v < 11.5 ? " (low: check battery and ignition)" : ""
            report.append("Voltage: \(String(format: "%.1f", v)) V\(note)")
        } else {
            report.append("Voltage: " + Parser.text(volts))
        }
        let dp = await ask("ATDP")
        report.append("Protocol: " + Parser.text(dp))
        await loadSupported()
        report.append("Supported PIDs: " + (supported.isEmpty ? "unknown (bitmap not read)" : supported.sorted().joined(separator: " ")))
        let vin = await ask("0902", timeout: 8)
        report.append("VIN: " + (Parser.vin(vin) ?? Parser.text(vin)))
        for (name, mode, reply) in [("Stored DTCs", "03", "43"), ("Pending DTCs", "07", "47"), ("Permanent DTCs", "0A", "4A")] {
            let raw = await ask(mode)
            let codes = Parser.dtcs(raw, isCAN: isCAN, reply: reply).map { Parser.named($0, rsx: !genericLimits) }
            report.append("\(name): " + (codes.isEmpty ? (Parser.hint(raw) ?? "none") : codes.joined(separator: ", ")) + " (raw: \(Parser.text(raw)))")
        }
        for (i, s) in Parser.sensors.enumerated() {
            guard attached else { break }  // a dropped link fails every ask at once; don't report the rest as results
            report[0] = "Full check running… sensor \(i + 1) of \(Parser.sensors.count)"
            if !supported.isEmpty && !supported.contains(s.pid) {
                report.append("\(s.name): not supported by car")
                continue
            }
            let raw = await ask("01" + s.pid, timeout: 2)
            if let bytes = Parser.pidBytes(raw, pid: s.pid), let value = s.decode(bytes) {
                report.append("\(s.name): \(Parser.format(value, digits: s.digits)) \(s.unit)" + (Parser.note(s.pid, value).map { " (\($0))" } ?? ""))
            } else {
                report.append("\(s.name): " + (Parser.hint(raw) ?? Parser.text(raw)))
            }
        }
        report[0] = attached ? "Full check done" : "Full check stopped: link dropped"
        fullCheckReport = report
    }

    // Tries K-line and CAN protocols in turn. Stops at the first one that answers 0100 and keeps it. TP, not SP, so no try is saved to memory.
    @MainActor
    private func sweepProtocols() async {
        report = ["Sweep running…"]
        let protocols = genericLimits ? ["1", "2", "3", "4", "5", "6", "7", "8", "9"] : ["3", "4", "5", "6", "7", "8", "9"]
        for p in protocols {
            guard attached else { break }
            _ = await ask("ATTP" + p)
            let raw = await ask("0100", timeout: 15)
            if Parser.pidBytes(raw, pid: "00") != nil {
                setProtocol(p)
                connected = true
                await loadSupported()
                status = "Connected on protocol \(p)"
                report.append("Protocol \(p): ANSWERED")
                report[0] = "Sweep done: protocol \(p) answered and is kept until you disconnect"
                return
            }
            report.append("Protocol \(p): " + (Parser.hint(raw) ?? Parser.text(raw)))
        }
        guard attached else { report[0] = "Sweep stopped: link dropped"; return }
        _ = await ask("ATSP0")
        report[0] = "Sweep done: no protocol answered. Ignition on? Wiring? Auto protocol restored."
    }

    // Adapter checks from the ELM327 datasheet. Reads only; the receive filter is restored at the end.
    // Timing needs the engine running. NO DATA is still an answer, and a timeout shows as 2000 ms.
    @MainActor
    private func adapterTests() async {
        report = ["Adapter tests running…"]
        var lines: [String] = []
        for cmd in ["AT@1", "ATPPS", "ATCRA 7E8"] {
            let reply = await ask(cmd)
            lines.append("\(cmd): " + String(Parser.text(reply).prefix(120)))  // ATPPS prints a long table; the first part is enough
        }
        for _ in 0..<3 {
            let raw = await ask("ATRV")
            lines.append("ATRV: " + (Parser.voltage(raw).map { String(format: "%.2f V", $0) } ?? Parser.text(raw)))
        }
        let multi = await ask("010C0D")
        lines.append("Two PIDs in one request, 010C0D: " + String(Parser.text(multi).prefix(120)))
        for cmd in ["010C", "010C1"] {
            var ms: [Double] = []
            for _ in 0..<10 {
                let t0 = Date()
                _ = await ask(cmd, timeout: 2)
                ms.append(Date().timeIntervalSince(t0) * 1000)
            }
            lines.append("\(cmd), 10 requests: average \(Parser.format(ms.reduce(0, +) / 10, digits: 0)) ms, fastest \(Parser.format(ms.min() ?? 0, digits: 0)) ms, slowest \(Parser.format(ms.max() ?? 0, digits: 0)) ms")
        }
        let restored = await ask("ATCRA")
        lines.append("ATCRA (filter restored): " + String(Parser.text(restored).prefix(120)))
        guard attached else { report = ["Adapter tests stopped: link dropped"]; return }
        report = ["Adapter tests done"] + lines
        addEvent("Adapter tests: " + lines.joined(separator: "; ") + "\n")
    }

    // Mode 19 02 on one module, read only. The request goes to the address typed in; the reply filter is that address + 8, the usual pattern.
    // initAdapter runs at the end, so the header and filter go back to the car's own address before any poll.
    @MainActor
    private func moduleRead(_ address: String) async {
        // ATCRA filters CAN IDs only: over K-line or another protocol the module can't answer this request.
        guard isCAN else {
            report = ["Module read is for CAN cars. This car's protocol is not CAN, so no module can answer this request."]
            return
        }
        let hdr = address.uppercased().trimmingCharacters(in: .whitespaces)
        guard hdr.count == 3, hdr.allSatisfy({ $0.isHexDigit }), let req = Int(hdr, radix: 16), req <= 0x7F7 else {
            report = ["Enter the module's request address: 3 hex digits from 000 to 7F7, such as 7B0."]
            return
        }
        report = ["Reading module \(hdr)…"]
        _ = await ask("ATSH" + hdr)
        _ = await ask("ATCRA" + String(format: "%03X", req + 8))
        let raw = await ask("1902FF", timeout: 8)
        await initAdapter()
        guard attached else { report = ["Module read stopped: link dropped"]; return }
        guard let codes = Parser.udsDTCs(raw) else {
            report = ["Module \(hdr): no positive reply. " + (Parser.hint(raw) ?? Parser.text(raw))]
            addEvent("Module \(hdr): no positive reply\n")
            return
        }
        let summary = codes.isEmpty ? "no codes" : "\(codes.count) code(s)"
        report = ["Module \(hdr): \(summary)"] + codes
        addEvent("Module \(hdr): \(codes.isEmpty ? summary : codes.joined(separator: ", "))\n")
    }

    // Runs the adapter's monitor (ATMA) for up to 10 s and returns the frames it heard. BUFFER FULL ends it early, and then the reply holds the frames.
    // At the timeout the monitor is still running: the frames so far are in the buffer, and a CR stops it (its prompt is the late reply).
    @MainActor
    private func monitorFrames() async -> String {
        monitoring = true  // the frames stay out of the debugger log
        do {
            return try await send("ATMA", timeout: 10)
        } catch {
            let heard = buffer
            stopMonitor()
            return heard
        }
    }

    // Passive: the frames the adapter hears for up to 10 s, counted per ID. Silent (CSM1): the adapter does not acknowledge them. Nothing is sent to the car.
    @MainActor
    private func canWatch() async {
        guard isCAN else {
            report = ["CAN watch is for CAN cars. This car's protocol is not CAN."]
            return
        }
        report = ["CAN watch running…"]
        _ = await ask("ATH1")  // frame IDs show only with headers on
        let silent = await ask("ATCSM1")  // silent: the adapter does not acknowledge the frames it hears
        guard !silent.contains("?") else {
            await initAdapter()
            report = ["This adapter does not support silent monitoring (ATCSM1 gave ?), so the CAN watch was not run. " + OBDLink.silentNote]
            addEvent("CAN watch not run: ATCSM1 gave ?\n")
            return
        }
        let frames = await monitorFrames()
        await initAdapter()  // headers off and the car's protocol back; its first command waits for a late monitor prompt
        guard attached else { report = ["CAN watch stopped: link dropped"]; return }
        let counts = Parser.frameCounts(frames)
        let total = counts.reduce(0) { $0 + $1.count }
        let early = frames.contains("BUFFER FULL") ? " (the adapter's buffer filled first)" : ""
        report = ["CAN watch: \(total) frames in up to 10 s\(early), \(counts.count) IDs"] + counts.prefix(30).map { "\($0.id): \($0.count) frames" }
        addEvent("CAN watch: \(total) frames, \(counts.count) IDs\n")
    }

    // Passive: CAN on the DLC pins 6 and 14, for a car whose engine is on another protocol (the RSX's is K-line). ATTP 6 tries CAN for this session only, and nothing is sent to the car.
    @MainActor
    private func canProbe() async {
        report = ["CAN probe running…"]
        _ = await ask("ATH1")  // frame IDs show only with headers on
        let tried = await ask("ATTP6")  // initAdapter's ATZ puts the car's own protocol back
        let silent = await ask("ATCSM1")  // silent: the adapter does not acknowledge the frames it hears
        guard !tried.contains("?"), !silent.contains("?") else {
            let failed = OBDLink.refused([("ATTP 6", tried), ("ATCSM1", silent)])
            await initAdapter()
            report = ["This adapter does not support the CAN probe (\(failed) gave ?), so nothing was listened for. " + OBDLink.silentNote]
            addEvent("CAN probe not run: \(failed) gave ?\n")
            return
        }
        let frames = await monitorFrames()
        await initAdapter()
        guard attached else { report = ["CAN probe stopped: link dropped"]; return }
        let counts = Parser.frameCounts(frames)
        let total = counts.reduce(0) { $0 + $1.count }
        let early = frames.contains("BUFFER FULL") ? " (the adapter's buffer filled first)" : ""
        if counts.isEmpty {
            report = ["No CAN frames in up to 10 s\(early). Either pins 6 and 14 carry no CAN on this car, or the bus is quiet."]
        } else {
            report = ["CAN probe: \(total) frames in up to 10 s\(early), \(counts.count) IDs"] + counts.prefix(30).map { "\($0.id): \($0.count) frames" }
        }
        addEvent("CAN probe: \(total) frames, \(counts.count) IDs\n")
    }

    // Passive: J1939 frames for up to 10 s (protocol A, the truck and bus protocol), then any DM1 active codes they carry. Nothing is sent to the car.
    @MainActor
    private func j1939Listen() async {
        report = ["J1939 listen running…"]
        _ = await ask("ATH1")
        // ATJHF0: the ID as four bytes, which Parser.j1939Frames reads. ATTP A: protocol A for this session only; initAdapter's ATZ puts the car's own protocol back.
        let jhf = await ask("ATJHF0")
        let tried = await ask("ATTP A")
        let silent = await ask("ATCSM1")  // silent: the adapter does not acknowledge the frames it hears
        guard !jhf.contains("?"), !tried.contains("?"), !silent.contains("?") else {
            let failed = OBDLink.refused([("ATJHF0", jhf), ("ATTP A", tried), ("ATCSM1", silent)])
            await initAdapter()
            report = ["This adapter does not support the J1939 listen settings (\(failed) gave ?), so nothing was listened for."]
            addEvent("J1939 listen not run: \(failed) gave ?\n")
            return
        }
        let frames = await monitorFrames()
        await initAdapter()  // back to the car's own protocol; its first command waits for a late monitor prompt
        guard attached else { report = ["J1939 listen stopped: link dropped"]; return }
        let found = Parser.j1939Frames(frames)
        let early = frames.contains("BUFFER FULL") ? " (the adapter's buffer filled first)" : ""
        guard !found.isEmpty else {
            report = ["No J1939 frames in up to 10 s\(early). Trucks and buses use J1939; a car that does not use it stays silent."]
            return
        }
        var lines = ["J1939: \(found.count) frames in up to 10 s\(early)"]
        for (pgn, list) in Dictionary(grouping: found, by: { $0.pgn }).sorted(by: { $0.key < $1.key }) {
            let sources = Set(list.map { $0.source }).sorted().map { String(format: "%02X", $0) }.joined(separator: " ")
            lines.append("PGN \(pgn) (\(String(format: "%04X", pgn))) from \(sources): \(list.count) frames")
        }
        // DM1 repeats every second, so the same code is listed once. An empty DM1 is a valid answer: say so.
        let dm1 = found.filter { $0.pgn == 65226 }
        if !dm1.isEmpty {
            let codes = Set(dm1.flatMap { f in Parser.dm1Codes(f.data).map { "DM1 from \(String(format: "%02X", f.source)): \($0)" } }).sorted()
            lines += codes.isEmpty ? ["DM1: no active codes"] : codes
        }
        report = lines
        addEvent("J1939: \(found.count) frames, \(Set(found.map { $0.pgn }).count) PGNs\n")
    }

    // The commands an adapter answered with "?", for saying exactly which setting it lacks.
    private static func refused(_ replies: [(cmd: String, reply: String)]) -> String {
        replies.filter { $0.reply.contains("?") }.map { $0.cmd }.joined(separator: " and ")
    }

    // Why the bus listens need silent mode, and which adapters have it (ELM327 datasheet: CSM came in v1.4b).
    private static let silentNote = "Silent monitoring keeps the adapter from disturbing the bus if its speed is wrong, so the listen is not run without it. Genuine ELM327 v1.4b and later have it; many clones that report v1.5 do not. An OBDLink or other STN-based adapter does."

    // Any character stops the adapter's monitor (ATMA, ATMR, ATMT). Its prompt comes back as the late reply the next send waits for.
    private func stopMonitor() {
        _ = write("\r")
    }

    // Stored and pending codes. A code not seen on this connection is captured: the freeze frame the car stored with it,
    // and the live values when the app noticed, up to a minute after it set. Read only.
    @MainActor
    private func codeCheck() async {
        codeChecks += 1
        var found: [String] = []
        for (mode, reply) in [("03", "43"), ("07", "47")] {
            let raw = await ask(mode, timeout: 6)
            found += Parser.dtcs(raw, isCAN: isCAN, reply: reply)
        }
        let new = found.filter { !seenCodes.contains($0) }
        guard !new.isEmpty, attached else { return }
        seenCodes.formUnion(new)
        await freezeFrameRead()
        guard attached else { return }
        // The freeze frame belongs to the one code that set it. For any other new code it is not that code's frame.
        var frame = freezeFrame.joined(separator: "; ")
        if let first = freezeFrame.first, first.hasPrefix("Code that set it: ") {
            let setBy = String(first.dropFirst("Code that set it: ".count).prefix(5))
            if !new.contains(setBy) { frame = "No freeze frame for \(new.joined(separator: ", ")) (the stored one is for \(setBy))" }
        }
        // Lambda, MAP and fuel trims are polled only with Live data open or a recording on, so read any that are missing once here.
        let shown = Parser.dashboard.union(Parser.csvPIDs).union(["06", "07"])
        var now = values
        for s in Parser.sensors where shown.contains(s.pid) && now[s.pid] == nil && (supported.isEmpty || supported.contains(s.pid)) {
            guard attached else { return }
            let raw = await ask("01" + s.pid, timeout: 2)
            now[s.pid] = Parser.pidBytes(raw, pid: s.pid).flatMap(s.decode)
        }
        let live = Parser.sensors.filter { shown.contains($0.pid) }.compactMap { s in
            now[s.pid].map { "\(s.name) \(Parser.format($0, digits: s.digits)) \(s.unit)" }
        }
        let when = codeChecks == 1 ? "Already stored at the first check after connecting" : "New code"
        let names = new.map { Parser.named($0, rsx: !genericLimits) }.joined(separator: ", ")
        let line = "\(OBDLink.clock.string(from: Date())) \(when): \(names). Freeze frame: \(frame). Live when noticed: \(live.joined(separator: "; "))"
        captures = Array((captures + [line]).suffix(20))
        addEvent("Code captured: \(new.joined(separator: ", "))\n")
    }

    @MainActor
    private func rawCommand(_ cmd: String) async {
        if let sid = Parser.blockedService(cmd) {
            // Not sent. The raw box is for reads and adapter commands only.
            addEvent("Raw command not sent: service \(sid) writes, resets, unlocks or erases in a module\n")
            report = [sid == "04"
                ? "> \(cmd)  not sent: 04 clears the codes. Use Clear codes on the main screen, which asks first."
                : "> \(cmd)  not sent: service \(sid) can change a module. The raw box sends reads and adapter commands only."]
            return
        }
        let reply = await ask(cmd, timeout: 8)
        report = ["> \(cmd)  \(Parser.text(reply))"]
        if let h = Parser.hint(reply) { report.append(h) }
    }

    // Mode 01 PID 01: warning light, code count, and which emissions tests are done.
    @MainActor
    private func readinessRead() async {
        let raw = await ask("0101")
        guard attached else { return }  // the link dropped while asking; reset has already cleared this
        readiness = Parser.readiness(Parser.pidBytes(raw, pid: "01") ?? [])
        readinessNote = readiness == nil ? (Parser.hint(raw) ?? "No readiness reply from the car.") : ""
        addEvent("Readiness: " + (readiness?.summary ?? readinessNote) + "\n")
    }

    // Mode 02: the code that set the freeze frame, then the dashboard and lambda values it recorded.
    @MainActor
    private func freezeFrameRead() async {
        let raw = await ask("020200")  // mode, PID, frame 0: the standard request form
        guard attached else { return }
        guard let code = Parser.freezeDTC(raw) else {
            freezeFrame = ["No freeze frame stored" + (Parser.hint(raw).map { " (\($0))" } ?? "")]
            addEvent("Freeze frame: \(freezeFrame[0])\n")
            return
        }
        var lines = ["Code that set it: \(Parser.named(code, rsx: !genericLimits))"]
        let wanted = Parser.dashboard.union(Parser.csvPIDs)
        for s in Parser.sensors where wanted.contains(s.pid) && (supported.isEmpty || supported.contains(s.pid)) {
            guard attached else { return }
            let reply = await ask("02" + s.pid + "00", timeout: 3)
            if let bytes = Parser.freezeBytes(reply, pid: s.pid), let v = s.decode(bytes) {
                lines.append("\(s.name): \(Parser.format(v, digits: s.digits)) \(s.unit)")
            } else {
                lines.append("\(s.name): no value")
            }
        }
        freezeFrame = lines
        addEvent("Freeze frame: " + lines.joined(separator: "; ") + "\n")
    }

    // One read of each sensor the checks compare, then the checks. Read only; nothing is polled after it.
    @MainActor
    private func sensorCheck() async {
        report = ["Sensor check running…"]
        var v: [String: Double] = [:]
        for pid in ["0C", "0B", "33", "0F", "46", "05", "42"] {
            guard attached else { break }
            if !supported.isEmpty && !supported.contains(pid) { continue }
            let raw = await ask("01" + pid, timeout: 2)
            if let s = Parser.sensors.first(where: { $0.pid == pid }), let bytes = Parser.pidBytes(raw, pid: pid), let x = s.decode(bytes) { v[pid] = x }
        }
        guard attached else { report = ["Sensor check stopped: link dropped"]; return }
        var lines = Parser.sensorChecks(rpm: v["0C"], map: v["0B"], baro: v["33"], iat: v["0F"], ect: v["05"], ambient: v["46"])
        // A check whose readings are missing says so, so a skipped check never looks like a pass. Engine off only, as the checks are.
        if v["0C"] == 0 {
            let checks = [("MAP vs barometric pressure", ["0B", "33"]), ("Intake vs ambient", ["0F", "46"]), ("Coolant vs intake", ["05", "0F"])]
            for (name, pids) in checks where pids.contains(where: { v[$0] == nil }) {
                let gone = pids.filter { v[$0] == nil }.map { "PID \($0)" }.joined(separator: " and ")
                lines.append("\(name): skipped, \(gone) not read (not reported by the car, or no reply)")
            }
        }
        // PID 42 when the car reports it. Otherwise the adapter's own reading (ATRV), which every ELM327 gives.
        var volts = v["42"]
        var source = "PID 42"
        if volts == nil {
            let raw = await ask("ATRV")
            volts = Parser.voltage(raw)
            source = "adapter (ATRV)"
        }
        if let volts {
            let state = v["0C"].map { $0 > 0 ? "engine running" : "engine off" } ?? "engine speed unknown"
            if Parser.chargingLow(volts, rpm: v["0C"] ?? 0) {
                lines.append("Charging low: \(Parser.format(volts, digits: 1)) V from \(source), with the engine running. The manual tests the alternator at 13.5 V.")
            } else {
                lines.append("Voltage \(Parser.format(volts, digits: 1)) V from \(source), \(state).")
            }
        } else {
            lines.append("Battery voltage: not read from PID 42 or the adapter")
        }
        report = ["Sensor check done"] + lines
        addEvent("Sensor check: " + lines.joined(separator: "; ") + "\n")
    }

    // Mode 06 (CAN cars): each monitor the car lists, and every test against its limits. Read only.
    @MainActor
    private func monitorRead() async {
        report = ["Monitor tests running…"]
        guard isCAN else {
            report = ["Monitor tests are only decoded on CAN cars. This car is not on CAN, so its mode 06 layout is not read."]
            return
        }
        // The support bitmaps, read the same way as the PID list: the next block is asked for only if its first monitor is listed.
        var mids: [String] = []
        var base = 0x00
        while base < 0xE0 {
            let id = String(format: "%02X", base)
            let raw = await ask("06" + id, timeout: 8)
            guard let bytes = Parser.idBytes(raw, reply: "46", id: id) else { break }
            let block = Parser.supported(bytes, base: base)
            mids += block
            if !block.contains(String(format: "%02X", base + 0x20)) { break }
            base += 0x20
        }
        var results: [String] = []
        var tested = 0
        var outside = 0
        for mid in mids {
            guard attached else { break }
            // 8 s: a CAN response-pending reply can add 5 s to the wait.
            let raw = await ask("06" + mid, timeout: 8)
            let tests = Parser.monitorTests(raw)
            // Named, so a monitor with no reply never reads as a pass.
            if tests.isEmpty { results.append("Monitor \(mid): no reply") }
            for t in tests {
                tested += 1
                if !t.passed { outside += 1 }
                results.append("Monitor \(mid), test \(String(format: "%02X", t.tid)): value \(t.value), limits \(t.min) to \(t.max) (\(t.passed ? "within" : "outside"))")
            }
        }
        guard attached else { report = ["Monitor tests stopped: link dropped"]; return }
        report = mids.isEmpty
            ? ["The car lists no monitors (mode 06 may not be supported on this car)"]
            : ["Monitor tests done: \(tested) results, \(outside) outside limits"] + results
        addEvent("Monitor tests: \(tested) results, \(outside) outside limits\n")
    }

    // Writes an HTML page with the last full check, codes, readiness and freeze frame. It goes to the temporary folder, so it is not kept.
    func makeReport() {
        let stamp = DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short)
        let sections: [(heading: String, lines: [String])] = [
            ("Full check", fullCheckReport.isEmpty ? ["Not run yet"] : fullCheckReport),
            ("Trouble codes", dtcs.isEmpty ? [dtcStatus.isEmpty ? "Not read" : dtcStatus] : dtcs.map { Parser.named($0, rsx: !genericLimits) }),
            ("Supported PIDs", [supported.isEmpty ? "Not read" : supported.sorted().joined(separator: " ")]),
            ("Readiness", [readiness?.summary ?? (readinessNote.isEmpty ? "Not read" : readinessNote)]),
            ("Freeze frame", freezeFrame.isEmpty ? ["Not read"] : freezeFrame),
        ]
        let page = Parser.reportHTML(title: "OBD report, \(stamp)", sections: sections)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("OBD report.html")
        do {
            try page.write(to: url, atomically: true, encoding: .utf8)
            reportFile = url
            addEvent("Report written\n")
        } catch {
            addEvent("Report not written: \(error.localizedDescription)\n")
        }
    }
}
