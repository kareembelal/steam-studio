class_name BrineSim
extends BaseSim
## Pure deterministic BRINEWORKS simulation (zero Node/SceneTree/float coords).
## Implements coupled byproducts, 180t/120t integer Salt boost, amphibious Dredger, and C-01.

var state: BrineState = BrineState.new()
var cycle_snapshots: Array[Dictionary] = []

# Cached reverse-BFS pipe routing tables rebuilt only when topology or consumer availability shifts
var _topology_dirty: bool = true
var _last_accept_sig: String = ""
# Schema: { int ResId -> Dictionary { Vector2i pipe_pos -> Vector2i next_pipe_or_machine_pos } }
var _route_next: Dictionary = {}
# Schema: { int ResId -> Dictionary { Vector2i pipe_pos -> int bfs_distance } }
var _route_dist: Dictionary = {}


func _init(initial_seed: int = 42019) -> void:
	super(initial_seed)
	proto_id = "brineworks"


func load_default_island(path: String = BrineState.DEFAULT_ISLAND_PATH) -> bool:
	reset_rng(rng_seed)
	step_index = 0
	command_log.clear()
	undo_stack.clear()
	cycle_snapshots.clear()
	var ok: bool = state.load_island_json(path)
	if ok:
		BrineCommands.recompute_pipe_masks(state)
		_topology_dirty = true
		_last_accept_sig = ""
		_update_flood_flags()
		_record_cycle_snapshot()
	return ok


func get_state_dict() -> Dictionary:
	return state.to_dict()


func apply_state_dict(payload: Dictionary) -> bool:
	var ok: bool = state.from_dict(payload)
	if ok:
		_topology_dirty = true
		_last_accept_sig = ""
	return ok


func apply_command(cmd: Dictionary) -> Dictionary:
	var cmd_type: String = str(cmd.get("type", "")).to_upper()
	if cmd_type == "UNDO":
		var undone: bool = undo_last()
		if undone:
			_topology_dirty = true
			_last_accept_sig = ""
			return {"ok": true, "error_key": "", "events": [{"type": "UNDONE"}]}
		return {"ok": false, "error_key": "BW_ERR_NO_UNDO", "events": []}

	if cmd_type == "REWIND_SNAPSHOT":
		var back_cycles: int = int(cmd.get("cycles", 2))
		return _rewind_cycles(back_cycles)

	var pre_snap: Dictionary = serialize_to_dict()
	var res: Dictionary = _dispatch_mutating_command(cmd_type, cmd)
	if bool(res.get("ok", false)):
		push_undo_snapshot(pre_snap)
		command_log.append(cmd.duplicate(true))
		_topology_dirty = true
		_last_accept_sig = ""
		_update_flood_flags()
	return res


func step_tick() -> Array[Dictionary]:
	if state.outcome != BrineTypes.Outcome.PLAYING:
		return []

	var events: Array[Dictionary] = []
	if state.tick_in_cycle == 0:
		_record_cycle_snapshot()

	# 1. Update Spring Tide clock & machine flooded flags (Amphibious Dredger & Pump float!)
	var new_tide: int = (
		1
		if (
			state.cycle >= BrineTypes.SPRING_TIDE_START
			and state.cycle <= BrineTypes.SPRING_TIDE_END
		)
		else 0
	)
	if new_tide != state.tide_level:
		state.tide_level = new_tide
		(
			events
			. append(
				{
					"type": "TIDE_STARTED" if new_tide == 1 else "TIDE_RECEDED",
					"cycle": state.cycle,
				}
			)
		)

	var flooded_count: int = _update_flood_flags()
	# C-01 Carryover Fix: Salt Boost pauses whenever Dome HP < 100% OR any refinery is flooded
	if state.dome_integrity < 100:
		state.salt_boost_active = false
		state.salt_boost_paused_reason = "DOME_DAMAGED"
	elif flooded_count > 0:
		state.salt_boost_active = false
		state.salt_boost_paused_reason = "MACHINES_FLOODED"

	# 2. Pipe transport & direct 1-tile port transfer (1 unit per 20 ticks)
	if step_index % BrineTypes.PIPE_TRANSFER_TICKS == 0:
		_step_pipes_and_ejects(events)

	# 3. Advance integer machine craft timers (strictly sorted by machine_id ascending)
	_step_machines(events)

	# Immediate Win check upon 20th Sea-Glass Block delivered with intact Colony Dome
	if state.floodgate_delivered >= BrineTypes.TARGET_SEAGLASS and state.dome_integrity > 0:
		state.outcome = BrineTypes.Outcome.WON
		state.win_cycle = state.cycle
		events.append({"type": "GAME_WON", "cycle": state.cycle})
		step_index += 1
		return events

	# 4. End-of-cycle Dome water/salt evaluation & 2-cycle Bittern corrosion
	if state.tick_in_cycle == BrineTypes.TICKS_PER_CYCLE - 1:
		_evaluate_end_of_cycle(flooded_count, events)
	else:
		state.tick_in_cycle += 1

	step_index += 1
	return events


func get_par_rank_key() -> String:
	if state.win_cycle <= BrineTypes.GOLD_PAR_CYCLE:
		return "BW_RANK_GOLD"
	if state.win_cycle <= BrineTypes.SILVER_PAR_CYCLE:
		return "BW_RANK_SILVER"
	return "BW_RANK_BRONZE"


func _dispatch_mutating_command(cmd_type: String, cmd: Dictionary) -> Dictionary:
	match cmd_type:
		"PLACE_MACHINE":
			var kind: int = int(cmd.get("kind", -1))
			var pos: Vector2i = Vector2i(int(cmd.get("x", -1)), int(cmd.get("y", -1)))
			return BrineCommands.place_machine(state, kind, pos)
		"PLACE_PIPE_PATH":
			var pts: Array[Vector2i] = _parse_vec_array(cmd.get("points", []))
			return BrineCommands.place_pipe_path(state, pts)
		"REMOVE_RECT":
			var p0: Vector2i = Vector2i(int(cmd.get("x0", -1)), int(cmd.get("y0", -1)))
			var p1: Vector2i = Vector2i(int(cmd.get("x1", -1)), int(cmd.get("y1", -1)))
			return BrineCommands.remove_rect(state, p0, p1)
		"STAMP_BLUEPRINT":
			var origin: Vector2i = Vector2i(int(cmd.get("x", -1)), int(cmd.get("y", -1)))
			var bp: Dictionary = cmd.get("blueprint", {}) as Dictionary
			if bp.is_empty():
				bp = BrineBlueprint.get_default_refinery_trio()
			return BrineCommands.stamp_blueprint(state, origin, bp)
		"DRAG_RELOCATE_DISTRICT":
			var p0: Vector2i = Vector2i(int(cmd.get("x0", -1)), int(cmd.get("y0", -1)))
			var p1: Vector2i = Vector2i(int(cmd.get("x1", -1)), int(cmd.get("y1", -1)))
			var delta: Vector2i = Vector2i(int(cmd.get("dx", 0)), int(cmd.get("dy", 0)))
			return BrineCommands.drag_relocate_district(state, p0, p1, delta)
	return {"ok": false, "error_key": "ERR_UNKNOWN_CMD", "events": []}


func _update_flood_flags() -> int:
	var flooded_count: int = 0
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		var elev: int = state.get_elev(m["pos"] as Vector2i)
		var is_flooded: bool = (
			state.tide_level == 1
			and elev == BrineTypes.TileElev.SHOAL
			and not bool(m["amphibious"])
		)
		m["flooded"] = is_flooded
		if is_flooded:
			flooded_count += 1
	return flooded_count


func _step_pipes_and_ejects(events: Array[Dictionary]) -> void:
	_ensure_routes_current()
	var pipe_positions: Array[Vector2i] = state.get_sorted_pipe_positions()

	# Pass 1: Decay EMA and deliver packets already 1-tile adjacent to an accepting consumer
	var movables: Array[Dictionary] = []
	for pos: Vector2i in pipe_positions:
		var pd: Dictionary = state.pipes[pos]
		pd["flow_rate_ema"] = maxi(0, int(pd["flow_rate_ema"]) - 8)
		var qty: int = int(pd["cargo_qty"])
		if qty <= 0 or int(pd["last_move_tick"]) == step_index:
			continue
		var res_id: int = int(pd["cargo_res"])
		if _try_deliver_to_adjacent_machine(pos, res_id, qty, events):
			pd["cargo_qty"] = 0
			pd["cargo_res"] = BrineTypes.ResId.NONE
			pd["flow_rate_ema"] = mini(100, int(pd["flow_rate_ema"]) + 45)
			continue
		var route_map: Dictionary = _route_next.get(res_id, {}) as Dictionary
		if route_map.has(pos):
			var dist_map: Dictionary = _route_dist.get(res_id, {}) as Dictionary
			(
				movables
				. append(
					{
						"pos": pos,
						"next": route_map[pos] as Vector2i,
						"dist": int(dist_map.get(pos, 9999)),
					}
				)
			)

	# Pass 1b: Let refined machine outputs claim vacated adjacent pipes before intake pipes refill
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		var kind: int = int(m["kind"])
		if (
			bool(m["flooded"])
			or kind == BrineTypes.MachineKind.PUMP
			or kind == BrineTypes.MachineKind.DREDGER
		):
			continue
		if not (m["out_buf"] as Dictionary).is_empty():
			_eject_machine_outputs(m, events)

	# Pass 2: Advance packets closest-to-destination first for symmetric 1-tile/20t flow
	movables.sort_custom(_sort_movable_by_dist)
	for item: Dictionary in movables:
		var pos: Vector2i = item["pos"] as Vector2i
		var nxt: Vector2i = item["next"] as Vector2i
		var pd: Dictionary = state.pipes[pos]
		var qty: int = int(pd["cargo_qty"])
		if qty <= 0 or int(pd["last_move_tick"]) == step_index or not state.pipes.has(nxt):
			continue
		var npd: Dictionary = state.pipes[nxt]
		var res_id: int = int(pd["cargo_res"])
		if int(npd["cargo_qty"]) == 0:
			npd["cargo_res"] = res_id
			npd["cargo_qty"] = qty
			npd["last_move_tick"] = step_index
			npd["flow_rate_ema"] = mini(100, int(npd["flow_rate_ema"]) + 40)
			pd["cargo_qty"] = 0
			pd["cargo_res"] = BrineTypes.ResId.NONE
			pd["flow_rate_ema"] = mini(100, int(pd["flow_rate_ema"]) + 35)
		elif int(npd["last_move_tick"]) != step_index:
			# Atomic counter-flow swap if adjacent pipe wants to cross into pos (0 mass lost)
			var other_res: int = int(npd["cargo_res"])
			var other_routes: Dictionary = _route_next.get(other_res, {}) as Dictionary
			if other_routes.has(nxt) and (other_routes[nxt] as Vector2i) == pos:
				var other_qty: int = int(npd["cargo_qty"])
				npd["cargo_res"] = res_id
				npd["cargo_qty"] = qty
				npd["last_move_tick"] = step_index
				npd["flow_rate_ema"] = mini(100, int(npd["flow_rate_ema"]) + 35)
				pd["cargo_res"] = other_res
				pd["cargo_qty"] = other_qty
				pd["last_move_tick"] = step_index
				pd["flow_rate_ema"] = mini(100, int(pd["flow_rate_ema"]) + 35)

	# Pass 3: Eject remaining outputs (Pumps, Dredgers, and newly cleared refined exits)
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		if bool(m["flooded"]):
			continue
		if not (m["out_buf"] as Dictionary).is_empty():
			_eject_machine_outputs(m, events)


func _eject_machine_outputs(m: Dictionary, events: Array[Dictionary]) -> void:
	var pos: Vector2i = m["pos"] as Vector2i
	var out_buf: Dictionary = m["out_buf"]
	for res_id: int in BrineTypes.ALL_RESOURCES:
		var avail: int = int(out_buf.get(res_id, 0))
		if avail <= 0:
			continue
		if _try_deliver_to_adjacent_machine(pos, res_id, 1, events):
			_dec_buf(out_buf, res_id, 1)
			continue
		if not _any_consumer_wants(res_id):
			continue
		var route_map: Dictionary = _route_next.get(res_id, {}) as Dictionary
		var dist_map: Dictionary = _route_dist.get(res_id, {}) as Dictionary
		var best_nb: Vector2i = Vector2i(-1, -1)
		var best_dist: int = 999999
		for d: Vector2i in BrineTypes.CARDINAL_DIRS:
			var nb: Vector2i = pos + d
			if not state.pipes.has(nb) or not route_map.has(nb):
				continue
			var npd: Dictionary = state.pipes[nb]
			if int(npd["cargo_qty"]) != 0:
				continue
			var nd: int = int(dist_map.get(nb, 999999))
			if nd < best_dist:
				best_dist = nd
				best_nb = nb
		if best_nb.x >= 0:
			var chosen: Dictionary = state.pipes[best_nb]
			chosen["cargo_res"] = res_id
			chosen["cargo_qty"] = 1
			chosen["last_move_tick"] = step_index
			chosen["flow_rate_ema"] = mini(100, int(chosen["flow_rate_ema"]) + 40)
			_dec_buf(out_buf, res_id, 1)


func _try_deliver_to_adjacent_machine(
	from_pos: Vector2i, res_id: int, qty: int, events: Array[Dictionary]
) -> bool:
	for d: Vector2i in BrineTypes.CARDINAL_DIRS:
		var nb: Vector2i = from_pos + d
		if not state.machine_at.has(nb):
			continue
		var mid: int = int(state.machine_at[nb])
		var target: Dictionary = state.machines[mid]
		if _can_machine_receive(target, res_id):
			_deliver_to_machine(target, res_id, qty, events)
			return true
	return false


func _can_machine_receive(target: Dictionary, res_id: int) -> bool:
	if bool(target["flooded"]):
		return false
	var kind: int = int(target["kind"])
	if not BrineTypes.machine_accepts_res(kind, res_id):
		return false
	if kind == BrineTypes.MachineKind.DOME or kind == BrineTypes.MachineKind.FLOODGATE:
		return true
	var in_buf: Dictionary = target["in_buf"]
	return int(in_buf.get(res_id, 0)) < BrineTypes.INPUT_CAP


func _machine_wants_supply(target: Dictionary, res_id: int) -> bool:
	# Hysteresis cutoff (8 vs INPUT_CAP 12) lets in-flight packets drain cleanly without plugging pipes
	if bool(target["flooded"]):
		return false
	var kind: int = int(target["kind"])
	if not BrineTypes.machine_accepts_res(kind, res_id):
		return false
	if kind == BrineTypes.MachineKind.DOME or kind == BrineTypes.MachineKind.FLOODGATE:
		return true
	var in_buf: Dictionary = target["in_buf"]
	return int(in_buf.get(res_id, 0)) < BrineTypes.OUTPUT_CAP


func _any_consumer_wants(res_id: int) -> bool:
	for mid: int in state.get_sorted_machine_ids():
		if _machine_wants_supply(state.machines[mid], res_id):
			return true
	return false


func _deliver_to_machine(
	target: Dictionary, res_id: int, qty: int, events: Array[Dictionary]
) -> void:
	var kind: int = int(target["kind"])
	if kind == BrineTypes.MachineKind.DOME:
		if res_id == BrineTypes.ResId.WATER:
			state.cycle_water_received += qty
		elif res_id == BrineTypes.ResId.SALT:
			state.cycle_salt_received += qty
		return
	if kind == BrineTypes.MachineKind.FLOODGATE:
		if res_id == BrineTypes.ResId.SEAGLASS:
			state.floodgate_delivered += qty
			(
				events
				. append(
					{
						"type": "SEAGLASS_DELIVERED",
						"total": state.floodgate_delivered,
					}
				)
			)
		return
	var in_buf: Dictionary = target["in_buf"]
	in_buf[res_id] = int(in_buf.get(res_id, 0)) + qty


func _step_machines(events: Array[Dictionary]) -> void:
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		if bool(m["flooded"]):
			continue
		var kind: int = int(m["kind"])
		var period: int = BrineTypes.get_craft_period(kind, state.salt_boost_active)
		if period <= 0:
			continue

		var outputs: Dictionary = BrineTypes.get_recipe_outputs(kind)
		var out_buf: Dictionary = m["out_buf"]
		var blocked_out: bool = false
		for r_key: Variant in outputs.keys():
			var rk_check: int = int(r_key)
			if rk_check == BrineTypes.ResId.SALT:
				continue
			if int(out_buf.get(rk_check, 0)) >= BrineTypes.OUTPUT_CAP:
				blocked_out = true
				break
		if blocked_out:
			m["stall_ticks"] = int(m["stall_ticks"]) + 1
			continue

		var inputs: Dictionary = BrineTypes.get_recipe_inputs(kind)
		var in_buf: Dictionary = m["in_buf"]
		var has_inputs: bool = true
		for r_key: Variant in inputs.keys():
			if int(in_buf.get(int(r_key), 0)) < int(inputs[r_key]):
				has_inputs = false
				break
		if not has_inputs:
			continue

		m["stall_ticks"] = 0
		var prog: int = int(m["craft_progress_ticks"]) + 1
		if prog >= period:
			for r_key: Variant in inputs.keys():
				_dec_buf(in_buf, int(r_key), int(inputs[r_key]))
			for r_key: Variant in outputs.keys():
				var rk: int = int(r_key)
				var next_qty: int = int(out_buf.get(rk, 0)) + int(outputs[r_key])
				if rk == BrineTypes.ResId.SALT:
					next_qty = mini(BrineTypes.OUTPUT_CAP, next_qty)
				out_buf[rk] = next_qty
			m["craft_progress_ticks"] = 0
			events.append({"type": "CRAFT_DONE", "id": mid, "kind": kind})
		else:
			m["craft_progress_ticks"] = prog


func _evaluate_end_of_cycle(flooded_count: int, events: Array[Dictionary]) -> void:
	var demand: int = BrineTypes.get_dome_water_demand(state.cycle)
	state.last_cycle_water_received = state.cycle_water_received
	state.last_cycle_water_demand = demand

	if state.cycle_water_received < demand:
		state.dome_integrity = maxi(0, state.dome_integrity - BrineTypes.DOME_STARVE_DAMAGE)
		(
			events
			. append(
				{
					"type": "DOME_STARVED",
					"cycle": state.cycle,
					"integrity": state.dome_integrity,
				}
			)
		)

	var had_boost: bool = state.salt_boost_active
	if (
		state.dome_integrity == 100
		and flooded_count == 0
		and state.cycle_salt_received >= BrineTypes.DOME_SALT_FOR_BOOST
	):
		state.salt_boost_active = true
		state.salt_boost_paused_reason = ""
		if not had_boost:
			events.append({"type": "SALT_BOOST_ON", "cycle": state.cycle})
	else:
		state.salt_boost_active = false
		if state.dome_integrity < 100:
			state.salt_boost_paused_reason = "DOME_DAMAGED"
		elif flooded_count > 0:
			state.salt_boost_paused_reason = "MACHINES_FLOODED"
		else:
			state.salt_boost_paused_reason = "NO_SALT"

	_evaluate_bittern_corrosion(events)
	# Retain <=1 unit Dome cistern smoothing carryover (never rescues 2/4 deficit)
	var water_carry: int = clampi(state.cycle_water_received - demand, 0, 1)
	state.cycle_water_received = water_carry
	state.cycle_salt_received = 0

	if state.dome_integrity <= 0:
		state.outcome = BrineTypes.Outcome.LOST_DOME
		events.append({"type": "GAME_LOST", "reason": "DOME", "cycle": state.cycle})
		return

	if state.cycle >= BrineTypes.MAX_CYCLES:
		if state.floodgate_delivered >= BrineTypes.TARGET_SEAGLASS:
			state.outcome = BrineTypes.Outcome.WON
			state.win_cycle = state.cycle
			events.append({"type": "GAME_WON", "cycle": state.cycle})
		else:
			state.outcome = BrineTypes.Outcome.LOST_SURGE
			events.append({"type": "GAME_LOST", "reason": "SURGE", "cycle": state.cycle})
		return

	state.cycle += 1
	state.tick_in_cycle = 0


func _evaluate_bittern_corrosion(events: Array[Dictionary]) -> void:
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		if int(m["kind"]) != BrineTypes.MachineKind.EVAPORATOR or bool(m["flooded"]):
			continue
		var out_buf: Dictionary = m["out_buf"]
		var bittern_qty: int = int(out_buf.get(BrineTypes.ResId.BITTERN, 0))
		if bittern_qty >= 2:
			var cycs: int = int(m["bittern_stall_cycles"]) + 1
			m["bittern_stall_cycles"] = cycs
			if cycs >= BrineTypes.BITTERN_CORRODE_CYCLES:
				var pos: Vector2i = m["pos"] as Vector2i
				for d: Vector2i in BrineTypes.CARDINAL_DIRS:
					var nb: Vector2i = pos + d
					if (
						state.in_bounds(nb)
						and state.get_elev(nb) >= BrineTypes.TileElev.SHOAL
						and not state.machine_at.has(nb)
						and not state.pipes.has(nb)
						and not state.is_corroded(nb)
					):
						state.set_corroded(nb, true)
						events.append({"type": "BITTERN_CORRODE", "pos": nb})
						break
				m["bittern_stall_cycles"] = 0
		else:
			m["bittern_stall_cycles"] = 0


func _ensure_routes_current() -> void:
	var sig: String = _compute_accept_signature()
	if not _topology_dirty and sig == _last_accept_sig:
		return
	_topology_dirty = false
	_last_accept_sig = sig
	_route_next.clear()
	_route_dist.clear()
	for res_id: int in BrineTypes.ALL_RESOURCES:
		_build_reverse_bfs(res_id)


func _compute_accept_signature() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		var kind: int = int(m["kind"])
		if kind == BrineTypes.MachineKind.PUMP or kind == BrineTypes.MachineKind.DREDGER:
			continue
		var mask: int = 0
		for res_id: int in BrineTypes.ALL_RESOURCES:
			if _can_machine_receive(m, res_id):
				mask |= (1 << res_id)
		parts.append("%d:%d" % [mid, mask])
	return "|".join(parts)


func _build_reverse_bfs(res_id: int) -> void:
	# Multi-source reverse BFS from every non-flooded, non-full consumer of res_id
	var next_map: Dictionary = {}
	var dist_map: Dictionary = {}
	var queue: Array[Vector2i] = []
	var head: int = 0

	for mid: int in state.get_sorted_machine_ids():
		var m: Dictionary = state.machines[mid]
		if not _can_machine_receive(m, res_id):
			continue
		var mpos: Vector2i = m["pos"] as Vector2i
		for d: Vector2i in BrineTypes.CARDINAL_DIRS:
			var nb: Vector2i = mpos + d
			if state.pipes.has(nb) and not next_map.has(nb):
				next_map[nb] = mpos
				dist_map[nb] = 1
				queue.append(nb)

	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var next_d: int = int(dist_map[cur]) + 1
		for d: Vector2i in BrineTypes.CARDINAL_DIRS:
			var nb: Vector2i = cur + d
			if state.pipes.has(nb) and not next_map.has(nb):
				next_map[nb] = cur
				dist_map[nb] = next_d
				queue.append(nb)

	_route_next[res_id] = next_map
	_route_dist[res_id] = dist_map


static func _sort_movable_by_dist(a: Dictionary, b: Dictionary) -> bool:
	var da: int = int(a["dist"])
	var db: int = int(b["dist"])
	if da != db:
		return da < db
	var pa: Vector2i = a["pos"] as Vector2i
	var pb: Vector2i = b["pos"] as Vector2i
	return (pa.y * 1024 + pa.x) < (pb.y * 1024 + pb.x)


func _record_cycle_snapshot() -> void:
	var snap: Dictionary = serialize_to_dict()
	if not cycle_snapshots.is_empty():
		var last_state: Dictionary = (cycle_snapshots.back() as Dictionary).get("state", {})
		if int(last_state.get("cycle", -1)) == state.cycle:
			return
	cycle_snapshots.append(snap)
	while cycle_snapshots.size() > 16:
		cycle_snapshots.pop_front()


func _rewind_cycles(back_cycles: int) -> Dictionary:
	if cycle_snapshots.size() <= 1:
		return {"ok": false, "error_key": "BW_ERR_NO_UNDO", "events": []}
	var target_idx: int = maxi(0, cycle_snapshots.size() - 1 - maxi(1, back_cycles))
	var snap: Dictionary = cycle_snapshots[target_idx].duplicate(true)
	while cycle_snapshots.size() > target_idx + 1:
		cycle_snapshots.pop_back()
	var ok: bool = restore_snapshot(snap)
	if ok:
		_topology_dirty = true
		_last_accept_sig = ""
		return {"ok": true, "error_key": "", "events": [{"type": "REWOUND"}]}
	return {"ok": false, "error_key": "BW_ERR_NO_UNDO", "events": []}


static func _dec_buf(buf: Dictionary, key: int, amt: int) -> void:
	var rem: int = int(buf.get(key, 0)) - amt
	if rem <= 0:
		buf.erase(key)
	else:
		buf[key] = rem


static func _parse_vec_array(raw: Variant) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item: Variant in raw as Array:
		if typeof(item) == TYPE_VECTOR2I:
			out.append(item as Vector2i)
		elif typeof(item) == TYPE_ARRAY and (item as Array).size() >= 2:
			var a: Array = item as Array
			out.append(Vector2i(int(a[0]), int(a[1])))
		elif typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item as Dictionary
			out.append(Vector2i(int(d.get("x", 0)), int(d.get("y", 0))))
	return out
