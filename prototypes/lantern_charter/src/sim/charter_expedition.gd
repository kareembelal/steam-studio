class_name CharterExpedition
extends RefCounted
## Pure deterministic 6-node frontier expedition & beacon ignition engine.


static func get_hop_cost(state: CharterState, config: Dictionary) -> Dictionary:
	var f_cfg: Dictionary = config.get("frontier", {})
	var base: Dictionary = f_cfg.get("hop_base_cost", {"oil": 1, "provisions": 1})
	var oil_cost: int = int(base.get("oil", 1))
	var prov_cost: int = int(base.get("provisions", 1))
	var fog_season: int = int(f_cfg.get("fog_season", 2))
	var fog_extra: int = int(f_cfg.get("fog_extra_oil", 1))
	var fog_active: bool = state.season == fog_season and not state.shrine_lit
	if fog_active:
		oil_cost += fog_extra
	return {
		"oil": oil_cost,
		"provisions": prov_cost,
		"fog_active": fog_active,
	}


static func get_valid_destinations(
	state: CharterState,
	squad_idx: int,
	config: Dictionary,
) -> Array[String]:
	if squad_idx < 0 or squad_idx >= state.squads.size():
		return []
	var sq: Dictionary = state.squads[squad_idx]
	if bool(sq.get("dispatched_this_season", false)):
		return []
	var cur_node: String = str(sq.get("node_id", "N0"))
	var edges: Dictionary = config.get("frontier", {}).get("edges", {})
	var raw_dests: Variant = edges.get(cur_node, [])
	var out: Array[String] = []
	if typeof(raw_dests) == TYPE_ARRAY:
		for d: Variant in raw_dests:
			out.append(str(d))
	return out


static func preview_dispatch(
	state: CharterState,
	squad_idx: int,
	target_node: String,
	choice: String,
	config: Dictionary,
) -> Dictionary:
	var before_res: Dictionary = state.resources.duplicate(true)
	var base_err: Dictionary = {
		"ok": false,
		"error_key": "",
		"squad_idx": squad_idx,
		"from_node": "",
		"target_node": target_node,
		"choice_used": choice,
		"hop_cost": get_hop_cost(state, config),
		"before": before_res,
		"after": before_res.duplicate(true),
		"fatigue_before": 0,
		"fatigue_after": 0,
		"max_grit": state.base_squad_grit,
		"antidote_used": false,
		"can_pay_toll": false,
		"can_reinforce": false,
		"will_claim": false,
		"will_light_shrine": false,
	}

	if state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH:
		base_err["error_key"] = "ERR_WRONG_PHASE"
		return base_err
	if squad_idx < 0 or squad_idx >= state.squads.size():
		base_err["error_key"] = "ERR_INVALID_SQUAD"
		return base_err

	var sq: Dictionary = state.squads[squad_idx]
	var from_node: String = str(sq.get("node_id", "N0"))
	base_err["from_node"] = from_node
	base_err["fatigue_before"] = int(sq.get("fatigue", 0))
	base_err["fatigue_after"] = int(sq.get("fatigue", 0))
	base_err["max_grit"] = int(sq.get("max_grit", state.base_squad_grit))

	if bool(sq.get("dispatched_this_season", false)):
		base_err["error_key"] = "ERR_SQUAD_ALREADY_DISPATCHED"
		return base_err
	if int(sq.get("fatigue", 0)) >= int(sq.get("max_grit", state.base_squad_grit)):
		base_err["error_key"] = "ERR_SQUAD_EXHAUSTED"
		return base_err

	var valid_dests: Array[String] = get_valid_destinations(state, squad_idx, config)
	if target_node not in valid_dests:
		base_err["error_key"] = "ERR_NODE_NOT_ADJACENT"
		return base_err

	var nodes_cfg: Dictionary = config.get("frontier", {}).get("nodes", {})
	if not nodes_cfg.has(target_node):
		base_err["error_key"] = "ERR_UNKNOWN_NODE"
		return base_err
	var node_cfg: Dictionary = nodes_cfg[target_node]
	var hop_cost: Dictionary = base_err["hop_cost"]

	var after_res: Dictionary = before_res.duplicate(true)
	if int(after_res["oil"]) < int(hop_cost["oil"]):
		base_err["error_key"] = "ERR_NOT_ENOUGH_OIL"
		return base_err
	if int(after_res["provisions"]) < int(hop_cost["provisions"]):
		base_err["error_key"] = "ERR_NOT_ENOUGH_PROVISIONS"
		return base_err

	after_res["oil"] = int(after_res["oil"]) - int(hop_cost["oil"])
	after_res["provisions"] = int(after_res["provisions"]) - int(hop_cost["provisions"])

	var req_check: String = _check_node_requirements(state, sq, node_cfg)
	if req_check != "":
		base_err["error_key"] = req_check
		return base_err

	var already_claimed: bool = bool(state.claimed_nodes.get(target_node, false))
	var hazard: String = str(node_cfg.get("hazard", "none"))
	var resolved_choice: String = choice.strip_edges().to_lower()

	if hazard == "toll_bridge" and not state.n2_reinforced and not already_claimed:
		var choices_cfg: Dictionary = node_cfg.get("choices", {})
		var toll_crowns: int = int(choices_cfg.get("toll", {}).get("crowns", 12))
		var reinf_gear: int = int(choices_cfg.get("reinforce", {}).get("gear", 2))
		var can_toll: bool = int(after_res["crowns"]) >= toll_crowns
		var can_reinf: bool = int(after_res["gear"]) >= reinf_gear
		base_err["can_pay_toll"] = can_toll
		base_err["can_reinforce"] = can_reinf
		if resolved_choice == "":
			resolved_choice = "reinforce" if can_reinf else "toll"
		base_err["choice_used"] = resolved_choice
		if resolved_choice == "reinforce":
			if not can_reinf:
				base_err["error_key"] = "ERR_NOT_ENOUGH_GEAR"
				return base_err
			after_res["gear"] = int(after_res["gear"]) - reinf_gear
		elif resolved_choice == "toll":
			if not can_toll:
				base_err["error_key"] = "ERR_NOT_ENOUGH_CROWNS"
				return base_err
			after_res["crowns"] = int(after_res["crowns"]) - toll_crowns
		else:
			base_err["error_key"] = "ERR_INVALID_CHOICE"
			return base_err

	var fatigue_after: int = int(sq.get("fatigue", 0))
	var antidote_used: bool = false
	if hazard == "miasma" or hazard == "deep_miasma":
		var m_fat: int = int(node_cfg.get("miasma_fatigue", 2))
		if int(after_res["antidotes"]) >= 1:
			after_res["antidotes"] = int(after_res["antidotes"]) - 1
			antidote_used = true
		else:
			fatigue_after += m_fat

	var will_claim: bool = not already_claimed
	var will_light_shrine: bool = false
	if will_claim:
		var yield_cfg: Dictionary = node_cfg.get("yield", {})
		for rkey: Variant in yield_cfg.keys():
			var rk: String = str(rkey)
			if rk == "morale":
				after_res["morale"] = clampi(
					int(after_res["morale"]) + int(yield_cfg[rkey]),
					state.morale_min,
					state.morale_max,
				)
			elif after_res.has(rk):
				after_res[rk] = int(after_res[rk]) + int(yield_cfg[rkey])
		if bool(node_cfg.get("lights_shrine", false)) and not state.shrine_lit:
			will_light_shrine = true

	return {
		"ok": true,
		"error_key": "",
		"squad_idx": squad_idx,
		"from_node": from_node,
		"target_node": target_node,
		"choice_used": resolved_choice,
		"hop_cost": hop_cost,
		"before": before_res,
		"after": after_res,
		"fatigue_before": int(sq.get("fatigue", 0)),
		"fatigue_after": fatigue_after,
		"max_grit": int(sq.get("max_grit", state.base_squad_grit)),
		"antidote_used": antidote_used,
		"can_pay_toll": bool(base_err["can_pay_toll"]),
		"can_reinforce": bool(base_err["can_reinforce"]),
		"will_claim": will_claim,
		"will_light_shrine": will_light_shrine,
	}


static func execute_dispatch(
	state: CharterState,
	squad_idx: int,
	target_node: String,
	choice: String,
	config: Dictionary,
) -> Dictionary:
	var prev: Dictionary = preview_dispatch(state, squad_idx, target_node, choice, config)
	if not bool(prev.get("ok", false)):
		return prev

	var node_cfg: Dictionary = config.get("frontier", {}).get("nodes", {}).get(target_node, {})
	var morale_gain: int = 0
	if bool(prev["will_claim"]):
		var yield_cfg: Dictionary = node_cfg.get("yield", {})
		morale_gain = int(yield_cfg.get("morale", 0))
		state.event_morale_delta += morale_gain

	var after_res: Dictionary = prev["after"]
	for key: String in CharterTypes.RESOURCE_KEYS:
		state.resources[key] = int(after_res.get(key, state.resources.get(key, 0)))

	var sq: Dictionary = state.squads[squad_idx]
	sq["node_id"] = target_node
	sq["fatigue"] = int(prev["fatigue_after"])
	sq["dispatched_this_season"] = true
	state.squads[squad_idx] = sq

	state.visited_nodes[target_node] = true
	state.claimed_nodes[target_node] = true
	if target_node == "N2" and str(prev["choice_used"]) == "reinforce":
		state.n2_reinforced = true
	if bool(prev["will_light_shrine"]):
		state.shrine_lit = true

	var branch: String = str(node_cfg.get("branch", ""))
	if branch == "marsh" or branch == "crag":
		state.visited_branches[branch] = int(state.visited_branches.get(branch, 0)) + 1

	return prev


static func preview_beacon(state: CharterState, config: Dictionary) -> Dictionary:
	var n5_cfg: Dictionary = config.get("frontier", {}).get("nodes", {}).get("N5", {})
	var cost_cfg: Dictionary = n5_cfg.get("ignition_cost", {"timber": 8, "oil": 3, "gear": 2})
	var need_tim: int = int(cost_cfg.get("timber", 8))
	var need_oil: int = int(cost_cfg.get("oil", 3))
	var need_gear: int = int(cost_cfg.get("gear", 2))
	var min_morale: int = int(n5_cfg.get("min_morale", 3))

	var has_squad_at_n5: bool = false
	var has_fresh_squad_at_n5: bool = false
	var best_fatigue: int = 99
	var best_grit: int = state.base_squad_grit
	for sq: Dictionary in state.squads:
		if str(sq.get("node_id", "")) == "N5":
			has_squad_at_n5 = true
			var fat: int = int(sq.get("fatigue", 0))
			var grit: int = int(sq.get("max_grit", state.base_squad_grit))
			if fat < best_fatigue:
				best_fatigue = fat
				best_grit = grit
			if fat < grit:
				has_fresh_squad_at_n5 = true

	var shortfalls: Dictionary = {}
	if not has_squad_at_n5:
		shortfalls["squad_at_n5"] = {"have": 0, "need": 1}
	elif not has_fresh_squad_at_n5:
		shortfalls["squad_grit"] = {"have": best_fatigue, "need": best_grit}
	if int(state.resources.get("timber", 0)) < need_tim:
		shortfalls["timber"] = {"have": int(state.resources.get("timber", 0)), "need": need_tim}
	if int(state.resources.get("oil", 0)) < need_oil:
		shortfalls["oil"] = {"have": int(state.resources.get("oil", 0)), "need": need_oil}
	if int(state.resources.get("gear", 0)) < need_gear:
		shortfalls["gear"] = {"have": int(state.resources.get("gear", 0)), "need": need_gear}
	if int(state.resources.get("morale", 0)) < min_morale:
		shortfalls["morale"] = {"have": int(state.resources.get("morale", 0)), "need": min_morale}

	var before_res: Dictionary = state.resources.duplicate(true)
	var after_res: Dictionary = before_res.duplicate(true)
	var ok: bool = state.phase == CharterTypes.Phase.EXPEDITION_DISPATCH and shortfalls.is_empty()
	var err_key: String = ""
	if state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH:
		err_key = "ERR_WRONG_PHASE"
	elif not has_squad_at_n5:
		err_key = "ERR_NO_SQUAD_AT_BEACON"
	elif not has_fresh_squad_at_n5:
		err_key = "ERR_SQUAD_EXHAUSTED"
	elif shortfalls.has("morale"):
		err_key = "ERR_MORALE_TOO_LOW"
	elif not shortfalls.is_empty():
		err_key = "ERR_BEACON_SHORTFALL"

	if ok:
		after_res["timber"] = int(after_res["timber"]) - need_tim
		after_res["oil"] = int(after_res["oil"]) - need_oil
		after_res["gear"] = int(after_res["gear"]) - need_gear

	return {
		"ok": ok,
		"error_key": err_key,
		"shortfalls": shortfalls,
		"before": before_res,
		"after": after_res,
		"cost": {"timber": need_tim, "oil": need_oil, "gear": need_gear},
		"min_morale": min_morale,
	}


static func execute_light_beacon(state: CharterState, config: Dictionary) -> Dictionary:
	var prev: Dictionary = preview_beacon(state, config)
	if not bool(prev.get("ok", false)):
		return prev
	var after_res: Dictionary = prev["after"]
	for key: String in CharterTypes.RESOURCE_KEYS:
		state.resources[key] = int(after_res.get(key, state.resources.get(key, 0)))
	state.beacon_lit = true
	state.phase = CharterTypes.Phase.WON
	return prev


static func _check_node_requirements(
	state: CharterState,
	squad: Dictionary,
	node_cfg: Dictionary,
) -> String:
	var req_gear: int = int(node_cfg.get("req_min_gear", 0))
	var req_squads: int = int(node_cfg.get("req_or_min_squads", 0))
	if req_gear > 0 or req_squads > 0:
		var has_gear: bool = req_gear > 0 and int(state.resources.get("gear", 0)) >= req_gear
		var has_squads: bool = req_squads > 0 and state.squads.size() >= req_squads
		if not has_gear and not has_squads:
			return "ERR_NODE_REQUIREMENT"
	if str(node_cfg.get("hazard", "none")) == "deep_miasma":
		var has_tincture: bool = int(state.resources.get("antidotes", 0)) >= 1
		var has_grit: bool = int(squad.get("max_grit", state.base_squad_grit)) >= 6
		if not has_tincture and not has_grit:
			return "ERR_DEEP_MIASMA_UNPREPARED"
	return ""
