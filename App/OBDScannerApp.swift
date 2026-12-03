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
                        ForEach(Parser.sensors, id: \.pid) { s in
                            LabeledContent(s.name) {
                                Text(obd.values[s.pid].map { "\(String(format: "%g", $0)) \(s.unit)" } ?? "—")
                            }
                        }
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
                }

                Section {
                    NavigationLink("Raw log") {
                        ScrollView {
                            Text(obd.log)
                                .font(.system(.caption, design: .monospaced))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding()
                        }
                    }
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
