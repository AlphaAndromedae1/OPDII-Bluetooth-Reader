import SwiftUI
import UniformTypeIdentifiers

// The export is built when it is shared, not on every redraw of the Debugger.
struct ExportText: Transferable {
    let make: @MainActor () -> String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { item in
            await MainActor.run { Data(item.make().utf8) }
        }
    }
}

struct DebugView: View {
    @EnvironmentObject private var obd: OBDLink
    @State private var command = ""

    private var trimmed: String { command.trimmingCharacters(in: .whitespaces) }
    private var canSend: Bool { obd.attached && !obd.busy && !trimmed.isEmpty }

    var body: some View {
        List {
            Section("Status") {
                Text(obd.status)
            }

            Section(obd.genericLimits ? "Other vehicle" : "Acura RSX") {
                Text(obd.genericLimits
                     ? "Start with Full check, ignition on and engine off. If the car gives NO DATA, run the protocol sweep. The sweep tries J1850 (protocols 1-2), then K-line and CAN (3-9), and keeps the first protocol that answers until you disconnect."
                     : "Start with Full check, ignition on and engine off. If the car gives NO DATA, run the protocol sweep. RSX models from this era can use K-line (protocols 3–5) or CAN (6–9) depending on year and market. The sweep stops at the first protocol that answers and keeps it until you disconnect.")
                    .font(.footnote)
                Button("Full check") { obd.runFullCheck() }
                    .disabled(!obd.attached || obd.busy)
                Button("Protocol sweep (can take minutes)") { obd.runSweep() }
                    .disabled(!obd.attached || obd.busy)
                Button("Monitor tests (CAN cars)") { obd.runMonitors() }
                    .disabled(!obd.attached || obd.busy)
                Text("Reads each emissions monitor the car lists and checks its tests against their limits. Read only.")
                    .font(.footnote)
                Button("Sensor check") { obd.runSensorCheck() }
                    .disabled(!obd.attached || obd.busy)
                Text("One read of MAP, barometric, intake, ambient, coolant and battery voltage, compared where they should agree. Ignition on, engine off, for the first checks.")
                    .font(.footnote)
            }

            Section("Polling") {
                Toggle("Faster polling on K-line", isOn: $obd.fastPolling)
                Text("Each sensor request expects one reply, so the adapter moves on when it arrives instead of waiting out its timer. The adapter still waits about 59 ms before each request. Turn it off to compare two recordings. The events log shows the mode at connect.")
                    .font(.footnote)
            }

            Section("Raw command") {
                TextField("e.g. ATRV or ATSP3", text: $command)
                    .font(.system(.body, design: .monospaced))
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .onSubmit { if canSend { obd.sendRaw(trimmed) } }
                Button("Send") { obd.sendRaw(trimmed) }
                    .disabled(!canSend)
                Text("ATZ, ATH1, ATS0, ATE1 and ATD change the reply format. Live data may stop until you reconnect.")
                    .font(.footnote)
            }

            if !obd.report.isEmpty {
                Section("Result") {
                    ForEach(obd.report.indices, id: \.self) { i in
                        Text(obd.report[i])
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                    }
                }
            }

            Section("Events") {
                Text(String(obd.events.suffix(3000)))
                    .font(.system(.caption2, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("Previous run") {
                Text(obd.previousRun.isEmpty ? "No earlier run kept." : String(obd.previousRun.suffix(3000)))
                    .font(.system(.caption2, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section("Report") {
                Button("Make HTML report") { obd.makeReport() }
                if let file = obd.reportFile {
                    ShareLink("Share last report", item: file)
                }
                Text("A page with the full check, codes, readiness and freeze frame. It includes your car's VIN if the full check has read it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section("Log") {
                ShareLink("Share report and log", item: ExportText(make: { obd.exportText }),
                          preview: SharePreview("OBD Scanner report", image: Image(systemName: "doc.text")))
                Text("The export includes your car's VIN.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                // Tail only: the newest lines are at the bottom of this section. Export has the full log.
                Text(String(obd.log.suffix(3000)))
                    .font(.system(.caption2, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .navigationTitle("Debugger")
        .onAppear { obd.debuggerOpen = true }  // the command log is published only while this screen is open
        .onDisappear { obd.debuggerOpen = false }
    }
}
