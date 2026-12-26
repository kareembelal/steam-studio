extends TestRunnerBase
## P2-06: Unit & Deterministic Replay Suite for REDLINE DOCKET.
## Tests: all 191 wrong verdict tuples return concrete disproving evidence_id,
## 3-stamp limit -> LOST, valid solve -> WON, Red-Thread unlocking, Undo hash parity,
## SaveManager atomic save/reload bit-identical hash, and zero SceneTree imports in src/sim/.


func _init() -> void:
	_test_zero_scenetree_imports_in_sim()
	_test_all_191_wrong_verdicts_cite_evidence()
	_test_three_stamp_limit_and_retry()
	_test_red_thread_and_winning_verdict()
	_test_undo_bit_identical_hash()
	_test_atomic_save_reload_hash_parity()
	_test_deck_input_and_telemetry()
	finish_suite("P2-06 run_tests")


func _test_zero_scenetree_imports_in_sim() -> void:
	var sim_files: PackedStringArray = PackedStringArray(
		[
			"res://src/sim/docket_case.gd",
			"res://src/sim/docket_solver.gd",
			"res://src/sim/docket_sim.gd",
		]
	)
	var banned: PackedStringArray = PackedStringArray(
		[
			"extends Node",
			"Node2D",
			"Control",
			"TileMapLayer",
			"SceneTree",
			"Input.",
			"Time.get_ticks",
			"randi(",
			"randf(",
			"randomize(",
		]
	)
	for path: String in sim_files:
		var src: String = FileAccess.get_file_as_string(path)
		assert_true(src.length() > 0, "Sim source readable: " + path)
		var code_lines: PackedStringArray = PackedStringArray()
		for raw_line: String in src.split("\n"):
			var trimmed: String = raw_line.strip_edges()
			if not trimmed.begins_with("#"):
				code_lines.append(trimmed)
		var code_only: String = "\n".join(code_lines)
		for tok: String in banned:
			assert_false(code_only.contains(tok), path + " must not reference " + tok)


func _test_all_191_wrong_verdicts_cite_evidence() -> void:
	var case_data: DocketCase = DocketCase.load_from_json()
	var thieves: Array[String] = case_data.get_domain("thief")
	var accomplices: Array[String] = case_data.get_domain("accomplice")
	var methods: Array[String] = case_data.get_domain("method")
	var coverups: Array[String] = case_data.get_domain("coverup")

	var checked_wrong: int = 0
	var checked_valid: int = 0
	for th: String in thieves:
		for acc: String in accomplices:
			if acc == th:
				continue
			for meth: String in methods:
				for cov: String in coverups:
					var sim: DocketSim = DocketSim.new(case_data, 1978)
					sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "thief", "value": th})
					sim.apply_command(
						{"type": "SET_VERDICT_SLOT", "slot": "accomplice", "value": acc}
					)
					sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "method", "value": meth})
					sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "coverup", "value": cov})
					var res: Dictionary = sim.apply_command({"type": "STAMP_VERDICT"})
					assert_true(bool(res.get("ok", false)), "STAMP_VERDICT executes cleanly")
					if sim.status == "WON":
						checked_valid += 1
						assert_eq(th, "VANCE", "Only VANCE wins as thief")
						assert_eq(acc, "SATO", "Only SATO wins as accomplice")
						assert_eq(meth, "R3_VENT", "Only R3_VENT wins as method")
						assert_eq(cov, "FORGED_BADGE04_R1", "Only FORGED_BADGE04_R1 wins")
					else:
						checked_wrong += 1
						var eid: String = str(sim.last_contradiction.get("evidence_id", ""))
						assert_true(
							eid != "" and case_data.evidence_by_id.has(eid),
							(
								"Wrong tuple (%s,%s,%s,%s) cites real evidence_id"
								% [th, acc, meth, cov]
							)
						)
						assert_eq(sim.stamps_remaining, 2, "Wrong stamp decrements stamps 3 -> 2")

	assert_eq(checked_valid, 1, "Exactly 1 valid tuple won in DocketSim")
	assert_eq(checked_wrong, 191, "All 191 wrong tuples disproved with specific evidence_id")


func _test_three_stamp_limit_and_retry() -> void:
	var sim: DocketSim = DocketSim.new(null, 2026)
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "thief", "value": "KRAMER"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "accomplice", "value": "BRENNER"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "method", "value": "PRE_BLACKOUT_THEFT"})
	sim.apply_command(
		{"type": "SET_VERDICT_SLOT", "slot": "coverup", "value": "GENUINE_BADGE04_ENTRY"}
	)
	sim.apply_command({"type": "STAMP_VERDICT"})
	assert_eq(sim.stamps_remaining, 2, "1st wrong stamp leaves 2")
	assert_eq(sim.status, "ACTIVE", "Still ACTIVE after 1st wrong stamp")
	sim.apply_command({"type": "STAMP_VERDICT"})
	assert_eq(sim.stamps_remaining, 1, "2nd wrong stamp leaves 1")
	sim.apply_command({"type": "STAMP_VERDICT"})
	assert_eq(sim.stamps_remaining, 0, "3rd wrong stamp hits 0")
	assert_eq(sim.status, "LOST", "0 stamps transitions status to LOST (Case Dismissed)")

	# Locked while LOST
	var blocked: Dictionary = sim.apply_command({"type": "STAMP_VERDICT"})
	assert_false(bool(blocked.get("ok", true)), "Cannot stamp while Case Dismissed")

	# Retry cleanly restores 3 stamps & ACTIVE
	var retry_res: Dictionary = sim.apply_command({"type": "RETRY_CASE", "keep_threads": true})
	assert_true(bool(retry_res.get("ok", false)), "RETRY_CASE succeeds")
	assert_eq(sim.status, "ACTIVE", "Status restored to ACTIVE on retry")
	assert_eq(sim.stamps_remaining, 3, "Stamps restored to 3 on retry")


func _test_red_thread_and_winning_verdict() -> void:
	var sim: DocketSim = DocketSim.new(null, 1978)
	var pin_res: Dictionary = sim.apply_command(
		{"type": "PIN_THREAD", "a": "L-KEY-8", "b": "L-PWR-2"}
	)
	assert_true(bool(pin_res.get("ok", false)), "PIN_THREAD succeeds")
	assert_true(
		sim.unlocked_facts.has("FACT_FORGED_LOG"),
		"Pinning L-KEY-8 <-> L-PWR-2 unlocks FACT_FORGED_LOG"
	)

	sim.apply_command({"type": "PIN_THREAD", "a": "L-KEY-5", "b": "T-01"})
	assert_true(
		sim.unlocked_facts.has("FACT_SATO_SABOTAGE"),
		"Pinning L-KEY-5 <-> T-01 unlocks FACT_SATO_SABOTAGE"
	)

	sim.apply_command({"type": "UNPIN_THREAD", "a": "L-KEY-5", "b": "T-01"})
	assert_false(
		sim.unlocked_facts.has("FACT_SATO_SABOTAGE"), "Unpinning recomputes unlocked_facts cleanly"
	)

	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "thief", "value": "VANCE"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "accomplice", "value": "SATO"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "method", "value": "R3_VENT"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "coverup", "value": "FORGED_BADGE04_R1"})
	sim.apply_command({"type": "SET_CITATION", "slot": "thief", "evidence_id": "L-KEY-3"})
	sim.apply_command({"type": "SET_CITATION", "slot": "accomplice", "evidence_id": "T-01"})
	sim.apply_command({"type": "SET_CITATION", "slot": "method", "evidence_id": "BP-R3R4"})
	sim.apply_command({"type": "SET_CITATION", "slot": "coverup", "evidence_id": "L-KEY-8"})
	var win_res: Dictionary = sim.apply_command({"type": "STAMP_VERDICT"})
	assert_true(bool(win_res.get("ok", false)), "Winning STAMP_VERDICT succeeds")
	assert_eq(sim.status, "WON", "Valid indictment sets status == WON")


func _test_undo_bit_identical_hash() -> void:
	var sim: DocketSim = DocketSim.new(null, 8888)
	var h0: String = sim.compute_state_hash()
	sim.apply_command({"type": "SCRUB_TIME", "minute": 15})
	var h1: String = sim.compute_state_hash()
	assert_ne(h1, h0, "SCRUB_TIME updates state hash")

	sim.apply_command({"type": "PIN_THREAD", "a": "L-KEY-8", "b": "T-03"})
	var h2: String = sim.compute_state_hash()
	assert_ne(h2, h1, "PIN_THREAD updates state hash")

	sim.apply_command(
		{"type": "PLACE_HYPO_PAWN", "suspect_id": "VANCE", "room_id": "R4", "minute": 15}
	)
	var h3: String = sim.compute_state_hash()
	assert_ne(h3, h2, "PLACE_HYPO_PAWN updates state hash")

	sim.apply_command({"type": "UNDO"})
	assert_eq(sim.compute_state_hash(), h2, "Undo #1 restores exact hash h2")
	sim.apply_command({"type": "UNDO"})
	assert_eq(sim.compute_state_hash(), h1, "Undo #2 restores exact hash h1")
	sim.apply_command({"type": "UNDO"})
	assert_eq(sim.compute_state_hash(), h0, "Undo #3 restores exact initial hash h0")


func _test_atomic_save_reload_hash_parity() -> void:
	var slot_id: int = 77
	SaveManager.delete_save(DocketSim.PROTO_ID_CONST, slot_id)
	var sim_a: DocketSim = DocketSim.new(null, 4242)
	sim_a.apply_command({"type": "SCRUB_TIME", "minute": 15})
	sim_a.apply_command({"type": "INSPECT_EVIDENCE", "evidence_id": "L-KEY-8", "jump_time": true})
	sim_a.apply_command({"type": "PIN_THREAD", "a": "L-KEY-8", "b": "L-PWR-2"})
	sim_a.apply_command(
		{"type": "PLACE_HYPO_PAWN", "suspect_id": "VANCE", "room_id": "R4", "minute": 15}
	)
	sim_a.apply_command({"type": "SET_VERDICT_SLOT", "slot": "thief", "value": "VANCE"})
	sim_a.apply_command({"type": "SET_CITATION", "slot": "thief", "evidence_id": "L-KEY-3"})
	var hash_before: String = sim_a.compute_state_hash()

	var save_res: Dictionary = SaveManager.save_sim(sim_a, slot_id)
	assert_true(bool(save_res.get("ok", false)), "Atomic SaveManager.save_sim succeeds")

	var sim_b: DocketSim = DocketSim.new(null, 9999)
	var loaded: bool = SaveManager.load_into_sim(sim_b, slot_id)
	assert_true(loaded, "SaveManager.load_into_sim succeeds")
	assert_eq(
		sim_b.compute_state_hash(),
		hash_before,
		"Reloaded DocketSim matches bit-identical SHA-256 state hash"
	)
	assert_eq(sim_b.pinned_threads.size(), 1, "Pinned threads preserved across save/reload")
	assert_eq(sim_b.unlocked_facts, ["FACT_FORGED_LOG"], "Unlocked facts preserved")
	assert_eq(str(sim_b.verdict_draft.get("thief", "")), "VANCE", "Verdict draft preserved")

	# Verify save payload stays strictly under 8 KB budget
	var save_bytes: PackedByteArray = FileAccess.get_file_as_bytes(
		SaveManager.get_save_path(DocketSim.PROTO_ID_CONST, slot_id)
	)
	assert_lt(float(save_bytes.size()), 8192.0, "Atomic save file stays < 8 KB")
	SaveManager.delete_save(DocketSim.PROTO_ID_CONST, slot_id)


func _test_deck_input_and_telemetry() -> void:
	var kev: InputEventKey = InputEventKey.new()
	kev.pressed = true
	kev.keycode = KEY_R
	assert_eq(
		DeckInputMap.decode_input_action(kev),
		"TOGGLE_PIN_MODE",
		"Keyboard R triggers Red-Thread pin toggle"
	)
	var jev: InputEventJoypadButton = InputEventJoypadButton.new()
	jev.pressed = true
	jev.button_index = JOY_BUTTON_DPAD_RIGHT
	assert_eq(
		DeckInputMap.decode_input_action(jev),
		"SCRUB_NEXT",
		"Steam Deck D-pad Right steps timeline +1m"
	)
	var tel: TelemetryLogger = TelemetryLogger.new()
	tel.start_session(DocketSim.PROTO_ID_CONST, "T-99", 2, "async")
	tel.record_frame_delta(0.008)
	tel.record_action("pin_thread", {"a": "L-KEY-8", "b": "L-PWR-2"})
	tel.set_outcome("WIN")
	assert_eq(
		tel.get_log_filename(),
		"playtest_redline_docket_T-99.json",
		"Telemetry filename matches playtest_redline_docket_<tester_id>.json"
	)
	var fl: Dictionary = tel.flush_to_disk()
	assert_true(bool(fl.get("ok", false)), "TelemetryLogger flushes locally cleanly")
	assert_true(tel.get_last_json_string().contains("redline_docket"), "Web telemetry JSON valid")
	var abs_p: String = ProjectSettings.globalize_path(tel.get_log_path())
	if FileAccess.file_exists(tel.get_log_path()):
		DirAccess.remove_absolute(abs_p)
