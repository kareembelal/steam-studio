extends TestRunnerBase
## Headless unit, preview-parity, Undo, and Save/Reload determinism suite for Lantern Charter.


func _initialize() -> void:
	_test_preview_equals_commit_all_tiles()
	_test_adjacency_combos_and_soot_buffers()
	_test_supply_exchange_cap()
	_test_miasma_fog_and_n2_choices()
	_test_n5_hop_and_beacon_shortfalls()
	_test_undo_and_save_reload_hash_parity()
	_test_crag_forge_exact_audited_win()
	_test_marsh_apothecary_exact_audited_win()
	_test_barracks_grit_exact_audited_win()
	_test_retry_season_3_recovery()
	finish_suite("lantern_charter_unit_tests")


func _test_preview_equals_commit_all_tiles() -> void:
	var base_sim: CharterSim = CharterSim.new(101)
	var checked_valid: int = 0
	for y: int in range(base_sim.state.grid_size.y):
		for x: int in range(base_sim.state.grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			for kind: int in CharterTypes.BUILDABLE_KINDS:
				var sim: CharterSim = CharterSim.new(101)
				var prev: Dictionary = sim.preview_placement(pos, kind)
				var place_res: Dictionary = sim.apply_command(
					{"type": "PLACE_BUILDING", "pos": pos, "kind": kind}
				)
				assert_eq(
					bool(place_res["ok"]),
					bool(prev["ok"]),
					"Preview ok must match place ok at %s kind %d" % [str(pos), kind]
				)
				if not bool(prev["ok"]):
					continue
				checked_valid += 1
				assert_eq(
					sim.state.resources["crowns"],
					int(prev["after_resources"]["crowns"]),
					"Post-place crowns must match preview"
				)
				assert_eq(
					sim.state.resources["timber"],
					int(prev["after_resources"]["timber"]),
					"Post-place timber must match preview"
				)
				assert_eq(
					sim.state.resources["morale"],
					int(prev["after_resources"]["morale"]),
					"Post-place morale must match preview"
				)
				var pre_commit: Dictionary = sim.state.resources.duplicate(true)
				var commit_res: Dictionary = sim.apply_command({"type": "COMMIT_WARD_PHASE"})
				assert_true(bool(commit_res["ok"]), "Commit ward phase should succeed")
				var expected_yield: Dictionary = prev["season_yield_after"]
				for rk: Variant in expected_yield.keys():
					var kstr: String = str(rk)
					assert_eq(
						int(sim.state.resources[kstr]),
						int(pre_commit[kstr]) + int(expected_yield[rk]),
						"Committed %s yield must match preview at %s" % [kstr, str(pos)]
					)
	assert_eq(checked_valid, 93 * 5, "All 93 open tiles x 5 buildings should be preview-verified")


func _test_adjacency_combos_and_soot_buffers() -> void:
	# 1. Forge + Barracks adj -> +3 Gear (2 base + 1 adj)
	var sim: CharterSim = CharterSim.new(7)
	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(1, 1), "kind": "FORGE"})["ok"]
			)
		),
		"Place Forge at (1,1)"
	)
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(2, 1), "kind": "BARRACKS"}
				)["ok"]
			)
		),
		"Place Barracks adjacent at (2,1)"
	)
	var eval1: Dictionary = sim.evaluate_current_ward()
	assert_eq(int(eval1["season_yield"]["gear"]), 3, "Forge + Barracks adjacent yields +3 Gear")
	assert_eq(int(eval1["max_grit"]), 6, "Barracks raises max grit to 6")
	assert_eq(sim.state.squads.size(), 2, "Barracks unlocks Squad 2")

	# 2. Unbuffered Forge + Apothecary -> -2 Morale Soot; adding Courtyard removes Soot (+3 swing)
	var sim2: CharterSim = CharterSim.new(8)
	assert_true(
		bool(
			(
				sim2
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(0, 0), "kind": "FORGE"})["ok"]
			)
		),
		"Place Forge at (0,0)"
	)
	assert_true(
		bool(
			(
				sim2
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(1, 0), "kind": "APOTHECARY"}
				)["ok"]
			)
		),
		"Place Apothecary adj Forge at (1,0)"
	)
	assert_eq(int(sim2.state.resources["morale"]), 3, "Unbuffered Forge+Apoth drops Morale 5 -> 3")
	assert_true(
		bool(
			(
				sim2
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(0, 1), "kind": "COURTYARD"}
				)["ok"]
			)
		),
		"Place Courtyard buffering Forge at (0,1)"
	)
	assert_eq(
		int(sim2.state.resources["morale"]),
		6,
		"Courtyard buffers Soot (+2) and adds +1 base -> Morale 6"
	)

	# 3. Canal buffers Forge Soot AND boosts Granary +2 Provisions (4 + 2 = 6)
	var sim3: CharterSim = CharterSim.new(9)
	assert_true(
		bool(
			(
				sim3
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(3, 4), "kind": "FORGE"})["ok"]
			)
		),
		"Place Forge adjacent to Canal (3,5)"
	)
	assert_true(
		bool(
			(
				sim3
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(2, 4), "kind": "GRANARY"}
				)["ok"]
			)
		),
		"Place Granary adjacent to Canal-buffered Forge"
	)
	assert_eq(
		int(sim3.state.resources["morale"]), 5, "Canal buffers Forge Soot on adjacent Granary"
	)

	var sim4: CharterSim = CharterSim.new(10)
	assert_true(
		bool(
			(
				sim4
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(4, 6), "kind": "GRANARY"}
				)["ok"]
			)
		),
		"Place Granary adjacent to Canal (4,5)"
	)
	var eval4: Dictionary = sim4.evaluate_current_ward()
	assert_eq(
		int(eval4["season_yield"]["provisions"]), 6, "Granary adj Canal yields 4+2 = +6 Provisions"
	)


func _test_supply_exchange_cap() -> void:
	var sim: CharterSim = CharterSim.new(11)
	var r1: Dictionary = sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})
	assert_true(bool(r1["ok"]), "First Supply Exchange in Season 1 succeeds")
	assert_eq(int(sim.state.resources["crowns"]), 30, "Supply Exchange deducts 10 Crowns")
	assert_eq(int(sim.state.resources["timber"]), 8, "Supply Exchange adds +2 Timber")

	var r2: Dictionary = sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "oil"})
	assert_false(bool(r2["ok"]), "Second Supply Exchange in same season must fail")
	assert_eq(str(r2["error_key"]), "ERR_EXCHANGE_USED", "Error key indicates exchange cap")

	assert_true(
		bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "Commit S1 Ward phase"
	)
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "Advance to Season 2")
	var r3: Dictionary = sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "oil"})
	assert_true(bool(r3["ok"]), "Supply Exchange resets in Season 2")
	assert_eq(int(sim.state.resources["oil"]), 7, "Oil: 4 start + 1 Keep + 2 Exchange = 7")


func _test_miasma_fog_and_n2_choices() -> void:
	# Test N1 + N3 without Antidote or Barracks -> Fatigue hits 4/4 -> exhausted, cannot light N5
	var sim: CharterSim = CharterSim.new(12)
	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(0, 0), "kind": "FORGE"})["ok"]
			)
		),
		"Build Forge for N3 >=2 Gear req"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "Commit S1")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N1"})["ok"]
		),
		"S1 Squad 1 -> N1 without Antidote"
	)
	assert_eq(int(sim.state.squads[0]["fatigue"]), 2, "N1 Miasma adds +2 Fatigue without Antidote")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "End S1")

	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "Commit S2")
	var fog_cost: Dictionary = CharterExpedition.get_hop_cost(sim.state, sim.config)
	assert_eq(int(fog_cost["oil"]), 2, "Season 2 Marsh Fog raises hop Oil cost to 2")
	var n3_blocked: Dictionary = sim.apply_command(
		{"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N3"}
	)
	assert_false(
		bool(n3_blocked["ok"]),
		"N3 Deep Miasma must block squad without Apothecary Tincture or Barracks Grit"
	)
	assert_eq(
		str(n3_blocked["error_key"]),
		"ERR_DEEP_MIASMA_UNPREPARED",
		"Reports ERR_DEEP_MIASMA_UNPREPARED"
	)

	# Test N2 Toll choice (12 Cr) and +4 Salvaged Bridge Timber
	var sim_toll: CharterSim = CharterSim.new(13)
	assert_true(bool(sim_toll.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "Commit S1")
	var pre_cr: int = int(sim_toll.state.resources["crowns"])
	var pre_tim: int = int(sim_toll.state.resources["timber"])
	var res_n2: Dictionary = sim_toll.apply_command(
		{"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N2", "choice": "toll"}
	)
	assert_true(bool(res_n2["ok"]), "N2 Toll choice succeeds with 12 Crowns")
	assert_eq(int(sim_toll.state.resources["crowns"]), pre_cr - 12, "N2 Toll deducts 12 Crowns")
	assert_eq(
		int(sim_toll.state.resources["timber"]), pre_tim + 4, "N2 grants +4 Salvaged Bridge Timber"
	)


func _test_n5_hop_and_beacon_shortfalls() -> void:
	var sim: CharterSim = CharterSim.new(14)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "S1 commit")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "S1 end")
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "S2 commit")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "S2 end")
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "S3 commit")
	var end3: Dictionary = sim.apply_command({"type": "END_SEASON"})
	assert_true(bool(end3["ok"]), "End S3 without lighting beacon resolves cleanly")
	assert_eq(sim.state.phase, CharterTypes.Phase.LOST, "Unlit Beacon at end of S3 -> LOST")
	assert_true(
		sim.state.loss_shortfalls.has("squad_at_n5"), "Loss shortfalls include missing squad at N5"
	)
	assert_true(sim.state.loss_shortfalls.has("timber"), "Loss shortfalls include Timber")
	assert_true(sim.state.loss_shortfalls.has("gear"), "Loss shortfalls include Gear")


func _test_undo_and_save_reload_hash_parity() -> void:
	var sim: CharterSim = CharterSim.new(4242)
	var h0: String = sim.compute_state_hash()

	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(2, 2), "kind": "FORGE"})["ok"]
			)
		),
		"Place Forge"
	)
	var h1: String = sim.compute_state_hash()
	assert_ne(h1, h0, "Hash changes after building placement")

	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(3, 2), "kind": "BARRACKS"}
				)["ok"]
			)
		),
		"Place Barracks"
	)
	assert_true(
		bool(sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "oil"})["ok"]),
		"Use Exchange"
	)

	# Save mid-phase atomically and reload into fresh sim
	var save_res: Dictionary = SaveManager.save_sim(sim, 9)
	assert_true(bool(save_res["ok"]), "Atomic SaveManager.save_sim succeeds")
	var mid_hash: String = sim.compute_state_hash()

	var loaded: CharterSim = CharterSim.new(9999)
	assert_true(SaveManager.load_into_sim(loaded, 9), "SaveManager.load_into_sim succeeds")
	assert_eq(
		loaded.compute_state_hash(), mid_hash, "Mid-phase save/reload produces bit-identical hash"
	)
	SaveManager.delete_save(sim.proto_id, 9)

	# Undo 3 times -> must restore exact h0 bit-identically
	assert_true(bool(sim.apply_command({"type": "UNDO_BUILD"})["ok"]), "Undo Exchange")
	assert_true(bool(sim.apply_command({"type": "UNDO_BUILD"})["ok"]), "Undo Barracks")
	assert_eq(sim.compute_state_hash(), h1, "Undo twice restores exact h1 hash")
	assert_true(bool(sim.apply_command({"type": "UNDO_BUILD"})["ok"]), "Undo Forge")
	assert_eq(sim.compute_state_hash(), h0, "Undo thrice restores exact initial h0 hash")


func _test_crag_forge_exact_audited_win() -> void:
	# Verifies docs/02 §3.1 Table Archetype 1 to the EXACT digit:
	# Pre-N5 S3: 12 Cr, 9 Tim, 10 Oil, 6 Prov, 7 Gear, 7 Mor, Fat 0/6 -> WIN!
	var sim: CharterSim = CharterSim.new(1001)
	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(1, 1), "kind": "FORGE"})["ok"]
			)
		),
		"CF S1 Forge"
	)
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(2, 1), "kind": "BARRACKS"}
				)["ok"]
			)
		),
		"CF S1 Barracks adj Forge"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "CF S1 Commit")
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{
						"type": "DISPATCH_SQUAD",
						"squad_id": 1,
						"target_node": "N2",
						"choice": "reinforce"
					}
				)["ok"]
			)
		),
		"CF S1 N0->N2 Reinforce"
	)
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "CF End S1")

	# S2: Build Courtyard (standalone +1 Mor) + Exchange 10 Cr -> +2 Tim; N2 -> N4 Shrine
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(7, 1), "kind": "COURTYARD"}
				)["ok"]
			)
		),
		"CF S2 Courtyard"
	)
	assert_true(
		bool(sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})["ok"]),
		"CF S2 Exchange Timber"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "CF S2 Commit")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N4"})["ok"]
		),
		"CF S2 N2->N4 Shrine"
	)
	assert_true(sim.state.shrine_lit, "CF N4 Shrine lit")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "CF End S2")

	# S3: Exchange 10 Cr -> +2 Tim, Commit -> check exact audited pre-N5 resources!
	assert_true(
		bool(sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})["ok"]),
		"CF S3 Exchange Timber"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "CF S3 Commit")
	assert_eq(int(sim.state.resources["crowns"]), 12, "Crag-Forge pre-N5 Crowns == 12")
	assert_eq(int(sim.state.resources["timber"]), 9, "Crag-Forge pre-N5 Timber == 9")
	assert_eq(int(sim.state.resources["oil"]), 10, "Crag-Forge pre-N5 Oil == 10")
	assert_eq(int(sim.state.resources["provisions"]), 6, "Crag-Forge pre-N5 Provisions == 6")
	assert_eq(int(sim.state.resources["gear"]), 7, "Crag-Forge pre-N5 Gear == 7")
	assert_eq(int(sim.state.resources["morale"]), 7, "Crag-Forge pre-N5 Morale == 7")
	assert_eq(int(sim.state.squads[0]["fatigue"]), 0, "Crag-Forge pre-N5 Fatigue == 0")
	assert_eq(int(sim.state.squads[0]["max_grit"]), 6, "Crag-Forge pre-N5 Max Grit == 6")

	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})["ok"]
		),
		"CF S3 N4->N5 Hop"
	)
	assert_true(bool(sim.apply_command({"type": "LIGHT_BEACON"})["ok"]), "CF Light Beacon")
	assert_eq(sim.state.phase, CharterTypes.Phase.WON, "Crag-Forge WINS deterministically")
	assert_eq(sim.state.archetype_badge, "LC_ARCH_CRAG_FORGE", "Detects Crag-Forge badge")


func _test_marsh_apothecary_exact_audited_win() -> void:
	# Verifies docs/02 §3.1 Table Archetype 2 to the EXACT digit:
	# Pre-N5 S3: 55 Cr, 11 Tim, 4 Oil, 4 Prov, 6 Gear, 7 Mor, Fat 0/4 -> WIN!
	var sim: CharterSim = CharterSim.new(2002)
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(4, 6), "kind": "APOTHECARY"}
				)["ok"]
			)
		),
		"MA S1 Apothecary south of Canal"
	)
	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(3, 4), "kind": "FORGE"})["ok"]
			)
		),
		"MA S1 Forge across Canal (0 Soot)"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "MA S1 Commit")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N1"})["ok"]
		),
		"MA S1 N0->N1 (Antidote blocks Miasma)"
	)
	assert_eq(int(sim.state.squads[0]["fatigue"]), 0, "MA S1 Fatigue remains 0")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "MA End S1")

	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(5, 6), "kind": "COURTYARD"}
				)["ok"]
			)
		),
		"MA S2 Courtyard adj Apothecary (+2 Mor)"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "MA S2 Commit")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N3"})["ok"]
		),
		"MA S2 N1->N3 (Antidote blocks Deep Miasma)"
	)
	assert_eq(int(sim.state.squads[0]["fatigue"]), 0, "MA S2 Fatigue remains 0")
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "MA End S2")

	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "MA S3 Commit")
	assert_eq(int(sim.state.resources["crowns"]), 55, "Marsh-Apothecary pre-N5 Crowns == 55")
	assert_eq(int(sim.state.resources["timber"]), 11, "Marsh-Apothecary pre-N5 Timber == 11")
	assert_eq(int(sim.state.resources["oil"]), 4, "Marsh-Apothecary pre-N5 Oil == 4")
	assert_eq(int(sim.state.resources["provisions"]), 4, "Marsh-Apothecary pre-N5 Provisions == 4")
	assert_eq(int(sim.state.resources["gear"]), 6, "Marsh-Apothecary pre-N5 Gear == 6")
	assert_eq(int(sim.state.resources["morale"]), 7, "Marsh-Apothecary pre-N5 Morale == 7")
	assert_eq(int(sim.state.squads[0]["fatigue"]), 0, "Marsh-Apothecary pre-N5 Fatigue == 0")
	assert_eq(int(sim.state.squads[0]["max_grit"]), 4, "Marsh-Apothecary pre-N5 Max Grit == 4")

	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})["ok"]
		),
		"MA S3 N3->N5 Hop"
	)
	assert_true(bool(sim.apply_command({"type": "LIGHT_BEACON"})["ok"]), "MA Light Beacon")
	assert_eq(sim.state.phase, CharterTypes.Phase.WON, "Marsh-Apothecary WINS deterministically")
	assert_eq(
		sim.state.archetype_badge, "LC_ARCH_MARSH_APOTHECARY", "Detects Marsh-Apothecary badge"
	)


func _test_barracks_grit_exact_audited_win() -> void:
	# Verifies docs/02 §3.1 Table Archetype 3: Barracks-Grit Marsh Hybrid
	var sim: CharterSim = CharterSim.new(3003)
	assert_true(
		bool(
			(
				sim
				. apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(2, 2), "kind": "FORGE"})["ok"]
			)
		),
		"BG S1 Forge"
	)
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{"type": "PLACE_BUILDING", "pos": Vector2i(3, 2), "kind": "BARRACKS"}
				)["ok"]
			)
		),
		"BG S1 Barracks adj Forge"
	)
	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "BG S1 Commit")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N1"})["ok"]
		),
		"BG S1 Squad 1 -> N1 (tanks Miasma 2/6)"
	)
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "BG End S1")

	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "BG S2 Commit")
	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N3"})["ok"]
		),
		"BG S2 Squad 1 -> N3 (tanks Deep Miasma 4/6 < 6)"
	)
	assert_true(
		bool(
			(
				sim
				. apply_command(
					{
						"type": "DISPATCH_SQUAD",
						"squad_id": 2,
						"target_node": "N2",
						"choice": "reinforce"
					}
				)["ok"]
			)
		),
		"BG S2 Squad 2 -> N2 Reinforce"
	)
	assert_true(bool(sim.apply_command({"type": "END_SEASON"})["ok"]), "BG End S2")

	assert_true(bool(sim.apply_command({"type": "COMMIT_WARD_PHASE"})["ok"]), "BG S3 Commit")
	assert_eq(int(sim.state.squads[0]["fatigue"]), 4, "Barracks-Grit Squad 1 Fatigue == 4")
	assert_eq(int(sim.state.squads[0]["max_grit"]), 6, "Barracks-Grit Squad 1 Max Grit == 6")
	assert_ge(float(sim.state.resources["timber"]), 11.0, "Barracks-Grit Timber >= 11")
	assert_ge(float(sim.state.resources["oil"]), 5.0, "Barracks-Grit Oil >= 5")

	assert_true(
		bool(
			sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N5"})["ok"]
		),
		"BG S3 Squad 1 -> N5"
	)
	assert_true(bool(sim.apply_command({"type": "LIGHT_BEACON"})["ok"]), "BG Light Beacon")
	assert_eq(sim.state.phase, CharterTypes.Phase.WON, "Barracks-Grit WINS deterministically")
	assert_eq(sim.state.archetype_badge, "LC_ARCH_BARRACKS_GRIT", "Detects Barracks-Grit badge")


func _test_retry_season_3_recovery() -> void:
	var sim: CharterSim = CharterSim.new(4004)
	sim.apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(1, 1), "kind": "FORGE"})
	sim.apply_command({"type": "PLACE_BUILDING", "pos": Vector2i(2, 1), "kind": "BARRACKS"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command(
		{"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N2", "choice": "reinforce"}
	)
	sim.apply_command({"type": "END_SEASON"})
	sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": "timber"})
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "DISPATCH_SQUAD", "squad_id": 1, "target_node": "N4"})
	sim.apply_command({"type": "END_SEASON"})
	var s3_hash: String = sim.compute_state_hash()

	# Intentionally fail Season 3
	sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	sim.apply_command({"type": "END_SEASON"})
	assert_eq(sim.state.phase, CharterTypes.Phase.LOST, "Intentional S3 skip results in LOST")

	# Retry Season 3 -> exact state hash restored
	assert_true(bool(sim.apply_command({"type": "RETRY_SEASON_3"})["ok"]), "Retry Season 3 ok")
	assert_eq(sim.compute_state_hash(), s3_hash, "Retry Season 3 restores exact S3 start hash")
