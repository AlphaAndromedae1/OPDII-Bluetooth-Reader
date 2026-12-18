import Foundation

// Pure OBD-II reply parsing. Foundation only, so Tests/main.swift can compile it with swiftc.
enum Parser {
    struct Sensor {
        let pid: String
        let name: String
        let unit: String
        let decode: ([UInt8]) -> Double?
        var digits = 1  // decimal places shown in the app
    }

    static let sensors: [Sensor] = [
        Sensor(pid: "0C", name: "Engine RPM", unit: "rpm", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 4 : nil
        }, digits: 0),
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
        Sensor(pid: "06", name: "Short-term fuel trim B1", unit: "%", decode: { b in
            b.first.map { (Double($0) - 128) * 100 / 128 }
        }),
        Sensor(pid: "07", name: "Long-term fuel trim B1", unit: "%", decode: { b in
            b.first.map { (Double($0) - 128) * 100 / 128 }
        }),
        Sensor(pid: "0A", name: "Fuel pressure", unit: "kPa", decode: { b in
            b.first.map { Double($0) * 3 }
        }),
        Sensor(pid: "0B", name: "Intake manifold pressure", unit: "kPa", decode: { b in
            b.first.map { Double($0) }
        }),
        Sensor(pid: "0E", name: "Timing advance", unit: "°", decode: { b in
            b.first.map { Double($0) / 2 - 64 }
        }),
        Sensor(pid: "10", name: "MAF airflow", unit: "g/s", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 100 : nil
        }),
        Sensor(pid: "15", name: "O2 sensor B1 S2 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "1F", name: "Engine run time", unit: "s", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) : nil
        }),
        Sensor(pid: "21", name: "Distance with MIL on", unit: "km", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) : nil
        }),
        Sensor(pid: "2F", name: "Fuel level", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "30", name: "Warm-ups since codes cleared", unit: "", decode: { b in
            b.first.map { Double($0) }
        }),
        Sensor(pid: "31", name: "Distance since codes cleared", unit: "km", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) : nil
        }),
        Sensor(pid: "33", name: "Barometric pressure", unit: "kPa", decode: { b in
            b.first.map { Double($0) }
        }),
        Sensor(pid: "43", name: "Absolute engine load", unit: "%", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) * 100 / 255 : nil
        }),
        Sensor(pid: "46", name: "Ambient air temp", unit: "°C", decode: { b in
            b.first.map { Double($0) - 40 }
        }),
        Sensor(pid: "49", name: "Accelerator pedal", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "5C", name: "Engine oil temp", unit: "°C", decode: { b in
            b.first.map { Double($0) - 40 }
        }),
        // The car's own fuel rate, litres an hour, when it reports one.
        Sensor(pid: "5E", name: "Engine fuel rate", unit: "L/h", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 20 : nil
        }, digits: 2),
        // Oxygen sensor 1, wide range: first two bytes are lambda (1.0 = stoichiometric). Formula as in the PID reference; not yet checked on a real car.
        Sensor(pid: "34", name: "Lambda (air-fuel)", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        // 0 = engine off, 1 = open loop, 2 = closed loop. Bits 0x02 and 0x10 mean closed loop.
        Sensor(pid: "03", name: "Fuel control", unit: "", decode: { b in
            b.first.map { $0 == 0 ? 0 : ($0 & 0x12 != 0 ? 2 : 1) }
        }),
        // The rest of the numeric mode 01 PIDs, from the SAE J1979 scalings. Shown only when the car reports them.
        Sensor(pid: "08", name: "Short-term fuel trim B2", unit: "%", decode: { b in
            b.first.map { (Double($0) - 128) * 100 / 128 }
        }),
        Sensor(pid: "09", name: "Long-term fuel trim B2", unit: "%", decode: { b in
            b.first.map { (Double($0) - 128) * 100 / 128 }
        }),
        Sensor(pid: "14", name: "O2 sensor B1 S1 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "16", name: "O2 sensor B1 S3 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "17", name: "O2 sensor B1 S4 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "18", name: "O2 sensor B2 S1 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "19", name: "O2 sensor B2 S2 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "1A", name: "O2 sensor B2 S3 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "1B", name: "O2 sensor B2 S4 voltage", unit: "V", decode: { b in
            b.first.map { Double($0) / 200 }
        }, digits: 3),
        Sensor(pid: "22", name: "Fuel rail pressure (vacuum)", unit: "kPa", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) * 0.079 : nil
        }),
        Sensor(pid: "23", name: "Fuel rail pressure (direct)", unit: "kPa", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) * 10 : nil
        }, digits: 0),
        Sensor(pid: "59", name: "Fuel rail pressure (absolute)", unit: "kPa", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) * 10 : nil
        }, digits: 0),
        Sensor(pid: "24", name: "O2 sensor B1 S1 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "25", name: "O2 sensor B1 S2 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "26", name: "O2 sensor B1 S3 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "27", name: "O2 sensor B1 S4 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "28", name: "O2 sensor B2 S1 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "29", name: "O2 sensor B2 S2 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "2A", name: "O2 sensor B2 S3 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "2B", name: "O2 sensor B2 S4 lambda", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "2C", name: "Commanded EGR", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "2D", name: "EGR error", unit: "%", decode: { b in
            b.first.map { (Double($0) - 128) * 100 / 128 }
        }),
        Sensor(pid: "2E", name: "Commanded evap purge", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "32", name: "Evap system vapor pressure", unit: "Pa", decode: { b in
            b.count >= 2 ? Double(Int16(bitPattern: UInt16(b[0]) << 8 | UInt16(b[1]))) / 4 : nil
        }, digits: 0),
        Sensor(pid: "3C", name: "Catalyst temp B1 S1", unit: "°C", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 10 - 40 : nil
        }, digits: 0),
        Sensor(pid: "3D", name: "Catalyst temp B2 S1", unit: "°C", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 10 - 40 : nil
        }, digits: 0),
        Sensor(pid: "3E", name: "Catalyst temp B1 S2", unit: "°C", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 10 - 40 : nil
        }, digits: 0),
        Sensor(pid: "3F", name: "Catalyst temp B2 S2", unit: "°C", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 10 - 40 : nil
        }, digits: 0),
        Sensor(pid: "44", name: "Commanded equivalence ratio", unit: "", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) / 32768 : nil
        }, digits: 3),
        Sensor(pid: "45", name: "Relative throttle position", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "47", name: "Absolute throttle position B", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "48", name: "Absolute throttle position C", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "4A", name: "Accelerator pedal E", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "4B", name: "Accelerator pedal F", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "4C", name: "Commanded throttle actuator", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "4D", name: "Time with MIL on", unit: "min", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) : nil
        }, digits: 0),
        Sensor(pid: "4E", name: "Time since codes cleared", unit: "min", decode: { b in
            b.count >= 2 ? Double((Int(b[0]) << 8) | Int(b[1])) : nil
        }, digits: 0),
        Sensor(pid: "52", name: "Ethanol fuel", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "5A", name: "Relative accelerator pedal", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "5B", name: "Hybrid battery life left", unit: "%", decode: { b in
            b.first.map { Double($0) * 100 / 255 }
        }),
        Sensor(pid: "5D", name: "Fuel injection timing", unit: "°", decode: { b in
            b.count >= 2 ? (Double((Int(b[0]) << 8) | Int(b[1])) - 26880) / 128 : nil
        }),
        // Status codes rather than readings: the label beside the number says what they mean (see Parser.note).
        Sensor(pid: "13", name: "O2 sensors present", unit: "", decode: { b in
            b.first.map { Double($0) }
        }, digits: 0),
        Sensor(pid: "1C", name: "OBD standard", unit: "", decode: { b in
            b.first.map { Double($0) }
        }, digits: 0),
        Sensor(pid: "51", name: "Fuel type", unit: "", decode: { b in
            b.first.map { Double($0) }
        }, digits: 0),
    ]

    // The sensors shown on the main screen; the rest are on the Live data screen.
    static let dashboard: Set<String> = ["0C", "0D", "05", "0F", "04", "11", "42"]

    // The recording's columns, and the sensors it needs.
    static let csvHeader = "time_s,rpm,speed_kmh,map_kpa,iat_c,lambda,mark"
    static let csvPIDs = ["0C", "0D", "0B", "0F", "34"]

    // Airflow, the car's fuel rate and manifold pressure (for the speed-density estimate) are polled whenever the car reports them, so the trip keeps counting.
    static let fuelPIDs: Set<String> = ["10", "5E", "0B"]

    // Which PIDs a poll cycle asks for. Support list unknown: dashboard only. Known: only what the car reports,
    // plus the open Live data screen and the fuel PIDs. While recording, only the CSV sensors, the dashboard, fuel control and the fuel PIDs, so the rows stay fast.
    // Fuel control is there because lambda's closed-loop limit needs it.
    static func shouldPoll(_ pid: String, supported: Set<String>, liveDataOpen: Bool, recording: Bool, timing: Bool = false) -> Bool {
        if timing { return pid == "0C" || pid == "0D" }  // a timed run needs only speed and rpm, so each cycle is quick
        if supported.isEmpty { return dashboard.contains(pid) }
        guard supported.contains(pid) else { return false }
        if recording { return csvPIDs.contains(pid) || dashboard.contains(pid) || pid == "03" || fuelPIDs.contains(pid) }
        return liveDataOpen || dashboard.contains(pid) || fuelPIDs.contains(pid)
    }

    // The request for one PID. On K-line one ECU answers, so "1" (one reply expected) lets the adapter move on as soon as the reply
    // arrives. The adapter still waits its P3 delay (PP 1D, about 59 ms) before each K-line request, so the ECU's spacing is unchanged.
    // The caller passes fast only when the protocol is known to be K-line.
    static func pollCommand(_ pid: String, fast: Bool) -> String {
        "01" + pid + (fast ? "1" : "")
    }

    // Keeps the main screen's readings and the fuel ones, which are polled all the time. Others are dropped, so they cannot look current when the Live data screen reopens.
    static func keepDashboard(_ values: [String: Double]) -> [String: Double] {
        values.filter { dashboard.contains($0.key) || fuelPIDs.contains($0.key) }
    }

    // Fuel flow in litres an hour: the car's own rate when it reports one, else airflow at 14.7:1 (stoichiometric) and 745 g per litre of petrol.
    // shortcut: the airflow estimate reads low when the engine runs rich; lambda could correct it, if the estimate proves too far out.
    static func fuelFlow(rate: Double?, airflow: Double?) -> (lph: Double, measured: Bool)? {
        if let rate { return (rate, true) }
        if let maf = airflow { return (maf * 3600 / (14.7 * 745), false) }
        return nil
    }

    // Air mass per second, in grams, for an engine with no airflow sensor: manifold pressure (kPa), rpm, intake temperature (°C).
    // litres defaults to the RSX's 1998 cc. Nil with the engine off.
    // shortcut: volumetric efficiency is a fixed 0.85, not measured, so the air can be well off; upgrade by scaling it to a fill-up.
    static func speedDensityAirflow(map: Double, iat: Double, rpm: Double, litres: Double = 1.998, ve: Double = 0.85) -> Double? {
        guard rpm > 0 else { return nil }
        return ve * map * litres * rpm / 120 / (287 * (iat + 273.15)) * 1000
    }

    // Litres per 100 km at this speed. Nil while stopped or nearly so: a per-km figure means nothing there.
    static func litresPer100km(lph: Double, kmh: Double) -> Double? {
        kmh >= 5 ? lph / kmh * 100 : nil
    }

    // Fuel and distance since the last reset. A gap over 5 s adds nothing, so one missed cycle can't count a long stretch at the last rate.
    struct Trip: Equatable {
        var litres = 0.0
        var km = 0.0

        mutating func add(lph: Double, kmh: Double, seconds: Double) {
            guard seconds > 0, seconds <= 5 else { return }
            litres += lph * seconds / 3600
            km += kmh * seconds / 3600
        }

        // Nil until 100 m, so a short first move doesn't show a wild average.
        var per100km: Double? { km >= 0.1 ? litres / km * 100 : nil }
    }

    // Engine-off readings that should agree, one line per check. Key on, engine off: MAP should read barometric pressure
    // (the manual's key-on MAP is about 101 kPa). Intake and coolant agree only after a long soak, so that check says so.
    static func sensorChecks(rpm: Double?, map: Double?, baro: Double?, iat: Double?, ect: Double?, ambient: Double?) -> [String] {
        guard let rpm else { return ["No engine speed reading, so the engine-off checks were skipped."] }
        guard rpm == 0 else { return ["Engine running, so the engine-off checks were skipped. Ignition on, engine off, runs them."] }
        var out: [String] = []
        if let map, let baro {
            out.append(abs(map - baro) <= 5
                ? "MAP matches barometric pressure with the engine off (\(format(map, digits: 0)) and \(format(baro, digits: 0)) kPa)."
                : "MAP is \(format(map, digits: 0)) kPa; barometric pressure is \(format(baro, digits: 0)) kPa. They should match within 5 kPa. Check the MAP sensor and its hose (P0107, P0108).")
        }
        if let iat, let ambient {
            out.append(abs(iat - ambient) <= 5
                ? "Intake air matches ambient (\(format(iat, digits: 0)) °C)."
                : "Intake air is \(format(iat, digits: 0)) °C; ambient is \(format(ambient, digits: 0)) °C. These match only after the car has stood for hours. If it has, check the IAT sensor (P0112, P0113).")
        }
        if let ect, let iat {
            out.append(abs(ect - iat) <= 5
                ? "Coolant matches intake air (\(format(ect, digits: 0)) °C), as it should after a long soak."
                : "Coolant is \(format(ect, digits: 0)) °C; intake air is \(format(iat, digits: 0)) °C. After a long soak they agree within 5 °C. If the car is cold, check the ECT sensor (P0117, P0118).")
        }
        return out
    }

    // Long-term trim at idle or cruise. Only meaningful on a warm, closed-loop engine; the caller checks that.
    // shortcut: 10% is a rule of thumb for a fault sign, not the manual's limit (the manual flags at +17 / -19%, see outOfRange).
    static func trimNote(ltft: Double, rpm: Double, kmh: Double) -> String {
        let place = kmh < 1 && rpm < 1100 ? "at idle" : (kmh >= 40 ? "at cruise" : "")
        guard !place.isEmpty else { return "Read at idle or cruise" }
        let value = format(ltft, digits: 1)
        if ltft > 10 { return "Lean \(place): long-term trim +\(value) %. The computer is adding fuel (P0171). Check for a vacuum leak" }
        if ltft < -10 { return "Rich \(place): long-term trim \(value) %. The computer is taking fuel out (P0172). Check the injectors and fuel pressure" }
        return "Within 10% \(place): long-term trim \(value) %"
    }

    // Coolant past where the manual's radiator fan switches on (91–95 °C). 105 °C (110 generic) is a rule of thumb for an alert.
    static func overheating(_ celsius: Double, generic: Bool) -> Bool { celsius > (generic ? 110 : 105) }

    // Charging low with the engine running. The manual tests the alternator at 13.5 V, so below that the battery is not being held up.
    static func chargingLow(_ volts: Double, rpm: Double) -> Bool { rpm > 0 && volts < 13.5 }

    // Engine speed per road speed. Not a gear number: it holds in one gear and changes between gears. Nil below 10 km/h, where it means nothing.
    static func rpmPerKmh(rpm: Double, kmh: Double) -> Double? { kmh >= 10 ? rpm / kmh : nil }

    // Litres per 100 km for a fill-up: the fuel added covers the distance since the last fill-up.
    static func fillUpPer100km(litres: Double, km: Double) -> Double? { km > 0 ? litres / km * 100 : nil }

    // A run from a standstill: the time to 100 km/h and to 400 m (quarter mile). Each time is interpolated between the two speed
    // samples either side of the threshold, so it is only as fine as the sampling; `sampleSeconds` says how often speed was read.
    struct TimedRun {
        private(set) var start: Double?         // when speed first went above zero
        private(set) var distance = 0.0         // km since the start
        private(set) var to100: Double?         // seconds from the start to 100 km/h
        private(set) var quarter: Double?       // seconds from the start to 400 m
        private(set) var quarterKmh: Double?    // speed when 400 m was reached
        private(set) var gapSum = 0.0           // seconds between speed samples, summed
        private(set) var gaps = 0
        private var lastT: Double?
        private var lastKmh = 0.0

        // Done at 400 m. 0-100 km/h is reached before that in any car that gets there, so a slow car ends the run without it.
        var done: Bool { quarter != nil }
        var sampleSeconds: Double? { gaps > 0 ? gapSum / Double(gaps) : nil }

        mutating func sample(kmh: Double, t: Double) {
            defer { lastT = t; lastKmh = kmh }
            guard let pt = lastT else { return }  // the first sample has nothing to time from yet
            if start == nil {
                guard kmh > 0 else { return }
                // Timed from the last standstill sample. A car that was already moving when armed is timed from now, and
                // its segment before this sample adds no distance.
                start = lastKmh == 0 ? pt : t
                if lastKmh > 0 { return }
            }
            guard let s = start else { return }
            let dt = t - pt
            gapSum += dt; gaps += 1
            let seg = (lastKmh + kmh) / 2 / 3600 * dt  // km covered since the last sample
            if to100 == nil, lastKmh < 100, kmh >= 100 {
                to100 = pt + (100 - lastKmh) / (kmh - lastKmh) * dt - s
            }
            if quarter == nil, seg > 0, distance + seg >= 0.4 {
                let f = (0.4 - distance) / seg
                quarter = pt + f * dt - s
                quarterKmh = lastKmh + f * (kmh - lastKmh)
            }
            distance += seg
        }
    }

    // Run the adapter setup again after 10 s with no answer from the car, but at most once a minute.
    static func setupDue(silentFor: TimeInterval, sinceSetup: TimeInterval) -> Bool {
        silentFor >= 10 && sinceSetup >= 60
    }

    // True when a reading is outside its limit (shown red). RSX manual values by default; generic rules of thumb when generic is set.
    // Trims and lambda only count in closed loop, where the ECU steers toward stoichiometry. Coolant's low side and the rear O2
    // only count once the engine is warm, since a cold engine reads low on every drive.
    static func outOfRange(_ pid: String, _ v: Double, closedLoop: Bool, generic: Bool = false, warm: Bool = true) -> Bool {
        switch pid {
        case "05":
            let (low, high) = generic ? (70.0, 110.0) : (80.0, 100.0)  // RSX manual: about 80-100 C warmed up
            return v > high || (warm && v < low)
        case "06": return closedLoop && (generic ? abs(v) > 25 : (v < -30 || v > 50))   // RSX manual: short-term trim 0.7-1.5
        case "07": return closedLoop && (generic ? abs(v) > 25 : (v < -19 || v > 17))   // RSX manual: long-term trim 0.81-1.17
        case "34": return closedLoop && abs(v - 1) > 0.05     // not in any manual; same for both. 0.03 flagged normal closed-loop swing on a drive
        case "15": return warm && (v < 0.1 || v > 0.9)        // RSX manual: secondary O2 about 0.1-0.9 V at idle
        default: return false
        }
    }

    // The word shown beside an O2 or fuel-control reading. Lambda 1.0 is stoichiometric; the narrow sensor switches near 0.45 V.
    static func note(_ pid: String, _ v: Double) -> String? {
        switch pid {
        case "03": return v == 0 ? "Engine off" : (v == 2 ? "Closed loop" : "Open loop")
        case "34": return v < 0.97 ? "Rich" : (v > 1.03 ? "Lean" : "Stoich")
        case "15": return v > 0.45 ? "Rich" : "Lean"
        case "13":
            let bits = Int(v)
            let on = (0..<8).filter { (bits >> $0) & 1 == 1 }.map { "B\($0 < 4 ? 1 : 2)S\($0 % 4 + 1)" }
            return on.isEmpty ? "None reported" : on.joined(separator: ", ")
        case "1C": return obdStandards[Int(v)] ?? "Code \(Int(v))"
        case "51": return fuelTypes[Int(v)] ?? "Code \(Int(v))"
        default: return nil
        }
    }

    // PIDs whose number is hidden in the app: the label from note() is the reading.
    static let labelOnly: Set<String> = ["03", "13", "1C", "51"]

    // SAE J1979 code tables for PIDs 1C (OBD standard) and 51 (fuel type).
    static let obdStandards: [Int: String] = [
        1: "OBD-II (CARB)", 2: "OBD (EPA)", 3: "OBD and OBD-II", 4: "OBD-I", 5: "Not OBD compliant",
        6: "EOBD", 7: "EOBD and OBD-II", 8: "EOBD and OBD", 9: "EOBD, OBD and OBD-II", 10: "JOBD",
        11: "JOBD and OBD-II", 12: "JOBD and EOBD", 13: "JOBD, EOBD and OBD-II",
    ]
    static let fuelTypes: [Int: String] = [
        1: "Gasoline", 2: "Methanol", 3: "Ethanol", 4: "Diesel", 5: "LPG", 6: "CNG", 7: "Propane", 8: "Electric",
    ]

    // Short names for the RSX codes in docs/rsx-dtc-repair-summaries.md. The app shows them only with the RSX setting on:
    // P1xxx and P2xxx codes mean other things on other cars.
    static let rsxCodes: [String: String] = [
        "P0010": "VTC oil control solenoid valve fault",
        "P0011": "VTC cam timing over-advanced",
        "P0107": "MAP sensor voltage low",
        "P0108": "MAP sensor voltage high",
        "P0111": "Intake air temp sensor reading out of range",
        "P0112": "Intake air temp sensor voltage low",
        "P0113": "Intake air temp sensor voltage high",
        "P0116": "Coolant temp sensor reading out of range",
        "P0117": "Coolant temp sensor voltage low",
        "P0118": "Coolant temp sensor voltage high",
        "P0122": "Throttle sensor voltage low",
        "P0123": "Throttle sensor voltage high",
        "P0125": "Coolant temp sensor slow to warm up",
        "P0128": "Thermostat stuck open",
        "P0133": "A/F sensor 1 slow to respond",
        "P0134": "A/F sensor 1 heater circuit system fault",
        "P0135": "A/F sensor 1 heater circuit fault",
        "P0137": "O2 sensor 2 voltage low",
        "P0138": "O2 sensor 2 voltage high",
        "P0139": "O2 sensor 2 slow to respond",
        "P0141": "O2 sensor 2 heater circuit fault",
        "P0171": "System too lean (bank 1)",
        "P0172": "System too rich (bank 1)",
        "P0300": "Random misfire",
        "P0301": "Cylinder 1 misfire",
        "P0302": "Cylinder 2 misfire",
        "P0303": "Cylinder 3 misfire",
        "P0304": "Cylinder 4 misfire",
        "P0325": "Knock sensor circuit fault",
        "P0335": "Crank position sensor no signal",
        "P0336": "Crank position sensor intermittent",
        "P0339": "Crank position sensor intermittent",
        "P0340": "Cam position sensor A no signal",
        "P0341": "Cam position sensor A wrong phase",
        "P0344": "Cam position sensor A intermittent",
        "P0365": "Cam position sensor B no signal",
        "P0369": "Cam position sensor B intermittent",
        "P0420": "Catalyst efficiency below threshold",
        "P0442": "EVAP small leak",
        "P0443": "EVAP purge valve circuit fault",
        "P0451": "Fuel tank pressure sensor range or performance",
        "P0452": "Fuel tank pressure sensor voltage low",
        "P0453": "Fuel tank pressure sensor voltage high",
        "P0456": "EVAP very small leak",
        "P0457": "EVAP leak, fuel cap loose or missing",
        "P0496": "EVAP purge flow too high",
        "P0497": "EVAP purge flow too low",
        "P0498": "EVAP vent shut valve circuit voltage low",
        "P0499": "EVAP vent shut valve circuit voltage high",
        "P0500": "Vehicle speed sensor circuit fault",
        "P0505": "Idle control system fault",
        "P0506": "Idle RPM lower than expected",
        "P0507": "Idle RPM higher than expected",
        "P0511": "Idle air control valve circuit fault",
        "P0562": "System voltage low",
        "P0563": "ECM power source voltage unexpected",
        "P0600": "Serial communication link fault",
        "P0602": "ECM programming error",
        "P0603": "ECM memory (KAM) error",
        "P0606": "ECM processor fault",
        "P0607": "ECM internal circuit fault",
        "P0630": "VIN not programmed or mismatched",
        "P0661": "Intake manifold tuning valve position sensor voltage low",
        "P0662": "Intake manifold tuning valve position sensor voltage high",
        "P0685": "ECM power control relay fault",
        "P0700": "Transmission control system fault",
        "P0720": "Output shaft speed sensor circuit fault",
        "P1009": "VTC advance fault",
        "P1077": "Intake manifold tuning system stuck short at low RPM",
        "P1078": "Intake manifold tuning system stuck long at high RPM",
        "P1106": "Barometric pressure sensor range or performance",
        "P1107": "Barometric pressure sensor voltage low",
        "P1108": "Barometric pressure sensor voltage high",
        "P1109": "Barometric pressure sensor out of range high",
        "P1116": "Coolant temp sensor range or performance",
        "P1121": "Throttle sensor signal lower than expected",
        "P1122": "Throttle sensor signal higher than expected",
        "P1128": "MAP sensor lower than expected",
        "P1129": "MAP sensor higher than expected",
        "P1157": "A/F sensor 1 voltage high",
        "P1162": "A/F sensor 1 circuit fault",
        "P1164": "A/F sensor 1 range or performance",
        "P1167": "A/F sensor 1 heater system fault",
        "P1172": "A/F sensor 1 out of range high",
        "P1259": "VTEC system fault",
        "P1297": "Electrical load detector voltage low",
        "P1298": "Electrical load detector voltage high",
        "P1361": "Cam position sensor B no signal",
        "P1362": "Cam position sensor B intermittent",
        "P1454": "Fuel tank pressure sensor range or performance",
        "P1456": "EVAP leak, fuel tank system",
        "P1457": "EVAP leak, canister system",
        "P1519": "Idle air control valve circuit fault",
        "P1549": "Charging system voltage high",
        "P1607": "ECM internal circuit fault",
        "P16BB": "Alternator B terminal voltage low",
        "P16BC": "Alternator FR terminal voltage low",
        "P2195": "A/F sensor 1 stuck lean",
        "P2227": "Barometric pressure sensor range or performance",
        "P2228": "Barometric pressure sensor voltage low",
        "P2229": "Barometric pressure sensor voltage high",
        "P2238": "A/F sensor 1 circuit voltage low",
        "P2252": "A/F sensor 1 circuit voltage low",
        "P2270": "O2 sensor 2 stuck lean",
        "P2271": "O2 sensor 2 stuck rich",
        "P2279": "Intake air system leak",
        "P2422": "EVAP vent shut valve stuck closed",
        "P2610": "ECM ignition timer fault",
        "P2646": "VTEC oil pressure switch voltage low",
        "P2647": "VTEC oil pressure switch voltage low",
        "P2648": "VTEC oil control solenoid voltage low",
        "P2649": "VTEC oil control solenoid voltage high",
        "P2A00": "A/F sensor 1 range or performance",
    ]

    // OBD mode 04 (clear codes: the Clear codes button asks first), and UDS and KWP services that reset, clear, unlock, write,
    // control, download or erase in a module, plus Honda's 0x61 erase.
    static let writeServices: Set<String> = ["04", "11", "14", "27", "28", "2E", "2F", "30", "31", "34", "35", "36", "37", "38", "3B", "3D", "61", "85"]

    // The write service a raw command would send, or nil. AT commands are not checked. A leading 3-digit CAN header is skipped.
    // shortcut: a compact message with its header inside (7E02E...) is not checked, upgrade if the raw box ever takes headers in that form.
    static func blockedService(_ cmd: String) -> String? {
        for part in cmd.uppercased().split(separator: ";") {
            var tokens = part.split(separator: " ").map(String.init)
            if tokens.first?.hasPrefix("AT") == true { continue }
            if tokens.count > 1, tokens[0].count == 3 { tokens.removeFirst() }
            if let sid = tokens.first.map({ String($0.prefix(2)) }), writeServices.contains(sid) { return sid }
        }
        return nil
    }

    // A code with its RSX name after it, when the RSX setting is on and the name is known. Codes are always 5 characters, so prefix(5) gets it back.
    static func named(_ code: String, rsx: Bool) -> String {
        guard rsx, let name = rsxCodes[code] else { return code }
        return "\(code) \(name)"
    }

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

    // Data bytes of the "<reply> <id>" line: 41 for a PID, 46 for a monitor. Nil when the car gave no answer (NO DATA, ?, ...).
    static func idBytes(_ raw: String, reply: String, id: String) -> [UInt8]? {
        for line in lines(raw) where line.count >= 2 && line[0] == reply && line[1].uppercased() == id {
            return hexBytes(Array(line.dropFirst(2)))
        }
        return nil
    }

    static func pidBytes(_ raw: String, pid: String) -> [UInt8]? { idBytes(raw, reply: "41", id: pid) }

    // ATDPN prints the protocol: "A6" when auto-detected, or "6". Nil for a message such as "A0" or "UNABLE TO CONNECT".
    static func protocolNumber(_ dpn: String) -> Int? {
        let s = dpn.uppercased().filter { $0.isHexDigit }
        guard s.count <= 2 else { return nil }
        let digits = s.count == 2 && s.hasPrefix("A") ? String(s.suffix(1)) : s
        return Int(digits, radix: 16)
    }

    // Protocols 6-C are CAN; 3-5 are the K-line protocols (ISO 9141 and KWP 2000).
    static func isCAN(_ dpn: String) -> Bool { (6...12).contains(protocolNumber(dpn) ?? 0) }
    static func isKLine(_ dpn: String) -> Bool { (3...5).contains(protocolNumber(dpn) ?? 0) }

    // Two-byte DTC -> code such as P0133. Top bits pick the system, then the four hex digits.
    static func dtcCode(_ a: UInt8, _ b: UInt8) -> String {
        let system = ["P", "C", "B", "U"][Int(a >> 6)]
        let digits = [(a >> 4) & 3, a & 0xF, b >> 4, b & 0xF].map { String($0, radix: 16, uppercase: true) }
        return system + digits.joined()
    }

    // The data bytes of each message that starts with `reply`. Multi-frame CAN arrives as "0: 43 ..." then "1: ..." lines, joined here.
    static func messages(_ raw: String, reply: String) -> [[UInt8]] {
        var out: [[UInt8]] = []
        for line in lines(raw) {
            var t = line
            if let marker = t.first, marker.hasSuffix(":") {
                t.removeFirst()
                if marker == "0:" {
                    guard t.first == reply else { continue }
                    out.append(hexBytes(Array(t.dropFirst())))
                } else if !out.isEmpty {
                    out[out.count - 1] += hexBytes(t)
                }
            } else if t.first == reply {
                out.append(hexBytes(Array(t.dropFirst())))
            }
        }
        return out
    }

    // Decodes a mode 03 (stored, answered 43), 07 (pending, 47) or 0A (permanent, 4A) reply; pass the reply byte that matches the request.
    // CAN replies have a count byte after it, multi-frame CAN arrives as "0: 43 ..." then "1: ..." lines, and legacy replies pad with 00 00.
    static func dtcs(_ raw: String, isCAN: Bool, reply: String = "43") -> [String] {
        var seen = Set<String>()
        var codes: [String] = []
        for var m in messages(raw, reply: reply) {
            if isCAN, !m.isEmpty { m.removeFirst() }
            for i in stride(from: 0, to: m.count - 1, by: 2) where m[i] != 0 || m[i + 1] != 0 {
                let code = dtcCode(m[i], m[i + 1])
                if seen.insert(code).inserted { codes.append(code) }
            }
        }
        return codes
    }

    // Codes from a UDS mode 19 02 reply: 3 DTC bytes and a status byte per record, after 59 02 and the availability byte.
    // Nil when the module gave no positive reply (a 7F 19 refusal, or silence).
    static func udsDTCs(_ raw: String) -> [String]? {
        let msgs = messages(raw, reply: "59")
        guard !msgs.isEmpty else { return nil }
        var codes: [String] = []
        for m in msgs {
            var i = 2
            while i + 3 < m.count {
                if m[i] != 0 || m[i + 1] != 0 || m[i + 2] != 0 {
                    let code = dtcCode(m[i], m[i + 1]) + String(format: "-%02X status %02X", Int(m[i + 2]), Int(m[i + 3]))
                    if !codes.contains(code) { codes.append(code) }
                }
                i += 4
            }
        }
        return codes
    }

    // The ID of one monitor line and the bytes after it: 11-bit "7E8", 29-bit "18DAF110", or a 29-bit ID printed as four byte tokens "18 DA F1 10" (JHF0).
    static func frameID(_ line: [String]) -> (id: String, data: ArraySlice<String>)? {
        guard let first = line.first else { return nil }
        if first.count == 3 || first.count == 8, first.allSatisfy({ $0.isHexDigit }) {
            return (first.uppercased(), line.dropFirst())
        }
        if line.count > 4, line.prefix(4).allSatisfy({ t in t.count == 2 && t.allSatisfy { $0.isHexDigit } }) {
            return (line.prefix(4).joined().uppercased(), line.dropFirst(4))
        }
        return nil
    }

    // Frames from ATMA with headers on: "7E8 06 41 0C 1A F8 00 00 00" per line. Counts per ID, busiest first.
    static func frameCounts(_ raw: String) -> [(id: String, count: Int)] {
        var counts: [String: Int] = [:]
        for line in lines(raw) {
            guard let f = frameID(line) else { continue }
            counts[f.id, default: 0] += 1
        }
        return counts.map { (id: $0.key, count: $0.value) }.sorted { $0.count > $1.count }
    }

    struct J1939Frame { let pgn: Int; let source: Int; let data: [UInt8] }

    // Frames from ATMA with protocol A (J1939), headers on, ATJHF0: the 29-bit ID as four bytes, then the data bytes.
    // shortcut: does not join multi-packet messages (a DM1 with two or more codes); upgrade when such a DM1 must be read in full.
    static func j1939Frames(_ raw: String) -> [J1939Frame] {
        lines(raw).compactMap { line in
            guard let f = frameID(line), f.id.count == 8, let v = UInt32(f.id, radix: 16) else { return nil }
            let pf = Int((v >> 16) & 0xFF), ps = Int((v >> 8) & 0xFF)
            let pgn = Int((v >> 24) & 1) << 16 | pf << 8 | (pf >= 240 ? ps : 0)  // PDU2 (240 and up) includes the group extension
            return J1939Frame(pgn: pgn, source: Int(v & 0xFF), data: hexBytes(Array(f.data)))
        }
    }

    // DM1 (PGN 65226): two lamp bytes, then 4 bytes per active code: SPN (19 bits), FMI (5 bits), occurrence count (7 bits).
    // An empty slot (SPN 0, or all FF) is skipped. Numbers only: the names for SPNs and FMIs are not in the app.
    static func dm1Codes(_ data: [UInt8]) -> [String] {
        var out: [String] = []
        var i = 2
        while i + 3 < data.count {
            let rec = data[i..<i + 4]
            let spn = Int(data[i]) | Int(data[i + 1]) << 8 | Int(data[i + 2] >> 5) << 16
            if spn != 0 && !rec.allSatisfy({ $0 == 0xFF }) {
                out.append("SPN \(spn) FMI \(data[i + 2] & 0x1F) count \(data[i + 3] & 0x7F)")
            }
            i += 4
        }
        return out
    }

    // Mode 04 answers "44" when the car accepted the clear; NO DATA or an error means it did not.
    static func isClearOK(_ raw: String) -> Bool { lines(raw).contains { $0.first == "44" } }

    // Keeps only the last `keep` lines, so the debugger log stays bounded during a long session.
    static func trimmed(_ log: String, keep: Int) -> String {
        let lines = log.split(separator: "\n", omittingEmptySubsequences: false)
        return lines.count > keep ? lines.suffix(keep).joined(separator: "\n") : log
    }

    // One recording row: the time, then each PID's value, blank when the car gave no answer that cycle.
    // The last cell is the mark: "1" on a row where the moment was marked, blank otherwise.
    static func csvRow(time: Double, values: [String: Double], pids: [String], mark: Bool = false) -> String {
        ([String(format: "%.2f", time)] + pids.map { values[$0].map { String(format: "%g", $0) } ?? "" } + [mark ? "1" : ""]).joined(separator: ",")
    }

    // Times of the marked rows, read from every row before any thinning, so a mark can't be dropped from the graph.
    static func markTimes(_ rows: [RecordingRow]) -> [Double] {
        guard let i = csvHeader.components(separatedBy: ",").firstIndex(of: "mark") else { return [] }
        return rows.filter { $0.values.count >= i && $0.values[i - 1] == 1 }.map { $0.time }
    }

    // Rounds to the sensor's decimal places, then drops trailing zeros (86 stays "86"). Used everywhere a reading is shown.
    static func format(_ v: Double, digits: Int) -> String {
        let scale = pow(10, Double(digits))
        return String(format: "%g", (v * scale).rounded() / scale)
    }

    // A reply on one line per row, for the debugger: "41 0C 1A F8 | 41 0D 3C".
    static func text(_ raw: String) -> String {
        lines(raw).map { $0.joined(separator: " ") }.joined(separator: " | ")
    }

    // Plain-English meaning of an adapter error reply; nil when the reply carries data.
    static func hint(_ raw: String) -> String? {
        let u = raw.uppercased()
        if u.contains("NO DATA") { return "No data: car not answering. Ignition on? Protocol right?" }
        if u.contains("BUS INIT") && u.contains("ERROR") { return "Bus init error: wrong protocol, ignition off, or K-line wiring" }
        if u.contains("UNABLE TO CONNECT") { return "Unable to connect: car off, wrong protocol, or bad wiring" }
        if u.contains("CAN ERROR") { return "CAN error: frames seen but not decoded; check the protocol" }
        if u.contains("BUFFER FULL") { return "Buffer full: more data than the adapter can hold" }
        if u.contains("DATA ERROR") { return "Data error: reply corrupted on the bus" }
        if u.contains("LP ALERT") { return "LP ALERT: adapter low on power; battery or wiring voltage too low" }
        if u.contains("RX ERROR") { return "Receive error: bad CAN frames, usually wrong baud rate or wiring; the bytes shown may be wrong" }
        if u.contains("BUS ERROR") { return "Bus error: invalid signal on the bus, usually wiring" }
        if u.contains("ACT ALERT") { return "Adapter activity alert: no car traffic for a while" }
        if u.contains("LV RESET") || u.contains("ERR94") { return "Adapter blocked CAN searches after a voltage dip or CAN fault. Reconnect to reset it" }
        if u.contains("STOPPED") { return "Stopped: reply interrupted" }
        if lines(raw).contains(where: { $0 == ["?"] }) { return "Adapter does not recognise this command" }
        return nil
    }

    // ATRV replies such as "12.4V"; nil for anything else (including error text).
    static func voltage(_ raw: String) -> Double? {
        guard let t = lines(raw).first?.first, t.hasSuffix("V") else { return nil }
        return Double(t.dropLast())
    }

    // VIN from mode 09 PID 02. Each frame's header ("49 02 <n>") is dropped; only letters and digits are kept.
    static func vin(_ raw: String) -> String? {
        var bytes: [UInt8] = []
        for var t in lines(raw) {
            if let marker = t.first, marker.hasSuffix(":") { t.removeFirst() }  // CAN frame number, such as "1:"
            if t.count >= 3, t[0] == "49", t[1] == "02" { t.removeFirst(3) }
            bytes += hexBytes(t)
        }
        let chars = bytes.filter { ($0 >= 0x30 && $0 <= 0x39) || ($0 >= 0x41 && $0 <= 0x5A) }
        return chars.count >= 17 ? String(decoding: chars.prefix(17), as: UTF8.self) : nil
    }

    // Decodes a 4-byte support bitmap from 0100/0120/0140: bit 7 of byte 0 means PID base+1.
    static func supported(_ bytes: [UInt8], base: Int) -> [String] {
        var out: [String] = []
        for (i, byte) in bytes.enumerated() {
            for bit in 0..<8 where byte & (0x80 >> bit) != 0 {
                out.append(String(format: "%02X", base + i * 8 + bit + 1))
            }
        }
        return out
    }

    // Emissions readiness from PID 01 (A B C D), spark-ignition layout. Diesel engines are flagged, not decoded.
    static func readiness(_ bytes: [UInt8]) -> Readiness? {
        guard bytes.count >= 4 else { return nil }
        let (a, b, c, d) = (bytes[0], bytes[1], bytes[2], bytes[3])
        let mil = a & 0x80 != 0
        let count = Int(a & 0x7F)
        guard b & 0x08 == 0 else { return Readiness(mil: mil, dtcCount: count, diesel: true, monitors: []) }
        // Availability bits are 1 when the test exists; completeness bits are 0 when it is done.
        var monitors: [Readiness.Monitor] = []
        for (i, name) in ["Misfire", "Fuel system", "Components"].enumerated() where b & (1 << i) != 0 {
            monitors.append(Readiness.Monitor(name: name, ready: b & (0x10 << i) == 0))
        }
        let other = ["Catalyst", "Heated catalyst", "Evaporative system", "Secondary air", "Gasoline particulate filter", "O2 sensor", "O2 sensor heater", "EGR / VVT"]
        for (i, name) in other.enumerated() where c & (1 << i) != 0 {
            monitors.append(Readiness.Monitor(name: name, ready: d & (1 << i) == 0))
        }
        return Readiness(mil: mil, dtcCount: count, diesel: false, monitors: monitors)
    }

    // The code that set the freeze frame (mode 02, PID 02, frame 0). Nil when none is stored.
    static func freezeDTC(_ raw: String) -> String? {
        for line in lines(raw) where line.count >= 5 && line[0] == "42" && line[1] == "02" && line[2] == "00" {
            let b = hexBytes(Array(line.dropFirst(3)))
            guard b.count >= 2, b[0] != 0 || b[1] != 0 else { return nil }
            return dtcCode(b[0], b[1])
        }
        return nil
    }

    // One value from the freeze frame (mode 02, frame 0): the data bytes after "42 <pid> 00", or nil.
    static func freezeBytes(_ raw: String, pid: String) -> [UInt8]? {
        for line in lines(raw) where line.count >= 3 && line[0] == "42" && line[1].uppercased() == pid && line[2] == "00" {
            return hexBytes(Array(line.dropFirst(3)))
        }
        return nil
    }

    // One mode 06 test: the monitor (MID), the test (TID), and its value against its limits. Scaling is not applied: value and
    // limits share it, so the pass or fail holds on the raw numbers.
    struct MonitorTest: Equatable {
        let mid: UInt8
        let tid: UInt8
        let value: Int
        let min: Int
        let max: Int
        var passed: Bool { value >= min && value <= max }
    }

    // CAN mode 06 replies: "46 <MID>" then 9-byte records of MID, TID, UAS, value, min, max. A UAS byte with 0x80 set means signed.
    // shortcut: K-line mode 06 has another layout and is not decoded; TIDs are shown as numbers, not names.
    static func monitorTests(_ raw: String) -> [MonitorTest] {
        var bytes: [UInt8] = []
        for var t in lines(raw) {
            if let marker = t.first, marker.hasSuffix(":") {  // CAN frame: "0:" starts the reply, later frames carry data only
                t.removeFirst()
                if marker == "0:" {
                    guard t.first == "46" else { continue }
                    bytes += hexBytes(Array(t.dropFirst()))
                } else if !bytes.isEmpty {
                    bytes += hexBytes(t)
                }
            } else if t.first == "46" {
                bytes += hexBytes(Array(t.dropFirst()))
            }
        }
        var out: [MonitorTest] = []
        var i = 0
        while i + 9 <= bytes.count {
            let r = Array(bytes[i..<i + 9])
            i += 9
            let signed = r[2] & 0x80 != 0
            let test = MonitorTest(mid: r[0], tid: r[1], value: word(r[3], r[4], signed: signed),
                                   min: word(r[5], r[6], signed: signed), max: word(r[7], r[8], signed: signed))
            // Padding in the last CAN frame reads as all zeros; a real record always has a MID.
            if r.contains(where: { $0 != 0 }) { out.append(test) }
        }
        return out
    }

    private static func word(_ hi: UInt8, _ lo: UInt8, signed: Bool) -> Int {
        let raw = (Int(hi) << 8) | Int(lo)
        return signed ? Int(Int16(truncatingIfNeeded: raw)) : raw
    }

    // Splits a recording into rows: the time, then one value per column, blank cells as nil. The header line is skipped.
    static func recordingRows(_ csv: String) -> [RecordingRow] {
        csv.split(separator: "\n").dropFirst().compactMap { line in
            let cells = line.split(separator: ",", omittingEmptySubsequences: false).map { String($0) }
            guard let time = cells.first.flatMap({ Double($0) }) else { return nil }
            return RecordingRow(time: time, values: cells.dropFirst().map { Double($0) })
        }
    }

    // Keeps at most `max` evenly spaced items, so a long recording still draws at once.
    static func downsample<T>(_ items: [T], to max: Int) -> [T] {
        guard max > 0, items.count > max else { return items }
        let step = (items.count + max - 1) / max
        return stride(from: 0, to: items.count, by: step).map { items[$0] }
    }

    // Starts a new segment wherever the time between rows is far longer than usual, so the graph breaks at a gap.
    static func segments(_ times: [Double]) -> [Int] {
        let steps = zip(times, times.dropFirst()).map { $1 - $0 }
        guard !steps.isEmpty else { return times.map { _ in 0 } }
        let limit = max(3 * steps.sorted()[steps.count / 2], 2)  // more than 3 usual steps, and at least 2 s
        var segment = 0
        var out = [0]
        for step in steps {
            if step > limit { segment += 1 }
            out.append(segment)
        }
        return out
    }

    // Escapes text for an HTML page, so a reply can't break the markup.
    static func escapeHTML(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // A self-contained report page: a title, then one list per section.
    static func reportHTML(title: String, sections: [(heading: String, lines: [String])]) -> String {
        let t = escapeHTML(title)
        var page = "<!DOCTYPE html><html><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>\(t)</title>"
        page += "<style>body{font-family:-apple-system,sans-serif;margin:16px}li{margin:3px 0}</style></head><body><h1>\(t)</h1>"
        for section in sections {
            page += "<h2>\(escapeHTML(section.heading))</h2><ul>"
            page += section.lines.map { "<li>\(escapeHTML($0))</li>" }.joined()
            page += "</ul>"
        }
        return page + "</body></html>"
    }
}

// The CSV recording: one row per poll cycle while active. Storage writes the rows to disk as they come.
struct Recorder {
    private(set) var active = false
    private(set) var rows = 0
    private var started: TimeInterval = 0

    private var pendingMark = false  // a marked moment, written on the next row

    mutating func toggle(now: TimeInterval) {
        if active { active = false; return }
        rows = 0
        started = now
        active = true
        pendingMark = false
    }

    // Marks the moment for the next row. False when no recording is running, so there is nothing to mark.
    mutating func mark() -> Bool {
        guard active else { return false }
        pendingMark = true
        return true
    }

    // One CSV row while active, or nil. `cycle` holds this poll cycle's readings; a missing sensor leaves its cell blank.
    mutating func record(_ cycle: [String: Double], now: TimeInterval) -> String? {
        guard active else { return nil }
        rows += 1
        let marked = pendingMark
        pendingMark = false
        return Parser.csvRow(time: now - started, values: cycle, pids: Parser.csvPIDs, mark: marked) + "\n"
    }

    // A dropped link ends the recording. The rows stay for sharing.
    mutating func stop() { active = false }

    // Seconds since the recording started, or nil when it isn't running. Events use it to line up with time_s.
    func elapsed(now: TimeInterval) -> TimeInterval? { active ? now - started : nil }
}

// Pairs the adapter's replies with commands. The adapter answers in order, so a reply that arrives after its command
// timed out belongs to that command, not to the one sent after it.
struct ReplyMatcher {
    private(set) var owed = 0  // replies still due for commands that timed out

    mutating func timedOut() { owed += 1 }

    // True when this reply answers the command still waiting; false when it answers one that already timed out.
    mutating func answer() -> Bool {
        guard owed > 0 else { return true }
        owed -= 1
        return false
    }

    mutating func reset() { owed = 0 }
}

// Emissions readiness from PID 01. A monitor is ready once its completeness bit is 0.
struct Readiness {
    struct Monitor {
        let name: String
        let ready: Bool
    }
    let mil: Bool            // warning light on
    let dtcCount: Int        // codes stored since they were cleared
    let diesel: Bool         // compression-ignition engine: the monitors are not decoded
    let monitors: [Monitor]  // only the tests this car has

    var notReady: [String] { monitors.filter { !$0.ready }.map { $0.name } }

    var summary: String {
        let light = mil ? "Warning light on" : "Warning light off"
        let codes = "\(light), \(dtcCount) code(s) stored"
        if diesel { return codes + ". Diesel readiness is not decoded." }
        return notReady.isEmpty ? codes + ". All monitors ready" : codes + ". Not ready: " + notReady.joined(separator: ", ")
    }
}

// One row of a recording: the time, then one value per column (nil for a blank cell).
struct RecordingRow {
    let time: Double
    let values: [Double?]
}
