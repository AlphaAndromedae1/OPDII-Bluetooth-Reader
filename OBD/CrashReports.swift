import MetricKit

// Crash reports from earlier runs. iOS delivers them, usually on the next launch. They go to the events log, so the debugger export carries them.
extension OBDLink: MXMetricManagerSubscriber {
    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        let lines = payloads.flatMap { payload in
            (payload.crashDiagnostics ?? []).map { crash -> String in
                // MetricKit's JSON is indented over hundreds of lines; written compact, the events log stays readable and the export keeps every frame.
                let json = crash.callStackTree.jsonRepresentation()
                let compact = (try? JSONSerialization.jsonObject(with: json)).flatMap { try? JSONSerialization.data(withJSONObject: $0) } ?? json
                let stack = String(decoding: compact, as: UTF8.self)
                return "Crash report (\(payload.timeStampEnd)): app \(crash.applicationVersion), iOS \(crash.metaData.osVersion), signal \(crash.signal?.stringValue ?? "none"), exception \(crash.exceptionType?.stringValue ?? "none"), reason \(crash.terminationReason ?? "none")\nCall stack: \(stack)\n"
            }
        }
        // MetricKit calls back on a background queue; the log is published UI state, so write on the main queue.
        DispatchQueue.main.async {
            for line in lines { self.addEvent(line) }
        }
    }
}
