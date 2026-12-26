class_name DocketSolver
extends RefCounted
## Formal exhaustive 192-state CSP Solvability Verifier and Contradiction Engine.
## Derives every deduction constraint strictly from grounded Case 00 evidence predicates.
## Zero Node, SceneTree, Input, or rendering dependencies.


static func evaluate_verdict(
	case_data: DocketCase, thief: String, accomplice: String, method: String, coverup: String
) -> Dictionary:
	var contradictions: Array[Dictionary] = []

	var method_err: Dictionary = _check_method_constraint(case_data, method)
	if not method_err.is_empty():
		contradictions.append(method_err)

	var coverup_err: Dictionary = _check_coverup_constraint(case_data, coverup)
	if not coverup_err.is_empty():
		contradictions.append(coverup_err)

	var thief_err: Dictionary = _check_thief_constraint(case_data, thief)
	if not thief_err.is_empty():
		contradictions.append(thief_err)

	var acc_err: Dictionary = _check_accomplice_constraint(case_data, accomplice, thief)
	if not acc_err.is_empty():
		contradictions.append(acc_err)

	if contradictions.is_empty():
		return {
			"valid": true,
			"failed_slot": "",
			"disproving_evidence_id": "",
			"reason_key": "RD_VERDICT_VALID",
			"focus_minute": 15,
			"all_contradictions": [],
		}

	var primary: Dictionary = contradictions[0]
	return {
		"valid": false,
		"failed_slot": str(primary.get("slot", "")),
		"disproving_evidence_id": str(primary.get("evidence_id", "")),
		"reason_key": str(primary.get("reason_key", "")),
		"focus_minute": int(primary.get("focus_minute", 15)),
		"all_contradictions": contradictions,
	}


static func evaluate_all_candidates(case_data: DocketCase) -> Dictionary:
	var thieves: Array[String] = case_data.get_domain("thief")
	var accomplices: Array[String] = case_data.get_domain("accomplice")
	var methods: Array[String] = case_data.get_domain("method")
	var coverups: Array[String] = case_data.get_domain("coverup")

	var valid_assignments: Array[Dictionary] = []
	var wrong_results: Array[Dictionary] = []
	var total_candidates: int = 0
	var missing_disproof_count: int = 0

	for th: String in thieves:
		for acc: String in accomplices:
			# Distinct thief & accomplice => 4 x 3 x 4 x 4 = 192 candidate states
			if acc == th:
				continue
			for meth: String in methods:
				for cov: String in coverups:
					total_candidates += 1
					var res: Dictionary = evaluate_verdict(case_data, th, acc, meth, cov)
					var entry: Dictionary = {
						"thief": th,
						"accomplice": acc,
						"method": meth,
						"coverup": cov,
						"result": res,
					}
					if bool(res.get("valid", false)):
						valid_assignments.append(entry)
					else:
						var eid: String = str(res.get("disproving_evidence_id", ""))
						if eid == "" or not case_data.evidence_by_id.has(eid):
							missing_disproof_count += 1
						wrong_results.append(entry)

	return {
		"total_candidates": total_candidates,
		"valid_assignments": valid_assignments,
		"wrong_count": wrong_results.size(),
		"missing_disproof_count": missing_disproof_count,
		"wrong_results": wrong_results,
	}


static func verify_case_integrity(case_data: DocketCase) -> Dictionary:
	var errors: Array[String] = []
	if not case_data.is_valid_loaded():
		errors.append("Case JSON failed to load")
		return {"ok": false, "errors": errors, "csp": {}}

	var csp: Dictionary = evaluate_all_candidates(case_data)
	if int(csp.get("total_candidates", 0)) != 192:
		errors.append("Expected 192 CSP states, got %d" % int(csp.get("total_candidates", 0)))

	var valids: Array = csp.get("valid_assignments", []) as Array
	if valids.size() != 1:
		errors.append("Expected strictly 1 unique solution, got %d" % valids.size())
	else:
		var sol: Dictionary = valids[0] as Dictionary
		if (
			str(sol.get("thief", "")) != "VANCE"
			or str(sol.get("accomplice", "")) != "SATO"
			or str(sol.get("method", "")) != "R3_VENT"
			or str(sol.get("coverup", "")) != "FORGED_BADGE04_R1"
		):
			errors.append("Unique solution mismatch: %s" % str(sol))

	if int(csp.get("missing_disproof_count", 0)) != 0:
		errors.append("Some wrong tuples lacked a valid disproving evidence_id")

	# Singleton occupancy proofs (zero co-occupancy at any crime event)
	if case_data.get_room_occupants_at("R5", 10) != ["SATO"]:
		errors.append("R5 at 11:10 must contain singleton [SATO]")
	for m: int in range(13, 19):
		if case_data.get_room_occupants_at("R1", m) != ["SATO"]:
			errors.append("R1 at 11:%02d must contain singleton [SATO]" % m)
	for m: int in range(6, 26):
		if case_data.get_room_occupants_at("R3", m) != ["VANCE"]:
			errors.append("R3 at 11:%02d must contain singleton [VANCE]" % m)
	if case_data.get_room_occupants_at("R5", 25).size() != 0:
		errors.append("R5 at 11:25 must be empty (auto-reclose requires 0 phantom occupant)")
	for m: int in range(4, 31):
		if not case_data.get_room_occupants_at("STREET", m).has("KRAMER"):
			errors.append("KRAMER must be off-site STREET at 11:%02d" % m)

	# C-02 verification: T-01 explicitly states B-4 feeds R4 Power, Card Reader,
	# AND Safe Weight-Plate Live Alarm + exact 15m thermal auto-reclose (<= 32 words)
	var t01: Dictionary = case_data.get_evidence("T-01")
	if t01.is_empty():
		errors.append("Missing T-01 telex")
	else:
		if not bool(t01.get("feeds_r4_power", false)):
			errors.append("T-01 must set feeds_r4_power=true")
		if not bool(t01.get("feeds_r4_card_reader", false)):
			errors.append("T-01 must set feeds_r4_card_reader=true")
		if not bool(t01.get("feeds_r4_safe_live_alarm", false)):
			errors.append("C-02 FAIL: T-01 must set feeds_r4_safe_live_alarm=true")
		if int(t01.get("auto_reclose_minutes", 0)) != 15:
			errors.append("T-01 must declare auto_reclose_minutes=15")
		var t01_raw: String = str(t01.get("raw_text_en", ""))
		var low_t01: String = t01_raw.to_lower()
		if low_t01.find("weight-plate live alarm") == -1:
			errors.append("C-02 FAIL: T-01 text must state Safe Weight-Plate Live Alarm")
		if low_t01.find("15m thermal auto-reclose") == -1:
			errors.append("T-01 text must state 15m thermal auto-reclose")
		var word_count: int = _count_words(t01_raw)
		if word_count > 32:
			errors.append("T-01 exceeds 32-word limit (%d words)" % word_count)

	# Verify static-only 11:30 crime scene inspection markers (zero 11:15 vent sensor!)
	for ev: Dictionary in case_data.evidence_items:
		if str(ev.get("predicate", "")) == "SCENE_INSPECTION_1130":
			if not bool(ev.get("static_only", false)) or int(ev.get("minute", 0)) != 30:
				errors.append(
					"Inspection marker %s must be static_only at 11:30" % str(ev.get("id"))
				)

	# Verify >= 2 independent corroborating clues per verdict slot
	for slot: String in ["thief", "accomplice", "method", "coverup"]:
		var raw_clues: Variant = case_data.slot_corroboration.get(slot, [])
		if typeof(raw_clues) != TYPE_ARRAY or (raw_clues as Array).size() < 2:
			errors.append("Slot '%s' requires >= 2 independent corroborating clues" % slot)
		else:
			var unique_clues: Dictionary = {}
			for cid: Variant in raw_clues as Array:
				var eid: String = str(cid)
				if not case_data.evidence_by_id.has(eid):
					errors.append("Slot '%s' cites unknown evidence_id '%s'" % [slot, eid])
				unique_clues[eid] = true
			if unique_clues.size() < 2:
				errors.append("Slot '%s' must have >= 2 distinct evidence IDs" % slot)

	return {"ok": errors.is_empty(), "errors": errors, "csp": csp}


static func _check_method_constraint(case_data: DocketCase, method: String) -> Dictionary:
	if method == "":
		return _make_err("method", "BP-R3R4", "RD_ERR_SLOT_EMPTY", 30)
	if method == "PRE_BLACKOUT_THEFT":
		var ping_ev: Dictionary = case_data.get_evidence("L-PWR-1")
		if int(ping_ev.get("grams", 0)) > 0:
			return _make_err("method", "L-PWR-1", "RD_CONTRA_METHOD_PREBLACKOUT", 5)
	elif method == "VAULT_DOOR_KEYCARD":
		var reed_ev: Dictionary = case_data.get_evidence("L-PWR-4")
		if bool(reed_ev.get("sealed", false)):
			return _make_err("method", "L-PWR-4", "RD_CONTRA_METHOD_DOOR_SEALED", 25)
	elif method == "VAULT_DOOR_MAGLOCK_FAIL":
		var t01: Dictionary = case_data.get_evidence("T-01")
		if bool(t01.get("mag_lock_fail_secure", false)):
			return _make_err("method", "T-01", "RD_CONTRA_METHOD_MAGLOCK", 15)
	elif method == "R3_VENT":
		var insp: Dictionary = case_data.get_evidence("BP-R3R4")
		var reed: Dictionary = case_data.get_evidence("L-PWR-4")
		if not insp.is_empty() and bool(reed.get("sealed", false)):
			return {}
		return _make_err("method", "BP-R3R4", "RD_CONTRA_METHOD_GENERIC", 30)
	return _make_err("method", "BP-R3R4", "RD_CONTRA_METHOD_GENERIC", 30)


static func _check_coverup_constraint(case_data: DocketCase, coverup: String) -> Dictionary:
	if coverup == "":
		return _make_err("coverup", "L-KEY-8", "RD_ERR_SLOT_EMPTY", 15)
	if coverup == "GENUINE_BADGE04_ENTRY":
		# R4 Card Reader was powered off 11:10-11:25 by Breaker B-4
		if not case_data.is_room_powered_at("R4", 15):
			return _make_err("coverup", "L-PWR-2", "RD_CONTRA_COVER_GENUINE", 15)
	elif coverup == "B4_MANUAL_RESTORE_BY_GUARD":
		var t01: Dictionary = case_data.get_evidence("T-01")
		if int(t01.get("auto_reclose_minutes", 0)) == 15:
			return _make_err("coverup", "L-PWR-3", "RD_CONTRA_COVER_AUTORECLOSE", 25)
	elif coverup == "NO_COVERUP_SENSOR_GLITCH":
		var bp_r1: Dictionary = case_data.get_evidence("BP-R1")
		if not bp_r1.is_empty():
			return _make_err("coverup", "BP-R1", "RD_CONTRA_COVER_GLITCH", 30)
	elif coverup == "FORGED_BADGE04_R1":
		var forged_ev: Dictionary = case_data.get_evidence("L-KEY-8")
		var splice_ev: Dictionary = case_data.get_evidence("BP-R1")
		if bool(forged_ev.get("is_forged", false)) and not splice_ev.is_empty():
			return {}
		return _make_err("coverup", "L-KEY-8", "RD_CONTRA_COVER_GENERIC", 15)
	return _make_err("coverup", "L-KEY-8", "RD_CONTRA_COVER_GENERIC", 15)


static func _check_thief_constraint(case_data: DocketCase, thief: String) -> Dictionary:
	if thief == "":
		return _make_err("thief", "L-KEY-3", "RD_ERR_SLOT_EMPTY", 15)
	var b_start: int = int(case_data.blackout_window.get("start_minute", 10))
	var b_end: int = int(case_data.blackout_window.get("end_minute", 25))
	var vent_ev: Dictionary = case_data.get_evidence("BP-R3R4")
	var vent_source_room: String = str(vent_ev.get("room_id", "R3"))

	var was_in_source: bool = false
	for m: int in range(b_start, b_end):
		if case_data.get_suspect_room_at(thief, m) == vent_source_room:
			was_in_source = true
			break
	if was_in_source:
		return {}

	# Identify the concrete grounded alibi evidence that clears this suspect as thief
	var room_at_15: String = case_data.get_suspect_room_at(thief, 15)
	if room_at_15 == "STREET":
		return _make_err("thief", "L-KEY-2", "RD_CONTRA_THIEF_KRAMER", 4)
	if room_at_15 == "R2" and case_data.is_phone_active_at(15):
		return _make_err("thief", "T-03", "RD_CONTRA_THIEF_BRENNER", 15)
	if room_at_15 == "R1":
		return _make_err("thief", "L-KEY-6", "RD_CONTRA_THIEF_SATO", 13)
	return _make_err("thief", "L-KEY-3", "RD_CONTRA_THIEF_GENERIC", 15)


static func _check_accomplice_constraint(
	case_data: DocketCase, accomplice: String, thief: String
) -> Dictionary:
	if accomplice == "":
		return _make_err("accomplice", "L-KEY-5", "RD_ERR_SLOT_EMPTY", 10)
	if accomplice == thief:
		return _make_err("accomplice", "L-KEY-5", "RD_CONTRA_ACC_SAME_PERSON", 10)

	var b_start: int = int(case_data.blackout_window.get("start_minute", 10))
	var splice_ev: Dictionary = case_data.get_evidence("BP-R1")
	var splice_min: int = int(splice_ev.get("splice_minute", 15))
	var t01: Dictionary = case_data.get_evidence("T-01")
	var tool_holder: String = str(t01.get("suspect_id", ""))

	var in_r5_at_throw: bool = case_data.get_suspect_room_at(accomplice, b_start) == "R5"
	var in_r1_at_splice: bool = case_data.get_suspect_room_at(accomplice, splice_min) == "R1"
	var drew_tool: bool = accomplice == tool_holder

	if in_r5_at_throw and in_r1_at_splice and drew_tool:
		return {}

	var room_at_10: String = case_data.get_suspect_room_at(accomplice, b_start)
	if room_at_10 == "STREET":
		return _make_err("accomplice", "L-KEY-2", "RD_CONTRA_ACC_KRAMER", 4)
	if room_at_10 == "R2":
		return _make_err("accomplice", "T-03", "RD_CONTRA_ACC_BRENNER", 14)
	if room_at_10 == "R3":
		return _make_err("accomplice", "L-KEY-3", "RD_CONTRA_ACC_VANCE", 10)
	return _make_err("accomplice", "T-01", "RD_CONTRA_ACC_GENERIC", 10)


static func _make_err(
	slot: String, evidence_id: String, reason_key: String, focus_minute: int
) -> Dictionary:
	return {
		"slot": slot,
		"evidence_id": evidence_id,
		"reason_key": reason_key,
		"focus_minute": focus_minute,
	}


static func _count_words(text: String) -> int:
	var rx: RegEx = RegEx.new()
	rx.compile("[A-Za-z0-9'#\\-]+")
	return rx.search_all(text).size()
