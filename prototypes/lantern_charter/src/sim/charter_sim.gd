class_name CharterSim
extends BaseSim
## Pure deterministic turn-based simulation for LANTERN CHARTER (zero Node/SceneTree deps).

const DEFAULT_SCENARIO_PATH: String = "res://data/ironmarsh_charter.json"

var config: Dictionary = {}
var state: CharterState = CharterState.new()
var season3_start_snapshot: Dictionary = {}


func _init(initial_seed: int = 1, custom_config: Dictionary = {}) -> void:
	super(initial_seed)
	proto_id = "lantern_charter"
	if custom_config.is_empty():
		load_scenario(DEFAULT_SCENARIO_PATH)
	else:
		config = custom_config.duplicate(true)
		_reset_state_from_config()


func load_scenario(path: String = DEFAULT_SCENARIO_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	config = (parsed as Dictionary).duplicate(true)
	_reset_state_from_config()
	return true


func _reset_state_from_config() -> void:
	step_index = 0
	command_log.clear()
	undo_stack.clear()
	season3_start_snapshot.clear()
	state = CharterState.new()
	state.init_from_config(config)
	_sync_derived_ward_state()


func evaluate_current_ward() -> Dictionary:
	return CharterAdjacency.evaluate_ward(state.ward_grid, state.grid_size, config)


func get_building_cost(kind: int) -> Dictionary:
	var bname: String = CharterTypes.building_to_string(kind)
	var bcfg: Dictionary = config.get("buildings", {}).get(bname, {})
	var cost: Dictionary = bcfg.get("cost", {})
	return {
		"crowns": int(cost.get("crowns", 0)),
		"timber": int(cost.get("timber", 0)),
	}


func preview_placement(pos: Vector2i, kind: int) -> Dictionary:
	var before_eval: Dictionary = evaluate_current_ward()
	var before_res: Dictionary = state.resources.duplicate(true)
	var cost: Dictionary = get_building_cost(kind)
	var err_key: String = _validate_placement_error(pos, kind, before_res, cost)
	if err_key != "":
		return {
			"ok": false,
			"error_key": err_key,
			"pos": pos,
			"kind": kind,
			"cost": cost,
			"before_resources": before_res,
			"after_resources": before_res.duplicate(true),
			"season_yield_before": before_eval["season_yield"],
			"season_yield_after": before_eval["season_yield"],
			"season_yield_delta": _zero_yield_delta(),
			"morale_delta": 0,
			"grit_delta": 0,
			"fatigue_heal_delta": 0,
			"new_links": [],
			"all_links": before_eval["synergy_links"],
		}

	var hypo_grid: Dictionary = state.ward_grid.duplicate()
	hypo_grid[pos] = kind
	var after_eval: Dictionary = CharterAdjacency.evaluate_ward(hypo_grid, state.grid_size, config)

	var after_res: Dictionary = before_res.duplicate(true)
	after_res["crowns"] = int(after_res["crowns"]) - int(cost["crowns"])
	after_res["timber"] = int(after_res["timber"]) - int(cost["timber"])
	var after_morale: int = clampi(
		state.base_morale + state.event_morale_delta + int(after_eval["ward_morale_delta"]),
		state.morale_min,
		state.morale_max,
	)
	after_res["morale"] = after_morale

	var yield_delta: Dictionary = {}
	var yb: Dictionary = before_eval["season_yield"]
	var ya: Dictionary = after_eval["season_yield"]
	for rk: Variant in ya.keys():
		yield_delta[str(rk)] = int(ya[rk]) - int(yb.get(rk, 0))

	var new_links: Array[Dictionary] = _extract_links_touching(pos, after_eval["synergy_links"])
	return {
		"ok": true,
		"error_key": "",
		"pos": pos,
		"kind": kind,
		"cost": cost,
		"before_resources": before_res,
		"after_resources": after_res,
		"season_yield_before": yb,
		"season_yield_after": ya,
		"season_yield_delta": yield_delta,
		"morale_delta": after_morale - int(before_res["morale"]),
		"grit_delta": int(after_eval["max_grit"]) - int(before_eval["max_grit"]),
		"fatigue_heal_delta": int(after_eval["fatigue_heal"]) - int(before_eval["fatigue_heal"]),
		"new_links": new_links,
		"all_links": after_eval["synergy_links"],
	}


func _validate_placement_error(
	pos: Vector2i,
	kind: int,
	before_res: Dictionary,
	cost: Dictionary,
) -> String:
	var err: String = ""
	if state.phase != CharterTypes.Phase.WARD_BUILD:
		err = "ERR_WRONG_PHASE"
	elif not CharterTypes.is_buildable_kind(kind):
		err = "ERR_INVALID_BUILDING"
	elif not state.is_in_bounds(pos):
		err = "ERR_OUT_OF_BOUNDS"
	elif state.get_cell(pos) != CharterTypes.BuildingKind.NONE:
		err = "ERR_TILE_OCCUPIED"
	elif int(before_res["crowns"]) < int(cost["crowns"]):
		err = "ERR_NOT_ENOUGH_CROWNS"
	elif int(before_res["timber"]) < int(cost["timber"]):
		err = "ERR_NOT_ENOUGH_TIMBER"
	return err


func preview_supply_exchange(receive_key: String) -> Dictionary:
	var ex_cfg: Dictionary = config.get("supply_exchange", {})
	var cost_cr: int = int(ex_cfg.get("cost_crowns", 10))
	var opts: Dictionary = ex_cfg.get("options", {"timber": 2, "oil": 2})
	var clean_key: String = receive_key.strip_edges().to_lower()
	var before_res: Dictionary = state.resources.duplicate(true)
	var after_res: Dictionary = before_res.duplicate(true)
	var res_out: Dictionary = {
		"ok": false,
		"error_key": "",
		"cost_crowns": cost_cr,
		"receive_key": clean_key,
		"receive_amount": int(opts.get(clean_key, 0)),
		"before": before_res,
		"after": after_res,
	}
	if state.phase != CharterTypes.Phase.WARD_BUILD:
		res_out["error_key"] = "ERR_WRONG_PHASE"
		return res_out
	if state.exchange_used_this_season:
		res_out["error_key"] = "ERR_EXCHANGE_USED"
		return res_out
	if not opts.has(clean_key):
		res_out["error_key"] = "ERR_INVALID_EXCHANGE"
		return res_out
	if int(before_res["crowns"]) < cost_cr:
		res_out["error_key"] = "ERR_NOT_ENOUGH_CROWNS"
		return res_out

	after_res["crowns"] = int(after_res["crowns"]) - cost_cr
	after_res[clean_key] = int(after_res[clean_key]) + int(opts[clean_key])
	res_out["ok"] = true
	res_out["after"] = after_res
	return res_out


func preview_dispatch(squad_id: int, target_node: String, choice: String = "") -> Dictionary:
	var sidx: int = state.get_squad_index_by_id(squad_id)
	return CharterExpedition.preview_dispatch(state, sidx, target_node, choice, config)


func preview_beacon() -> Dictionary:
	return CharterExpedition.preview_beacon(state, config)


func apply_command(cmd: Dictionary) -> Dictionary:
	var cmd_type: String = str(cmd.get("type", "")).strip_edges().to_upper()
	var result: Dictionary = {"ok": false, "error_key": "ERR_UNKNOWN_COMMAND", "events": []}
	match cmd_type:
		"PLACE_BUILDING":
			result = _cmd_place_building(cmd)
		"UNDO_BUILD", "UNDO":
			result = _cmd_undo()
		"USE_SUPPLY_EXCHANGE":
			result = _cmd_supply_exchange(cmd)
		"COMMIT_WARD_PHASE":
			result = _cmd_commit_ward_phase(cmd)
		"PREVIEW_ROUTE":
			var sq_id: int = int(cmd.get("squad_id", 1))
			var tnode: String = str(cmd.get("target_node", ""))
			var choice: String = str(cmd.get("choice", ""))
			var prev: Dictionary = preview_dispatch(sq_id, tnode, choice)
			result = {
				"ok": bool(prev["ok"]),
				"error_key": str(prev["error_key"]),
				"events": [{"type": "ROUTE_PREVIEW", "preview": prev}],
			}
		"DISPATCH_SQUAD":
			result = _cmd_dispatch_squad(cmd)
		"LIGHT_BEACON":
			result = _cmd_light_beacon(cmd)
		"END_SEASON":
			result = _cmd_end_season(cmd)
		"RETRY_SEASON_3":
			result = _cmd_retry_season_3()
		"RESTART_RUN":
			var new_seed: int = int(cmd.get("seed", rng_seed))
			reset_rng(new_seed)
			_reset_state_from_config()
			result = {"ok": true, "error_key": "", "events": [{"type": "RUN_RESTARTED"}]}
	return result


func detect_archetype() -> String:
	var apoth_cnt: int = state.count_building(CharterTypes.BuildingKind.APOTHECARY)
	var bar_cnt: int = state.count_building(CharterTypes.BuildingKind.BARRACKS)
	var forge_cnt: int = state.count_building(CharterTypes.BuildingKind.FORGE)
	var marsh_v: int = int(state.visited_branches.get("marsh", 0))
	var crag_v: int = int(state.visited_branches.get("crag", 0))

	if crag_v > 0 and marsh_v == 0 and forge_cnt > 0:
		return "LC_ARCH_CRAG_FORGE"
	if marsh_v > 0 and crag_v == 0 and apoth_cnt > 0:
		return "LC_ARCH_MARSH_APOTHECARY"
	if bar_cnt > 0 and marsh_v > 0:
		return "LC_ARCH_BARRACKS_GRIT"
	return "LC_ARCH_HYBRID_WARDEN"


func compute_surplus_score() -> int:
	return (
		int(state.resources.get("crowns", 0))
		+ int(state.resources.get("timber", 0)) * 5
		+ int(state.resources.get("oil", 0)) * 6
		+ int(state.resources.get("gear", 0)) * 8
		+ int(state.resources.get("morale", 0)) * 10
	)


func get_state_dict() -> Dictionary:
	return state.to_dict()


func apply_state_dict(data: Dictionary) -> bool:
	var ok: bool = state.from_dict(data)
	if ok:
		_sync_derived_ward_state()
	return ok


func serialize_to_dict() -> Dictionary:
	var base: Dictionary = super.serialize_to_dict()
	if not season3_start_snapshot.is_empty():
		base["season3_start_snapshot"] = season3_start_snapshot.duplicate(true)
	return base


func deserialize_from_dict(data: Dictionary) -> bool:
	var ok: bool = super.deserialize_from_dict(data)
	if ok:
		var s3: Variant = data.get("season3_start_snapshot", {})
		if typeof(s3) == TYPE_DICTIONARY:
			season3_start_snapshot = (s3 as Dictionary).duplicate(true)
		else:
			season3_start_snapshot.clear()
	return ok


func _cmd_place_building(cmd: Dictionary) -> Dictionary:
	var pos: Vector2i = _parse_cmd_pos(cmd)
	var kind: int = _parse_cmd_kind(cmd.get("kind", CharterTypes.BuildingKind.NONE))
	var prev: Dictionary = preview_placement(pos, kind)
	if not bool(prev["ok"]):
		return {"ok": false, "error_key": str(prev["error_key"]), "events": []}

	push_undo_snapshot(serialize_to_dict())
	var cost: Dictionary = prev["cost"]
	state.resources["crowns"] = int(state.resources["crowns"]) - int(cost["crowns"])
	state.resources["timber"] = int(state.resources["timber"]) - int(cost["timber"])
	state.ward_grid[pos] = kind

	var bname: String = CharterTypes.building_to_string(kind)
	state.placed_counts[bname] = int(state.placed_counts.get(bname, 0)) + 1
	_sync_derived_ward_state()

	step_index += 1
	command_log.append({"type": "PLACE_BUILDING", "x": pos.x, "y": pos.y, "kind": bname})
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "BUILDING_PLACED",
				"pos": pos,
				"kind": kind,
				"new_links": prev["new_links"],
				"morale_delta": prev["morale_delta"],
				"yield_delta": prev["season_yield_delta"],
			}
		],
	}


func _cmd_undo() -> Dictionary:
	if not undo_last():
		return {"ok": false, "error_key": "ERR_NOTHING_TO_UNDO", "events": []}
	return {"ok": true, "error_key": "", "events": [{"type": "UNDONE"}]}


func _cmd_supply_exchange(cmd: Dictionary) -> Dictionary:
	var receive_key: String = str(cmd.get("receive", "timber")).strip_edges().to_lower()
	var prev: Dictionary = preview_supply_exchange(receive_key)
	if not bool(prev["ok"]):
		return {"ok": false, "error_key": str(prev["error_key"]), "events": []}

	push_undo_snapshot(serialize_to_dict())
	var after_res: Dictionary = prev["after"]
	for key: String in CharterTypes.RESOURCE_KEYS:
		state.resources[key] = int(after_res[key])
	state.exchange_used_this_season = true
	step_index += 1
	command_log.append({"type": "USE_SUPPLY_EXCHANGE", "receive": receive_key})
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "SUPPLY_EXCHANGED",
				"receive": receive_key,
				"amount": int(prev["receive_amount"]),
			}
		],
	}


func _cmd_commit_ward_phase(_cmd: Dictionary) -> Dictionary:
	if state.phase != CharterTypes.Phase.WARD_BUILD:
		return {"ok": false, "error_key": "ERR_WRONG_PHASE", "events": []}

	push_undo_snapshot(serialize_to_dict())
	var eval_res: Dictionary = evaluate_current_ward()
	_sync_derived_ward_state()

	var events: Array[Dictionary] = []
	if int(state.resources["morale"]) <= state.morale_min:
		state.phase = CharterTypes.Phase.LOST
		state.loss_reason_key = "LC_LOSS_MORALE_ZERO"
		state.loss_shortfalls = {"morale": {"have": 0, "need": 3}}
		step_index += 1
		command_log.append({"type": "COMMIT_WARD_PHASE"})
		events.append({"type": "CHARTER_LOST", "reason_key": state.loss_reason_key})
		return {"ok": true, "error_key": "", "events": events}

	var sy: Dictionary = eval_res["season_yield"]
	for rk: Variant in sy.keys():
		var kstr: String = str(rk)
		if state.resources.has(kstr):
			state.resources[kstr] = int(state.resources[kstr]) + int(sy[rk])

	var heal: int = int(eval_res["fatigue_heal"])
	if heal > 0:
		for i: int in range(state.squads.size()):
			var sq: Dictionary = state.squads[i]
			sq["fatigue"] = maxi(0, int(sq["fatigue"]) - heal)
			state.squads[i] = sq

	state.phase = CharterTypes.Phase.EXPEDITION_DISPATCH
	step_index += 1
	command_log.append({"type": "COMMIT_WARD_PHASE"})
	(
		events
		. append(
			{
				"type": "WARD_COMMITTED",
				"season_yield": sy,
				"fatigue_healed": heal,
			}
		)
	)
	return {"ok": true, "error_key": "", "events": events}


func _cmd_dispatch_squad(cmd: Dictionary) -> Dictionary:
	var squad_id: int = int(cmd.get("squad_id", 1))
	var target_node: String = str(cmd.get("target_node", "")).strip_edges().to_upper()
	var choice: String = str(cmd.get("choice", "")).strip_edges().to_lower()
	var sidx: int = state.get_squad_index_by_id(squad_id)

	var prev: Dictionary = CharterExpedition.preview_dispatch(
		state, sidx, target_node, choice, config
	)
	if not bool(prev["ok"]):
		return {"ok": false, "error_key": str(prev["error_key"]), "events": []}

	push_undo_snapshot(serialize_to_dict())
	var res: Dictionary = CharterExpedition.execute_dispatch(
		state, sidx, target_node, choice, config
	)
	_sync_derived_ward_state()
	step_index += 1
	(
		command_log
		. append(
			{
				"type": "DISPATCH_SQUAD",
				"squad_id": squad_id,
				"target_node": target_node,
				"choice": str(res["choice_used"]),
			}
		)
	)
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "SQUAD_DISPATCHED",
				"squad_id": squad_id,
				"from_node": str(res["from_node"]),
				"target_node": target_node,
				"antidote_used": bool(res["antidote_used"]),
				"shrine_lit": bool(res["will_light_shrine"]),
				"fatigue_after": int(res["fatigue_after"]),
			}
		],
	}


func _cmd_light_beacon(_cmd: Dictionary) -> Dictionary:
	var prev: Dictionary = CharterExpedition.preview_beacon(state, config)
	if not bool(prev["ok"]):
		return {"ok": false, "error_key": str(prev["error_key"]), "events": []}

	push_undo_snapshot(serialize_to_dict())
	CharterExpedition.execute_light_beacon(state, config)
	state.archetype_badge = detect_archetype()
	step_index += 1
	command_log.append({"type": "LIGHT_BEACON"})
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "BEACON_LIT",
				"archetype_badge": state.archetype_badge,
				"surplus_score": compute_surplus_score(),
			}
		],
	}


func _cmd_end_season(_cmd: Dictionary) -> Dictionary:
	if state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH:
		return {"ok": false, "error_key": "ERR_WRONG_PHASE", "events": []}

	push_undo_snapshot(serialize_to_dict())
	if state.season >= state.max_seasons:
		var beacon_check: Dictionary = preview_beacon()
		state.phase = CharterTypes.Phase.LOST
		state.loss_reason_key = "LC_LOSS_BEACON_UNLIT"
		state.loss_shortfalls = (beacon_check["shortfalls"] as Dictionary).duplicate(true)
		step_index += 1
		command_log.append({"type": "END_SEASON"})
		return {
			"ok": true,
			"error_key": "",
			"events":
			[
				{
					"type": "CHARTER_LOST",
					"reason_key": state.loss_reason_key,
					"shortfalls": state.loss_shortfalls,
				}
			],
		}

	state.season += 1
	state.phase = CharterTypes.Phase.WARD_BUILD
	state.exchange_used_this_season = false
	for i: int in range(state.squads.size()):
		var sq: Dictionary = state.squads[i]
		sq["dispatched_this_season"] = false
		state.squads[i] = sq

	step_index += 1
	command_log.append({"type": "END_SEASON"})
	if state.season == state.max_seasons:
		season3_start_snapshot = super.serialize_to_dict()
	return {
		"ok": true,
		"error_key": "",
		"events": [{"type": "SEASON_STARTED", "season": state.season}],
	}


func _cmd_retry_season_3() -> Dictionary:
	if season3_start_snapshot.is_empty():
		return {"ok": false, "error_key": "ERR_NO_SEASON3_SNAPSHOT", "events": []}
	var snap_copy: Dictionary = season3_start_snapshot.duplicate(true)
	undo_stack.clear()
	var ok: bool = super.deserialize_from_dict(snap_copy)
	season3_start_snapshot = snap_copy
	return {
		"ok": ok,
		"error_key": "" if ok else "ERR_SNAPSHOT_RESTORE",
		"events": [{"type": "SEASON_3_RETRIED"}],
	}


func _sync_derived_ward_state() -> void:
	var eval_res: Dictionary = evaluate_current_ward()
	var computed_morale: int = clampi(
		state.base_morale + state.event_morale_delta + int(eval_res["ward_morale_delta"]),
		state.morale_min,
		state.morale_max,
	)
	state.resources["morale"] = computed_morale
	var grit: int = int(eval_res["max_grit"])
	for i: int in range(state.squads.size()):
		var sq: Dictionary = state.squads[i]
		sq["max_grit"] = grit
		state.squads[i] = sq

	var cap: int = int(eval_res["squad_cap"])
	if cap > state.squads.size():
		(
			state
			. squads
			. append(
				{
					"id": 2,
					"name_key": "LC_SQUAD_2",
					"node_id": "N0",
					"fatigue": 0,
					"max_grit": grit,
					"dispatched_this_season": false,
				}
			)
		)


static func _parse_cmd_pos(cmd: Dictionary) -> Vector2i:
	if cmd.has("pos") and typeof(cmd["pos"]) == TYPE_VECTOR2I:
		return cmd["pos"] as Vector2i
	return Vector2i(int(cmd.get("x", -1)), int(cmd.get("y", -1)))


static func _parse_cmd_kind(raw: Variant) -> int:
	if typeof(raw) == TYPE_INT:
		return int(raw)
	return CharterTypes.string_to_building(str(raw))


static func _zero_yield_delta() -> Dictionary:
	return {
		"crowns": 0,
		"timber": 0,
		"oil": 0,
		"provisions": 0,
		"gear": 0,
		"antidotes": 0,
	}


static func _extract_links_touching(
	pos: Vector2i,
	all_links: Array,
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item: Variant in all_links:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			if (
				(d.get("from", Vector2i(-1, -1)) as Vector2i) == pos
				or ((d.get("to", Vector2i(-1, -1)) as Vector2i) == pos)
			):
				out.append(d)
	return out
