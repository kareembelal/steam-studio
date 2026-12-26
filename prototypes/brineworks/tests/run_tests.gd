extends TestRunnerBase
## P1-07 Headless Unit, C-01 Carryover, Mass-Conservation, Undo & Save-Reload Suite.


func _initialize() -> void:
	print("=== BRINEWORKS Headless Unit & C-01 Suite ===")
	_test_island_starter_layout()
	_test_dredger_floats_in_tide()
	_test_bittern_corrosion_two_cycles()
	_test_blueprint_and_relocate_required_c01()
	_test_relocate_conservation_and_undo()
	_test_relocate_one_tile_snap_and_stubs()
	_test_mid_tide_save_reload_hash()
	finish_suite("brineworks_unit_tests")


func _test_island_starter_layout() -> void:
	var sim: BrineSim = BrineSim.new(101)
	assert_true(sim.load_default_island(), "Default Tidegate Shoal JSON loads cleanly")
	assert_eq(sim.state.grid_size, Vector2i(16, 16), "Island grid is 16x16")
	var still_on_shoal: bool = false
	var evap_on_shoal: bool = false
	var dredger_amphib: bool = false
	var dome_on_high: bool = false
	var gate_on_high: bool = false
	for mid: int in sim.state.get_sorted_machine_ids():
		var m: Dictionary = sim.state.machines[mid]
		var elev: int = sim.state.get_elev(m["pos"] as Vector2i)
		match int(m["kind"]):
			BrineTypes.MachineKind.STILL:
				still_on_shoal = elev == BrineTypes.TileElev.SHOAL
			BrineTypes.MachineKind.EVAPORATOR:
				evap_on_shoal = elev == BrineTypes.TileElev.SHOAL
			BrineTypes.MachineKind.DREDGER:
				dredger_amphib = bool(m["amphibious"])
			BrineTypes.MachineKind.DOME:
				dome_on_high = elev == BrineTypes.TileElev.HIGH
			BrineTypes.MachineKind.FLOODGATE:
				gate_on_high = elev == BrineTypes.TileElev.HIGH
	assert_true(still_on_shoal, "Starter Still sits on elev=1 (SHOAL)")
	assert_true(evap_on_shoal, "Starter Evaporator sits on elev=1 (SHOAL)")
	assert_true(dredger_amphib, "Starter Silt Dredger is amphibious")
	assert_true(dome_on_high, "Colony Dome sits on elev=2 (HIGH)")
	assert_true(gate_on_high, "Floodgate Beacon sits on elev=2 (HIGH)")


func _test_dredger_floats_in_tide() -> void:
	var sim: BrineSim = BrineSim.new(202)
	sim.load_default_island()
	# Fast-forward to Cycle 6 (Spring Tide start = tick 900)
	while sim.state.cycle < BrineTypes.SPRING_TIDE_START:
		sim.step_tick()
	# Run 1 tick into Cycle 6 so flood flags update
	sim.step_tick()
	assert_eq(sim.state.tide_level, 1, "Cycle 6 activates Spring Tide (tide_level=1)")

	var still_m: Dictionary = sim.state.machines[4]
	var evap_m: Dictionary = sim.state.machines[5]
	var dredger_m: Dictionary = sim.state.machines[6]
	assert_true(bool(still_m["flooded"]), "Starter Still on SHOAL floods during Spring Tide")
	assert_true(bool(evap_m["flooded"]), "Starter Evaporator on SHOAL floods during Spring Tide")
	assert_false(bool(dredger_m["flooded"]), "Amphibious Silt Dredger stays unflooded in tide")

	# Clear dredger buffer and measure exact 1 Silt / 60 ticks across 180 ticks of Spring Tide
	(dredger_m["out_buf"] as Dictionary).clear()
	dredger_m["craft_progress_ticks"] = 0
	for _i: int in range(180):
		sim.step_tick()
	var silt_made: int = int((dredger_m["out_buf"] as Dictionary).get(BrineTypes.ResId.SILT, 0))
	assert_eq(silt_made, 3, "Amphibious Dredger produces exact 3 Silt per 180 ticks in Spring Tide")


func _test_bittern_corrosion_two_cycles() -> void:
	var sim: BrineSim = BrineSim.new(303)
	sim.load_default_island()
	# Leave starter Evaporator unconnected to any Kiln -> Bittern backs up and corrodes after 2 cycles
	var corroded_seen: bool = false
	for _i: int in range(BrineTypes.TICKS_PER_CYCLE * 5):
		var evs: Array[Dictionary] = sim.step_tick()
		for ev: Dictionary in evs:
			if str(ev.get("type", "")) == "BITTERN_CORRODE":
				corroded_seen = true
	assert_true(corroded_seen, "Unconsumed Caustic Bittern corrodes 1 adjacent tile after 2 cycles")


func _test_blueprint_and_relocate_required_c01() -> void:
	# Scenario A: 1 single chain, Relocated to elev=2, WITH Salt Boost, NO Blueprint -> MUST FAIL
	var sim_a: BrineSim = _run_scenario_a_single_chain_boosted()
	assert_ne(
		sim_a.state.outcome,
		BrineTypes.Outcome.WON,
		"Scenario A (1 chain, no Blueprint, Salt boosted) MUST deterministically fail"
	)
	assert_eq(
		sim_a.state.dome_integrity,
		0,
		"Scenario A Dome drops to 0% HP under Tier-2 4-Water demand (C-01)"
	)

	# Scenario B1: 2 chains blueprinted, NO Relocate, WITHOUT Salt Boost -> MUST FAIL at 0% HP
	var sim_b1: BrineSim = _run_scenario_b_two_chains_no_relocate(false)
	assert_eq(
		sim_b1.state.outcome,
		BrineTypes.Outcome.LOST_DOME,
		"Scenario B1 (2 chains, no Relocate, unboosted) fails via Dome collapse"
	)
	assert_eq(sim_b1.state.dome_integrity, 0, "Scenario B1 Dome HP == 0%")

	# Scenario B2 (C-01 CRITICAL): 2 chains blueprinted, NO Relocate, WITH Salt Boost -> MUST FAIL!
	var sim_b2: BrineSim = _run_scenario_b_two_chains_no_relocate(true)
	assert_eq(
		sim_b2.state.outcome,
		BrineTypes.Outcome.LOST_DOME,
		"C-01 Scenario B2 (2 chains, no Relocate, WITH Salt Boost) deterministically fails!"
	)
	assert_eq(sim_b2.state.dome_integrity, 0, "C-01 Scenario B2 Dome HP == 0%")

	# Scenario C1: 2 chains blueprinted + Relocate, WITHOUT Salt Boost -> WIN (Cycle <= 14, 100% HP)
	var sim_c1: BrineSim = _run_scenario_c_full_solution(false)
	assert_eq(
		sim_c1.state.outcome,
		BrineTypes.Outcome.WON,
		"Scenario C1 (2 chains + Relocate, unboosted) wins cleanly"
	)
	assert_eq(sim_c1.state.dome_integrity, 100, "Scenario C1 finishes with 100% Dome HP")
	assert_true(sim_c1.state.win_cycle <= 14, "Scenario C1 wins by Cycle 14")

	# Scenario C2: 2 chains blueprinted + Relocate, WITH Salt Boost -> GOLD PAR WIN (Cycle <= 11!)
	var sim_c2: BrineSim = _run_scenario_c_full_solution(true)
	assert_eq(
		sim_c2.state.outcome,
		BrineTypes.Outcome.WON,
		"Scenario C2 (2 chains + Relocate + 120t Salt Boost) wins cleanly"
	)
	assert_eq(sim_c2.state.dome_integrity, 100, "Scenario C2 finishes with 100% Dome HP")
	assert_true(
		sim_c2.state.win_cycle <= BrineTypes.GOLD_PAR_CYCLE,
		"Scenario C2 hits Gold Par (Cycle <= 11, actual=%d)" % sim_c2.state.win_cycle
	)
	print(
		(
			(
				"  [Balance Proof] ScenA=%d(HP=%d) | ScenB1=%d(HP=%d) | ScenB2_C01=%d(HP=%d)"
				+ " | ScenC1=%d(G=%d,HP=%d,C=%d) | ScenC2_Gold=WIN@C%d"
			)
			% [
				sim_a.state.outcome,
				sim_a.state.dome_integrity,
				sim_b1.state.outcome,
				sim_b1.state.dome_integrity,
				sim_b2.state.outcome,
				sim_b2.state.dome_integrity,
				sim_c1.state.outcome,
				sim_c1.state.floodgate_delivered,
				sim_c1.state.dome_integrity,
				sim_c1.state.win_cycle,
				sim_c2.state.win_cycle,
			]
		)
	)


func _test_relocate_conservation_and_undo() -> void:
	var sim: BrineSim = BrineSim.new(404)
	sim.load_default_island()
	# Run 120 ticks so buffers and pipes hold active cargo
	for _i: int in range(120):
		sim.step_tick()

	var test_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	test_rng.seed = 9001
	var deltas: Array[Vector2i] = [
		Vector2i(2, -3),
		Vector2i(3, -3),
		Vector2i(3, 1),
		Vector2i(4, 1),
		Vector2i(5, 1),
		Vector2i(6, 1),
	]
	var success_moves: int = 0
	for i: int in range(50):
		var hash_before: String = sim.compute_state_hash()
		var mass_before: int = sim.state.count_total_mass()
		var delta: Vector2i = deltas[test_rng.randi_range(0, deltas.size() - 1)]
		var res: Dictionary = (
			sim
			. apply_command(
				{
					"type": "DRAG_RELOCATE_DISTRICT",
					"x0": 5,
					"y0": 6,
					"x1": 5,
					"y1": 8,
					"dx": delta.x,
					"dy": delta.y,
				}
			)
		)
		assert_true(bool(res["ok"]), "Relocate #%d succeeds cleanly" % i)
		var mass_after: int = sim.state.count_total_mass()
		assert_eq(mass_after, mass_before, "Mass conserved across relocate #%d" % i)
		var undo_res: Dictionary = sim.apply_command({"type": "UNDO"})
		assert_true(bool(undo_res["ok"]), "Undo after relocate #%d succeeds" % i)
		assert_eq(
			sim.compute_state_hash(),
			hash_before,
			"Undo #%d restores bit-identical SHA-256 hash" % i
		)
		success_moves += 1
	assert_eq(success_moves, 50, "Completed 50/50 relocate+undo conservation trials")


func _test_relocate_one_tile_snap_and_stubs() -> void:
	var sim: BrineSim = BrineSim.new(505)
	sim.load_default_island()
	# Move starter Still+Pipe+Evap (5,6..5,8) by (+3,-3) to (8,3..8,5) on HIGH ground.
	# Severed intake pipe (4,6) flags disconnected_stub=true; Evap(8,5) snaps to (8,6).
	var res: Dictionary = (
		sim
		. apply_command(
			{
				"type": "DRAG_RELOCATE_DISTRICT",
				"x0": 5,
				"y0": 6,
				"x1": 5,
				"y1": 8,
				"dx": 3,
				"dy": -3,
			}
		)
	)
	assert_true(bool(res["ok"]), "Starter cluster relocates to (8,3..8,5) on HIGH ground")
	var stub_left: bool = bool((sim.state.pipes[Vector2i(4, 6)] as Dictionary)["disconnected_stub"])
	assert_true(stub_left, "Severed exterior intake pipe (4,6) flagged disconnected_stub=true")
	# Reconnecting a pipe adjacent to (4,6) at (5,6) clears its stub flag cleanly
	var recon: Dictionary = sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[5, 6]]})
	assert_true(bool(recon["ok"]), "1-click pipe reconnect at (5,6) succeeds")
	var stub_cleared: bool = bool(
		(sim.state.pipes[Vector2i(4, 6)] as Dictionary)["disconnected_stub"]
	)
	assert_false(stub_cleared, "Reconnecting pipe clears disconnected_stub automatically")


func _test_mid_tide_save_reload_hash() -> void:
	var sim_a: BrineSim = BrineSim.new(606)
	sim_a.load_default_island()
	_apply_chain1_kiln(sim_a, true)
	# Advance into Spring Tide Cycle 7 (tick 1120)
	for _i: int in range(1120):
		sim_a.step_tick()
	var hash_mid: String = sim_a.compute_state_hash()
	var save_res: Dictionary = SaveManager.save_sim(sim_a, 9)
	assert_true(bool(save_res["ok"]), "Atomic SaveManager mid-tide write succeeds")

	var sim_b: BrineSim = BrineSim.new(1)
	var loaded: bool = SaveManager.load_into_sim(sim_b, 9)
	assert_true(loaded, "SaveManager loads mid-tide snapshot with verified SHA-256")
	assert_eq(sim_b.compute_state_hash(), hash_mid, "Reloaded sim has bit-identical mid-tide hash")

	# Continue both for 360 more ticks and assert identical final hash
	for _i: int in range(360):
		sim_a.step_tick()
		sim_b.step_tick()
	assert_eq(
		sim_b.compute_state_hash(),
		sim_a.compute_state_hash(),
		"Post-reload deterministic progression matches bit-for-bit"
	)
	SaveManager.delete_save("brineworks", 9)


func _apply_chain1_kiln(sim: BrineSim, connect_salt: bool) -> void:
	# Place Kiln at (7, 10) on HIGH, pipe Bittern from Evap (5,8) & Silt from Dredger (4,10),
	# and pipe Sea-Glass from Kiln (7,10) to Floodgate (11,10)
	sim.apply_command(
		{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.KILN, "x": 7, "y": 10}
	)
	(
		sim
		. apply_command(
			{
				"type": "PLACE_PIPE_PATH",
				"points":
				[
					[5, 9],
					[5, 10],
					[6, 10],
					[8, 10],
					[9, 10],
					[10, 10],
				],
			}
		)
	)
	if connect_salt:
		# Route Salt from Evap (5,8) to Dome (9,6) via (6,8)->(7,8)->(8,8)->(9,8)->(9,7)
		(
			sim
			. apply_command(
				{
					"type": "PLACE_PIPE_PATH",
					"points": [[6, 8], [7, 8], [8, 8], [9, 8], [9, 7]],
				}
			)
		)


func _build_clean_chain2(sim: BrineSim, connect_salt: bool) -> void:
	# Stamp Blueprint at (11, 2): Still(11,2), Pipe(11,3), Evap(11,4), Pipe(12,4), Kiln(13,4)
	var st: Dictionary = sim.apply_command({"type": "STAMP_BLUEPRINT", "x": 11, "y": 2})
	assert_true(bool(st["ok"]), "Blueprint stamps cleanly at (11,2) on HIGH ground")
	# 2nd Pump at (14, 2) SEA -> pipe (13,2),(12,2) to Still(11,2)
	var pm: Dictionary = sim.apply_command(
		{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.PUMP, "x": 14, "y": 2}
	)
	assert_true(bool(pm["ok"]), "2nd Brine Pump places on East SEA (14,2)")
	sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[13, 2], [12, 2]]})
	# 2nd Amphibious Dredger at (14, 4) SHOAL -> adjacent to Kiln(13,4)! Direct 1-tile snap!
	var dr: Dictionary = sim.apply_command(
		{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.DREDGER, "x": 14, "y": 4}
	)
	assert_true(bool(dr["ok"]), "2nd Amphibious Dredger places on East SHOAL (14,4)")
	# Water pipe from Still(11,2) -> (10,2),(9,2),(9,3),(9,4),(9,5) -> Dome(9,6) (separate from Evap!)
	(
		sim
		. apply_command(
			{
				"type": "PLACE_PIPE_PATH",
				"points": [[10, 2], [9, 2], [9, 3], [9, 4], [9, 5]],
			}
		)
	)
	# Sea-Glass pipe from Kiln(13,4) -> (13,5)..(13,10),(12,10) -> Floodgate(11,10)
	(
		sim
		. apply_command(
			{
				"type": "PLACE_PIPE_PATH",
				"points": [[13, 5], [13, 6], [13, 7], [13, 8], [13, 9], [13, 10], [12, 10]],
			}
		)
	)
	if connect_salt:
		# Salt pipe from Evap(11,4) -> (10,4),(10,5),(10,6) -> Dome(9,6)
		(
			sim
			. apply_command(
				{
					"type": "PLACE_PIPE_PATH",
					"points": [[10, 4], [10, 5], [10, 6]],
				}
			)
		)


func _run_scenario_a_single_chain_boosted() -> BrineSim:
	var sim: BrineSim = BrineSim.new(701)
	sim.load_default_island()
	_apply_chain1_kiln(sim, true)
	# Relocate starter Still+Pipe+Evap (5,6..5,8) to HIGH (7,6..7,8) before Cycle 6!
	sim.apply_command({"type": "REMOVE_RECT", "x0": 7, "y0": 6, "x1": 7, "y1": 8})
	(
		sim
		. apply_command(
			{
				"type": "DRAG_RELOCATE_DISTRICT",
				"x0": 5,
				"y0": 6,
				"x1": 5,
				"y1": 8,
				"dx": 2,
				"dy": 0,
			}
		)
	)
	# Reconnect Brine intake & Bittern output
	sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[5, 6], [6, 6], [7, 9]]})
	while sim.state.outcome == BrineTypes.Outcome.PLAYING:
		sim.step_tick()
	return sim


func _run_scenario_b_two_chains_no_relocate(connect_salt: bool) -> BrineSim:
	var sim: BrineSim = BrineSim.new(702)
	sim.load_default_island()
	_apply_chain1_kiln(sim, connect_salt)
	_build_clean_chain2(sim, connect_salt)
	while sim.state.outcome == BrineTypes.Outcome.PLAYING:
		sim.step_tick()
	return sim


func _run_scenario_c_full_solution(connect_salt: bool) -> BrineSim:
	var sim: BrineSim = BrineSim.new(703)
	sim.load_default_island()
	_apply_chain1_kiln(sim, false)
	_build_clean_chain2(sim, connect_salt)
	# Relocate starter Still+Pipe+Evap (5,6..5,8) to HIGH (7,7..7,9):
	# Still(7,7) auto-snaps 1-tile to Water pipe (7,6); Evap(7,9) auto-snaps 1-tile to Kiln(7,10)!
	var rel: Dictionary = (
		sim
		. apply_command(
			{
				"type": "DRAG_RELOCATE_DISTRICT",
				"x0": 5,
				"y0": 6,
				"x1": 5,
				"y1": 8,
				"dx": 2,
				"dy": 1,
			}
		)
	)
	assert_true(bool(rel["ok"]), "Scenario C starter cluster relocates onto HIGH ground (7,7..7,9)")
	# 1-click reconnect Brine intake (5,6)->(6,7) -> Still(7,7)
	sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[5, 6], [6, 7]]})
	if connect_salt:
		# Route Salt from relocated Evap(7,9) -> (8,9)->(9,9)->(9,8)->(9,7) -> Dome(9,6)
		sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[8, 9], [9, 9], [9, 8], [9, 7]]})
	while sim.state.outcome == BrineTypes.Outcome.PLAYING:
		sim.step_tick()
	return sim
