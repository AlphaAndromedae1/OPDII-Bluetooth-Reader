import Charts
import SwiftUI

// Draws every column of the last recording, one chart each over the whole drive. The file is read off the main thread, and long recordings are thinned to 2000 rows.
struct RecordingView: View {
    let file: URL
    @State private var rows: [RecordingRow] = []
    @State private var segments: [Int] = []
    @State private var loaded = false

    private struct Point: Identifiable {
        let id: Int
        let time: Double
        let value: Double
        let segment: Int  // rows in different segments are not joined by the line
    }

    private var names: [String] { Parser.csvHeader.components(separatedBy: ",") }

    // Blank cells are skipped, so the line joins the readings on either side of a gap.
    private func points(_ column: Int) -> [Point] {
        rows.enumerated().compactMap { i, row in
            guard column - 1 < row.values.count, let v = row.values[column - 1] else { return nil }
            return Point(id: i, time: row.time, value: v, segment: segments[i])
        }
    }

    private func chart(_ column: Int) -> some View {
        let pts = points(column)
        return Group {
            if pts.isEmpty {
                Text("No values in this column.")
            } else {
                Chart(pts) { p in
                    LineMark(x: .value("Time (s)", p.time), y: .value(names[column], p.value), series: .value("Segment", p.segment))
                }
                .frame(height: 160)
            }
        }
    }

    var body: some View {
        List {
            if !loaded {
                Section { ProgressView() }
            } else if rows.isEmpty {
                Section { Text("No readings in this recording.") }
            } else {
                ForEach(1..<names.count, id: \.self) { column in
                    Section(names[column]) { chart(column) }
                }
                Section {
                    Text("\(rows.count) readings drawn. A break in the line is a gap with no rows.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Recording")
        .task {
            let (thinned, gaps) = await Task.detached { [file] () -> ([RecordingRow], [Int]) in
                let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
                let thinned = Parser.downsample(Parser.recordingRows(text), to: 2000)
                return (thinned, Parser.segments(thinned.map { $0.time }))
            }.value
            rows = thinned
            segments = gaps
            loaded = true
        }
    }
}
