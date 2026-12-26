extends TestRunnerBase
## P2-06: Formal 192-state CSP Solvability Verifier for REDLINE DOCKET.
## Proves: 1/192 uniqueness, C-02 T-01 Breaker B-4 live-alarm & 15m auto-reclose,
## singleton occupancy (zero co-occupancy), static 11:30 inspection markers, and >=2 clues/slot.


func _init() -> void:
	var case_name: String = "case_00_blackout"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--case="):
			case_name = arg.substr("--case=".length()).strip_edges()

	var path: String = "res://data/%s.json" % case_name
	var case_data: DocketCase = DocketCase.load_from_json(path)
	assert_true(case_data.is_valid_loaded(), "Case JSON loaded cleanly: " + path)

	var report: Dictionary = DocketSolver.verify_case_integrity(case_data)
	var errors: Array = report.get("errors", []) as Array
	for err: Variant in errors:
		printerr("  [INTEGRITY ERROR] " + str(err))
	assert_true(bool(report.get("ok", false)), "DocketSolver.verify_case_integrity passes 100%")

	var csp: Dictionary = report.get("csp", {}) as Dictionary
	assert_eq(int(csp.get("total_candidates", 0)), 192, "Exhaustively evaluates all 192 states")

	var valids: Array = csp.get("valid_assignments", []) as Array
	assert_eq(valids.size(), 1, "Strictly 1 unique valid verdict assignment (1/192)")
	if valids.size() == 1:
		var sol: Dictionary = valids[0] as Dictionary
		assert_eq(str(sol.get("thief", "")), "VANCE", "Unique thief == VANCE")
		assert_eq(str(sol.get("accomplice", "")), "SATO", "Unique accomplice == SATO")
		assert_eq(str(sol.get("method", "")), "R3_VENT", "Unique method == R3_VENT")
		assert_eq(
			str(sol.get("coverup", "")), "FORGED_BADGE04_R1", "Unique coverup == FORGED_BADGE04_R1"
		)

	assert_eq(int(csp.get("wrong_count", 0)), 191, "Exactly 191 invalid tuples detected")
	assert_eq(
		int(csp.get("missing_disproof_count", -1)),
		0,
		"All 191 wrong tuples return a grounded disproving evidence_id"
	)

	# Explicit C-02 & singleton room occupancy checks
	var t01: Dictionary = case_data.get_evidence("T-01")
	assert_true(bool(t01.get("feeds_r4_power", false)), "T-01 feeds R4 power")
	assert_true(bool(t01.get("feeds_r4_card_reader", false)), "T-01 feeds R4 card reader")
	assert_true(
		bool(t01.get("feeds_r4_safe_live_alarm", false)),
		"C-02: T-01 declares Breaker B-4 feeds R4 Safe Weight-Plate Live Alarm"
	)
	assert_eq(int(t01.get("auto_reclose_minutes", 0)), 15, "T-01 declares 15m auto-reclose")

	assert_eq(
		case_data.get_room_occupants_at("R5", 10),
		["SATO"],
		"Singleton occupancy: SATO uniquely alone in R5 at 11:10 throw"
	)
	assert_eq(
		case_data.get_room_occupants_at("R1", 15),
		["SATO"],
		"Singleton occupancy: SATO uniquely alone in R1 at 11:15 forgery"
	)
	assert_eq(
		case_data.get_room_occupants_at("R3", 15),
		["VANCE"],
		"Singleton occupancy: VANCE uniquely alone in R3 during blackout"
	)
	assert_eq(
		case_data.get_room_occupants_at("R5", 25).size(),
		0,
		"R5 empty at 11:25 (15m auto-reclose needs zero phantom person)"
	)
	assert_true(
		case_data.get_room_occupants_at("STREET", 4).has("KRAMER"),
		"KRAMER exits R1 -> STREET at 11:04 before 11:05 safe weight ping"
	)
	assert_eq(
		case_data.get_safe_status_at(5),
		"PRESENT_420G",
		"Safe Weight-Plate Ping PRESENT (420g) at 11:05 eliminates pre-11:02 theft"
	)
	assert_false(case_data.is_room_powered_at("R4", 15), "R4 unpowered during 11:10-11:25 blackout")
	assert_true(
		case_data.is_room_powered_at("R4", 25), "R4 restored at 11:25 via 15m thermal auto-reclose"
	)

	# Verify >= 2 independent corroborating clues per verdict slot
	for slot: String in ["thief", "accomplice", "method", "coverup"]:
		var clues: Array = case_data.slot_corroboration.get(slot, []) as Array
		assert_ge(
			float(clues.size()), 2.0, "Slot '%s' has >= 2 independent corroborating clues" % slot
		)

	finish_suite("P2-06 verify_case_solvability (" + case_name + ")")
