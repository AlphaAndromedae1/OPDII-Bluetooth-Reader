import SwiftUI

// One row of live data: the value, or "not supported" when the car's support list rules the sensor out.
struct SensorRow: View {
    @EnvironmentObject private var obd: OBDLink
    let sensor: Parser.Sensor

    var body: some View {
        LabeledContent(sensor.name) {
            if !obd.supported.isEmpty && !obd.supported.contains(sensor.pid) {
                Text("not supported").foregroundStyle(.secondary)
            } else if let v = obd.values[sensor.pid] {
                let number = sensor.unit.isEmpty
                    ? SensorRow.format(v, digits: sensor.digits)
                    : "\(SensorRow.format(v, digits: sensor.digits)) \(sensor.unit)"
                let note = Parser.note(sensor.pid, v).map { " · \($0)" } ?? ""
                let bad = Parser.outOfRange(sensor.pid, v, closedLoop: obd.values["03"] == 2)
                Text(number + note).foregroundStyle(bad ? Color.red : Color.primary)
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
            Section("Recording") {
                Button(obd.recording ? "Stop recording" : "Start recording") { obd.toggleRecording() }
                Text("One CSV row per poll cycle; a blank cell means no answer that cycle. Recordings are not saved to disk.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if !obd.recording && obd.rowCount > 0 {
                    ShareLink("Share \(obd.rowCount) rows as CSV", item: obd.csv)
                }
            }
        }
        .navigationTitle("Live data")
        .onAppear { obd.liveDataOpen = true }
        .onDisappear { obd.liveDataOpen = false }
    }
}
