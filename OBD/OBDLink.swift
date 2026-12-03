import Combine
import CoreBluetooth
import Foundation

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

// BLE link, ELM327 session and polling in one object, so all UI state lives in one place.
final class OBDLink: NSObject, ObservableObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    struct Device: Identifiable {
        let id: UUID
        let name: String
        let peripheral: CBPeripheral
    }

    @Published var status = "Starting Bluetooth…"
    @Published var devices: [Device] = []
    @Published var scanning = false
    @Published var attached = false   // a peripheral is connected, even if adapter setup failed
    @Published var connected = false  // adapter setup finished and polling runs
    @Published var values: [String: Double] = [:]
    @Published var dtcs: [String] = []
    @Published var dtcStatus = ""
    @Published var log = ""

    private var central: CBCentralManager!
    private var connectedPeripheral: CBPeripheral?
    private var writeChar: CBCharacteristic?
    private var notifyChar: CBCharacteristic?
    private var chars: [CBCharacteristic] = []
    private var servicesLeft = 0
    private var isCAN = false
    private var dtcRequest: String?
    private var buffer = ""
    private var completion: ((Result<String, Error>) -> Void)?
    private var timeoutItem: DispatchWorkItem?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    // MARK: UI actions

    func toggleScan() {
        if scanning {
            central.stopScan()
            scanning = false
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
        if scanning { toggleScan() }
        connectedPeripheral = p
        attached = true
        p.delegate = self
        status = "Connecting…"
        central.connect(p)
    }

    func disconnect() {
        if let p = connectedPeripheral { central.cancelPeripheralConnection(p) }
    }

    // mode "03" stored codes, "07" pending codes, "04" clear codes. Run by the polling loop.
    func request(_ mode: String) {
        dtcRequest = mode
        dtcStatus = "Working…"
    }

    // MARK: Central

    func centralManagerDidUpdateState(_ c: CBCentralManager) {
        status = c.state == .poweredOn ? "Scan for your adapter" : "Turn on Bluetooth and allow it for this app in Settings"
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
    }

    func centralManager(_ c: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        reset("Disconnected")
    }

    private func reset(_ message: String) {
        finish(.failure(OBDError.notConnected))
        attached = false
        connected = false
        values = [:]
        dtcs = []
        dtcStatus = ""
        connectedPeripheral = nil
        writeChar = nil
        notifyChar = nil
        chars = []
        status = message
    }

    // MARK: Peripheral discovery

    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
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
        p.setNotifyValue(true, for: n)
    }

    func peripheral(_ p: CBPeripheral, didUpdateNotificationStateFor c: CBCharacteristic, error: Error?) {
        guard c === notifyChar, c.isNotifying else { return }
        Task { await self.initAdapter() }
    }

    func peripheral(_ p: CBPeripheral, didWriteValueFor c: CBCharacteristic, error: Error?) {
        if let error { finish(.failure(error)) }
    }

    // MARK: Command channel

    func peripheral(_ p: CBPeripheral, didUpdateValueFor c: CBCharacteristic, error: Error?) {
        guard let data = c.value else { return }
        // Not String(data:encoding:.ascii): one stray byte from a clone would drop the chunk holding '>'.
        let text = String(decoding: data, as: UTF8.self)
        log += text
        if log.count > 20_000 { log = String(log.suffix(10_000)) }
        buffer += text
        if buffer.contains(">") { finish(.success(buffer)) }
    }

    // Sends one command and resolves with the reply text up to the '>' prompt. One command in flight.
    @MainActor
    func send(_ cmd: String, timeout: Double) async throws -> String {
        guard completion == nil else { throw OBDError.busy }
        guard let p = connectedPeripheral, let w = writeChar else { throw OBDError.notConnected }
        return try await withCheckedThrowingContinuation { cont in
            completion = { result in
                switch result {
                case .success(let text): cont.resume(returning: text)
                case .failure(let error): cont.resume(throwing: error)
                }
            }
            buffer = ""
            log += "> \(cmd)\n"
            // shortcut: a reply that arrives after its timeout can leak into the next command, add command IDs if the log shows it
            let item = DispatchWorkItem { [weak self] in self?.finish(.failure(OBDError.timeout)) }
            timeoutItem = item
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout, execute: item)
            let type: CBCharacteristicWriteType = w.properties.contains(.write) ? .withResponse : .withoutResponse
            p.writeValue(Data((cmd + "\r").utf8), for: w, type: type)
        }
    }

    // Resolves the pending command exactly once: the reply, a timeout, or a failure.
    private func finish(_ result: Result<String, Error>) {
        timeoutItem?.cancel()
        timeoutItem = nil
        guard let done = completion else { return }
        completion = nil
        done(result)
    }

    // MARK: Session

    @MainActor
    private func initAdapter() async {
        do {
            for cmd in ["ATZ", "ATE0", "ATL0", "ATH0", "ATSP0"] {
                _ = try await send(cmd, timeout: 5)
            }
            // First query makes the adapter search for the car's protocol; it can take ~10 s.
            let reply = try await send("0100", timeout: 15)
            let dpn = try await send("ATDPN", timeout: 3)
            isCAN = Parser.isCAN(dpn)
            connected = true
            status = Parser.pidBytes(reply, pid: "00") != nil
                ? "Connected"
                : "Connected, but the car is not answering. Turn the ignition on."
            startLoop()
        } catch {
            status = "Adapter setup failed: \(error.localizedDescription)"
        }
    }

    @MainActor
    private func startLoop() {
        Task { @MainActor in
            while self.connected {
                if let mode = self.dtcRequest {
                    self.dtcRequest = nil
                    await self.runDTC(mode)
                }
                for s in Parser.sensors where self.connected {
                    if let raw = try? await self.send("01" + s.pid, timeout: 2),
                       let bytes = Parser.pidBytes(raw, pid: s.pid),
                       let value = s.decode(bytes) {
                        self.values[s.pid] = value
                    }
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
        }
    }

    @MainActor
    private func runDTC(_ mode: String) async {
        do {
            let raw = try await send(mode, timeout: 6)
            if mode == "04" {
                dtcs = []
                dtcStatus = Parser.isClearOK(raw) ? "Codes cleared" : "Car did not confirm the clear"
            } else {
                dtcs = Parser.dtcs(raw, isCAN: isCAN)
                dtcStatus = dtcs.isEmpty ? "No codes" : "\(dtcs.count) code(s)"
            }
        } catch {
            dtcStatus = "Error: \(error.localizedDescription)"
        }
    }
}
