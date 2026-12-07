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
                    ? SensorRow.format(v, digits: sensor.digits)
                    : "\(SensorRow.format(v, digits: sensor.digits)) \(sensor.unit)"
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

    // Rounds to the sensor's decimal places, then drops trailing zeros (86 stays "86").
    static func format(_ v: Double, digits: Int) -> String {
        let scale = pow(10, Double(digits))
        return String(format: "%g", (v * scale).rounded() / scale)
    }
}

// Sensors beyond the dashboard. Once the car's support list is read, only the sensors it reports are listed.
struct LiveDataView: View {
    @EnvironmentObject private var obd: OBDLink

    private var rows: [Parser.Sensor] {
        Parser.sensors.filter { obd.supported.isEmpty ? Parser.dashboard.contains($0.pid) : obd.supported.contains($0.pid) }
    }

    var body: some View {
        List {
            Section("Recording") {
                Button(obd.recording ? "Stop recording" : "Start recording") { obd.toggleRecording() }
                    .disabled(!obd.connected && !obd.recording)
                Text("One CSV row per poll cycle; a blank cell means no answer that cycle. No rows are written while a Debugger action or adapter setup runs; the events log shows when. While recording, only the CSV sensors and fuel control update here, so the rows stay fast. Each row is saved as it is recorded, so a crash keeps it. The last recording is kept for 7 days or until the next one starts.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section {
                Text("Refreshes while connected and this screen is open. Lists the sensors the car reports; until its list is read, only the dashboard sensors are shown.")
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
