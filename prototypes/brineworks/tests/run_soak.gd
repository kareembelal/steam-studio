extends TestRunnerBase
## P1-07 Headless Soak & Fuzz Verification Suite (100 seeds, 100% bot win, 0 crashes/softlocks).


func _initialize() -> void:
	var seeds: int = 100
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="):
			seeds = maxi(1, int(arg.substr(8)))

	print("=== BRINEWORKS Headless Soak Suite (seeds=%d) ===" % seeds)
	var wins: int = 0
	var gold_wins: int = 0
	var total_fuzz_cmds: int = 0

	for s_idx: int in range(seeds):
		var seed_val: int = 10000 + s_idx * 37
		var sim: BrineSim = BrineSim.new(seed_val)
		assert_true(sim.load_default_island(), "Seed %d loads island cleanly" % seed_val)
		var bot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		bot_rng.seed = seed_val ^ 0x5A5A

		# Perturbed valid player timings across seeds (Cycle 1..5 builds & relocates)
		var build_tick: int = bot_rng.randi_range(10, 140)
		var relocate_tick: int = bot_rng.randi_range(200, 760)
		var built_c1: bool = false
		var built_c2: bool = false
		var relocated: bool = false

		# Inject bounded fuzzed commands + undo cycles to prove zero crashes/mass drift
		for _f: int in range(20):
			var mass_pre: int = sim.state.count_total_mass()
			var hash_pre: String = sim.compute_state_hash()
			var fx: int = bot_rng.randi_range(0, 15)
			var fy: int = bot_rng.randi_range(0, 15)
			var fkind: int = bot_rng.randi_range(0, 4)
			var res: Dictionary = sim.apply_command(
				{"type": "PLACE_MACHINE", "kind": fkind, "x": fx, "y": fy}
			)
			total_fuzz_cmds += 1
			if bool(res["ok"]):
				assert_eq(sim.state.count_total_mass(), mass_pre, "Fuzz place preserves mass")
				sim.apply_command({"type": "UNDO"})
				total_fuzz_cmds += 1
				assert_eq(sim.compute_state_hash(), hash_pre, "Fuzz undo restores exact hash")

		var ticks: int = 0
		while sim.state.outcome == BrineTypes.Outcome.PLAYING and ticks < 2600:
			if not built_c1 and ticks >= build_tick:
				_bot_build_chain1(sim)
				built_c1 = true
			if not built_c2 and ticks >= build_tick + 30:
				_bot_build_chain2(sim)
				built_c2 = true
			if not relocated and ticks >= relocate_tick:
				var pre_mass: int = sim.state.count_total_mass()
				_bot_relocate_starter(sim)
				assert_eq(
					sim.state.count_total_mass(),
					pre_mass,
					"Seed %d relocate conserves mass" % seed_val
				)
				relocated = true
			sim.step_tick()
			ticks += 1

		if sim.state.outcome == BrineTypes.Outcome.WON:
			wins += 1
			if sim.state.win_cycle <= BrineTypes.GOLD_PAR_CYCLE:
				gold_wins += 1
		else:
			assert_true(
				false,
				(
					"Seed %d failed to win (outcome=%d, glass=%d, hp=%d, cyc=%d)"
					% [
						seed_val,
						sim.state.outcome,
						sim.state.floodgate_delivered,
						sim.state.dome_integrity,
						sim.state.cycle,
					]
				)
			)

	assert_eq(wins, seeds, "100%% bot win rate across all %d soak seeds" % seeds)
	print(
		(
			"[Soak Summary] Seeds=%d | Wins=%d/%d | GoldPar=%d/%d | FuzzCmds=%d"
			% [seeds, wins, seeds, gold_wins, seeds, total_fuzz_cmds]
		)
	)
	finish_suite("brineworks_soak")


func _bot_build_chain1(sim: BrineSim) -> void:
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


func _bot_build_chain2(sim: BrineSim) -> void:
	sim.apply_command({"type": "STAMP_BLUEPRINT", "x": 11, "y": 2})
	sim.apply_command(
		{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.PUMP, "x": 14, "y": 2}
	)
	sim.apply_command({"type": "PLACE_PIPE_PATH", "points": [[13, 2], [12, 2]]})
	sim.apply_command(
		{"type": "PLACE_MACHINE", "kind": BrineTypes.MachineKind.DREDGER, "x": 14, "y": 4}
	)
	(
		sim
		. apply_command(
			{
				"type": "PLACE_PIPE_PATH",
				"points":
				[
					[10, 2],
					[9, 2],
					[9, 3],
					[9, 4],
					[9, 5],
					[10, 4],
					[10, 5],
					[10, 6],
					[13, 5],
					[13, 6],
					[13, 7],
					[13, 8],
					[13, 9],
					[13, 10],
					[12, 10],
				],
			}
		)
	)


func _bot_relocate_starter(sim: BrineSim) -> void:
	# Relocate starter Still+Pipe+Evap (5,6..5,8) to HIGH (7,7..7,9) with 1-tile snap!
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
	if bool(rel["ok"]):
		(
			sim
			. apply_command(
				{
					"type": "PLACE_PIPE_PATH",
					"points": [[5, 6], [6, 7], [8, 9], [9, 9], [9, 8], [9, 7]],
				}
			)
		)
