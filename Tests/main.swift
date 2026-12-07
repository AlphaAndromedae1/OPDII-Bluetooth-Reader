// Self-check for OBD/Parser.swift. Run with:
//   swiftc OBD/Parser.swift Tests/main.swift -o selftest && ./selftest
import Foundation

var failures = 0

func expect<T: Equatable>(_ got: T, _ want: T, _ name: String) {
    if got != want {
        failures += 1
        print("FAIL \(name): got \(got), want \(want)")
    }
}

func decode(_ pid: String, _ bytes: [UInt8]) -> Double? {
    Parser.sensors.first { $0.pid == pid }?.decode(bytes)
}

expect(decode("0C", [0x1A, 0xF8]), 1726.0, "rpm from 41 0C 1A F8")
expect(decode("0D", [0x3C]), 60.0, "speed")
expect(decode("05", [0x7B]), 83.0, "coolant 0x7B - 40")
expect(decode("0C", []), nil, "empty rpm payload")
expect(decode("06", [0x80]), 0.0, "fuel trim centre")
expect(decode("06", [0xC0]), 50.0, "fuel trim +50%")
expect(decode("0E", [0x90]), 8.0, "timing advance 8 degrees")
expect(decode("10", [0x01, 0x2C]), 3.0, "MAF 300 is 3.0 g/s")
expect(decode("10", [0x01]), nil, "MAF needs two bytes")
expect(decode("15", [0xC8, 0xFF]), 1.0, "O2 B1S2 voltage 200/200")
expect(decode("2F", [0xFF]), 100.0, "fuel level full")
expect(decode("5C", [0x8C]), 100.0, "oil temp 140 minus 40")
expect(decode("1F", [0x01, 0x00]), 256.0, "run time 256 s")
expect(decode("43", [0x00, 0xFF]), 100.0, "absolute load 255")
expect(decode("34", [0x80, 0x00, 0x00, 0x00]), 1.0, "lambda 1.0 at stoichiometry")
expect(decode("34", [0x40, 0x00, 0x00, 0x00]), 0.5, "lambda 0.5 is rich")
expect(decode("34", [0x80]), nil, "lambda needs two bytes")

expect(Parser.pidBytes("SEARCHING...\r41 0C 1A F8\r\r>", pid: "0C"), [0x1A, 0xF8], "SEARCHING prefix")
expect(Parser.pidBytes("NO DATA\r\r>", pid: "0C"), nil, "NO DATA")
expect(Parser.pidBytes("41 0D 3C\r>", pid: "0C"), nil, "wrong PID ignored")

expect(Parser.dtcCode(0x01, 0x33), "P0133", "P0133 bits")
expect(Parser.dtcCode(0xC1, 0x23), "U0123", "U system bits")

expect(Parser.dtcs("43 02 01 33 01 44\r\r>", isCAN: true), ["P0133", "P0144"], "CAN count byte")
expect(Parser.dtcs("43 01 33 00 00\r>", isCAN: false), ["P0133"], "legacy zero padding")
expect(Parser.dtcs("43 01 33 00 00\r43 01 44 00 00\r>", isCAN: false), ["P0133", "P0144"], "two ECUs")
expect(Parser.dtcs("43 01 33 00 00\r43 01 33 00 00\r>", isCAN: false), ["P0133"], "same code from two ECUs")
expect(Parser.dtcs("0: 43 04 01 33 01 44\r1: 01 55 02 66 00 00\r>", isCAN: true),
       ["P0133", "P0144", "P0155", "P0266"], "CAN multi-frame")
expect(Parser.dtcs("NO DATA\r>", isCAN: true), [], "no codes")
expect(Parser.dtcs("47 01 33 00 00\r>", isCAN: false, reply: "47"), ["P0133"], "pending legacy reply 47")
expect(Parser.dtcs("47 01 01 33\r>", isCAN: true, reply: "47"), ["P0133"], "pending CAN reply 47")
expect(Parser.dtcs("47 01 33 00 00\r>", isCAN: false), [], "mode 03 parse ignores a 47 line")

expect(Parser.isClearOK("44\r>"), true, "clear confirmed")
expect(Parser.isClearOK("NO DATA\r>"), false, "clear not confirmed")

expect(Parser.isCAN("A6"), true, "auto-detected CAN")
expect(Parser.isCAN("A5"), false, "auto-detected ISO 9141")

expect(Parser.voltage("12.4V\r>"), 12.4, "ATRV voltage")
expect(Parser.voltage("error: No reply from adapter"), nil, "error text is not a voltage")
expect(Parser.text("41 0C 1A F8\r>"), "41 0C 1A F8", "text joins tokens")
expect(Parser.csvRow(time: 1.5, values: ["0C": 1726.25, "34": 1.0], pids: ["0C", "0D", "34"]), "1.50,1726.25,,1", "csv row blanks a missing PID")
expect(Parser.trimmed("a\nb\nc\nd", keep: 2), "c\nd", "log keeps only the last lines")
expect(Parser.trimmed("a\nb", keep: 5), "a\nb", "short log is untouched")
expect(decode("03", [0x02, 0x00]), 2.0, "fuel control closed loop")
expect(decode("03", [0x04, 0x00]), 1.0, "fuel control open loop under load")
expect(Parser.outOfRange("34", 1.10, closedLoop: true), true, "lambda 1.10 in closed loop is red")
expect(Parser.outOfRange("34", 1.10, closedLoop: false), false, "lambda in open loop is not red")
expect(Parser.outOfRange("07", 30, closedLoop: true), true, "long-term trim +30% is red")
expect(Parser.outOfRange("07", 10, closedLoop: true), false, "long-term trim +10% is fine")
expect(Parser.outOfRange("07", 17, closedLoop: true), false, "long-term trim at the +17% edge is fine")
expect(Parser.outOfRange("07", 30, closedLoop: false), false, "trim in open loop is not red")
expect(Parser.outOfRange("06", 30, closedLoop: true), false, "short-term trim +30% is inside 0.7-1.5")
expect(Parser.outOfRange("06", 60, closedLoop: true), true, "short-term trim +60% is red")
expect(Parser.outOfRange("05", 60, closedLoop: false), true, "coolant 60 is red")
expect(Parser.outOfRange("05", 75, closedLoop: false), true, "coolant 75 is below the warm range")
expect(Parser.outOfRange("05", 90, closedLoop: false), false, "coolant 90 is fine")
expect(Parser.outOfRange("05", 75, closedLoop: false, generic: true), false, "generic coolant 75 is fine")
expect(Parser.outOfRange("06", 30, closedLoop: true, generic: true), true, "generic trim +30% is red")
expect(Parser.outOfRange("07", 30, closedLoop: true), true, "RSX long-term trim +30% is red")
expect(Parser.outOfRange("15", 0.05, closedLoop: false), true, "O2 voltage stuck low is red")
expect(Parser.note("34", 0.9), "Rich", "lambda 0.9 is rich")
expect(Parser.note("34", 1.1), "Lean", "lambda 1.1 is lean")
expect(Parser.note("34", 1.0), "Stoich", "lambda 1.0 is stoichiometric")
expect(Parser.note("15", 0.8), "Rich", "narrow O2 0.8 V is rich")
expect(Parser.note("15", 0.2), "Lean", "narrow O2 0.2 V is lean")
expect(Parser.hint("NO DATA\r>") != nil, true, "NO DATA has a hint")
expect(Parser.hint("BUS INIT: ...ERROR\r>") != nil, true, "bus init error has a hint")
expect(Parser.hint("?\r>") != nil, true, "unknown command has a hint")
expect(Parser.hint("41 0C 1A F8\r>"), nil, "data has no hint")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).prefix(3).joined(separator: " "), "01 03 04", "bitmap first PIDs")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).contains("0C"), true, "PID 0C supported")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).contains("09"), false, "PID 09 not supported")
expect(Parser.supported([0x80], base: 0x20), ["21"], "second block offset")

// Poll rule. Unknown support list: dashboard only. Known: only reported PIDs, and recording narrows to the CSV sensors.
expect(Parser.shouldPoll("34", supported: [], liveDataOpen: true, recording: true), false, "no support list: lambda not polled")
expect(Parser.shouldPoll("0C", supported: [], liveDataOpen: false, recording: false), true, "no support list: RPM polled")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: false, recording: false), false, "lambda not polled on the main screen")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: true, recording: false), true, "lambda polled on Live data")
expect(Parser.shouldPoll("06", supported: ["06"], liveDataOpen: true, recording: true), false, "recording skips trims even on Live data")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: false, recording: true), true, "recording polls lambda for the CSV")
expect(Parser.shouldPoll("0B", supported: ["0C"], liveDataOpen: true, recording: true), false, "unsupported CSV sensor is skipped")
expect(Parser.shouldPoll("42", supported: ["0C"], liveDataOpen: false, recording: false), false, "unsupported dashboard sensor is skipped")

// Values kept when the Live data screen closes: only the dashboard ones.
expect(Parser.keepDashboard(["0C": 1726, "34": 1.0, "05": 84]), ["0C": 1726, "05": 84], "Live data values dropped, dashboard kept")

// Recording state: rows only while active, timed from the start, kept after stop, replaced on restart.
var rec = Recorder()
rec.record(["0C": 1.0], now: 1)
expect(rec.rows, 0, "no row while not recording")
rec.toggle(now: 10)
expect(rec.active, true, "toggle starts a recording")
rec.record(["0C": 1726.25], now: 11.5)
expect(rec.csv, "time_s,rpm,speed_kmh,map_kpa,iat_c,lambda\n1.50,1726.25,,,,\n", "row timed from the start, blanks for missing sensors")
expect(rec.rows, 1, "one row recorded")
rec.toggle(now: 12)
expect(rec.active, false, "toggle stops the recording")
expect(rec.rows, 1, "stopping keeps the rows")
rec.record(["0C": 2.0], now: 13)
expect(rec.rows, 1, "no row after stop")
rec.toggle(now: 20)
expect(rec.rows, 0, "a new recording replaces the last one")
rec.stop()
expect(rec.active, false, "a dropped link ends the recording")

if failures == 0 {
    print("all checks passed")
} else {
    print("\(failures) check(s) failed")
    exit(1)
}
