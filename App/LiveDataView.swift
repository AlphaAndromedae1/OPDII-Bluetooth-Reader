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
                // Code-only PIDs (fuel control, O2 sensors present, OBD standard, fuel type) show their label only: the number is just the code.
                // The words matter as much as the red: colour alone is missed by colour-blind users and VoiceOver.
                let parts = [Parser.labelOnly.contains(sensor.pid) ? nil : number, Parser.note(sensor.pid, v), bad ? "Out of range" : nil].compactMap { $0 }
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
    @State private var litres = ""
    @State private var odometer = ""
    @State private var fillResult = ""
    @AppStorage("lastFillKm") private var lastFillKm = 0.0  // the odometer at the last fill-up saved; 0 until one is saved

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
        return "\(Parser.format(lph, digits: 2)) L/h" + (obd.fuelMeasured ? "" : " (estimated)")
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
    // Says when the charging alert can't run: it needs the car's module voltage (PID 42), which some cars don't report.
    private var alertNote: String {
        let charging = !obd.supported.isEmpty && !obd.supported.contains("42")
            ? " This car does not report module voltage (PID 42), so the charging alert can't run."
            : " Charging: below 13.5 V with the engine running."
        return "Notifications for coolant past 105 °C (110 generic) and for charging, held for 20 s and repeated at most every 5 minutes." + charging + " They may stay quiet while the app is open; the events log always has them."
    }

    private var gearText: String {
        guard let rpm = obd.values["0C"], let kmh = obd.values["0D"] else { return "—" }
        return Parser.rpmPerKmh(rpm: rpm, kmh: kmh).map { Parser.format($0, digits: 1) } ?? "Under 10 km/h"
    }
    private var runText: (String, String) {
        guard let r = obd.run else { return ("", "") }
        let to100 = r.to100.map { "\(Parser.format($0, digits: 1)) s" } ?? "—"
        let quarter = r.quarter.map { "\(Parser.format($0, digits: 1)) s at \(Parser.format(r.quarterKmh ?? 0, digits: 0)) km/h" } ?? "—"
        return (to100, quarter)
    }
    // Saves the fill-up and works out the litres per 100 km since the last one saved. Logged with the figure.
    private func saveFillUp() {
        guard let l = Double(litres.replacingOccurrences(of: ",", with: ".")), l > 0,
              let km = Double(odometer.replacingOccurrences(of: ",", with: ".")), km > 0 else {
            fillResult = "Enter the litres added and the odometer reading."
            return
        }
        guard lastFillKm > 0 else {
            lastFillKm = km
            fillResult = "Saved. The next fill-up gives the figure."
            return
        }
        guard km > lastFillKm else {
            fillResult = "The odometer must be above the last fill-up (\(Parser.format(lastFillKm, digits: 0)) km)."
            return
        }
        guard let per = Parser.fillUpPer100km(litres: l, km: km - lastFillKm) else { return }
        fillResult = "Last interval: \(Parser.format(per, digits: 1)) L/100 km over \(Parser.format(km - lastFillKm, digits: 0)) km"
        obd.addEvent("Fill-up: \(fillResult); \(Parser.format(l, digits: 2)) L at \(Parser.format(km, digits: 0)) km\n")
        lastFillKm = km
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
                Text(alertNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Fuel economy") {
                LabeledContent("Fuel flow", value: flowText)
                LabeledContent("Now", value: nowText)
                LabeledContent("Trip", value: tripText)
                LabeledContent("Average", value: averageText)
                Button("Reset trip") { obd.resetTrip() }
                Text("Fuel flow is the car's own rate when it reports one. Otherwise it is estimated: from the airflow sensor, or on the RSX from manifold pressure, rpm and intake temperature for a 2.0 L engine at a fixed 85% efficiency. Either way it assumes 14.7:1 and 745 g per litre of petrol, so it can be well off. The trip counts while the app is connected; a gap over 5 s adds nothing.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Fuel trim") {
                LabeledContent("Long-term trim", value: trimText)
                Text("Read while this screen is open, with the engine warm and in closed loop. Lean or rich at idle or cruise is the sign to look at.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Timed run") {
                if let r = obd.run, !r.done {
                    LabeledContent("Status", value: r.start == nil ? "Waiting for the car to move" : "Running")
                    Button("Stop run") { obd.stopRun() }
                } else {
                    Button("Start run from a standstill") { obd.startRun() }
                        .disabled(!obd.connected)
                }
                if obd.run != nil {
                    LabeledContent("0–100 km/h", value: runText.0)
                    LabeledContent("400 m", value: runText.1)
                    if let s = obd.run?.sampleSeconds {
                        LabeledContent("Speed read every", value: "\(Parser.format(s, digits: 2)) s")
                    }
                }
                Text("Times come from speed readings and are interpolated between them, so they are only as fine as that interval. Stop the car, start the run, then go. Only speed and rpm are read during a run.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Gear ratio") {
                LabeledContent("rpm per km/h", value: gearText)
                Text("Not a gear number. The ratio holds in one gear and changes between gears. A ratio that climbs at steady throttle can mean slip, so compare it with a drive you know is healthy.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Section("Fill-up") {
                TextField("Litres added", text: $litres)
                    .keyboardType(.decimalPad)
                TextField("Odometer (km)", text: $odometer)
                    .keyboardType(.decimalPad)
                Button("Save fill-up") { saveFillUp() }
                if !fillResult.isEmpty { Text(fillResult) }
                Text("Enter the litres added at a full tank and the odometer then. The figure covers the distance since the last fill-up saved here. The trip average above only covers time the app was connected, so the two match only if you drove connected the whole time.")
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
