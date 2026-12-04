# RSX repair-page summaries (paraphrased from the Dynomite 2009 shop manual, section 11)
Format: code, manual page(s), what the procedure does, year differences, HDS-only steps.
Checked against the PDF page images: P0108 (2002-04), P0010 (both year sets), P0113 (both), P1454, P1121/P1122 (both), P2649. Entries marked "cut off" lost text at the column edge in the text extraction; check the cited PDF page for those.

## P0107 MAP sensor circuit low voltage
- Pages: 11-98 (2002-04), 11-99 (2005-06)
- Procedure: Key on, engine off. Read MAP. About 101 kPa (2.9 V) is normal, so if that shows, the fault is intermittent: check connectors at the sensor and the ECM. Otherwise, key off, unplug the MAP sensor, key on, and check for about 5 V between sensor terminals 1 and 3. No 5 V: check the ECM supply wire (A21) for an open, or update or swap the ECM. Then check for a short to ground (sensor terminal 2 to body ground). A short is repaired in the wire. Otherwise replace the MAP sensor, reset the ECM, run the idle learn, and recheck for DTCs.
- 2005-06 differences: MAP is read from the HDS data list (about 3 kPa or less = fault), and the ground test jumps the SCS line.
- HDS-only: data-list readings, SCS jumper, ECM reset, idle learn.

## P0108 MAP sensor circuit high voltage
- Pages: 11-101 (2002-04), 11-103 (2005-06)
- Procedure: Key on, engine running at idle. MAP above 101 kPa (2.9 V) with the sensor plugged in = fault; otherwise intermittent. Jumper sensor terminal 2 to 3 and read MAP again: still high = replace the MAP sensor. Then check for 5 V at the sensor and continuity from ECM A11 to ground, and a ground-side open (A19/A24/A30 depending on the step). Repair opens in the wire. If the wiring is good, update or swap the ECM.
- 2005-06 differences: data-list readings (about 160 kPa or 4.49 V) and an SCS jump.
- HDS-only: data list, SCS jumper.

## P0112 IAT sensor circuit low voltage
- Pages: 11-108 (2002-04), 11-109 (2005-06)
- Procedure: Key on, scan IAT. About 150 C (302 F) or higher, or 0 V, means the sensor reads at its limit. Confirm with the sensor unplugged. Still at the limit: check the IAT wire for a short to ground (sensor terminal 2 to body ground) and repair the short. Otherwise compare the reading with the ambient temperature (the engine should be cold). If it is wrong, replace the IAT sensor. Then reset the ECM, run the idle learn and recheck DTCs.
- 2005-06 differences: data list (about 180 C or higher, or 0.08 V or less), SCS jump.

## P0113 IAT sensor circuit high voltage
- Pages: 11-110 (2002-04), 11-112 (2005-06)
- Procedure: Key on, scan IAT. About -20 C (4 F) or less, or 5 V = at the limit. Jumper the sensor's terminals together and read again: still at the limit = fault in the wire or ECM, otherwise the sensor is replaced. With the sensor unplugged, check about 5 V at sensor terminal 2 and from ECM B17. Open wires are repaired, and if the supply is correct, update or swap the ECM. Then reset, run the idle learn and recheck DTCs.
- 2005-06 differences: data list (about -40 C or less, or 4.92 V or more) and an SCS jump for the ground test.

## P0116 ECT sensor circuit range/performance
- Pages: 11-114 (2002-04), 11-115 (2005-06)
- Procedure: Key on, read ECT. About 80 C (176 F) or higher, or 0.86 V or less, is the test. Then the reading must move as the engine warms or cools. Note the reading, cool the engine for an hour (or idle it), and compare. If it moves by about 2 C (3.6 F) or more, the fault was intermittent; check the thermostat and cooling system. If it does not move, replace the ECT sensor, reset the ECM, run the idle learn, and recheck DTCs.
- 2005-06: same steps, read from the HDS data list, with a 3-hour cool-down.

## P0117 ECT sensor circuit low voltage
- Pages: 11-116 (2002-04), 11-117 (2005-06)
- Procedure: Key on, read ECT. About 150 C (302 F) or higher, or 0 V, is the fault reading. Unplug the sensor: still at the limit = short to ground check, from ECM B8 to body ground. Continuity = repair the short in the wire. No continuity = update or swap the ECM. If the reading drops with the sensor unplugged, replace the ECT sensor, then reset the ECM, run the idle learn and recheck DTCs.
- 2005-06: same steps, using the HDS data list (about 180 C, or 0.08 V or less) and an SCS jump.

## P0118 ECT sensor circuit high voltage
- Pages: 11-118 (2002-04), 11-120 (2005-06)
- Procedure: Key on, read ECT. A very cold reading (about -20 C, or 5 V; the minus sign is lost in the extracted text) is the fault. Jumper the sensor's terminals together and read again. Still cold: check 5 V at ECM B8 and continuity from ECM A10 to ground. Open wire = repair. Supply and ground correct = update or swap the ECM. A reading that changes when the sensor is unplugged = replace the ECT sensor. Then reset, run the idle learn and recheck DTCs.
- 2005-06: same steps, from the HDS data list (about -40 C, or 4.90 V), with an SCS jump.

## P0122 TP sensor circuit low voltage
- Pages: 11-122 (2002-04), 11-124 (2005-06)
- Procedure: Key on, read throttle position. Normal is about 0.5 V (10%) closed and about 4.5 V (90%) wide open. If that is right, it is intermittent. Otherwise, key off, unplug the TP sensor, and check about 5 V between terminals 1 and 3. No 5 V: check ECM supply wiring (A10/A20 side). With 5 V present, measure the sensor's own resistance (the manual gives separate values for K20A2/K20A3 and K20Z1; the extracted text garbles them, so check the PDF). Wrong resistance = replace the throttle body. Then check for a short to ground at the TP wire (repair), and an open (repair). If the wiring tests pass, update or swap the ECM, then reset, run the idle learn and recheck DTCs.
- Engine variants: K20A2, K20A3 and K20Z1 use different test pins and resistances.
- HDS-only: data-list throttle reading, SCS jumper.

## P0123 TP sensor circuit high voltage
- Pages: 11-127 (2002-04), 11-128 (2005-06)
- Procedure: Key on, read throttle position (same normal values as P0122). If wrong, unplug the sensor and check 5 V between terminals 1 and 3. On K20A2, 5 V present means replace the throttle body. Without 5 V, check the ECM supply at A10 and A20 (open = repair; OK = update or swap the ECM). On K20Z1/K20A3 the same check uses A20 and A23, and 5 V present leads to a throttle-body replacement. Then reset, run the idle learn and recheck DTCs.
- Engine variants: K20A2 (page 11-411 for the throttle body) and K20Z1/K20A3 (page 11-410/11-411).

## P0125 ECT sensor slow response (cooling-up too slowly)
- Pages: 11-130 (2002-04), 11-131 (2005-06)
- Procedure: Start the engine and let it idle. ECT still at about 30 C (86 F) or less (2.61 V or more) = test continues. Idle for 6 minutes and read again. Still cold = replace the ECT sensor, then reset the ECM, run the idle learn, cool the engine to 5-25 C, idle 20 minutes, and check the OBD status for PASSED. Reading warmed up = intermittent; check the thermostat and cooling system.
- 2005-06: same logic, read from the HDS data list, with an OBD status check that must show PASSED.

## P0128 cooling system malfunction (thermostat stuck open)
- Pages: 11-132 (2002-04), 11-133 (2005-06)
- NOTE: clear or check DTCs listed in the procedure first (MAP, ECT, IAT, VTEC and others can set it at the same time).
- Procedure: Check coolant level, refill and check for a leak if low. Key on, A/C off: if the radiator fan runs continuously, check the fan circuit, fan switch and ECM (update or swap the ECM if those are good). Otherwise replace the thermostat (page 10-8). The 2005-06 version clears the DTC, runs the FAN CTRL data-list check and the HDS radiator fan test for 20 minutes, reads ECT (about 66 C / 151 F or less, or 1.25 V or more = intermittent), then cools the engine to 6-40 C, replaces the thermostat, resets the ECM, runs the idle learn and test-drives, checking OBD status for PASSED.
- HDS-only: radiator fan test, FAN CTRL data list, OBD status.

## P0133 A/F sensor (sensor 1) slow response (also P1163 on 2002-03)
- Pages: 11-135 (2002-04), 11-136 (2005-06)
- NOTE: if P1162 (2002-03) or P0139 (other) is stored at the same time, troubleshoot those first.
- Procedure (2002-04): reset the ECM, idle, then test-drive at a steady 55 mph (A/T in D4 or M/T in 5th) until readiness completes. If a temporary P0133 (or P1163) appears, replace the A/F sensor (sensor 1). Otherwise it is intermittent.
- Procedure (2005-06): clear the DTC, idle, then drive with coolant above 70 C (158 F) and in D, at 25 mph or less for 5 minutes, then hold a steady 26-81 mph. Check OBD status in HDS: FAILED = replace the A/F sensor, reset, run the idle learn and repeat the drive; PASSED = intermittent; EXECUTING = keep driving; OUT OF CONDITION = repeat the drive.
- HDS-only: OBD status monitor, temporary DTC check.

## P0134 A/F sensor (sensor 1) heater circuit system malfunction
- Pages: 11-137 (2002-04), 11-138 (2005-06)
- NOTE: if the car ran out of fuel or stalled before the DTC was stored, refuel and clear the DTC first. If P0135 is stored at the same time, troubleshoot P0135 first.
- Procedure: check that the A/F sensor is not loose in the exhaust (reinstall if it is). Reset the ECM, idle 2 minutes, and check whether P0134 returns. If it does, replace the A/F sensor. Otherwise it is intermittent; check the connectors. 2005-06: clear, idle, replace the sensor if P0134 sets, reset, run the idle learn and check OBD status for PASSED.
- HDS-only: OBD status, temporary DTC check.

## P0135 A/F sensor (sensor 1) heater circuit malfunction (also P1166 on 2002-03)
- Pages: 11-139 (2002-04), 11-142 (2005-06)
- Procedure (2002-04): reset, start and check whether P0135 returns (if not, intermittent; check connectors at the sensor, relay and ECM). If it does: check three fuses (No. 14 OPTION 30 A; No. 2 LAF heater 20 A; No. 4 ACG 10 A). Blown = repair the short. Otherwise check battery voltage at the ECM heater feed, then at the A/F heater relay. Missing voltage = repair the relay supply or its wiring, or update or swap the ECM. With battery voltage present, check continuity from the sensor's 4P connector to ground and a short on the heater wire (ECM A22). Check the heater resistance across the sensor's 4P connector (about 2.1-2.9 at room temperature, the unit is lost in the extracted text). Wrong resistance = replace the A/F sensor.
- 2005-06: clear the DTC, idle, check for P0135, follow the same fuse and heater checks, then reset, run the idle learn and check OBD status for PASSED.

## P0137 Secondary O2 sensor (sensor 2) circuit low voltage
- Pages: 11-146 (2002-04), 11-147 (2005-06)
- Procedure: reset, run the engine at 3,000 rpm, read sensor 2. It stays at 0.3 V or less = test continues; otherwise intermittent. Unplug sensor 2 and read again: if it still reads 0.3 V or less, check continuity from the ECM E2 wire to body ground. Continuity = repair the short. No continuity = update or swap the ECM. If the reading changes with the sensor unplugged, replace sensor 2. Then reset, run the idle learn, drive with coolant above 80 C (176 F) at 1,500-3,000 rpm for at least a minute, and check OBD status for PASSED.
- 2005-06: same steps in the HDS data list (0.29 V or less), with an SCS jump for the ground test.
- HDS-only: sensor 2 data list, SCS jump, OBD status.

## P0138 Secondary O2 sensor (sensor 2) circuit high voltage
- Pages: 11-149 (2002-04), 11-151 (2005-06)
- Procedure: reset, run at 3,000 rpm, read sensor 2. Staying at 1.0 V or more = test continues. Unplug it and jumper its terminals 1 and 2 (the sensor output should read 0.9 V or more). If it does not, replace sensor 2. If it does, check ECM wiring: E2 and E4 open to the sensor (repair the open), otherwise update or swap the ECM. Then reset, run the idle learn, drive, and check OBD status.
- 2005-06: data-list threshold of 1.25 V or more; the ground check jumps the SCS line and tests E20 to ground.

## P0139 Secondary O2 sensor (sensor 2) slow response
- Pages: 11-154 (2002-04), 11-155 (2005-06)
- Procedure (2002-04): reset, run at 3,000 rpm, and read sensor 2. If it stays between 0.3 and 0.8 V for two minutes, replace sensor 2. Otherwise it is intermittent.
- Procedure (2005-06): clear the DTC, idle, then drive with coolant above 70 C (158 F) in D, at 35 mph or less for about 20 seconds. OBD status FAILED = replace sensor 2, reset, run the idle learn and repeat the drive; PASSED = done.

## P0141 Secondary O2 sensor (sensor 2) heater circuit malfunction
- Pages: 11-156 (2002-04), 11-158 (2005-06)
- Procedure: reset, start, and check whether P0141 returns. If so, key off, unplug sensor 2 and measure the heater resistance between terminals 3 and 4. The 2002-04 spec is 10-40 ohms; the 2005-06 spec is 5.0-6.4 ohms as extracted. Check the exact figure in the PDF. Out of range = replace sensor 2. In range: check for a short to ground on terminals 3 and 4, then battery voltage at terminal 4. No voltage = check the No. 4 ACG (10 A) fuse and repair the wire. Then check the ECM E6 wire for a short or open (E6 should read 0.1 V or less), then update or swap the ECM.
- 2005-06: same logic; the ECM ground wire is E21, and the SCS jump is used for the ground test.
- Note: the two year sets give different heater-resistance specs; confirm in the PDF before relying on either.

## P0171 fuel system too lean / P0172 fuel system too rich
- Pages: 11-161 (2002-04), 11-162 (2005-06)
- Related codes first: MAP (P0107/P0108/P1128/P1129), A/F and O2 sensors (P0134/P0135, P0137-P0141), CMP (P0340/P0344), VTEC (P1259, P2646-P2649), intake leak (P2279).
- Procedure: check fuel pressure (manual section 11). Too high = replace the pressure regulator. Too low = check the fuel pump, feed line and filter, then the regulator. Pressure OK: check the EVAP purge valve with a vacuum pump and gauge (0-30 inHg). If it does not hold vacuum, replace the purge valve. If it holds, check valve clearances and the injectors.
- 2005-06: reset, idle learn, then test-drive with coolant above 70 C (158 F), in D, at a steady 15-75 mph. Long-term fuel trim (HDS data list FB AVE) between 0.81 and 1.17 = no problem. Some of these codes take up to 80 minutes of driving to set.
- Special tool: vacuum pump/gauge.
- HDS-only: fuel-trim data list, OBD status.

## P0300 random misfire (and P0301-P0304 combinations)
- Pages: 11-163 (2002-04), 11-164 (2005-06)
- Related codes first: MAP, fuel system (P0171/P0172), CKP (P0335/P0339), idle control (P0505-P0507), VTEC (P1259, P2646/P2647), CMP (P0365/P0369, P1361/P1362), IAC (P1519/P0511).
- Procedure: test-drive, then use the symptom chart. Random misfire at low rpm or under load: fuel pressure (section 11), low compression, poor fuel. During acceleration: fuel pressure. At high rpm or under load: fuel pressure, VTEC and valve clearances. Then: check fuel quality (drain and refill with known-good fuel if bad), spark plugs (section 4), fuel pressure, and oil pressure at the VTEC switch port (below about 49 kPa / 0.5 kgf/cm2 = check the fuel pressure, otherwise inspect the VTEC system). Reset the ECM, clear and relearn the CKP pattern, idle learn, test-drive, check OBD status for PASSED.
- Special tools: pressure gauge adaptor and A/T low-pressure gauge set (for the oil check).
- HDS-only: cylinder misfire counts (CYL1-CYL4 MISFIRE in the data list), freeze data, OBD status.

## P0301 / P0302 / P0303 / P0304 cylinder 1-4 misfire
- Pages: 11-167 (2002-04), 11-172 (2005-06)
- Procedure, in order: record freeze data, clear the DTC. Listen for the injector click on the bad cylinder (no click = go to the wiring and injector checks below). Swap the ignition coil with another cylinder, drive, and check which cylinder misfires. If the misfire follows the coil, replace it. Next swap the spark plug the same way, then the injector. If none of those move the fault, check the coil circuit: battery voltage at the coil connector (No. 1 IGN COIL 15 A fuse), ground continuity, and the wire from the coil to the ECM (cylinder 1 = A30, cylinder 2 = A29, cylinder 3 = A28, cylinder 4 = A27). Then check the injector: battery voltage at the ECM injector supply and injector resistance (about 10-13 ohms; out of range = replace). A bad injector wire is repaired. If the wiring is good, do a compression and cylinder leak test. Pass = update or swap the ECM; fail = repair the engine.
- HDS-only: freeze data, OBD status, temporary DTCs.

## P0325 knock sensor circuit malfunction
- Pages: 11-179 (2002-04), 11-180 (2005-06)
- Procedure: reset, idle, then hold 3,000-4,000 rpm for at least 10 seconds. If P0325 sets: key off, unplug the starter subharness connector, and check for a short from ECM A9 to ground (repair if found). Then jumper the connector to ground and check for continuity from A9 (an open is repaired). Check the subharness and knock sensor for opens and shorts, and substitute a known-good knock sensor. Fault clears = update or swap the ECM. Fault stays = replace the knock sensor or starter subharness (page 11-282).
- 2005-06: the same logic on the knock-sensor 1P connector (ECM A1), with an SCS jump for the ground test.
- HDS-only: SCS jump, OBD status, temporary DTCs.

## P0335 CKP sensor no signal / P0336 and P0339 CKP intermittent
- Pages: 11-182 (2002-04), 11-184 (2005-06)
- Procedure: key on, start the engine; if P0335 or P0336 sets: key off, unplug the CKP 3P connector, and check battery voltage at terminal 3 (PGM-FI relay supply; no voltage = repair the open) and about 5 V at terminal 1 (no 5 V = check ECM A7 for an open). Battery voltage at terminal 2 to 3 is needed; repair if missing. Substitute a known-good CKP sensor. Fault clears = update or swap the ECM. Fault stays = replace the CKP sensor. A short from ECM A7 to ground is repaired as a wire fault.
- HDS-only: temporary DTC check, OBD status.

## P0365 / P0369 / P1361 / P1362 CMP sensor B (no signal or intermittent)
- Pages: 11-187 (2002-04), 11-189 (P0365, 2005-06), 11-191 (P0369, 2005-06)
- Procedure: reset, start, and read the codes. If one sets: key off, unplug CMP sensor B, and check battery voltage at terminal 3 (no = repair the open to the FI main relay), then about 5 V at terminal 1 (no = check the ECM wire for an open or short, ECM A26 on 2002-04 and A6 on 2005-06). Battery voltage between terminals 2 and 3 is needed; if missing, repair the ground wire to G101. Substitute a known-good CMP sensor B. Fault clears = update or swap the ECM. Fault stays = replace CMP sensor B (page 11-281).
- HDS-only: temporary DTC check, OBD status.

## P0500 vehicle speed sensor (VSS) circuit malfunction
- Pages: 11-192 (2002-04); 2005-06 is a different page (not in this index)
- Procedure: test-drive and compare the scan-tool speed. Wrong = jack up the front, block the rear wheels, and rotate the left front wheel while reading ECM A18 against A24. A voltage that pulses between 0 V and battery voltage means the ECM is fine (update or swap the ECM if the fault stays). No pulse = unplug the ECM, and with the wheel rotating, check A18 for a pulse up to 5 V. No pulse = check the wire between ECM A18 and the VSS for a short or open, then test the VSS (page 22-75).

## P0562 charging system low voltage (2005-06 only)
- Page: 11-193 (2005-06)
- NOTE: if P16BB or P16BC is stored at the same time, troubleshoot those first. High-current accessories can set it.
- Procedure: clear the DTC, start, set max cooling, max blower, rear defogger on and high beams, and hold 2,000 rpm for one minute. The DTC returns = replace the alternator, then reset and idle learn. Does not return = intermittent; check the alternator connection and the under-hood fuse/relay box, and check battery performance.
- HDS-only: temporary DTCs, OBD status.

## P0563 ECM/PCM power source unexpected voltage
- Pages: 11-194 (2002-04), 11-196 (2005-06)
- Procedure: reset, cycle the key, and re-check. If it sets: key off, unplug ECM connector E, and check for battery voltage at E7. Missing voltage = check the No. 6 ECU fuse (15 A, 20 A in the 2005-06 listing) and the FI main relay. If E7 has battery voltage, check the ECM supply pins A2 and A3 with the connector unplugged. Battery voltage there with the relay out = repair the short to power in the wire to the FI main relay. A relay that fails the test = replace PGM-FI main relay 1 (FI MAIN). A short from E7 to ground is repaired. If the wiring is good, update or swap the ECM.
- Access note: the relay is behind the glove box (page 20-67).
- 2005-06: same steps, with the SCS jump and the HDS temporary DTC check.

## P0607 / P1607 ECM/PCM internal circuit malfunction (2002-04; P1607 on 2002-03)
- Pages: 11-201 (2002-04)
- Procedure: reset the ECM, key on, wait 40 seconds, and check. If it is still set, update the ECM, or swap in a known-good ECM and recheck. The ECM is replaced only if the swap clears the fault. Not set = intermittent.

## P0630 VIN not programmed or mismatch (2005-06 only)
- Page: 11-202 (2005-06)
- NOTE: the ECM stores the VIN only when it has none or it does not match. Use the HDS to fill it in.
- Procedure: key on, check the VIN in the HDS. If there is no VIN, enter it with the HDS. If the entry fails, check for P0603 first. Clear the DTC, cycle the key, and re-check. Still set = update or swap the ECM.
- Relevant to this app: the debugger export contains the VIN, and the VIN read (mode 09 02) may return nothing on early cars.

## P0685 ECM/PCM power control relay internal circuit malfunction (2005-06 only)
- Page: 11-203 (2005-06)
- NOTE: if the fault goes away on its own, or is intermittent, check the IGP line connectors for loose or corroded terminals before replacing the ECM.
- Procedure: clear the DTC, idle 30 seconds, key off, idle 30 seconds, key off, key on, check. Still set = update or swap the ECM.

## P0700 automatic transaxle (A/T) control system malfunction
- Pages: 11-203 (2002-04), 11-203 (2005-06)
- NOTE: this DTC is a referral. It means there is an A/T problem. Read the A/T codes with the HDS and follow the transmission procedure for those codes.

## P1106 / P2227 BARO sensor circuit range/performance problem (2002-04; P2227 on 2004)
- Pages: 11-207 (2002-04)
- Procedure: reset, idle, then test-drive in D (or 4th gear), accelerating wide open for 5 seconds. Check for a temporary P1106 (or P2227). It sets = update the ECM, or swap in a known-good one and recheck. Not set = intermittent.

## P1107 / P1108 / P2228 / P2229 BARO sensor circuit low or high voltage (2002-04)
- Page: 11-207 (2002-04)
- Procedure: reset, key on, and check the BARO reading with the HDS. Out of range = update or swap the ECM, then recheck. In range = intermittent.
- Caveat: the reading limits were lost in the extracted text. Check page 11-207 in the PDF before relying on the thresholds.

## P1109 BARO sensor circuit out of range high (2005-06 only)
- Page: 11-208 (2005-06)
- Procedure: reset with the HDS, start, and check for temporary DTCs. Sets = update the ECM, or swap in a known-good one and recheck. Not set = intermittent.

## P1121 TP sensor signal lower than expected / P1122 higher than expected
- Pages: 2002-04: 11-209 (P1121), 11-211 (P1122). 2005-06: 11-210 (P1121), 11-212 (P1122).
- 2002-04 (verified on the PDF): P1121 = ignition ON, scan TP with the HDS. With the throttle fully open, a reading of 12.6 % (K20A3) or 12.9 % (K20A2) or higher is OK, and the page says intermittent. Lower = replace the throttle body (K20A2 page 11-410, K20A3 page 11-411). P1122 = the same check with the throttle fully closed: 12.6 % (K20A3) or 12.9 % (K20A2) or less is OK. Higher = replace the throttle body.
- 2005-06 (verified on the PDF): P1121 step 4 asks whether TP reads less than 6.4 degrees (4.2 degrees on the K20Z1, marked with an asterisk), or 28 % (15 % on the K20Z1), for 5 seconds with the throttle open. YES = step 8 (ignition OFF), then step 9: replace the throttle body (K20Z1 page 11-410, K20A3 page 11-411). NO = step 5: warm up to 3,000 rpm, idle, then test-drive at 25 km/h (16 mph) or more at 1,050 rpm (1,300 for K20Z1). OBD STATUS FAILED = step 8. PASSED = intermittent. NOT COMPLETED = step 5 and recheck.
- After a throttle body swap (2005-06): reset the ECM/PCM, run the idle learn (page 11-349), warm up, test-drive again, then check temporary DTCs. P1121 set = check connections at the TP sensor and ECM/PCM and go to step 1. OBD STATUS PASSED = complete. FAILED = check connections and go to step 1. NOT COMPLETED = warm up and recheck from step 13.
- P1122 2005-06: the same flow. Step 4 asks whether TP reads less than 6.4 degrees (4.2 on K20Z1) for 5 seconds with the engine at idle. The page says YES goes to step 8 (replace the throttle body). That is the opposite of the code's "higher than expected" name, so check step 4 on PDF page 503 before acting on it.
- The 2005-06 page gives the paired K20A3 values (6.4 degrees, 28 %) and K20Z1 values (4.2 degrees, 15 %) in one line. The page does not say outright which pair belongs to which engine; the asterisk is on the K20Z1 pair.
- HDS-only: TP data list, OBD status, idle learn.

## P1128 MAP sensor circuit lower than expected
- Pages: 11-213 (2002-04), 11-214 (2005-06)
- Procedure (2002-04): key on, read MAP. About 54 kPa (16 inHg, 1.6 V) or higher = intermittent. Otherwise replace the MAP sensor.
- Procedure (K20Z1): key on, read MAP in the data list. If it stays below 54 kPa (1.61 V) for more than 5 seconds, replace the MAP sensor. Otherwise clear, then drive (coolant above 70 C, A/T in D, above 15 mph, 1,000-4,000 rpm for 2 seconds or more). OBD status FAILED = replace the MAP sensor, reset, run the idle learn, repeat the drive. PASSED = done.

## P1129 MAP sensor circuit higher than expected
- Pages: 11-215 (2002-04), 11-215 (2005-06)
- Procedure: first check for vacuum leaks at the PCV valve and hose, EVAP purge valve, throttle body, intake manifold and brake booster hose. Repair any leaks and recheck. With no leaks, read MAP in the data list at idle. Above about 37 kPa (1.1 V) for more than 5 seconds = replace the MAP sensor. Otherwise clear, and drive with coolant above 70 C, A/T in D, holding 55-75 mph and decelerating with the throttle closed for 2 seconds. OBD status FAILED = replace the MAP sensor, reset, idle learn, repeat the drive.
- Note: the 2002-04 text for the idle check lost its "or less" wording in extraction; the replace threshold is the one above.
- HDS-only: MAP data list, OBD status.

## P1157 A/F sensor (sensor 1) high voltage
- Pages: 11-217 (2002-04), 11-219 (2005-06)
- Procedure (2002-04): reset, start, and check for P1157. If it sets: key off, unplug the A/F sensor and ECM connector A, jumper the sensor's terminals 1 and 2, and check continuity from ECM A6 to A16. No continuity = check A6 to ground for an open on the A6 wire. Continuity OK = substitute a known-good A/F sensor and recheck. Fault clears = update or swap the ECM. Fault stays = replace the A/F sensor.
- 2005-06: clear, start and wait 20 seconds, then the same wiring checks with the SCS jump (ECM A28 and A31).

## P1162 A/F sensor (sensor 1) circuit malfunction
- Pages: 11-221 (2002-04); 2005-06 has no separate page in this index
- Procedure: reset, run at least 2 minutes, and check. If it sets: key on with the engine running, and check the sensor reference at the ECM (A6 to A24 and A16 to A24, about 2.5-3.0 V). Out of range = check for a short to ground on the sensor wires (repair the short), then replace the A/F sensor if the sensor fails continuity. In range = check the wires for an open to ECM A6 or A16, and replace the sensor if its continuity test fails.

## P1164 / P2A00 A/F sensor (sensor 1) circuit range/performance problem
- Pages: 11-223 (P1164, 2002-04), 11-247 (P2A00, 2005-06)
- Procedure: reset, run at idle, and check for a temporary code. Set = replace the A/F sensor. Otherwise drive in D3 (or 3rd gear) at 1,600 rpm, accelerate wide open for 5 seconds, then decelerate with the throttle closed for 5 seconds. Code returns = replace the A/F sensor. Not set = intermittent; check connectors C101 and C401, the A/F sensor relay, and the ECM.

## P1167 A/F sensor (sensor 1) heater system malfunction (2002 model)
- Pages: 11-224 (2002-04)
- NOTE: if P1162 is stored at the same time, troubleshoot P1162 first.
- Procedure: reset, start, wait at least 80 seconds, and check. If it sets: key off, unplug the A/F sensor and ECM connector A, jumper the ECM A6 and A16 terminals to ground, and check continuity from body ground to the sensor's terminals 1 and 2. Continuity = replace the A/F sensor. Open = repair the wire between the sensor and ECM A6 or A16.

## P1297 electrical load detector (ELD) circuit low voltage
- Pages: 11-226 (2002-04), 11-227 (2005-06)
- Procedure (2002-04): reset, start, turn on the headlights and check. If it sets: lights off, key on, unplug the ELD 3P connector, and check about 5 V at ELD terminal 3. Present = replace the ELD. Not present = check for a short to ground on the ECM E15 wire (repair) or update or swap the ECM.
- Procedure (2005-06): with the HDS data list, the ELD reading must be about 7.2 A or more. If it is low, unplug the ELD and recheck. Still low = check E15 for a short to ground (repair), or replace the under-hood fuse/relay box, then update or swap the ECM.
- HDS-only: ELD data list.

## P1298 electrical load detector (ELD) circuit high voltage
- Pages: 11-229 (2002-04), 11-231 (2005-06)
- Procedure (2002-04): reset, start, lights on, and check. If it sets: lights off, unplug the ELD, and check battery voltage at ELD terminal 1. No voltage = check the No. 4 ACG (10 A) fuse and repair the wire. With the fuse OK, jumper ELD terminal 3 to ground and check continuity from E15 to ground (no continuity = repair the open) and from ELD terminal 2 to ground. Then reconnect, and with the headlights on, check whether the voltage between A24 and E15 drops. Drops = update or swap the ECM. Does not drop = replace the ELD.
- 2005-06: data list at idle; the reading must be 0.2 A or less. Otherwise, the same wiring and ECM checks.

## P2238 / P2252 A/F sensor (sensor 1) circuit low voltage
- Pages: 11-241 (P2238, 2002-04), 11-243 (P2252, 2002-04); 11-242 and 11-244 (2005-06)
- Procedure: reset, start, and check. If it sets: key off, unplug the A/F sensor and ECM connector A, and check continuity from ECM A6 (P2238) or A16 (P2252) to ground. Continuity = repair the short. No continuity = substitute a known-good A/F sensor and recheck. Fault clears = update or swap the ECM. Fault stays = replace the A/F sensor.
- 2005-06: clear the DTC, SCS jump, and check continuity from A31 (P2238) or A28 (P2252) to ground. Otherwise replace the sensor, reset, run the idle learn and check OBD status for PASSED.

## P0420 catalyst system efficiency below threshold
- Pages: 11-414 (2002-04), 11-415 to 11-416 (2005-06)
- NOTE: if P0137, P0138 or P0141 (secondary O2 sensor, or its heater) is set at the same time, troubleshoot those first, then recheck P0420. Poor-quality fuel can also set this code.
- Procedure (2002-04): reset, start, hold 3,000 rpm, then test-drive at 50-55 mph, decelerate with the throttle closed for about 4 seconds, and accelerate to 55 mph. The HDS shows the TWC test result. FAIL = check the three-way catalytic converter (TWC) and replace it if needed. PASS = intermittent.
- Procedure (2005-06): ignition ON, clear the DTC, start, hold 3,000 rpm until the fan comes on, then idle. Test-drive with coolant above 70 C (158 F), A/T in D (M/T in 5th gear), 72-120 km/h (45-75 mph) for 5 minutes or more, holding steady at 40 km/h (25 mph) or more with cruise control (that bullet is cut off at the column edge, so check the PDF). Check OBD STATUS for P0420 in the HDS DTCs menu. EXECUTING = keep driving. FAILED = replace the TWC (page 9-15), then reset the ECM/PCM, run the idle learn and repeat the test. PASSED = intermittent, check connections.
- After a TWC replacement (2005-06): hold 3,000 rpm, drive about 10 minutes varying speed, and check CAT MONITOR CONDITION in the data list until its temperature is OK (if not, repeat the 3,000 rpm hold). Drive the test again until OBD STATUS shows EXECUTING, then keep driving until a result. Any temporary DTC = its own troubleshooting. OBD STATUS PASSED = complete. FAILED = check fuel quality. OUT OF CONDITION = go back to the 3,000 rpm step and recheck.
- HDS-only: TWC test result, CAT MONITOR CONDITION, OBD STATUS.

## P2270 / P2271 secondary O2 sensor signal stuck lean / rich (2005-06)
- Pages: 11-245 (2005-06); 2002-04 has no separate page in this index
- Test drive: ignition ON, clear the DTC, start, hold 3,000 rpm until the fan comes on, then idle. Drive with coolant above 80 C (176 F), at 56 km/h (35 mph) or more, for 20 seconds or more. Check OBD STATUS in the HDS DTCs menu.
- PASSED = intermittent: check connections and terminals at the secondary HO2S (sensor 2) and the ECM/PCM. EXECUTING = keep driving. OUT OF CONDITION = repeat from the 3,000 rpm step.
- FAILED = replace the secondary HO2S (sensor 2) (page reference cut off in the extraction), ignition ON, reset the ECM/PCM with the HDS, run the idle learn, and repeat the test drive.
- After the repeat: check temporary DTCs. If P2270 or P2271 is set, check the connections at sensor 2 and the ECM/PCM, repair them, and go to step 1. Other temporary DTCs = their troubleshooting. If none, check OBD STATUS: PASSED = complete. FAILED = check connections, then step 1. EXECUTING = keep driving. OUT OF CONDITION = repeat the test drive and recheck.

## P1259 VTEC system malfunction (2002-04)
- Pages: 11-304 (2002-04)
- Special tools: oil pressure gauge set (adaptor, A/T low-pressure gauge, hoses, oil pressure hose).
- Procedure: reset, check oil level (refill if low, and check the pan for damage). Start, hold 3,000 rpm, then road test: accelerate in 1st to 5,000 rpm and hold for 2 seconds, repeating up to three times if needed. P1259 sets:
  - Key off, and check continuity of the VTEC oil pressure switch (terminals 1 and 2). No continuity = replace the switch.
  - Key on, read battery voltage at the switch's terminal 1. No voltage = check ECM B9 for an open (repair) or short (repair). Battery voltage at the switch's terminal 1 and 2 must be present.
  - Check the VTEC solenoid valve resistance (14-30 ohms). Out of range = replace the solenoid (page 11-324).
  - Measure oil pressure at idle. Below 49 kPa (0.5 kgf/cm2) = inspect the solenoid filter (page 11-324). Then apply battery voltage to the solenoid and check oil pressure above 390 kPa (4.0 kgf/cm2) at 3,000 rpm. Low = inspect the solenoid (page 11-323).
  - Check the VTS wire (B15) for a short to ground and repair if found.
- HDS-only: OBD status and temporary DTCs.

## P2610 ECM/PCM internal ignition timer malfunction (2005-06)
- Page: 11-246 (2005-06)
- Procedure: clear, check for temporary DTCs. Set = update the ECM, or swap in a known-good one and recheck. Not set = intermittent.

## P0340 / P0344 CMP sensor A no signal / circuit intermittent
- Pages: 11-295 (2002-04), 11-297 (P0340, 2005-06), 11-302 (P0344, 2005-06)
- Procedure: reset, start, and check. If set: key off, unplug CMP sensor A, and check battery voltage at terminal 3. No voltage = check the No. 4 ACG (10 A) fuse, then repair the wire to the sensor. Check about 5 V at terminal 1 (no 5 V = check ECM A25 for an open, then A19 on the 2005-06 layout). Battery voltage between terminals 2 and 3 is needed; if missing, repair the ground wire to G101. Substitute a known-good sensor. Fault clears = update or swap the ECM. Fault stays = replace CMP sensor A (page 11-323).
- Wiring checks: an open or short on the ECM A25/A19 wire is repaired.
- HDS-only: temporary DTCs, OBD status.

## P0341 CMP sensor A / CKP sensor incorrect phase detected
- Pages: 11-299 (2002-04), 11-300 (2005-06)
- Procedure (2002-04): reset and start. If it sets: check the VTC oil control solenoid valve (clean or replace it, page 11-321). Then check the cam chain for damage or looseness (page 6-25; replace it if damaged), then the VTC actuator (page 6-10; replace if faulty). If all pass, update or swap the ECM.
- Procedure (2005-06): clear, test-drive at a steady 19-38 mph, then run the HDS VTC test. If it fails, test the VTC solenoid valve, check the camshaft timing (page 6-17; replace the auto-tensioner and reset the timing if wrong), check the cam chain (page 6-14; replace the chain and auto-tensioner if damaged), and inspect the VTC actuator (page 6-33). Then reset, clear and relearn the CKP pattern, run the idle learn, drive 19-38 mph, and check OBD status for PASSED.
- HDS-only: VTC test, VTC STATUS data list, OBD status.

## P0344 CMP sensor A circuit intermittent interruption
- Pages: 11-302 (2005-06); 2002-04 page is P0340/P0344 (11-295)
- Procedure: record freeze data, clear, idle 10 seconds, and read CMP NOISE A COUNT in the HDS data list. Zero counts = check the sensor, ECM and engine and body grounds for poor connections. Counts seen on a test drive = intermittent wiring fault; check the connectors and the pulse plate for damage, and replace the sensor if the plate is damaged.
- HDS-only: CMP NOISE A COUNT data list, freeze data.

## P0010 VTC oil control solenoid valve malfunction
- Pages: 11-286 (2002-04), 11-288 (2005-06)
- Procedure (2002-04): reset, start at 3,000 rpm, then idle. If it sets: key off, unplug ECM connector B, and measure the resistance between ECM B1 and B23 (7.0-10.2 ohms is normal, so in range = go to the continuity checks). Out of range = unplug the solenoid and measure its own resistance; wrong = replace the VTC oil control solenoid valve (page 11-321). Check continuity from B1 and B23 to ground (no continuity = repair the open). Then check for a short to ground at each wire, and repair the short. If the wiring is clean, update or swap the ECM.
- 2005-06: clear, run the HDS VTC test, and check for DTCs. Solenoid resistance 6.75-8.25 ohms at room temperature; check the ground wire at G101 and the SCS jump before the ECM checks.
- HDS-only: VTC test, SCS jump.

## P0011 VTC system malfunction (cam timing over-advanced)
- Pages: 11-291 (2002-04), 11-293 (2005-06)
- Procedure: reset, start, and test-drive at a steady 20-40 mph. If the temporary code sets, check the low oil pressure light first. If it is on, check oil pressure (section 8). Otherwise, remove the power steering pump and auto-tensioner, and check the VTC strainer for clogging (clean it, and replace the oil filter and oil if it is blocked). Test the VTC oil control solenoid valve and clean or replace it if it fails. Test the VTC actuator (page 6-10) and replace it if it fails. Then the engine should run without stalling at 1,000 rpm with the jumper on the ECM. If the code comes back, update or swap the ECM.
- 2005-06: the HDS VTC test and VTC STATUS data-list check, then OBD status for PASSED, with the same strainer, solenoid and actuator checks.
- HDS-only: VTC test, VTC STATUS, OBD status.

## P0442 / P0456 EVAP system small or very small leak (2005-06 only)
- Pages: 11-422 (2005-06)
- Special tools: vacuum/pressure gauge 0-4 inHg and vacuum pump/gauge 0-30 inHg.
- NOTE: the procedure warns against excess vacuum or pressure, and suggests adding a gallon of fresh fuel first if there is room, as it improves leak detection.
- Procedure: check the fuel cap (correct cap, tightened until it clicks, one quarter turn after clicking). Check the cap seal, the fill pipe and that the tether is not caught. Replace the cap or pipe if faulty. Key on, clear the DTC, and run the EVAP FUNCTION TEST in the HDS. OK = intermittent. Otherwise, check the vapor recirculation tube (section 11), then run the EVAP CVS ON test: apply vacuum to the purge line until the FTP sensor reads about 1.90 V (0.5 inHg), and watch the FTP for a rise of more than 0.2 V in one minute. No rise = check the vent shut valve (page 11-450), and fix the PCS line if it is loose. A rise with the valve in place = inspect the fill pipe, vapor return pipe, fuel pump base gasket and tank. Repair or replace any damaged parts, reset the ECM, run the idle learn, and re-run the EVAP function test.
- HDS-only: EVAP function test, EVAP CVS ON/OFF, FTP data list.
- Note: the vacuum tests run on the whole fuel system. Keep the procedure in the PDF open alongside this.

## P0443 EVAP canister purge valve circuit malfunction (2005-06 only)
- Pages: 11-425 to 11-427
- Special tool: vacuum pump/gauge, 0-30 inHg (Snap-on YA4000A or equivalent).
- Procedure: ignition ON, clear the DTC, start, hold 3,000 rpm until the fan comes on, then idle. If P0443 is not set, it was intermittent: check connections at the purge valve and ECM/PCM. If set: ignition OFF, let the engine cool below 55 C (131 F), unplug the purge valve's vacuum hose and connect the vacuum pump/gauge. Start and idle.
- Vacuum present: ignition OFF, unplug the purge valve 2P connector, check continuity from valve terminal 2 to ground (yes = go to step 11, no = replace the valve, step 24). Step 11: jump the SCS line with the HDS, unplug ECM/PCM connector B (24P), and check continuity from valve terminal 2 to ground again. Short found = repair the short to ECM B21 and go to step 25. None = go to step 31.
- No vacuum: ignition OFF, unplug the valve connector, ignition ON, and check for battery voltage at valve terminal 1 to ground. No voltage = repair the open to the No. 4 ACG (10 A) fuse in the under-dash fuse/relay box and go to step 25. Voltage present: ignition OFF, jump the SCS line, unplug ECM B (24P), jumper valve terminal 2 to ground, and check continuity from ECM B21 (PCS, yellow/blue) to ground. Continuity = check the valve's resistance (about 33 ohms at room temperature; in range = go to step 31, out of range = replace the valve, step 24). No continuity = repair the open between the valve and ECM B21, then go to step 25.
- Steps 25-30: reconnect everything, ignition ON, reset the ECM/PCM with the HDS, run the idle learn, check temporary DTCs or DTCs. P0443 set = check connections at the valve and ECM, repair, and go to step 1. Other codes = their troubleshooting. If none, check OBD STATUS for P0443: PASSED = complete. FAILED = check connections, then step 1. EXECUTING = idle until a result. OUT OF CONDITION = go to step 28 and recheck.
- Steps 31-32: update the ECM/PCM or substitute a known-good ECM/PCM (page 11-6), recheck temporary DTCs. If P0443 returns, check connections at the valve and ECM and go to step 1. If the ECM was updated and nothing is set, complete. If it was substituted, replace the original ECM/PCM.
- HDS-only: SCS jump, OBD STATUS, temporary DTCs.

## P0457 EVAP system leak detected, fuel fill cap loose or missing (2005-06 only)
- Pages: 11-440 (2005-06)
- Procedure: check the fuel cap (correct cap, tightened until it clicks, one quarter turn after clicking). Check the cap seal and the fill pipe, and that the tether is not caught. Replace the cap or pipe if faulty. Key on, clear, run the EVAP FUNCTION TEST. OK = intermittent. Otherwise, remove the vent shut valve (page 11-474) and run the EVAP CVS ON test. If the valve operates, check the vent hose routing and then run the function test. If it does not operate, replace the vent shut valve, reset, run the idle learn and repeat the function test.
- HDS-only: EVAP function test, EVAP CVS ON.

## P0451 FTP sensor circuit range/performance problem
- Pages: 11-428 (2002-04), 11-429 (2005-06)
- Special tools: vacuum pump/gauge 0-30 inHg.
- NOTE: if P2422 is stored at the same time, troubleshoot P2422 first.
- Procedure: remove the fuel cap, key on, and read the FTP sensor (HDS, or about 2.5 V at ECM E4 to E14). Wrong = replace the FTP sensor (page 11-473). Correct = key off, disconnect the hose between the EVAP two-way valve and the FTP sensor, and connect the vacuum pump. Key on, and while you slowly apply vacuum, the FTP voltage should fall smoothly to about 1.5 V and hold. Fall and hold = update or swap the ECM. Otherwise replace the FTP sensor. Then clear, idle, and check OBD status for PASSED.
- Caution: do not apply vacuum beyond the point where the voltage drops to 1.5 V, or the FTP sensor can be damaged.

## P0452 FTP sensor circuit low voltage
- Pages: 11-430 (2002-04), 11-432 (2005-06)
- Procedure: check the FTP vacuum lines for misrouting, leaks, breaks or blockage (repair if faulty). Reset, remove the fuel cap, key on, and read the FTP. About 2.5 V = intermittent. Otherwise, with the sensor unplugged, check about 5 V on the supply wire (VCC3, terminals 1 and 2) and on the signal wire (terminals 2 and 3, to ECM E5). Missing supply = repair the open (ECM E5 side). Signal 5 V present = replace the FTP sensor. Signal wire shorted to ground at ECM E14 = repair the short. Otherwise update or swap the ECM.
- 2005-06: the HDS data list reads about 7.3 kPa (2.16 inHg) or 0.3 V or less for the fault. Confirm with the OBD status, and use the same wiring checks with the SCS jump.
- HDS-only: FTP data list, OBD status, SCS jump.

## P0453 FTP sensor circuit high voltage
- Pages: 11-435 (2002-04), 11-437 (2005-06)
- Procedure: check the FTP vacuum lines first (repair if faulty). Reset, remove the fuel cap, key on and read the FTP. About 2.5 V = intermittent. Otherwise, key off, reinstall the cap, unplug the FTP sensor and check about 5 V on the supply (VCC3, terminals 1 and 2; no = repair the open to ECM E4), then the signal wire (terminals 2 and 3; 5 V present = replace the FTP sensor). If the signal is missing, check about 5 V at ECM E14, and repair the open if it is present. Otherwise update or swap the ECM.
- 2005-06: data list at about 7.3 kPa (2.16 inHg), with a jumper between terminals 1 and 3 to check the signal path. If the reading does not change, check the E4 wire to ground and the E14 wire, then replace the FTP sensor.
- HDS-only: FTP data list, OBD status, SCS jump.

## P0505 idle control system malfunction (2002-04)
- Pages: 11-326 (2002-04)
- NOTE: if P1519 is set at the same time, troubleshoot P1519 first.
- Procedure: warm the engine (3,000 rpm, then idle), with headlights, blower, rear defogger, radiator fan and A/C off. Idle should be about 650 rpm (K20A3) or 700 rpm (K20A2), each +/- 50. Under 600 rpm: unplug the IAC valve. If the speed then rises or fluctuates, check idle under other loads and fix the source. No change = replace the IAC valve (page 11-412). Over 700 rpm: remove the air duct, and check for vacuum leaks at the PCV valve and hose, EVAP purge valve, intake manifold, throttle body, brake booster hose and the intake air bypass thermal valve. Repair any leak, or check the idle under other loads if there is no leak.
- Caution: the extracted idle values are garbled. Check the PDF for the exact numbers before using them.

## P0506 idle control system RPM lower than expected
- Pages: 11-327 (2002-04), 11-328 (2005-06)
- NOTE: if P0511 is set at the same time, troubleshoot P0511 first.
- Procedure (2002-04): the same idle check as P0505. Disconnect the IAC valve; if the speed changes, check idle under other loads, then the IAC valve (page 11-412). If not, replace the IAC valve.
- Procedure (2005-06): reset, then the HDS OBD test with coolant above 70 C, intake air above 0 C, 0 mph, short-term fuel trim 0.69-1.47, and the front O2 sensor closed loop. OBD status FAILED = remove the air duct and check the throttle bore for dirt, carbon or damage. Dirt = clean the throttle body (page 11-403) and check the air cleaner element (page 11-407). Damage = replace the throttle body (page 11-410). Clean = check the A/C and power steering loads. Then reset, run the idle learn, repeat the test, check OBD status for PASSED.
- HDS-only: OBD status, ST fuel trim, FSS, coolant and IAT data.

## P0507 idle control system RPM higher than expected
- Pages: 11-330 (2002-04), 11-331 (2005-06)
- NOTE: if P0511 is set at the same time, troubleshoot P0511 first.
- Procedure (2002-04): with the idle at more than about 700 rpm, remove the air cleaner from the throttle body and put a finger over the lower port. If the speed drops below about 700 (750 on K20A2), check the idle under other loads and fix the source, or replace the IAC valve (page 11-412). If the speed does not drop, check for vacuum leaks at the PCV valve and hose, EVAP purge valve, throttle body, intake manifold, brake booster hose and intake air bypass thermal valve. Repair any leak, then reset, run the idle learn and check OBD status for PASSED.
- 2005-06: HDS OBD test for P0507 with the same leak checks. Failed = leak check (repair any leak). Then reset, run the idle learn, repeat the test, and check OBD status.

## P0511 IAC valve circuit malfunction / P1519 (2002-04)
- Pages: 11-332 (2002-04), 11-334 (P0511, 2005-06)
- Procedure (2002-04): reset, key on, and check. If it sets: key off, unplug the IAC valve 3P connector, and check battery voltage at terminal 2 (no = repair the open from the PGM-FI main relay). Check continuity from terminal 1 to ground (no = repair the open to G101). Check for a short from ECM A12 to ground (repair if found). Jumper the IAC terminal to ground and check continuity to A12 (no = repair the open). Then reconnect, and with the key on, read battery voltage at A12. Battery voltage present = update or swap the ECM. Missing = replace the IAC valve (page 11-412).
- 2005-06: clear, check for DTCs, then the same voltage and continuity checks with the SCS jump on ECM A12, and battery voltage at the IAC valve supply.
- HDS-only: SCS jump, temporary DTCs.

## P0496 EVAP system high purge flow (2005-06 only)
- Pages: 11-442 (2005-06)
- Procedure: clear, run the EVAP FUNCTION TEST in the HDS. OK = intermittent. Failed = replace the EVAP canister purge valve, reset, run the idle learn, and repeat the test. Still failing = check the connectors and wiring at the FTP sensor, purge valve, vent shut valve and ECM.

## P0497 EVAP system low purge flow
- Pages: 11-443 (2002-04), 11-447 (2005-06)
- Special tools: vacuum pump/gauge 0-30 inHg.
- Procedure: key on, check about battery voltage at ECM B21 (no = go to the wiring checks below). If present, disconnect the purge hose from the valve, connect the vacuum pump, jumper B21 to ground, and apply vacuum. Holds vacuum = replace the purge valve. Does not hold = check B21 to the purge valve for an open (repair), battery voltage at the valve's terminal 1 (No. 4 ACG 10 A fuse), and the valve's resistance (about 33 ohms). If all pass, update or swap the ECM; if the resistance is wrong, replace the purge valve.
- Without battery voltage at B21: check E21 for battery voltage and test the vent shut valve in the same way (vacuum test from the vent filter line, and E21 to the valve's terminal 2 for continuity). Holds vacuum = inspect the line between the purge valve and the canister. Does not hold = replace the vent shut valve. Other failures: repair the open or missing battery voltage, or update or swap the ECM.
- HDS-only: SCS jump, OBD status.

## P0498 EVAP canister vent shut valve circuit low voltage (2005-06)
- Pages: 11-450 (2005-06)
- Procedure: clear, wait 5 seconds, then check for the code, and run the EVAP CVS ON test. If it sets, key off, unplug the vent shut valve, and measure its resistance (about 25-30 ohms). In range = jump the SCS line, unplug ECM E, and check E19 for a short to ground (repair if found). No short = update or swap the ECM. Out of range = replace the vent shut valve. Then reset, run the idle learn, and rerun the CVS ON test.
- HDS-only: EVAP CVS ON, SCS jump.

## P0499 EVAP canister vent shut valve circuit high voltage (2005-06)
- Pages: 11-452 (2005-06)
- Procedure: clear, wait 5 seconds, run EVAP CVS ON, and check for the code. If it sets, key off, unplug the vent shut valve, and key on: battery voltage at terminal 2 (IG1, black/orange). No voltage = repair the open from the No. 4 ACG 10 A fuse. Voltage present = measure the valve's resistance (25-30 ohms). Out of range = replace the valve. In range = jump the SCS line, unplug ECM E, connect valve terminal 1 to ground, and check continuity from E19 to ground. Continuity = update or swap the ECM. No continuity = repair the open to E19. Then reset, run the idle learn, and rerun EVAP CVS ON.
- HDS-only: EVAP CVS ON, SCS jump.

## P1454 FTP sensor circuit range/performance problem (2005-06) / P2422 EVAP canister vent shut valve stuck closed (2005-06)
- Pages: 11-454 to 11-455 (2005-06, PDF pages 745-746)
- Step 1-4: ignition ON, clear the DTC, ignition OFF, remove the fuel cap and wait 1 minute.
- Step 5: read FTP SENSOR in the HDS data list. Inside the band of plus or minus 0.67 kPa (0.2 inHg, 5 mmHg), or 2.4-2.6 V = YES, go to step 6. Outside the band = NO, go to step 17 (on the next page, not yet read).
- Steps 6-9 (inside the band): reinstall the fuel cap, clear the DTC, start, hold 3,000 rpm until the fan comes on, then idle. Check OBD STATUS for P1454 or P2422 in the HDS DTCs menu. FAILED = step 10. PASSED = intermittent: check connections at the FTP sensor, the vent shut valve and the ECM/PCM. NOT COMPLETED = go to step 7 and recheck.
- Steps 10-16 (FAILED): clear the DTC, ignition OFF, remove the vent shut valve from the canister (page 11-474), connect its 2P connector, ignition ON, run EVAP CVS ON in the HDS INSPECTION MENU, and check that the valve operates. Operates = check the canister for a blockage, reinstall the valve, go to step 23. Does not operate = replace the vent shut valve (page 11-474), go to step 23.
- HDS-only: FTP data list, EVAP CVS ON, OBD status.
- Note: P2422 is covered in the same flow (the vent shut valve), so check it with P1454.

## P1456 EVAP control system leakage, fuel tank system (2002-04)
- Pages: 11-457 to 11-461
- Special tool: vacuum pump/gauge, 0-30 inHg.
- NOTE: two-trip code, so it may not reproduce in one drive. Use fresh fuel (less than a full tank; up to 1 gallon can be added if it will not overfill) to help leak detection. The procedure warns that excess vacuum or pressure can damage EVAP parts.
- Steps 1-2 (fill cap): the cap must be the correct one and tightened until it clicks 3 times, or the check engine light may stay on. Check the cap seal and the fill pipe sealing surface; replace the cap or pipe if damaged.
- Steps 3-7 (purge valve, valve NOT energized): disconnect the purge hose, connect the pump, ignition ON, apply vacuum. Holds = valve OK, go to step 11. Does not hold = ignition OFF, unplug the purge valve 2P, go to step 8.
- Steps 8-10 (purge circuit): continuity from valve terminal 2 to ground. No continuity = replace the purge valve. Continuity = unplug ECM B (24P) and check again. Continuity now = repair the short to the ECM/PCM. None = update or substitute the ECM/PCM (page 11-6), recheck.
- Steps 11-19 (bypass solenoid, solenoid ENERGIZED with the HDS or a jumper from the ECM connector to ground): disconnect both vacuum hoses from the EVAP two-way valve, pump on the canister port, ignition ON, apply vacuum. Holds = circuit checks (steps 15-19). Does not hold = OK, go to step 20.
- Steps 15-19: ignition OFF, unplug the bypass 2P, continuity terminal 2 to ground (no = repair the open to the ECM/PCM). Ignition ON, voltage at terminal 1 to ground: battery voltage = replace the two-way/bypass valve (A); none = repair the open to the No. 4 ACG (10 A) fuse.
- Steps 20-21 (leak test): plug the fuel tank port of the two-way valve. With FTP sensor voltage monitored (HDS, or ECM E4/E14), pump vacuum slowly until the voltage falls to about 1.5 V, then stop (more can damage the system). Voltage holds for 20 seconds = bypass/two-way valve OK, go to step 22. Otherwise repair the leak at the bypass solenoid, two-way valve or FTP sensor.
- Steps 22-24 (vent shut valve): disconnect the vacuum hose from the vent filter line (A), pump on it, ignition ON, apply vacuum with 5 pump strokes. Holds = circuit checks (steps 25-29). Does not hold = valve OK, go to step 30.
- Steps 25-29 (vent shut valve circuit): ignition OFF, unplug the vent shut valve 2P, continuity terminal 2 to ground. No continuity = replace the vent shut valve and O-ring (B), then go to step 28. Continuity = unplug ECM E (31P) and check again (step 29): continuity = repair the short to the ECM/PCM (E21); none = update or substitute the ECM/PCM (page 11-6), recheck.
- Step 30 (fuel tank vapor control valve): test it; if it fails, replace it. OK = step 31.
- Steps 31-33 (final check): tighten the fill cap 3 clicks, idle 5 minutes, read the FTP sensor. Above 0.5 kPa (0.16 inHg) or about 3 V = update or substitute the ECM/PCM and recheck (ECM fault). Below = check for leaks at: fuel tank (A), fill cap (B), fill pipe (C), vapor control valve (D), vapor recirculation valve (E), recirculation tube (F), vapor signal tube (G), vapor control vent tube (H), EVAP two-way valve (I), FTP sensor (J). Repair or replace any leaking part.
- Note: the purge test logic here is the reverse of P1457's (P1457 energizes the purge valve and looks for it NOT to hold vacuum). Both are as the manual writes them.

## P1457 EVAP control system leakage, EVAP canister system (2002-04)
- Pages: 11-462 to 11-466 (the last steps run onto the following page)
- Special tool: vacuum pump/gauge, 0-30 inHg. Two-trip code, same fresh-fuel and vacuum/pressure warnings as P1456.
- Purge valve test (steps 1-9): disconnect the purge hose from the valve, connect the pump, energize the purge valve (HDS, or jumper ECM PCS wire to ground), ignition ON, apply vacuum. Does NOT hold = valve OK, go to step 10. Holds = ignition OFF, unplug the valve 2P, check continuity from terminal 2 to ground (none = repair the open to the ECM/PCM). Ignition ON, battery voltage at terminal 1 to ground = replace the purge valve; none = repair the open to the No. 4 ACG (10 A) fuse.
- Bypass solenoid test (steps 10-17): disconnect both vacuum hoses from the EVAP two-way valve, pump on the canister port, ignition ON, apply vacuum. Holds = OK, go to step 18. Does not hold = ignition OFF, unplug the bypass 2P, continuity from its terminal (cut off in the extraction) to ground (none = replace the two-way/bypass valve). Unplug ECM E (31P) and check terminal 2 to ground: continuity = repair the short to ECM E20; none = update or substitute the ECM/PCM (page 11-6), recheck.
- Vent shut valve test (steps 18-26): disconnect the vacuum hose from the vent filter line (A), pump on it, energize the vent shut valve (HDS, or jumper ECM E21 to ground), ignition ON, apply vacuum. Holds = valve OK, go to step 27. Does not hold = ignition OFF, unplug the valve 2P, continuity from terminal 2 to ground (none = repair the open to ECM E21). Ignition ON, battery voltage at terminal 1 to ground = replace the vent shut valve; none = repair the open to the No. 4 ACG (10 A) fuse.
- Canister system leak test (steps 27-33): ignition OFF, fit two 3-way T-fittings into the hose from the canister to the two-way valve, connect the FTP sensor to one T and the pump to the other. Remove the vent hose from the vent shut valve (A) and cap port (B) to seal the fresh-air vent. Ignition ON, pump until FTP voltage is about 1.5 V, then hold 20 seconds. Holds = inspect the vent shut valve (A), vent filter line and connections. Does not hold = go to step 34.
- Steps 34-39 (repeat with the canister port plugged): ignition OFF, disconnect the quick-connect fitting (A) from the canister, plug the canister port (B), ignition ON, repeat the pump-and-hold test. Holds 20 seconds = inspect the fuel tank vapor control valve connections, then test it (page 11-469). Does not hold = go to step 40.
- Steps 40-45 (purge line): ignition OFF, disconnect the purge line hose (A) from the canister at the metal line and plug the hose (B), ignition ON, repeat the pump-and-hold test. Holds 20 seconds = inspect the purge valve line and connections; if OK, do the EVAP two-way valve test (page 11-468) and the fuel tank vapor control valve test (page 11-469). Does not hold = replace the EVAP canister (A).
- Each FTP hold test uses the same pass rule: the voltage must fall to about 1.5 V and stay there for at least 20 seconds. The YES branch of each test names the next inspection; the NO branch moves to the next test.

## P0661 intake manifold tuning (IMT / IMRC) valve position sensor circuit low voltage
- Pages: 11-384 (2002-04), 11-386 (2005-06)
- Procedure (2002-04): reset, key on, check. If it sets: key off, unplug the IMRC valve position sensor 3P connector, and key on. About 5 V at the sensor = continue. No 5 V = check ECM A11 and A21 for 5 V (A21 present = repair the open; absent = update or swap the ECM). With the key off, check the sensor resistance: about 3.2 kohm between terminals 2 and 3, and about 9.5 kohm between terminals 1 and 3 (out of range = replace the sensor). Check ECM A8 for a short to ground at the sensor's terminal 2 (repair if found), then jumper A8 to ground and check continuity to the sensor. No continuity = repair the open to A8. Continuity = update or swap the ECM.
- 2005-06: same logic with the SCS jump and ECM B22 for the signal wire, A21 and A24 for the 5 V reference.
- HDS-only: SCS jump, OBD status.

## P0662 intake manifold tuning (IMT / IMRC) valve position sensor circuit high voltage
- Pages: 11-389 (2002-04), 11-390 (2005-06)
- Procedure: reset, key on, check. If it sets: key off, unplug the sensor, key on, and measure about 5 V between sensor terminals 1 and 3 (at the harness side). About 5 V = replace the sensor (page 11-413). No 5 V = check ECM A11 and A21 for 5 V (present = repair the open to A11; absent = update or swap the ECM). 2005-06: the reference is checked at A21 and A24 instead, with the SCS jump.

## P1077 intake manifold tuning (IMT / IMRC) system malfunction, low rpm stuck short (2002-04)
- Pages: 11-392 (2002-04), 11-394 (2005-06)
- Special tools: vacuum pump/gauge 0-30 inHg.
- Procedure (2002-04): reset, start, hold 3,000 rpm then idle. If it sets: disconnect the vacuum hose from the IMRC actuator and check for vacuum at the hose. No vacuum = check the hose between the actuator and the solenoid valve (repair blockage or leak), then the hose from the manifold to the solenoid. The solenoid must pass vacuum when energized, then check the solenoid's ECM B22 wire for a short to ground. A solenoid that fails = replace it. Actuator holding vacuum = check the position sensor's resistance (about 9.5 kohm) under vacuum (out of range = replace the valve assembly). Pass = update or swap the ECM.
- 2005-06: runs the HDS IMT (IMRC) TEST, with the same vacuum checks, a 28 kPa (8.27 inHg) vacuum test, and a final OBD status for PASSED. The K20Z1 intake manifold is replaced if the vacuum leak is in the manifold.
- HDS-only: IMT (IMRC) TEST, OBD status.

## P1078 intake manifold tuning (IMT / IMRC) system malfunction, high rpm stuck long
- Pages: 11-398 (2002-04), 11-400 (2005-06)
- Procedure (2002-04): reset, start, hold 3,000 rpm, then raise to 5,000 rpm. If it sets: disconnect the actuator hose and check for vacuum at 5,000 rpm. Vacuum present = go to the solenoid checks (below). No vacuum = check the solenoid valve: battery voltage at its terminal 1 at 5,000 rpm (solenoid fault = replace it), then the ground side, the No. 4 ACG (10 A) fuse, and the ECM B22 wire for an open (repair). Check the actuator holds vacuum (or replace the valve assembly), and the position sensor's resistance (about 3.2 kohm; out of range = replace the valve assembly). Pass = update or swap the ECM.
- 2005-06: HDS IMT (IMRC) TEST first. If it fails: check the actuator vacuum; the solenoid must give about 101 kPa (29.9 inHg, 2.9 V at sea level) within 5 seconds, otherwise replace it. Then the solenoid's power and wire checks, with the SCS jump on the ECM A11 wire, then the air cleaner element for restriction.
- HDS-only: IMT (IMRC) TEST, SCS jump, OBD status.

## P2279 intake air system leak detected
- Pages: 11-417 (2002-04), 11-418 (2005-06)
- NOTE (2005-06): if P0443 is stored at the same time, troubleshoot it first.
- Procedure: reset, start, hold 3,000 rpm then idle for at least 40 seconds with the throttle closed. If P2279 sets, check for vacuum leaks at the PCV valve and hose, EVAP purge valve, throttle body, intake manifold, brake booster hose and intake air bypass thermal valve, and repair any leak. Then reset, run the idle learn, and check OBD status for PASSED.
- 2005-06: the same leak check, then OBD status. FAILED = check the camshaft timing (page 6-17), then retest. Still set = reset, idle learn, check for codes again.
- HDS-only: OBD status, temporary DTCs.

## P2646 rocker arm (VTEC) oil pressure switch circuit low voltage
- Pages: 11-308 (2002-04), 11-311 (2005-06)
- Special tools: oil pressure gauge set.
- Procedure: check engine oil level and refill if low. Key on, reset, start, idle. Accelerate in 1st to 5,000 rpm and hold for 2 seconds, then check for the code. If it sets: key off, replace the VTEC pressure switch with the gauge adaptor, unplug the VTEC solenoid, and apply battery voltage to the solenoid while the engine runs at 3,000 rpm. Pressure must be above 390 kPa (4.0 kgf/cm2, 57 psi). Low = inspect the solenoid (page 11-324). Pressure OK = check the switch for continuity between terminals 1 and 2 under pressure. Continuity = replace the switch. No continuity = check the ECM B9 wire for a short to ground (repair), the solenoid terminal 1 to ground (open = repair), and the VTS wire at B15 for a short (repair). If all are good, update or swap the ECM.
- HDS-only: none beyond the gauge test. The 2005-06 version follows the same steps (page 11-311), not read in full.

## P2648 rocker arm oil control solenoid (VTEC) circuit low voltage
- Pages: 11-317 (2005-06); 2002-04 has P2646-P2647 at 11-308/11-313 and no separate P2648 page
- Procedure: clear, run the HDS VTEC TEST. FAIL: key off, unplug the solenoid, and check its resistance (14-30 ohms). Out of range = replace the solenoid (page 11-324). In range: jump SCS, unplug ECM B, and check B6 for a short to ground (repair if found). No short = update or swap the ECM, then reset, run the idle learn, repeat the VTEC test, and check OBD status for PASSED.

## P2649 rocker arm oil control solenoid (VTEC) circuit high voltage (2005-06)
- Pages: 11-319 to 11-320 (PDF 610-611, verified)
- Steps 1-4: ignition ON, clear the DTC, start, hold 3,000 rpm until the fan comes on, then idle. Check temporary DTCs and DTCs. Not set = intermittent: check connections at the solenoid and ECM/PCM. Set = step 5.
- Steps 5-7: ignition OFF, unplug the solenoid 2P connector, and measure the resistance between terminals 1 and 2. 14-30 ohms at room temperature = step 8. Out of range = step 13: replace the rocker arm oil control solenoid (page 11-324).
- Step 8: continuity from solenoid terminal 1 to body ground (GND, black wire). No continuity = repair the open to G101, reconnect everything, then go to step 14.
- Steps 9-12: jump the SCS line with the HDS, unplug ECM/PCM connector B (24P), jumper solenoid terminal 2 to body ground, then check continuity from ECM/PCM B6 to ground (the VTS, green/yellow wire). Continuity = go to step 20. No continuity = repair the open between ECM/PCM B6 and the solenoid.
- Steps 14-19: reconnect everything, ignition ON, reset the ECM/PCM with the HDS, run the idle learn, and check temporary DTCs or DTCs. P2649 set = check connections at the solenoid and ECM/PCM, repair them, and go to step 1. Other codes = their troubleshooting. None = check OBD STATUS for P2649: PASSED = complete. NOT COMPLETED = go to step 17 and recheck. FAILED = the step is cut off in the extraction.
- Steps 20-21: update the ECM/PCM or substitute a known-good ECM/PCM, then check temporary DTCs again. The PDF step 21 says P2647 for the connection check, which looks like a typo for P2649; check the PDF. If the ECM was updated and nothing is set, complete. If it was substituted, replace the original ECM/PCM.

## P1549 charging system high voltage (2005-06 only)
- Pages: 11-233 (2005-06)
- NOTE: a high-voltage battery (24 V or similar) connected to the car can set this code.
- Procedure: clear, start, and run at 2,000 rpm for one minute with the A/C, headlights and rear defogger off. The code returns = replace the alternator (section 4), then reset, run the idle learn, and repeat the test. If it still returns, check the alternator and under-hood fuse/relay box connections.
- HDS-only: temporary DTCs.

## P16BB alternator B terminal circuit low voltage (2005-06 only)
- Pages: 11-234 (2005-06)
- Procedure: clear, start, and run at 2,000 rpm for one minute with max cooling, max blower, rear defogger and high beams on. If the code returns, check the alternator and fuse/relay box connections, then the wire from the alternator to the under-hood fuse/relay box (repair any open). If the wiring is good, replace the alternator (section 4), reset, run the idle learn, and recheck. Also check battery performance.

## P16BC alternator FR terminal IGP circuit low voltage (2005-06 only)
- Pages: 11-235 (2005-06)
- Procedure: check the alternator connector. Clear, start, and run the same load test. If the code returns: key off, unplug the alternator 4P connector, and key on. Battery voltage at terminal 1 is needed; no voltage = repair the open to the No. 4 ACG (10 A) fuse. With voltage present, check about 5 V at terminal 4. 5 V present = replace the alternator rear housing. No 5 V = SCS jump, unplug ECM B, jumper the alternator terminal to ground, and check ECM B13 for continuity to ground. Continuity = update or swap the ECM. No continuity = repair the open from B13 to the alternator. Then reset, run the idle learn, and recheck.

## P1172 A/F sensor (sensor 1) circuit out of range high (2005-06)
- Pages: 11-225 (2005-06)
- Procedure: clear, start, idle, then check OBD status in HDS. FAILED = replace the A/F sensor, reset, run the idle learn, and recheck. PASSED = intermittent (check the connectors and wiring). EXECUTING = keep driving until a result. OUT OF CONDITION = repeat the drive cycle and recheck.
- HDS-only: OBD status.

## P2195 A/F sensor (sensor 1) signal stuck lean (2005-06)
- Pages: 11-238 (2005-06)
- NOTE: if the car ran out of fuel or stalled before the code was set, refuel and clear the DTC first.
- Procedure: check whether the A/F sensor is loose in the exhaust pipe. If loose: ignition OFF, reinstall the sensor (page reference cut off in the extraction), then continue. If not loose, go straight on.
- Then: ignition ON, reset the ECM/PCM with the HDS, run the idle learn, and check for temporary DTCs or DTCs. P2195 set = check connections and terminals at the A/F sensor and ECM/PCM; if they are fine, go to step 8. Other codes = their troubleshooting. None = intermittent, check connections at the A/F sensor and ECM/PCM.
- Step 8: OBD STATUS for P2195 in the HDS DTCs menu. PASSED = complete. FAILED = check connections and terminals at the sensor and ECM/PCM, then recheck. NOT COMPLETED = go back to the reset step and recheck (the exact step is cut off in the extraction).
- HDS-only: OBD STATUS, idle learn, temporary DTCs.

## P2227 BARO sensor circuit range/performance problem (2005-06)
- Pages: 11-239 (2005-06)
- NOTE: if P0107, P0108, P1128 or P1129 is set at the same time, troubleshoot those first.
- Procedure: key on, and read the BARO sensor in the HDS data list: about 101 kPa (29.9 inHg, 2.9 V) at sea level is normal. Wrong = update or swap the ECM. Correct = clear, start, idle, then drive with coolant above 70 C, in D, throttle between 12 and 20 degrees for 2 seconds. OBD status FAILED = update or swap the ECM, reset, idle learn, recheck. PASSED = intermittent.
- HDS-only: BARO data list, OBD status.

## P1009 VTC advance malfunction (2005-06 only)
- Pages: 11-303 (2005-06)
- NOTE: if P0341 is set at the same time, troubleshoot P1009 first.
- Procedure: clear, start, and check. If it sets: remove the power steering pump and auto-tensioner, and check the VTC strainer (clean it and replace the oil filter and oil if blocked). Test the VTC oil control solenoid (replace it if faulty), then inspect the VTC actuator (page 6-10). Actuator OK = check the VTC oil passages. Actuator faulty = replace it (page 6-33). Then reset, clear the CKP pattern, run the idle learn and the CKP pattern learn (page 17-14), and check for codes. P1009 returns = clear the VTC oil passages again.

## P0720 output shaft (countershaft) speed sensor circuit malfunction (manual transmission only, 2005-06)
- Pages: 11-204 (2005-06)
- Procedure: start, idle, test-drive for several miles, then read C SHAFT SPD in the HDS data list. A speed = intermittent (check connectors). No speed = key off, unplug the countershaft speed sensor 3P, and check about 5 V at terminals 1 and 2 (missing = repair the open to G101 or the sensor). Then about 5 V at terminal 1 to 3 (if not, repair the open). Then about 5 V at ECM A18 to ground. Missing = check the SCS jump and ECM A18 for a short to ground (repair if found), and an open, or the sensor itself (replace the countershaft speed sensor, page 11-283). Then the test drive: 2,000-3,000 rpm in 5th gear with coolant above 70 C, then a decel with the throttle closed for 8 seconds. OBD status PASSED = done. FAILED = update or swap the ECM.
- HDS-only: C SHAFT SPD data list, OBD status, SCS jump.

## P0602 ECM/PCM programming error (both year sets)
- Pages: 11-199
- Meaning: an ECM/PCM software update did not finish. Do not turn the ignition off during an update, or the ECM/PCM can be damaged.
- Procedure: update the ECM/PCM (page 11-6). Then check for temporary DTCs or DTCs with the HDS. If P0602 is still set, replace the original ECM/PCM (the page reference is cut off in the extraction, so check the PDF). If not, the repair is complete.

## P0603 ECM/PCM internal circuit malfunction, keep-alive memory (KAM) error (both year sets)
- Pages: 11-200
- Procedure: ignition ON, clear the DTC with the HDS, wait 1 second, then check for temporary DTCs or DTCs. If P0603 is set again: update the ECM/PCM if it is not on the latest software, or substitute a known-good ECM/PCM (page 11-6) and recheck. If the fault goes away with the known-good unit, replace the original ECM/PCM. If nothing is set, it was intermittent and the system is OK for now.

## P0606 ECM/PCM processor malfunction (2005 model)
- Pages: 11-200
- Procedure: ignition ON, clear the DTC with the HDS, ignition OFF, ignition ON, wait 40 seconds, then check for temporary DTCs or DTCs. If P0606 is set: same branch as P0603 (update or substitute the ECM, recheck, replace the original if the fault clears with the known-good unit). Not set = intermittent.

## P0607 / P1607 ECM/PCM internal circuit malfunction (both year sets, some steps model-specific)
- Pages: 11-201
- Notes: items marked with an asterisk apply to the 2004 model; items marked with a double asterisk apply to 2002-2003 models. The asterisk glyphs are lost in the extraction, so check the PDF to see which steps are marked.
- Procedure: reset the ECM/PCM (page 11-4), ignition ON, wait 40 seconds, then check whether P0607 (or P1607) is set. If yes: same branch as P0603. If no: intermittent, system OK.

## P0111 IAT sensor range/performance / P1116 ECT sensor range/performance (2005-06)
- Pages: 11-106 to 11-108
- Step 1: check the connectors and terminals at the ECT and IAT sensors. Loose or poor = repair them, then go to the reset step (25).
- ECT check: idle 10 minutes, then read ECT SENSOR in the HDS data list. If it reads about 54 °C (129 °F) or less, or the voltage is about 1.54 V (the rest of this condition is cut off at the column edge, so check the PDF), replace the ECT sensor and go to step 25.
- IAT check (steps 4-11): ignition OFF, remove the IAT sensor, cool it to about 25 °C (77 °F), note the ambient temperature, plug it into the 2P connector and install it on the air intake duct, ignition ON, and read IAT SENSOR quickly. If it differs from ambient by 3 °C (5.4 °F) or more, replace the IAT sensor and go to step 25.
- IAT heat test (steps 12-15): unplug the sensor, blow hot air from a heat gun on it for a few seconds only (longer damages the sensor), reconnect it, and read IAT SENSOR again. If it changes by 28 °C (82 °F) or more, go to step 16. If not, replace the IAT sensor and go to step 25.
- ECT comparison (steps 16-24): ignition OFF, drain the coolant (page 10-6), remove the ECT sensor, cool it to about 25 °C, note ambient, plug it into the 2P connector and install it in the engine, ignition ON, read ECT SENSOR and compare with ambient. If it differs by 3 °C (5.4 °F) or more, replace the ECT sensor and go to step 25. If not, the fault is intermittent: check the connections at the ECT sensor and the ECM.
- Steps 25-28: ignition ON, reset the ECM/PCM with the HDS, run the idle learn procedure, then check for temporary DTCs or DTCs. If P0111 or P1116 is set again, check the connections and terminals at both sensors and the ECM, repair them, and go to step 1. If other temporary DTCs appear, go to their troubleshooting. If none, complete.

## P2647 rocker arm oil pressure switch (VTEC) circuit low voltage (2002-04)
- Pages: 11-313 to 11-314
- Special tools needed (listed on the page): oil pressure gauge adapter 07NAJ-P07010A, A/T low pressure gauge with panel 07406-0070, A/T pressure hose 07406-0020201, A/T pressure hose 2,210 mm 07MAJ-PY401, A/T pressure adaptor 07MAJ-PY40120, oil pressure hose 07ZAJ-S5A0200.
- Procedure: ignition OFF, check the oil level and top up if low. Ignition ON, reset the ECM/PCM (page 11-4), start the engine, hold 3,000 rpm with no load until the radiator fan comes on, then let it idle. If P2647 is not set, it was intermittent: check the connections at the VTEC oil pressure switch, the VTEC solenoid and the ECM.
- If set: ignition OFF, remove the VTEC oil pressure switch and fit it to the pressure gauge adapter (new O-ring on reinstall). Run the engine at 3,000 rpm until the fan comes on, then at 1,000-2,000 rpm check the oil pressure (under 1 minute, the engine runs without load). Below 49 kPa (0.5 kgf/cm2, 7 psi) goes to step 10 (the switch circuit tests). The NO branch (inspect the VTEC solenoid) is cut off at the column edge, so check the PDF.
- Switch tests: ignition OFF, unplug the switch, check continuity between switch terminals 1 and 2. No continuity = replace the switch. Continuity = ignition ON, check voltage at the switch 2P terminal 1 to ground. No battery voltage = repair the open to G101. Battery voltage = check ECM B9 to ground. No battery voltage there = update the ECM/PCM or substitute a known-good ECM (page 11-6) and recheck. Battery voltage = repair the open between ECM B9 and the switch.

## P2647 rocker arm oil pressure switch (VTEC) circuit low voltage (2005-06)
- Pages: 11-315 to 11-316
- Uses the HDS VTEC TEST (under INSPECTION MENU) instead of a gauge test.
- Procedure: check oil level (top up and go to step 14 if low). Ignition ON, clear the DTC with the HDS, run the VTEC TEST. If it passes, the fault was intermittent: check connections at the switch and the ECM. If it fails, the result is one of: switch failure, switch open, SIG line open, or GND line open, which goes to step 6. Otherwise, check the connections at the switch; if they are good, replace the VTEC solenoid (rocker arm oil control solenoid).
- Switch tests (steps 6-12): ignition OFF, unplug the switch, check continuity between switch terminals 1 and 2. No continuity = replace the switch (page 11-324) and go to step 13. Continuity = ignition ON, voltage at the switch terminal 1 to ground. Battery voltage = repair the open to G101 and go to step 13. No battery voltage = voltage at ECM B11 to ground. Battery voltage = repair the open between ECM B11 and the switch. No = go to step 19.
- Steps 13-18: reconnect the switch, ignition ON, reset the ECM/PCM with the HDS, run the idle learn, check for temporary DTCs or DTCs. If P2647 is set, check connections at the switch and ECM, repair, and go to step 1. Other codes = their troubleshooting. If none, check the OBD STATUS for P2647 in the DTCs menu: PASSED = complete. NOT COMPLETED = go to step 16 and recheck. FAILED = go to the step that is cut off in the extraction (probably 19).
- Step 19: update the ECM/PCM or substitute a known-good ECM/PCM, then step 20 checks for temporary DTCs. If the fault is still there, check the connections at the switch and ECM. If the ECM was updated and no code remains, complete. If it was substituted, replace the original ECM/PCM.

## P0600 serial communication link malfunction (both year sets; procedure is in section 22, not PGM-FI)
- Index note: "Refer to the Multiplex Control System" (manual pages 22-189 to 22-191).
- Special tool: MPCS service connector 07WAZ-001010A.
- Mode 1 test (steps 1-9): remove the driver's dashboard lower cover. Check the No. 9 (10 A) fuse in the under-hood fuse/relay box and the No. 10 (7.5 A) fuse in the under-dash fuse/relay box. Ignition ON, set the ceiling light to the middle position, close all doors, connect the tool to the multiplex inspection connector, and watch the key light and ceiling light. They should blink to show Mode 1. Not in Mode 1 = check continuity from terminal 4 of the under-dash fuse/relay box connector J to ground: continuity = replace the under-dash fuse/relay box; none = repair the open in the wire (the page says to repair G301 in that case; verify the exact sentence on the PDF).
- In Mode 1 with DTCs: the lights blink the DTC codes in ascending order. No DTCs = go to the Mode 2 test (page 22-191). DTCs = troubleshoot them in the order given, using the charts. If a control unit is suspected, substitute a known-good unit and recheck; if the DTC is gone, replace the original part.
- Multiplex DTC causes (page 22-190 chart):
  - Multiplex DTC 1 (gauge assembly cannot receive from the multiplex unit): faulty power or ground to the gauge assembly, faulty gauge assembly, faulty under-dash fuse/relay box.
  - DTC 2 (multiplex unit cannot receive from ECM/PCM): faulty power or ground to the ECM/PCM, faulty ECM/PCM, faulty under-dash fuse/relay box.
  - DTC 3 (internal multiplex failure): faulty under-dash fuse/relay box.
  - DTC 5 (gauge cannot receive from ECM/PCM): causes are cut off in the extraction; check the PDF.
  - DTCs 1, 2, 3 with ECM DTC P0600 at the same time: a short to ground on one communication wire, either the YEL wire between ECM E24 or E13 and under-dash box E10, or the WHT/GRN wire between gauge B13 or B11 and under-dash box K10.
  - DTCs 1 and 6 at the same time: an open in the WHT/GRN wire between under-dash box K10 and gauge B13 or B11.
- Not read yet: Mode 2 (page 22-191) and the rest of the DTC charts. Check the PDF before using this section for a repair.

