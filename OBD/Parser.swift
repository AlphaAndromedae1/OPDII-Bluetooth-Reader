import Foundation

// Pure OBD-II reply parsing. Foundation only, so Tests/main.swift can compile it with swiftc.
enum Parser {
    struct Sensor {
        let pid: String
        let name: String
        let unit: String
        let decode: ([UInt8]) -> Double?
    }

    static let sensors: [Sensor] = [
        Sensor(pid: "0C", name: "Engine RPM", unit: "rpm", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 4 : nil
        }),
        Sensor(pid: "0D", name: "Vehicle speed", unit: "km/h", decode: { b in
            b.first.map { Double($0) }
        }),
        Sensor(pid: "05", name: "Coolant temp", unit: "°C", decode: { b in
            b.first.map { Double($0) - 40 }
        }),
        Sensor(pid: "0F", name: "Intake air temp", unit: "°C", decode: { b in
            b.first.map { Double($0) - 40 }
        }),
        Sensor(pid: "04", name: "Engine load", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "11", name: "Throttle", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "42", name: "Module voltage", unit: "V", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 1000 : nil
        }),
    ]

    // Splits a raw reply into lines of tokens; drops the '>' prompt, CR, LF and NUL.
    static func lines(_ raw: String) -> [[String]] {
        raw.replacingOccurrences(of: ">", with: "")
            .components(separatedBy: CharacterSet(charactersIn: "\r\n\0"))
            .map { $0.split(separator: " ").map(String.init) }
            .filter { !$0.isEmpty }
    }

    static func isHexByte(_ t: String) -> Bool {
        t.count == 2 && t.allSatisfy { $0.isHexDigit }
    }

    static func hexBytes(_ tokens: [String]) -> [UInt8] {
        tokens.filter { isHexByte($0) }.compactMap { UInt8($0, radix: 16) }
    }

    // Data bytes of the "41 <pid>" reply line, or nil when the car gave no answer (NO DATA, ?, ...).
    static func pidBytes(_ raw: String, pid: String) -> [UInt8]? {
        for line in lines(raw) where line.count >= 2 && line[0] == "41" && line[1].uppercased() == pid {
            return hexBytes(Array(line.dropFirst(2)))
        }
        return nil
    }

    // ATDPN prints the protocol: "A6" when auto-detected, or "6". Protocols 6-C are CAN.
    static func isCAN(_ dpn: String) -> Bool {
        let s = dpn.uppercased().filter { $0.isHexDigit }
        let digits = s.count == 2 && s.hasPrefix("A") ? String(s.suffix(1)) : s
        guard let v = Int(digits, radix: 16) else { return false }
        return (6...12).contains(v)
    }

    static func isClearOK(_ raw: String) -> Bool {
        lines(raw).contains { $0.first == "44" }
    }

    // Two-byte DTC -> code such as P0133. Top bits pick the system, then the four hex digits.
    static func dtcCode(_ a: UInt8, _ b: UInt8) -> String {
        let system = ["P", "C", "B", "U"][Int(a >> 6)]
        let digits = [(a >> 4) & 3, a & 0xF, b >> 4, b & 0xF].map { String($0, radix: 16, uppercase: true) }
        return system + digits.joined()
    }

    // Decodes a mode 03 (stored) or 07 (pending) reply. CAN replies have a count byte after 43,
    // multi-frame CAN arrives as "0: 43 ..." then "1: ..." lines, and legacy replies pad with 00 00.
    static func dtcs(_ raw: String, isCAN: Bool) -> [String] {
        var messages: [[UInt8]] = []
        for line in lines(raw) {
            var t = line
            if let marker = t.first, marker.hasSuffix(":") {
                t.removeFirst()
                if marker == "0:" {
                    guard t.first == "43" else { continue }
                    messages.append(hexBytes(Array(t.dropFirst())))
                } else if !messages.isEmpty {
                    messages[messages.count - 1] += hexBytes(t)
                }
            } else if t.first == "43" {
                messages.append(hexBytes(Array(t.dropFirst())))
            }
        }

        var seen = Set<String>()
        var codes: [String] = []
        for var m in messages {
            if isCAN, !m.isEmpty { m.removeFirst() }
            for i in stride(from: 0, to: m.count - 1, by: 2) where m[i] != 0 || m[i + 1] != 0 {
                let code = dtcCode(m[i], m[i + 1])
                if seen.insert(code).inserted { codes.append(code) }
            }
        }
        return codes
    }
}
