import SwiftUI

struct DebugView: View {
    @EnvironmentObject private var obd: OBDLink
    @State private var command = ""

    var body: some View {
        List {
            Section("Status") {
                Text(obd.status)
            }

            Section("Acura RSX") {
                Text("Start with Full check, ignition on and engine off. If the car gives NO DATA, run the protocol sweep. RSX models from this era can use K-line (protocols 3–5) or CAN (6–9) depending on year and market. The sweep stops at the first protocol that answers and keeps it until you disconnect.")
                    .font(.footnote)
                Button("Full check") { obd.runFullCheck() }
                Button("Protocol sweep (up to two minutes)") { obd.runSweep() }
            }
            .disabled(!obd.attached)

            Section("Raw command") {
                TextField("e.g. ATRV or ATSP3", text: $command)
                    .font(.system(.body, design: .monospaced))
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                Button("Send") { obd.sendRaw(command.trimmingCharacters(in: .whitespaces)) }
                    .disabled(!obd.attached || command.trimmingCharacters(in: .whitespaces).isEmpty)
                Text("ATH1, ATS0, ATE1 and ATD change the reply format. Live data stops until you reconnect.")
                    .font(.footnote)
            }

            if !obd.report.isEmpty {
                Section("Result") {
                    ForEach(obd.report.indices, id: \.self) { i in
                        Text(obd.report[i]).font(.system(.footnote, design: .monospaced))
                    }
                }
            }

            Section("Log") {
                ShareLink("Share report and log", item: obd.exportText)
                ScrollView {
                    // Tail only: a full 100k-character Text would re-lay out on every BLE notification. Export has all of it.
                    Text(String(obd.log.suffix(8000)))
                        .font(.system(.caption2, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 260)
            }
        }
        .navigationTitle("Debugger")
    }
}
