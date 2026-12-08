import Foundation

// Files that survive a crash: this run's log (events and command log), the last run's log, and the last recording.
// They sit in Caches, stay capped, and are cleaned up on launch. Recording rows go to disk at once, so a crash keeps them; log lines follow within milliseconds.
final class Storage {
    static let sessionCap = 2 * 1024 * 1024    // bytes; when the log passes this, its oldest half goes
    static let recordingCap = 8 * 1024 * 1024  // bytes; rows stop being written past this
    static let recordingMaxAge: TimeInterval = 7 * 24 * 3600
    static let headerBytes = Parser.csvHeader.utf8.count + 1  // the CSV header line, with its newline

    static var defaultDirectory: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("OBDScanner", isDirectory: true)
    }

    private let dir: URL
    private let io = DispatchQueue(label: "OBDScanner.log")
    private var sessionHandle: FileHandle?  // kept open: addLog runs on every reply; only touched on `io`
    private var recordingHandle: FileHandle?
    private var recordingBytes = 0
    private(set) var previousRun = ""  // the last run's log, newest 1000 lines

    private var session: URL { dir.appendingPathComponent("session.log") }
    private var previous: URL { dir.appendingPathComponent("previous.log") }
    private var recording: URL { dir.appendingPathComponent("recording.csv") }

    // Launch: the last run's log moves aside as previous.log, and old files are cleared.
    init(dir: URL) {
        self.dir = dir
        let fm = FileManager.default
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        // Only our three files belong here. Anything else is left over from an atomic write that never finished.
        let mine: Set<String> = ["session.log", "previous.log", "recording.csv"]
        for url in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [] where !mine.contains(url.lastPathComponent) {
            try? fm.removeItem(at: url)
        }
        if let date = modified(recording), Date().timeIntervalSince(date) > Storage.recordingMaxAge {
            try? fm.removeItem(at: recording)
        }
        try? fm.removeItem(at: previous)
        // shortcut: keeps only the one earlier run, so a crash's log is gone after the next relaunch; keep more runs if that matters.
        if fm.fileExists(atPath: session.path) { try? fm.moveItem(at: session, to: previous) }
        let text = (try? String(contentsOf: previous, encoding: .utf8)) ?? ""
        previousRun = Parser.trimmed(text, keep: 1000)
        recordingBytes = size(recording)
    }

    // A log line is queued and written on a background queue, so a reply never waits on the disk. One queue keeps the lines in order.
    // shortcut: a crash in the last few milliseconds can lose the newest lines, upgrade to a synchronous write if a crash must keep them.
    func logSession(_ text: String) {
        io.async { self.writeSession(text) }
    }

    // Waits until the queued log lines are on disk. The self-check uses it.
    func flush() { io.sync {} }

    // When the file passes the cap, its oldest half goes. Only runs on `io`, which owns sessionHandle.
    private func writeSession(_ text: String) {
        let data = Data(text.utf8)
        guard let end = append(data, to: session, handle: &sessionHandle) else { return }
        if end + UInt64(data.count) > UInt64(Storage.sessionCap) { trimSession() }
    }

    // A new recording replaces the last one. Rows are written as they come.
    func startRecording() {
        endRecording()
        let header = Data((Parser.csvHeader + "\n").utf8)
        try? header.write(to: recording)
        recordingBytes = header.count
    }

    // False when the row did not reach disk: past the cap, or a write failed.
    @discardableResult
    func appendRecordingRow(_ row: String) -> Bool {
        let data = Data(row.utf8)
        // shortcut: past the cap, rows stop reaching disk while the in-app row count keeps going; raise the cap or rotate the file if a drive can run longer.
        guard recordingBytes + data.count <= Storage.recordingCap else { return false }
        guard append(data, to: recording, handle: &recordingHandle) != nil else { return false }
        recordingBytes += data.count
        return true
    }

    // Closes the recording file. Its rows stay on disk for sharing.
    func endRecording() {
        try? recordingHandle?.close()
        recordingHandle = nil
    }

    // The recording to share, or nil when it has no rows. Also after a relaunch, so a crash's recording is still there.
    var recordingFile: URL? { recordingBytes > Storage.headerBytes ? recording : nil }

    // Appends through a handle that stays open, opening it on first use. Returns the offset written at, or nil if the write failed (disk full); the in-memory copy still has the line.
    private func append(_ data: Data, to url: URL, handle: inout FileHandle?) -> UInt64? {
        if handle == nil {
            if !FileManager.default.fileExists(atPath: url.path) {
                _ = FileManager.default.createFile(atPath: url.path, contents: nil)
            }
            handle = try? FileHandle(forWritingTo: url)
        }
        guard let h = handle else { return nil }
        do {
            let end = try h.seekToEnd()
            try h.write(contentsOf: data)
            return end
        } catch {
            return nil
        }
    }

    // Keeps the newest half, cut at a line start. The rewrite is atomic; the next write reopens the new file.
    private func trimSession() {
        guard let data = try? Data(contentsOf: session) else { return }
        let mid = data.count / 2
        let cut = data[mid...].firstIndex(of: 0x0A).map { $0 + 1 } ?? mid
        try? Data(data[cut...]).write(to: session, options: .atomic)
        try? sessionHandle?.close()
        sessionHandle = nil
    }

    private func modified(_ url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    private func size(_ url: URL) -> Int {
        ((try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? NSNumber)?.intValue ?? 0
    }
}
