import SwiftUI

// One row of live data: the value, or "not supported" when the car's support list rules the sensor out.
struct SensorRow: View {
    @EnvironmentObject private var obd: OBDLink
    let sensor: Parser.Sensor

    var body: some View {
        LabeledContent(sensor.name) {
            if !obd.supported.isEmpty && !obd.supported.contains(sensor.pid) {
                Text("not supported").foregroundStyle(.secondary)
            } else if obd.recording && !Parser.shouldPoll(sensor.pid, supported: obd.supported, liveDataOpen: true, recording: true) {
                // Not asked for while recording, so a number here would be old or a bare dash.
                Text("not read while recording").foregroundStyle(.secondary)
            } else if let v = obd.values[sensor.pid] {
                let number = sensor.unit.isEmpty
                    ? Parser.format(v, digits: sensor.digits)
                    : "\(Parser.format(v, digits: sensor.digits)) \(sensor.unit)"
                let bad = Parser.outOfRange(sensor.pid, v, closedLoop: obd.values["03"] == 2, generic: obd.genericLimits, warm: obd.engineWarm)
                // Fuel control shows its label only: the number is just the code.
                // The words matter as much as the red: colour alone is missed by colour-blind users and VoiceOver.
                let parts = [sensor.pid == "03" ? nil : number, Parser.note(sensor.pid, v), bad ? "Out of range" : nil].compactMap { $0 }
                Text(parts.joined(separator: " · ")).foregroundStyle(bad ? Color.red : Color.primary)
            } else {
                Text("—")
            }
        }
    }

}

// Sensors beyond the dashboard. Once the car's support list is read, only the sensors it reports are listed.
struct LiveDataView: View {
    @EnvironmentObject private var obd: OBDLink

    private var rows: [Parser.Sensor] {
        Parser.sensors.filter { obd.supported.isEmpty ? Parser.dashboard.contains($0.pid) : obd.supported.contains($0.pid) }
    }

    // The fuel figures. The rules are in Parser: fuelFlow, litresPer100km and Trip.
    private var noFuelText: String {
        // Until the support list is read, nothing is polled yet, so a dash.
        !obd.supported.isEmpty && obd.supported.isDisjoint(with: Parser.fuelPIDs) ? "Not reported by this car" : "—"
    }
    private var flowText: String {
        guard let lph = obd.fuelLph else { return noFuelText }
        return "\(Parser.format(lph, digits: 2)) L/h" + (obd.fuelMeasured ? "" : " (estimated from airflow)")
    }
    private var nowText: String {
        guard let lph = obd.fuelLph else { return noFuelText }
        guard let kmh = obd.values["0D"] else { return "—" }
        return Parser.litresPer100km(lph: lph, kmh: kmh).map { "\(Parser.format($0, digits: 1)) L/100 km" } ?? "Stopped"
    }
    private var tripText: String {
        "\(Parser.format(obd.trip.litres, digits: 2)) L over \(Parser.format(obd.trip.km, digits: 1)) km"
    }
    private var averageText: String {
        obd.trip.per100km.map { "\(Parser.format($0, digits: 1)) L/100 km" } ?? "—"
    }
    private var trimText: String {
        guard let ltft = obd.values["07"] else { return "—" }
        guard obd.engineWarm, obd.values["03"] == 2 else { return "Wait for a warm, closed-loop engine" }
        guard let rpm = obd.values["0C"], let kmh = obd.values["0D"] else { return "—" }
        return Parser.trimNote(ltft: ltft, rpm: rpm, kmh: kmh)
    }

    var body: some View {
        List {
            Section("Recording") {
                Button(obd.recording ? "Stop recording" : "Start recording") { obd.toggleRecording() }
                    .disabled(!obd.connected && !obd.recording)
                Button("Mark a moment") { obd.markMoment() }
                    .disabled(!obd.recording)
                Text("A mark draws an orange line on each graph at that moment. Use it when something happens, such as a stumble or a stall.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("One CSV row per poll cycle; a blank cell means no answer that cycle. No rows are written while a Debugger action or adapter setup runs; the events log shows when. While recording, only the CSV sensors and fuel control update here, so the rows stay fast. Each row is saved as it is recorded, so a crash keeps it. The last recording is kept for 7 days or until the next one starts.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Text("Refreshes while connected and this screen is open. Lists the sensors the car reports; until its list is read, only the dashboard sensors are shown.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle("Alert me on overheating or low charging", isOn: $obd.alertsOn)
                Text("A notification when coolant is past 105 °C (110 generic), or the battery is below 13.5 V with the engine running. Each repeats at most every 5 minutes. Notifications may stay quiet while the app is open; the events log always has them.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Fuel economy") {
                LabeledContent("Fuel flow", value: flowText)
                LabeledContent("Now", value: nowText)
                LabeledContent("Trip", value: tripText)
                LabeledContent("Average", value: averageText)
                Button("Reset trip") { obd.resetTrip() }
                Text("Fuel flow is the car's own rate when it reports one. Otherwise it is estimated from airflow at 14.7:1 and 745 g per litre of petrol, which reads low when the engine runs rich. The trip counts while the app is connected; a gap over 5 s adds nothing.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Fuel trim") {
                LabeledContent("Long-term trim", value: trimText)
                Text("Read while this screen is open, with the engine warm and in closed loop. Lean or rich at idle or cruise is the sign to look at.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Sensors") {
                ForEach(rows, id: \.pid) { s in
                    SensorRow(sensor: s)
                }
            }
        }
        .navigationTitle("Live data")
        .onAppear { obd.liveDataOpen = true }
        .onDisappear { obd.closeLiveData() }
    }
}
