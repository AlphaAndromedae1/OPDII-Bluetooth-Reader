// Self-check for OBD/Parser.swift and OBD/Storage.swift. Run with:
//   swiftc OBD/Parser.swift OBD/Storage.swift Tests/main.swift -o selftest && ./selftest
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
// Raw box: write, reset, unlock and erase services are refused; reads, tester present and AT commands are sent.
expect(Parser.blockedService("2E F1 90 41"), "2E", "write data service refused")
expect(Parser.blockedService("2EF190"), "2E", "compact write refused")
expect(Parser.blockedService("7E0 11 01"), "11", "reset after a CAN header refused")
expect(Parser.blockedService("ATSH 7E0;2E F1 90"), "2E", "write after an AT command in the same line refused")
expect(Parser.blockedService("19 02 FF"), nil, "stored-code read is sent")
expect(Parser.blockedService("3E 00"), nil, "tester present is sent")
expect(Parser.blockedService("ATRV"), nil, "AT command is sent")
expect(Parser.blockedService("04"), "04", "raw clear codes refused: the button asks first")
expect(Parser.blockedService("0A"), nil, "permanent-code read is sent")
// Permanent codes (mode 0A, answered 4A) decode like stored ones; names follow the RSX setting.
expect(Parser.dtcs("4A 01 01 71\r>", isCAN: true, reply: "4A"), ["P0171"], "permanent code from a CAN 4A reply")
expect(Parser.named("P0171", rsx: true), "P0171 System too lean (bank 1)", "code with its RSX name")
expect(Parser.named("P0171", rsx: false), "P0171", "no name with the RSX setting off")
expect(Parser.named("P9999", rsx: true), "P9999", "unknown code left bare")
// RSX code names: a known code has a name, an unknown one has none, and every key is a five-character code.
expect(Parser.rsxCodes["P0171"], "System too lean (bank 1)", "RSX name for a known code")
expect(Parser.rsxCodes["P9999"], nil, "no RSX name for an unknown code")
expect(Parser.rsxCodes.keys.allSatisfy { $0.count == 5 && $0.hasPrefix("P") }, true, "RSX code names are five characters")

expect(Parser.isCAN("A6"), true, "auto-detected CAN")
expect(Parser.isCAN("A5"), false, "auto-detected ISO 9141")
expect(Parser.isKLine("A5"), true, "auto-detected KWP is K-line")
expect(Parser.isKLine("A6"), false, "CAN is not K-line")
expect(Parser.isCAN("A0"), false, "no protocol found is not CAN")
expect(Parser.isKLine("UNABLE TO CONNECT"), false, "an adapter message is not a protocol")

expect(Parser.voltage("12.4V\r>"), 12.4, "ATRV voltage")
expect(Parser.voltage("error: No reply from adapter"), nil, "error text is not a voltage")
expect(Parser.text("41 0C 1A F8\r>"), "41 0C 1A F8", "text joins tokens")
expect(Parser.csvRow(time: 1.5, values: ["0C": 1726.25, "34": 1.0], pids: ["0C", "0D", "34"]), "1.50,1726.25,,1,", "csv row blanks a missing PID, and leaves the mark cell blank")
expect(Parser.trimmed("a\nb\nc\nd", keep: 2), "c\nd", "log keeps only the last lines")
expect(Parser.trimmed("a\nb", keep: 5), "a\nb", "short log is untouched")
expect(decode("03", [0x02, 0x00]), 2.0, "fuel control closed loop")
expect(decode("03", [0x04, 0x00]), 1.0, "fuel control open loop under load")
expect(Parser.outOfRange("34", 1.10, closedLoop: true), true, "lambda 1.10 in closed loop is red")
expect(Parser.outOfRange("34", 1.10, closedLoop: false), false, "lambda in open loop is not red")
expect(Parser.outOfRange("34", 0.96, closedLoop: true), false, "lambda 0.96 in closed loop is normal swing")
expect(Parser.outOfRange("34", 0.92, closedLoop: true), true, "lambda 0.92 in closed loop is red")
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
expect(Parser.outOfRange("15", 0.05, closedLoop: false, warm: false), false, "cold rear O2 is not red")
expect(Parser.outOfRange("15", 0.05, closedLoop: false, warm: true), true, "warm rear O2 stuck low is red")
expect(Parser.outOfRange("05", 40, closedLoop: false, warm: false), false, "cold engine at 40 C is not red")
expect(Parser.outOfRange("05", 40, closedLoop: false, warm: true), true, "warm engine at 40 C is red")
expect(Parser.outOfRange("05", 110, closedLoop: false, warm: false), true, "cold engine at 110 C is still red")
expect(Parser.note("34", 0.9), "Rich", "lambda 0.9 is rich")
expect(Parser.note("34", 1.1), "Lean", "lambda 1.1 is lean")
expect(Parser.note("34", 1.0), "Stoich", "lambda 1.0 is stoichiometric")
expect(Parser.note("15", 0.8), "Rich", "narrow O2 0.8 V is rich")
expect(Parser.note("15", 0.2), "Lean", "narrow O2 0.2 V is lean")
expect(Parser.hint("NO DATA\r>") != nil, true, "NO DATA has a hint")
expect(Parser.hint("BUS INIT: ...ERROR\r>") != nil, true, "bus init error has a hint")
expect(Parser.hint("?\r>") != nil, true, "unknown command has a hint")
expect(Parser.hint("41 0C 1A F8\r>"), nil, "data has no hint")
expect(Parser.hint("<RX ERROR\r>") != nil, true, "receive error has a hint")
expect(Parser.hint("BUS ERROR\r>") != nil, true, "bus error has a hint")
expect(Parser.hint("ACT ALERT\r>") != nil, true, "idle alert has a hint")
expect(Parser.hint("LV RESET\r>") != nil, true, "voltage reset has a hint")
expect(Parser.hint("ERR94\r>") != nil, true, "CAN fault has a hint")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).prefix(3).joined(separator: " "), "01 03 04", "bitmap first PIDs")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).contains("0C"), true, "PID 0C supported")
expect(Parser.supported([0xBE, 0x3F, 0xA8, 0x13], base: 0).contains("09"), false, "PID 09 not supported")
expect(Parser.supported([0x80], base: 0x20), ["21"], "second block offset")

// Poll rule. Unknown support list: dashboard only. Known: only reported PIDs, and recording narrows to the CSV sensors.
expect(Parser.shouldPoll("34", supported: [], liveDataOpen: true, recording: true), false, "no support list: lambda not polled")
expect(Parser.shouldPoll("0C", supported: [], liveDataOpen: false, recording: false), true, "no support list: RPM polled")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: false, recording: false), false, "lambda not polled on the main screen")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: true, recording: false), true, "lambda polled on Live data")
expect(Parser.pollCommand("0C", fast: true), "010C1", "K-line poll expects one reply")
expect(Parser.pollCommand("0C", fast: false), "010C", "switch off keeps the plain request")
expect(Parser.shouldPoll("06", supported: ["06"], liveDataOpen: true, recording: true), false, "recording skips trims even on Live data")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: false, recording: true), true, "recording polls lambda for the CSV")
expect(Parser.shouldPoll("0B", supported: ["0C"], liveDataOpen: true, recording: true), false, "unsupported CSV sensor is skipped")
expect(Parser.shouldPoll("42", supported: ["0C"], liveDataOpen: false, recording: false), false, "unsupported dashboard sensor is skipped")
expect(Parser.shouldPoll("03", supported: ["03"], liveDataOpen: false, recording: true), true, "recording polls fuel control, so lambda's closed-loop limit can apply")
expect(Parser.shouldPoll("03", supported: ["03"], liveDataOpen: false, recording: false), false, "fuel control is not polled on the main screen")

// Values kept when the Live data screen closes: only the dashboard ones.
expect(Parser.keepDashboard(["0C": 1726, "34": 1.0, "05": 84]), ["0C": 1726, "05": 84], "Live data values dropped, dashboard kept")

// Adapter setup again: after 10 s of silence from the car, at most once a minute.
expect(Parser.setupDue(silentFor: 5, sinceSetup: 300), false, "a short silence does not restart the adapter")
expect(Parser.setupDue(silentFor: 12, sinceSetup: 30), false, "setup is not repeated within a minute")
expect(Parser.setupDue(silentFor: 12, sinceSetup: 300), true, "12 s of silence after an old setup runs it again")

// Recording state: rows only while active, timed from the start, kept after stop, reset on restart.
var rec = Recorder()
expect(rec.record(["0C": 1.0], now: 1), nil, "no row while not recording")
rec.toggle(now: 10)
expect(rec.active, true, "toggle starts a recording")
expect(rec.record(["0C": 1726.25], now: 11.5), "1.50,1726.25,,,,,\n", "row timed from the start, blanks for missing sensors")
expect(rec.rows, 1, "one row recorded")
rec.toggle(now: 12)
expect(rec.active, false, "toggle stops the recording")
expect(rec.rows, 1, "stopping keeps the row count")
expect(rec.record(["0C": 2.0], now: 13), nil, "no row after stop")
rec.toggle(now: 20)
expect(rec.rows, 0, "a new recording starts from zero rows")
expect(rec.mark(), true, "a mark during a recording")
expect(rec.record(["0C": 5.0], now: 21), "1.00,5,,,,,1\n", "the mark lands on the next row")
expect(rec.record(["0C": 6.0], now: 22), "2.00,6,,,,,\n", "and only on that row")
rec.stop()
expect(rec.mark(), false, "no mark once the recording has stopped")
let marked = Parser.recordingRows("time_s,rpm,speed_kmh,map_kpa,iat_c,lambda,mark\n1.00,800,,,,,\n2.00,810,,,,,1\n")
expect(Parser.markTimes(marked), [2.0], "the marked row's time is found")

// Gear ratio, fill-up figure, and the timed run.
expect(Parser.rpmPerKmh(rpm: 2000, kmh: 50), 40.0, "2000 rpm at 50 km/h is 40 rpm per km/h")
expect(Parser.rpmPerKmh(rpm: 800, kmh: 5) == nil, true, "no ratio below 10 km/h")
expect(Parser.fillUpPer100km(litres: 40, km: 500), 8.0, "40 L over 500 km is 8.0 L/100 km")
expect(Parser.fillUpPer100km(litres: 40, km: 0) == nil, true, "no figure without distance")
var run = Parser.TimedRun()
run.sample(kmh: 0, t: 0)
run.sample(kmh: 0, t: 1)
run.sample(kmh: 20, t: 2)
run.sample(kmh: 60, t: 3)
run.sample(kmh: 100, t: 4)
// Timed from the last standstill sample (t 1), so 0-100 km/h reads from there to the crossing at t 4: 3 s.
expect(run.to100, 3.0, "0-100 km/h is 3 s from the last standstill sample, crossing between samples")
// From a standstill at t 0, the first 1 s sample goes 0 to 100 km/h, so 0-100 reads 1 s and the first 13.9 m is covered.
var quarter = Parser.TimedRun()
quarter.sample(kmh: 0, t: 0)
for t in 1...16 { quarter.sample(kmh: 100, t: Double(t)) }
expect(quarter.quarter.map { ($0 * 10).rounded() }, 149.0, "400 m from standstill at 100 km/h is 14.9 s")
expect(quarter.quarterKmh.map { $0.rounded() }, 100.0, "speed at 400 m is 100 km/h")
expect(quarter.to100, 1.0, "the first 1 s sample crosses 100 km/h")
expect(quarter.sampleSeconds, 1.0, "speed sampled once a second")
expect(quarter.done, true, "the run ends at 400 m")
var slow = Parser.TimedRun()
slow.sample(kmh: 0, t: 0)
for t in 1...40 { slow.sample(kmh: 50, t: Double(t)) }
expect(slow.done, true, "a slow car still finishes at 400 m")
expect(slow.to100 == nil, true, "a car that never reaches 100 km/h has no 0-100 time")
expect(slow.quarter.map { ($0 * 10).rounded() }, 293.0, "400 m from standstill at 50 km/h is 29.3 s")
expect(run.done, false, "a run is not done before 400 m")
expect(Parser.shouldPoll("34", supported: ["34"], liveDataOpen: true, recording: false, timing: true), false, "a timed run polls only speed and rpm")
expect(Parser.shouldPoll("0D", supported: ["0D"], liveDataOpen: false, recording: false, timing: true), true, "speed is still polled during a timed run")
expect(rec.active, false, "a dropped link ends the recording")

// Reply matching: a reply that comes after its command timed out belongs to that command.
var matcher = ReplyMatcher()
expect(matcher.answer(), true, "a reply with nothing timed out answers the command")
matcher.timedOut()
expect(matcher.answer(), false, "a reply after a timeout belongs to the timed-out command")
expect(matcher.answer(), true, "the next reply belongs to the current command")
matcher.timedOut()
matcher.timedOut()
expect(matcher.answer(), false, "first of two late replies")
expect(matcher.answer(), false, "second of two late replies")
expect(matcher.answer(), true, "then the current command")
matcher.timedOut()
matcher.reset()
expect(matcher.answer(), true, "reset forgets timed-out commands")

// Emissions readiness (PID 01): a completeness bit of 0 means the test is done; B3 set means diesel.
let r1 = Parser.readiness([0x83, 0x07, 0x07, 0x04])!
expect(r1.mil, true, "warning light on from A7")
expect(r1.dtcCount, 3, "three codes from A6-A0")
expect(r1.monitors.count, 6, "three common and three engine tests are supported")
expect(r1.notReady, ["Evaporative system"], "only the evaporative test is incomplete")
expect(r1.summary, "Warning light on, 3 code(s) stored. Not ready: Evaporative system", "readiness summary")
let r2 = Parser.readiness([0x00, 0x17, 0x00, 0x00])!
expect(r2.notReady, ["Misfire"], "misfire incomplete, the others done")
expect(r2.mil, false, "warning light off")
expect(Parser.readiness([0x00, 0x08, 0x00, 0x00])!.diesel, true, "B3 set means diesel")
expect(Parser.readiness([0x00, 0x00, 0x00]) == nil, true, "readiness needs four bytes")
expect(Parser.readiness([0x00, 0x00, 0x10, 0x10])!.notReady, ["Gasoline particulate filter"], "byte C bit 4 is the gasoline particulate filter for spark ignition")

// Freeze frame: the code that set it, and each value from frame 0.
expect(Parser.freezeBytes("42 0C 00 1A F8\r>", pid: "0C") ?? [], [0x1A, 0xF8], "freeze frame RPM bytes")
expect(Parser.freezeBytes("41 0C 1A F8\r>", pid: "0C") == nil, true, "a live reply is not a freeze frame")
expect(Parser.freezeDTC("42 02 00 01 33\r>"), "P0133", "freeze frame code")
expect(Parser.freezeDTC("42 02 00 00 00\r>"), nil, "no code stored")
expect(Parser.freezeDTC("NO DATA\r>"), nil, "no freeze frame")

// Recording gaps: a step far longer than the usual one starts a new segment.
expect(Parser.segments([0, 1, 2, 10, 11, 12]), [0, 0, 0, 1, 1, 1], "a 8 s gap starts a new segment")
expect(Parser.segments([0, 1, 2]), [0, 0, 0], "steady rows make one segment")
expect(Parser.segments([5]), [0], "one row is one segment")
expect(Parser.segments([]), [], "no rows, no segments")

// VIN from mode 09: CAN frames with headers, then the 17 characters; no reply gives nil.
expect(Parser.vin("0: 49 02 01 31 48 47 43\r1: 4D 38 32 36 33 33 41\r2: 30 30 34 33 35 32\r>"), "1HGCM82633A004352", "VIN across CAN frames")
expect(Parser.vin("NO DATA\r>") == nil, true, "no VIN reply")

// Fuel control: 0 is engine off, and the note says so.
expect(Parser.note("03", 0), "Engine off", "engine off is labelled")
expect(Parser.sensors.first { $0.pid == "03" }?.decode([0]) ?? -1, 0, "engine off decodes to 0")

// Sensors added for the rest of mode 01, scaled from SAE J1979.
expect(decode("14", [0xC8]), 1.0, "O2 voltage 200/200 is 1 V")
expect(decode("3C", [0x02, 0x58]), 20.0, "catalyst 600/10 - 40 is 20 C")
expect(decode("23", [0x00, 0x64]), 1000.0, "direct fuel rail 100 x 10 kPa")
expect(decode("2D", [0x80]), 0.0, "EGR error centre is 0")
expect(decode("32", [0xFF, 0xFC]), -1.0, "evap pressure is signed: -4 / 4 Pa")
expect(decode("5D", [0x69, 0x00]), 0.0, "injection timing centre is 0")
expect(decode("24", [0x80, 0x00]), 1.0, "wide-range lambda 0x8000 is 1.0")
// Code-only PIDs: the note says what the code means.
expect(Parser.note("13", 3), "B1S1, B1S2", "O2 sensors present: bank 1 sensors 1 and 2")
expect(Parser.note("13", 0), "None reported", "no O2 sensors reported")
expect(Parser.note("1C", 3), "OBD and OBD-II", "OBD standard code 3")
expect(Parser.note("51", 1), "Gasoline", "fuel type code 1")
// Clear codes: only a 44 reply counts as cleared.
expect(Parser.isClearOK("44\r>"), true, "clear confirmed")
expect(Parser.isClearOK("NO DATA\r>"), false, "clear not confirmed")
// Each PID is listed once, and the label-only PIDs are real sensors.
let sensorPIDs = Parser.sensors.map { $0.pid }
expect(Set(sensorPIDs).count, sensorPIDs.count, "no PID listed twice")
expect(Parser.labelOnly.isSubset(of: Set(sensorPIDs)), true, "label-only PIDs are sensors")

// Fuel on the RSX: airflow from manifold pressure, rpm and intake temperature, since it has no airflow sensor.
expect(Parser.speedDensityAirflow(map: 35, iat: 35, rpm: 800).map { Parser.format($0, digits: 2) }, "4.48", "speed-density airflow at idle")
expect(Parser.speedDensityAirflow(map: 35, iat: 35, rpm: 0) == nil, true, "no airflow estimate with the engine off")
// Other modules: UDS 19 02 codes, with multi-frame replies joined; a refusal gives no codes.
expect(Parser.udsDTCs("59 02 FF 01 33 11 09\r>"), ["P0133-11 status 09"], "UDS code with status")
expect(Parser.udsDTCs("0: 59 02 FF 01 33 11 09\r1: 01 44 22 04\r>"), ["P0133-11 status 09", "P0144-22 status 04"], "UDS codes across two frames")
expect(Parser.udsDTCs("7F 19 12\r>") == nil, true, "UDS refusal gives no codes")
// CAN watch: frames counted per ID, busiest first.
expect(Parser.frameCounts("7E8 06 41 0C\r7E8 04 41 0D\r7E0 02 01 00\r>").first?.id, "7E8", "busiest ID first")
expect(Parser.frameCounts("7E8 06 41 0C\r7E8 04 41 0D\r7E0 02 01 00\r>").first?.count, 2, "frames counted per ID")
expect(Parser.frameCounts("NO DATA\r>").isEmpty, true, "no frames from NO DATA")
// J1939: PGN from the 29-bit ID (65226 is DM1, 65265 needs the group extension), and a DM1 record as SPN, FMI and count.
expect(Parser.j1939Frames("18FECA00 01 02 03 04 05 06 07 08\r>").first?.pgn, 65226, "DM1 PGN from its ID")
expect(Parser.j1939Frames("18FECA00 01 02 03 04 05 06 07 08\r>").first?.source, 0, "source address is the low byte")
expect(Parser.j1939Frames("18FEF100 00 00 00 00 00 00 00 00\r>").first?.pgn, 65265, "PDU2 PGN keeps the group extension")
expect(Parser.dm1Codes([0x00, 0x00, 0x34, 0x12, 0xA4, 0x02]), ["SPN 332340 FMI 4 count 2"], "DM1 record")
expect(Parser.dm1Codes([0x00, 0x00, 0x00, 0x00, 0x00, 0x00]).isEmpty, true, "DM1 SPN 0 is an empty slot, not a code")
expect(Parser.dm1Codes([0x00, 0x00, 0xFF, 0xFF, 0xFF, 0xFF]).isEmpty, true, "DM1 all-FF slot is skipped")
// JHF0 prints the 29-bit ID as four byte tokens; a 29-bit CAN header counts the same spaced or not.
expect(Parser.j1939Frames("18 FE CA 00 01 02 03 04 05 06 07 08\r>").first?.pgn, 65226, "JHF0 four-byte ID gives the PGN")
expect(Parser.j1939Frames("18 FE CA 00 01 02 03 04 05 06 07 08\r>").first?.data.count, 8, "data bytes follow the four ID bytes")
expect(Parser.frameCounts("18 DA F1 10 06 62\r18DAF110 06 62\r>").first?.id, "18DAF110", "29-bit header under one ID")
expect(Parser.frameCounts("18 DA F1 10 06 62\r18DAF110 06 62\r>").first?.count, 2, "29-bit header frames counted together")

// Display rounding: to the sensor's decimal places, without trailing zeros.
expect(Parser.format(49.8039, digits: 1), "49.8", "engine load rounds to one decimal")
expect(Parser.format(86, digits: 0), "86", "whole numbers keep no decimals")
expect(Parser.format(0.996, digits: 3), "0.996", "lambda keeps three decimals")

// Recordings: rows split at commas, blanks as nil, and long ones thinned evenly.
let recRows = Parser.recordingRows("time_s,rpm,speed_kmh\n1.00,1726,\n2.50,,60\n")
expect(recRows.count, 2, "two rows after the header")
expect(recRows[0].time, 1.0, "time read")
expect(recRows[0].values[0], 1726.0, "RPM cell read")
expect(recRows[0].values[1] == nil, true, "blank speed cell is nil")
expect(recRows[1].values[0] == nil, true, "blank RPM cell is nil")
expect(recRows[1].values[1], 60.0, "speed read on the second row")
expect(Parser.downsample(Array(0..<10), to: 4), [0, 3, 6, 9], "long recordings are thinned evenly")
expect(Parser.downsample(Array(0..<3), to: 4), [0, 1, 2], "short recordings are kept whole")

// HTML report: replies are escaped, so they can't add markup.
expect(Parser.escapeHTML("<a href=\"x\">&</a>"), "&lt;a href=&quot;x&quot;&gt;&amp;&lt;/a&gt;", "HTML text is escaped")
expect(Parser.reportHTML(title: "T", sections: [("Codes", ["<script>"])]).contains("&lt;script&gt;"), true, "report escapes a reply")

// Storage: each test gets its own folder. Log lines reach disk after flush(), rows at once, a relaunch keeps the last run, and the caps and cleanup hold.
func freshFolder() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("selftest-\(UUID().uuidString)", isDirectory: true)
}
func onDisk(_ dir: URL, _ name: String) -> String {
    (try? String(contentsOf: dir.appendingPathComponent(name), encoding: .utf8)) ?? ""
}

let runDir = freshFolder()
let first = Storage(dir: runDir)
first.logSession("first line\n")
first.flush()
expect(onDisk(runDir, "session.log"), "first line\n", "a log line is on disk once flushed")
// No clean shutdown: `first` is never closed, and the next launch must still find its line as the previous run.
let second = Storage(dir: runDir)
expect(second.previousRun, "first line\n", "a relaunch keeps the earlier run")
expect(onDisk(runDir, "previous.log"), "first line\n", "previous.log holds the earlier run")
expect(second.recordingFile, nil, "no recording yet")
_ = FileManager.default.createFile(atPath: runDir.appendingPathComponent("leftover.tmp").path, contents: Data("junk".utf8))
_ = Storage(dir: runDir)
expect(FileManager.default.fileExists(atPath: runDir.appendingPathComponent("leftover.tmp").path), false, "leftover files are removed on launch")

let recDir = freshFolder()
let store = Storage(dir: recDir)
store.startRecording()
store.appendRecordingRow("1.00,1726,,,,\n")
expect(onDisk(recDir, "recording.csv"), Parser.csvHeader + "\n1.00,1726,,,,\n", "a row is on disk as soon as it is written")
expect(store.recordingFile?.lastPathComponent, "recording.csv", "a recording with rows can be shared")
// Relaunch while the recording file is still open, as after a crash.
expect(Storage(dir: recDir).recordingFile?.lastPathComponent, "recording.csv", "after a relaunch the recording can still be shared")
store.startRecording()
expect(onDisk(recDir, "recording.csv"), Parser.csvHeader + "\n", "a new recording replaces the last one")
expect(store.recordingFile, nil, "a recording with no rows is not shared")
store.endRecording()

let oldDir = freshFolder()
let old = Storage(dir: oldDir)
old.startRecording()
old.appendRecordingRow("1.00,1726,,,,\n")
old.endRecording()
try? FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(-8 * 24 * 3600)],
                                       ofItemAtPath: oldDir.appendingPathComponent("recording.csv").path)
expect(Storage(dir: oldDir).recordingFile, nil, "a recording older than 7 days is purged on launch")

// Past the cap the oldest half goes, cut at a line start, and later lines still reach disk (the handle reopened).
let capDir = freshFolder()
let capped = Storage(dir: capDir)
let padding = String(repeating: "x", count: 1000)
for i in 0..<2600 { capped.logSession("line \(i) " + padding + "\n") }
capped.flush()
let kept = onDisk(capDir, "session.log")
expect(kept.utf8.count <= Storage.sessionCap, true, "the log stays under its cap")
expect(kept.hasPrefix("line "), true, "trimming cuts at a line start")
expect(kept.hasSuffix("line 2599 " + padding + "\n"), true, "lines written after a trim still reach disk")

// Fuel economy. The car's rate wins; the airflow estimate is 3600 / (14.7 × 745) litres an hour per g/s.
expect(decode("5E", [0x00, 0xC8]), 10.0, "fuel rate 200 / 20 = 10 L/h")
expect(Parser.fuelFlow(rate: 10, airflow: 5)?.measured, true, "car's rate used when reported")
expect(Parser.fuelFlow(rate: nil, airflow: nil) == nil, true, "no flow without a reading")
let estimate = Parser.fuelFlow(rate: nil, airflow: 10)
expect(estimate?.measured, false, "airflow estimate is marked as estimated")
expect(Int(((estimate?.lph ?? 0) * 1000).rounded()), 3287, "10 g/s airflow is about 3.287 L/h")
expect(Parser.litresPer100km(lph: 6.6, kmh: 100).map { ($0 * 10).rounded() }, 66.0, "6.6 L/h at 100 km/h is 6.6 L/100 km")
expect(Parser.litresPer100km(lph: 1, kmh: 0) == nil, true, "no per-km figure while stopped")
expect(Parser.shouldPoll("10", supported: ["10"], liveDataOpen: false, recording: false), true, "airflow polled on the main screen for the trip")
expect(Parser.shouldPoll("5E", supported: ["5E"], liveDataOpen: false, recording: true), true, "fuel rate polled while recording")
expect(Parser.keepDashboard(["10": 5.0, "34": 1.0]), ["10": 5.0], "fuel reading kept when Live data closes")
var trip = Parser.Trip()
trip.add(lph: 3600, kmh: 60, seconds: 2)
expect(trip.litres, 2.0, "2 s at 3600 L/h is 2 L")
trip.add(lph: 3600, kmh: 60, seconds: 6)
expect(trip.litres, 2.0, "a 6 s gap adds nothing")
expect(trip.per100km == nil, true, "no trip average under 100 m")
var steady = Parser.Trip()
for _ in 0..<100 { steady.add(lph: 6, kmh: 100, seconds: 5) }
expect(steady.per100km.map { ($0 * 10).rounded() }, 60.0, "steady 6 L/h at 100 km/h averages 6.0 L/100 km")

// Mode 06 (CAN): 9-byte records of MID, TID, UAS, value, min, max. Pass when value is within its limits.
let one = Parser.MonitorTest(mid: 1, tid: 2, value: 5, min: 3, max: 10)
expect(Parser.monitorTests("46 01 02 01 00 05 00 03 00 0A"), [one], "one record: value 5 within 3 to 10")
expect(one.passed, true, "5 is within 3 to 10")
let two = Parser.monitorTests("46 01 02 01 00 05 00 03 00 0A 01 03 01 00 0B 00 03 00 0A")
expect(two.count, 2, "two records read")
expect(two[1].passed, false, "11 is outside 3 to 10")
expect(Parser.monitorTests("46 01 04 81 FF FE FF FB 00 00").first?.value, -2, "UAS 0x81 reads the value as signed")
expect(Parser.monitorTests("46 01 04 81 FF FE FF FB 00 00").first?.passed, true, "signed -2 within -5 to 0")
expect(Parser.monitorTests("0: 46 01 02 01 00 05 00 03\n1: 00 0A"), [one], "a record split across two CAN frames joins up")
expect(Parser.monitorTests("0: 46 01 02 01 00 05 00 03\n1: 00 0A AA AA AA"), [one], "padding in the last frame adds no record")
expect(Parser.monitorTests("NO DATA"), [], "NO DATA reads no records")
expect(Parser.idBytes("46 00 80 00 00 00", reply: "46", id: "00"), [0x80, 0, 0, 0], "monitor bitmap bytes read")
expect(Parser.pidBytes("41 0C 1A F8", pid: "0C"), [0x1A, 0xF8], "PID bytes still read through the shared helper")

// Sensor checks, engine off. The first line of each check says whether it passed.
expect(Parser.sensorChecks(rpm: 0, map: 101, baro: 101.3, iat: nil, ect: nil, ambient: nil).first?.hasPrefix("MAP matches"), true, "MAP at barometric pressure passes")
expect(Parser.sensorChecks(rpm: 0, map: 70, baro: 100, iat: nil, ect: nil, ambient: nil).first?.hasPrefix("MAP is 70 kPa"), true, "MAP 30 kPa low fails")
expect(Parser.sensorChecks(rpm: 800, map: 35, baro: 100, iat: nil, ect: nil, ambient: nil).first?.hasPrefix("Engine running"), true, "engine running skips the engine-off checks")
expect(Parser.sensorChecks(rpm: nil, map: 101, baro: 101, iat: nil, ect: nil, ambient: nil).first?.hasPrefix("No engine speed"), true, "no RPM reading skips the checks")
expect(Parser.sensorChecks(rpm: 0, map: nil, baro: nil, iat: 20, ect: 40, ambient: 20).count, 2, "intake and coolant checks run without MAP")
// Trims and the charging and overheat rules.
expect(Parser.trimNote(ltft: 12, rpm: 700, kmh: 0).hasPrefix("Lean at idle"), true, "trim +12 at idle reads lean")
expect(Parser.trimNote(ltft: -12, rpm: 2500, kmh: 90).hasPrefix("Rich at cruise"), true, "trim -12 at cruise reads rich")
expect(Parser.trimNote(ltft: 2, rpm: 700, kmh: 0).hasPrefix("Within 10% at idle"), true, "trim 2 at idle is within 10%")
expect(Parser.trimNote(ltft: 12, rpm: 2000, kmh: 20), "Read at idle or cruise", "no trim sign while between idle and cruise")
expect(Parser.overheating(104, generic: false), false, "104 C is below the RSX alert")
expect(Parser.overheating(106, generic: false), true, "106 C is above the RSX alert")
expect(Parser.overheating(106, generic: true), false, "106 C is below the generic alert")
expect(Parser.chargingLow(13.2, rpm: 800), true, "13.2 V running is low")
expect(Parser.chargingLow(13.2, rpm: 0), false, "13.2 V engine off is not a charging fault")
expect(Parser.chargingLow(14.2, rpm: 800), false, "14.2 V running is fine")

if failures == 0 {
    print("all checks passed")
} else {
    print("\(failures) check(s) failed")
    exit(1)
}
