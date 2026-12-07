import Charts
import SwiftUI

// Draws every column of the last recording, one chart each over the whole drive. Marked moments are orange lines on every chart.
// The file is read off the main thread, and long recordings are thinned to 2000 rows.
struct RecordingView: View {
    let file: URL
    @State private var rows: [RecordingRow] = []
    @State private var segments: [Int] = []
    @State private var marks: [Double] = []
    @State private var loaded = false

    private struct Point: Identifiable {
        let id: Int
        let time: Double
        let value: Double
        let segment: Int  // rows in different segments are not joined by the line
    }

    private var names: [String] { Parser.csvHeader.components(separatedBy: ",") }
    // The mark column is drawn as lines on every chart, not as a chart of its own.
    private var columns: [Int] { names.indices.dropFirst().filter { names[$0] != "mark" } }

    // Blank cells are skipped, so the line joins the readings on either side of a gap.
    private func points(_ column: Int) -> [Point] {
        rows.enumerated().compactMap { i, row in
            guard column - 1 < row.values.count, let v = row.values[column - 1] else { return nil }
            return Point(id: i, time: row.time, value: v, segment: segments[i])
        }
    }

    // rpm per km/h from the rpm and speed columns, where speed is 10 km/h or more. Not a gear number; see the Live data screen.
    private var ratioPoints: [Point] {
        rows.enumerated().compactMap { i, row in
            guard row.values.count >= 2, let rpm = row.values[0], let kmh = row.values[1],
                  let ratio = Parser.rpmPerKmh(rpm: rpm, kmh: kmh) else { return nil }
            return Point(id: i, time: row.time, value: ratio, segment: segments[i])
        }
    }

    private func chart(_ pts: [Point], name: String) -> some View {
        Group {
            if pts.isEmpty {
                Text("No values in this column.")
            } else {
                Chart {
                    ForEach(marks, id: \.self) { m in
                        RuleMark(x: .value("Marked", m)).foregroundStyle(.orange)
                    }
                    ForEach(pts) { p in
                        LineMark(x: .value("Time (s)", p.time), y: .value(name, p.value), series: .value("Segment", p.segment))
                    }
                }
                .frame(height: 160)
            }
        }
    }

    private var footer: String {
        let note = "\(rows.count) readings drawn. A break in the line is a gap with no rows."
        return marks.isEmpty ? note : note + " \(marks.count) marked moment(s) in orange."
    }

    var body: some View {
        List {
            if !loaded {
                Section { ProgressView() }
            } else if rows.isEmpty {
                Section { Text("No readings in this recording.") }
            } else {
                ForEach(columns, id: \.self) { column in
                    Section(names[column]) { chart(points(column), name: names[column]) }
                }
                Section("rpm per km/h") { chart(ratioPoints, name: "rpm per km/h") }
                Section {
                    Text(footer)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Recording")
        .task {
            // Marks are read from every row first, so thinning to 2000 rows can't drop one.
            let (thinned, gaps, marked) = await Task.detached { [file] () -> ([RecordingRow], [Int], [Double]) in
                let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
                let all = Parser.recordingRows(text)
                let thinned = Parser.downsample(all, to: 2000)
                return (thinned, Parser.segments(thinned.map { $0.time }), Parser.markTimes(all))
            }.value
            rows = thinned
            segments = gaps
            marks = marked
            loaded = true
        }
    }
}
