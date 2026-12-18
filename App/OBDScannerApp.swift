import SwiftUI

@main
struct OBDScannerApp: App {
    @StateObject private var obd = OBDLink()

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(obd)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var obd: OBDLink
    @State private var confirmClear = false

    var body: some View {
        NavigationStack {
            List {
                Section("Adapter") {
                    Text(obd.status)
                    if obd.attached {
                        Button("Disconnect", role: .destructive) { obd.disconnect() }
                    } else {
                        Button(obd.scanning ? "Stop scan" : "Scan for adapters") { obd.toggleScan() }
                        if let name = obd.savedAdapter {
                            Button("Reconnect to \(name)") { obd.reconnectSaved() }
                            Button("Forget \(name)", role: .destructive) { obd.forgetAdapter() }
                        }
                        ForEach(obd.devices) { d in
                            Button(d.name) { obd.connect(d.peripheral) }
                        }
                    }
                    if obd.dropCount > 0 {
                        Text("Link dropped \(obd.dropCount) time\(obd.dropCount == 1 ? "" : "s") this session")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Vehicle") {
                    Toggle("Not an Acura RSX", isOn: $obd.genericLimits)
                    Text("Off: limits from the Acura RSX repair manual. On: generic rules of thumb for other cars, not manufacturer specs.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if obd.connected {
                    Section("Live data") {
                        // Dashboard sensors the car doesn't report are left out, not shown as "not supported".
                        ForEach(Parser.sensors.filter { Parser.dashboard.contains($0.pid) && (obd.supported.isEmpty || obd.supported.contains($0.pid)) }, id: \.pid) { s in
                            SensorRow(sensor: s)
                        }
                        NavigationLink("All live data") { LiveDataView() }
                    }

                    Section("Trouble codes") {
                        Button("Read stored codes") { obd.request("03") }
                        Button("Read pending codes") { obd.request("07") }
                        Button("Clear codes…", role: .destructive) { confirmClear = true }
                        if !obd.dtcStatus.isEmpty {
                            Text(obd.dtcStatus).foregroundStyle(.secondary)
                        }
                        ForEach(obd.dtcs, id: \.self) { code in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(code).font(.system(.body, design: .monospaced))
                                if !obd.genericLimits, let name = Parser.rsxCodes[code] {
                                    Text(name).font(.footnote).foregroundStyle(.secondary)
                                }
                            }
                        }
                        // Captured when a new code first showed: the car's freeze frame, and the live values when the app noticed.
                        if let latest = obd.captures.last {
                            Text(latest).font(.footnote)
                            NavigationLink("All captures (\(obd.captures.count))") { CapturesView() }
                        }
                        Button("Check readiness and warning light") { obd.runReadiness() }
                        if let r = obd.readiness {
                            Text(r.summary).font(.footnote)
                        } else if !obd.readinessNote.isEmpty {
                            Text(obd.readinessNote).font(.footnote).foregroundStyle(.secondary)
                        }
                        Button("Read freeze frame") { obd.runFreezeFrame() }
                        ForEach(Array(obd.freezeFrame.enumerated()), id: \.offset) { _, line in
                            Text(line).font(.system(.footnote, design: .monospaced))
                        }
                    }
                    .disabled(obd.busy)
                }

                // Shown after a disconnect or a relaunch too, so a drive's recording can still be exported.
                if let file = obd.recordingFile, !obd.recording {
                    Section("Recording") {
                        ShareLink("Share last recording", item: file)
                        NavigationLink("Graph last recording") { RecordingView(file: file) }
                    }
                }

                Section {
                    NavigationLink("Debugger") { DebugView() }
                }
            }
            .navigationTitle("OBD Scanner")
            .confirmationDialog("Clear all codes? This also resets emissions readiness and the freeze frame.",
                                isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear codes", role: .destructive) { obd.request("04") }
            }
        }
    }
}

// Every capture this session, newest first. The index is the ID: two captures can read the same.
struct CapturesView: View {
    @EnvironmentObject private var obd: OBDLink

    var body: some View {
        List {
            ForEach(Array(obd.captures.reversed().enumerated()), id: \.offset) { _, line in
                Text(line).font(.footnote)
            }
        }
        .navigationTitle("Captures")
    }
}
