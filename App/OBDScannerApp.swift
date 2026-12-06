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
                        ForEach(obd.devices) { d in
                            Button(d.name) { obd.connect(d.peripheral) }
                        }
                    }
                }

                if obd.connected {
                    Section("Live data") {
                        ForEach(Parser.sensors.filter { Parser.dashboard.contains($0.pid) }, id: \.pid) { s in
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
                            Text(code).font(.system(.body, design: .monospaced))
                        }
                    }
                    .disabled(obd.busy)
                }

                Section {
                    NavigationLink("Debugger") { DebugView() }
                }
            }
            .navigationTitle("OBD Scanner")
            .confirmationDialog("Clear all codes? This also resets emissions readiness.",
                                isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Clear codes", role: .destructive) { obd.request("04") }
            }
        }
    }
}
