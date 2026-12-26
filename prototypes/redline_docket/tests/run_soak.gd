extends TestRunnerBase
## P2-06: 2,000-Command Deterministic Fuzz Soak for REDLINE DOCKET.
## Proves: 0 crashes, 0 softlocks, 0 orphaned threads, valid Save/Reload hashes,
## and guaranteed solvability even after arbitrary fuzzed investigation sequences.


func _init() -> void:
	var fuzz_cmds: int = 2000
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fuzz_cmds="):
			fuzz_cmds = maxi(100, int(arg.substr("--fuzz_cmds=".length())))

	var case_data: DocketCase = DocketCase.load_from_json()
	var sim: DocketSim = DocketSim.new(case_data, 197800)
	var fuzz_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	fuzz_rng.seed = 19782026

	var ev_count: int = case_data.evidence_items.size()
	var suspect_ids: Array[String] = case_data.get_domain("thief")
	var room_ids: Array[String] = ["R1", "R2", "R3", "R4", "R5", "STREET"]
	var slots: Array[String] = DocketSim.VERDICT_SLOTS
	var save_slot: int = 88
	SaveManager.delete_save(DocketSim.PROTO_ID_CONST, save_slot)

	var save_checks: int = 0
	for i: int in range(fuzz_cmds):
		var roll: int = fuzz_rng.randi_range(0, 99)
		if sim.status != "ACTIVE" and roll < 70:
			sim.apply_command({"type": "RETRY_CASE", "keep_threads": roll < 35})
		elif roll < 22:
			sim.apply_command({"type": "SCRUB_TIME", "minute": fuzz_rng.randi_range(0, 30)})
		elif roll < 38:
			var a: int = fuzz_rng.randi_range(0, ev_count - 1)
			var b: int = fuzz_rng.randi_range(0, ev_count - 1)
			sim.apply_command({"type": "PIN_THREAD", "idx_a": a, "idx_b": b})
		elif roll < 48 and not sim.pinned_threads.is_empty():
			var idx: int = fuzz_rng.randi_range(0, sim.pinned_threads.size() - 1)
			var pair: Vector2i = sim.pinned_threads[idx]
			sim.apply_command({"type": "UNPIN_THREAD", "idx_a": pair.x, "idx_b": pair.y})
		elif roll < 58:
			var sid: String = suspect_ids[fuzz_rng.randi_range(0, suspect_ids.size() - 1)]
			var rid: String = room_ids[fuzz_rng.randi_range(0, room_ids.size() - 1)]
			(
				sim
				. apply_command(
					{
						"type": "PLACE_HYPO_PAWN",
						"suspect_id": sid,
						"room_id": rid,
						"minute": fuzz_rng.randi_range(0, 30),
					}
				)
			)
		elif roll < 64:
			var sid2: String = suspect_ids[fuzz_rng.randi_range(0, suspect_ids.size() - 1)]
			sim.apply_command({"type": "CLEAR_HYPO_PAWN", "suspect_id": sid2})
		elif roll < 76:
			var slot: String = slots[fuzz_rng.randi_range(0, slots.size() - 1)]
			var dom: Array[String] = case_data.get_domain(slot)
			var val: String = dom[fuzz_rng.randi_range(0, dom.size() - 1)]
			sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": slot, "value": val})
		elif roll < 82:
			var c_slot: String = slots[fuzz_rng.randi_range(0, slots.size() - 1)]
			var c_ev: String = case_data.get_evidence_id_by_index(
				fuzz_rng.randi_range(0, ev_count - 1)
			)
			sim.apply_command({"type": "SET_CITATION", "slot": c_slot, "evidence_id": c_ev})
		elif roll < 87:
			var eid: String = case_data.get_evidence_id_by_index(
				fuzz_rng.randi_range(0, ev_count - 1)
			)
			sim.apply_command(
				{"type": "INSPECT_EVIDENCE", "evidence_id": eid, "jump_time": roll % 2 == 0}
			)
		elif roll < 92:
			sim.apply_command({"type": "UNDO"})
		elif roll < 96:
			sim.apply_command({"type": "REQUEST_HINT"})
		else:
			sim.apply_command({"type": "STAMP_VERDICT"})

		# Invariants after every command: no orphaned threads, valid bounds, finite undo stack
		assert_true(
			sim.current_minute >= 0 and sim.current_minute <= 30, "Minute in [0..30] at step %d" % i
		)
		assert_true(
			sim.stamps_remaining >= 0 and sim.stamps_remaining <= 3,
			"Stamps in [0..3] at step %d" % i
		)
		assert_true(
			sim.undo_stack.size() <= BaseSim.MAX_UNDO_STACK, "Undo stack bounded at step %d" % i
		)
		for p: Vector2i in sim.pinned_threads:
			assert_true(
				p.x >= 0 and p.y >= 0 and p.x < ev_count and p.y < ev_count and p.x < p.y,
				"No orphaned/degenerate thread at step %d" % i
			)

		# Periodic atomic save/reload bit-identical SHA-256 verification
		if i > 0 and i % 400 == 0:
			var pre_hash: String = sim.compute_state_hash()
			var sv: Dictionary = SaveManager.save_sim(sim, save_slot)
			assert_true(bool(sv.get("ok", false)), "Soak save succeeds at step %d" % i)
			var clone: DocketSim = DocketSim.new(case_data, 1)
			assert_true(
				SaveManager.load_into_sim(clone, save_slot), "Soak reload succeeds at step %d" % i
			)
			assert_eq(
				clone.compute_state_hash(),
				pre_hash,
				"Soak save/reload SHA-256 identical at step %d" % i
			)
			save_checks += 1

	# Prove zero softlocks: after 2,000 random commands, player can ALWAYS solve cleanly!
	if sim.status != "ACTIVE":
		sim.apply_command({"type": "RETRY_CASE", "keep_threads": true})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "thief", "value": "VANCE"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "accomplice", "value": "SATO"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "method", "value": "R3_VENT"})
	sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": "coverup", "value": "FORGED_BADGE04_R1"})
	var solve_res: Dictionary = sim.apply_command({"type": "STAMP_VERDICT"})
	assert_true(bool(solve_res.get("ok", false)), "Post-soak winning stamp succeeds")
	assert_eq(sim.status, "WON", "Post-soak case resolves to WON (0 softlocks)")
	assert_ge(float(save_checks), 4.0, "Executed >= 4 periodic save/reload hash checks")

	SaveManager.delete_save(DocketSim.PROTO_ID_CONST, save_slot)
	finish_suite("P2-06 run_soak (%d cmds)" % fuzz_cmds)
