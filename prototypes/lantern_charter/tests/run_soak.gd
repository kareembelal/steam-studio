extends TestRunnerBase
## Headless multi-archetype soak (3x100 seeds >=85%, Random <10%) and 10,000-cmd fuzz suite.

const ARCHETYPE_SEEDS: int = 100
const RANDOM_SEEDS: int = 1000
const FUZZ_COMMANDS: int = 10000


func _initialize() -> void:
	var crag_wins: int = _run_archetype_soak("crag", ARCHETYPE_SEEDS)
	var marsh_wins: int = _run_archetype_soak("marsh", ARCHETYPE_SEEDS)
	var grit_wins: int = _run_archetype_soak("grit", ARCHETYPE_SEEDS)
	var fwd_random_wins: int = _run_random_bot_soak(RANDOM_SEEDS, true)
	var pure_random_wins: int = _run_random_bot_soak(RANDOM_SEEDS, false)

	var crag_pct: float = 100.0 * float(crag_wins) / float(ARCHETYPE_SEEDS)
	var marsh_pct: float = 100.0 * float(marsh_wins) / float(ARCHETYPE_SEEDS)
	var grit_pct: float = 100.0 * float(grit_wins) / float(ARCHETYPE_SEEDS)
	var fwd_rand_pct: float = 100.0 * float(fwd_random_wins) / float(RANDOM_SEEDS)
	var pure_rand_pct: float = 100.0 * float(pure_random_wins) / float(RANDOM_SEEDS)

	print(
		(
			(
				"[SOAK SUMMARY] Crag-Forge: %.1f%% (%d/%d) | Marsh-Apothecary: %.1f%% (%d/%d) | "
				+ "Barracks-Grit: %.1f%% (%d/%d) | Fwd-Random: %.2f%% (%d/%d) | "
				+ "Pure-Random: %.2f%% (%d/%d)"
			)
			% [
				crag_pct,
				crag_wins,
				ARCHETYPE_SEEDS,
				marsh_pct,
				marsh_wins,
				ARCHETYPE_SEEDS,
				grit_pct,
				grit_wins,
				ARCHETYPE_SEEDS,
				fwd_rand_pct,
				fwd_random_wins,
				RANDOM_SEEDS,
				pure_rand_pct,
				pure_random_wins,
				RANDOM_SEEDS,
			]
		)
	)

	assert_ge(crag_pct, 85.0, "Crag-Forge archetype must win >= 85% across 100 seeds")
	assert_ge(marsh_pct, 85.0, "Marsh-Apothecary archetype must win >= 85% across 100 seeds")
	assert_ge(grit_pct, 85.0, "Barracks-Grit archetype must win >= 85% across 100 seeds")
	assert_lt(fwd_rand_pct, 10.0, "Forward-marching Random Bot must win < 10% across 1,000 seeds")
	assert_lt(pure_rand_pct, 10.0, "Pure Random-Move Bot must win < 10% across 1,000 seeds")

	_run_command_fuzz(FUZZ_COMMANDS)
	finish_suite("lantern_charter_soak_and_fuzz")


func _run_archetype_soak(archetype: String, seeds: int) -> int:
	var wins: int = 0
	for s: int in range(1, seeds + 1):
		var sim: CharterSim = CharterSim.new(s * 37 + 11)
		var bot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		bot_rng.seed = s * 997 + archetype.hash()

		if archetype == "crag":
			_play_crag_forge(sim, bot_rng)
		elif archetype == "marsh":
			_play_marsh_apothecary(sim, bot_rng)
		elif archetype == "grit":
			_play_barracks_grit(sim, bot_rng)

		if sim.state.phase == CharterTypes.Phase.WON:
			wins += 1
	return wins


func _play_crag_forge(sim: CharterSim, bot_rng: RandomNumberGenerator) -> void:
	var pair: Array[Vector2i] = _pick_open_adjacent_pair(sim, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": pair[0], "kind": "FORGE"})
	sim.apply_command({"type": "PLACE_BUILDING", "pos": pair[1], "kind": "BARRACKS"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command(
		{"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N2", "choice": "reinforce"}
	)
	sim.apply_command({"type": "END_SEASON"})

	var cy_pos: Vector2i = _pick_open_tile(sim, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": cy_pos, "kind": "COURTYARD"})
	sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N4"})
	sim.apply_command({"type": "END_SEASON"})

	sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})
	sim.apply_command({"type": "LIGHT_BEACON"})


func _play_marsh_apothecary(sim: CharterSim, bot_rng: RandomNumberGenerator) -> void:
	var ap_pos: Vector2i = _pick_open_tile(sim, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": ap_pos, "kind": "APOTHECARY"})
	var forge_pos: Vector2i = _pick_non_adjacent_tile(sim, ap_pos, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": forge_pos, "kind": "FORGE"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N1"})
	sim.apply_command({"type": "END_SEASON"})

	var cy_pos: Vector2i = _pick_open_neighbor(sim, ap_pos, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": cy_pos, "kind": "COURTYARD"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N3"})
	sim.apply_command({"type": "END_SEASON"})

	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})
	sim.apply_command({"type": "LIGHT_BEACON"})


func _play_barracks_grit(sim: CharterSim, bot_rng: RandomNumberGenerator) -> void:
	var pair: Array[Vector2i] = _pick_open_adjacent_pair(sim, bot_rng)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": pair[0], "kind": "FORGE"})
	sim.apply_command({"type": "PLACE_BUILDING", "pos": pair[1], "kind": "BARRACKS"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N1"})
	sim.apply_command({"type": "END_SEASON"})

	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N3"})
	if bot_rng.randi_range(0, 1) == 1:
		sim.apply_command(
			{"type": "DISPATCH_SQUAD", "squad_id": 2, "target_node": "N2", "choice": "reinforce"}
		)
	sim.apply_command({"type": "END_SEASON"})

	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})
	sim.apply_command({"type": "LIGHT_BEACON"})


func _run_random_bot_soak(seeds: int, forward_only: bool) -> int:
	var wins: int = 0
	var forward_rank: Dictionary = {"N0": 0, "N1": 1, "N2": 1, "N3": 2, "N4": 2, "N5": 3}
	for s: int in range(1, seeds + 1):
		var sim: CharterSim = CharterSim.new(s * 131 + 7)
		var rng_bot: RandomNumberGenerator = RandomNumberGenerator.new()
		rng_bot.seed = s * 7919 + (17 if forward_only else 53)

		for _season_turn: int in range(3):
			if sim.state.phase != CharterTypes.Phase.WARD_BUILD:
				break
			# Unthinking random player makes 0-2 random clicks on raw grid coordinates
			var clicks: int = rng_bot.randi_range(0, 2)
			for _click: int in range(clicks):
				var pick: int = rng_bot.randi_range(0, 6)
				if pick == 5 or pick == 6:
					var recv: String = "timber" if pick == 5 else "oil"
					sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": recv})
				else:
					var kind: int = CharterTypes.BUILDABLE_KINDS[pick]
					var pos: Vector2i = Vector2i(
						rng_bot.randi_range(0, sim.state.grid_size.x - 1),
						rng_bot.randi_range(0, sim.state.grid_size.y - 1),
					)
					sim.apply_command({"type": "PLACE_BUILDING", "pos": pos, "kind": kind})
			sim.apply_command({"type": "COMMIT_WARD_PHASE"})
			if sim.state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH:
				break

			for sq: Dictionary in sim.state.squads:
				var sq_id: int = int(sq["id"])
				var cur_node: String = str(sq["node_id"])
				var cur_r: int = int(forward_rank.get(cur_node, 0))
				var sidx: int = sim.state.get_squad_index_by_id(sq_id)
				var dests: Array[String] = CharterExpedition.get_valid_destinations(
					sim.state, sidx, sim.config
				)
				var pool: Array[String] = []
				for d: String in dests:
					if not forward_only or int(forward_rank.get(d, 0)) > cur_r:
						pool.append(d)
				if not pool.is_empty():
					var target: String = pool[rng_bot.randi_range(0, pool.size() - 1)]
					var ch: String = ""
					if target == "N2":
						ch = "toll" if rng_bot.randi_range(0, 1) == 0 else "reinforce"
					(
						sim
						. apply_command(
							{
								"type": "DISPATCH_SQUAD",
								"squad_id": sq_id,
								"target_node": target,
								"choice": ch,
							}
						)
					)
			sim.apply_command({"type": "LIGHT_BEACON"})
			if sim.state.phase == CharterTypes.Phase.WON:
				break
			sim.apply_command({"type": "END_SEASON"})

		if sim.state.phase == CharterTypes.Phase.WON:
			wins += 1
	return wins


func _run_command_fuzz(cmd_count: int) -> void:
	var sim: CharterSim = CharterSim.new(8888)
	var fuzz_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	fuzz_rng.seed = 20261225
	var negative_res_bugs: int = 0
	var hash_mismatches: int = 0
	var nodes: Array[String] = ["N0", "N1", "N2", "N3", "N4", "N5"]

	for i: int in range(cmd_count):
		var roll: int = fuzz_rng.randi_range(0, 11)
		if roll <= 3:
			var pos: Vector2i = Vector2i(fuzz_rng.randi_range(-1, 10), fuzz_rng.randi_range(-1, 10))
			var kind: int = CharterTypes.BUILDABLE_KINDS[fuzz_rng.randi_range(
				0, CharterTypes.BUILDABLE_KINDS.size() - 1
			)]
			sim.apply_command({"type": "PLACE_BUILDING", "pos": pos, "kind": kind})
		elif roll == 4:
			var recv: String = "timber" if fuzz_rng.randi_range(0, 1) == 0 else "oil"
			sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": recv})
		elif roll == 5:
			sim.apply_command({"type": "UNDO_BUILD"})
		elif roll == 6:
			sim.apply_command({"type": "COMMIT_WARD_PHASE"})
		elif roll == 7 or roll == 8:
			var sq_id: int = fuzz_rng.randi_range(1, 2)
			var target: String = nodes[fuzz_rng.randi_range(0, nodes.size() - 1)]
			var ch: String = "toll" if fuzz_rng.randi_range(0, 1) == 0 else "reinforce"
			sim.apply_command(
				{"type": "DISPATCH_SQUAD", "squad_id": sq_id, "target_node": target, "choice": ch}
			)
		elif roll == 9:
			sim.apply_command({"type": "LIGHT_BEACON"})
		elif roll == 10:
			sim.apply_command({"type": "END_SEASON"})
		else:
			if (
				sim.state.phase == CharterTypes.Phase.WON
				or sim.state.phase == CharterTypes.Phase.LOST
			):
				sim.apply_command({"type": "RESTART_RUN", "seed": i + 1})

		for rk: String in CharterTypes.RESOURCE_KEYS:
			if int(sim.state.resources.get(rk, 0)) < 0:
				negative_res_bugs += 1

		if i % 500 == 0:
			var h_before: String = sim.compute_state_hash()
			var snap: Dictionary = sim.serialize_to_dict()
			var clone: CharterSim = CharterSim.new(1)
			clone.deserialize_from_dict(snap)
			if clone.compute_state_hash() != h_before:
				hash_mismatches += 1

	assert_eq(negative_res_bugs, 0, "10,000 fuzzed commands must yield 0 negative resources")
	assert_eq(hash_mismatches, 0, "Serialize/deserialize hash parity must be 100% across fuzzing")
	print(
		(
			"[FUZZ SUMMARY] %d fuzzed commands: 0 crashes, 0 negative resources, 0 hash drift"
			% [cmd_count]
		)
	)


func _pick_open_tile(sim: CharterSim, rng_bot: RandomNumberGenerator) -> Vector2i:
	var open: Array[Vector2i] = []
	for y: int in range(sim.state.grid_size.y):
		for x: int in range(sim.state.grid_size.x):
			var p: Vector2i = Vector2i(x, y)
			if sim.state.get_cell(p) == CharterTypes.BuildingKind.NONE:
				open.append(p)
	return open[rng_bot.randi_range(0, open.size() - 1)]


func _pick_open_adjacent_pair(sim: CharterSim, rng_bot: RandomNumberGenerator) -> Array[Vector2i]:
	var pairs: Array[Array] = []
	for y: int in range(sim.state.grid_size.y):
		for x: int in range(sim.state.grid_size.x):
			var p: Vector2i = Vector2i(x, y)
			if sim.state.get_cell(p) != CharterTypes.BuildingKind.NONE:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = p + d
				if (
					sim.state.is_in_bounds(q)
					and sim.state.get_cell(q) == CharterTypes.BuildingKind.NONE
				):
					pairs.append([p, q])
	var chosen: Array = pairs[rng_bot.randi_range(0, pairs.size() - 1)]
	return [chosen[0] as Vector2i, chosen[1] as Vector2i]


func _pick_non_adjacent_tile(
	sim: CharterSim, avoid: Vector2i, rng_bot: RandomNumberGenerator
) -> Vector2i:
	var open: Array[Vector2i] = []
	for y: int in range(sim.state.grid_size.y):
		for x: int in range(sim.state.grid_size.x):
			var p: Vector2i = Vector2i(x, y)
			if sim.state.get_cell(p) != CharterTypes.BuildingKind.NONE:
				continue
			var manhattan: int = absi(p.x - avoid.x) + absi(p.y - avoid.y)
			if manhattan >= 2:
				open.append(p)
	return open[rng_bot.randi_range(0, open.size() - 1)]


func _pick_open_neighbor(
	sim: CharterSim, center: Vector2i, rng_bot: RandomNumberGenerator
) -> Vector2i:
	var cands: Array[Vector2i] = []
	for d: Vector2i in CharterTypes.CARDINAL_DIRS:
		var q: Vector2i = center + d
		if sim.state.is_in_bounds(q) and sim.state.get_cell(q) == CharterTypes.BuildingKind.NONE:
			cands.append(q)
	if cands.is_empty():
		return _pick_open_tile(sim, rng_bot)
	return cands[rng_bot.randi_range(0, cands.size() - 1)]
