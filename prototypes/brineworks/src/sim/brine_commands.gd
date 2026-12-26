class_name BrineCommands
extends RefCounted
## Pure deterministic command handlers: place, pipe, erase, blueprint, and 0-loss drag-relocate.


static func place_machine(state: BrineState, kind: int, pos: Vector2i) -> Dictionary:
	if not state.in_bounds(pos):
		return _fail("BW_ERR_BLOCKED")
	if BrineTypes.is_immovable(kind):
		return _fail("BW_ERR_IMMOVABLE")
	if state.is_corroded(pos):
		return _fail("BW_ERR_CORRODED")
	if not BrineTypes.is_valid_elevation(kind, state.get_elev(pos)):
		return _fail("BW_ERR_BLOCKED")
	if state.machine_at.has(pos) or state.pipes.has(pos):
		return _fail("BW_ERR_BLOCKED")

	var mid: int = state.next_machine_id
	state.next_machine_id += 1
	var rec: Dictionary = state.create_machine_record(mid, kind, pos)
	state.machines[mid] = rec
	state.machine_at[pos] = mid
	_clear_adjacent_stubs(state, pos)
	recompute_pipe_masks(state)
	return {"ok": true, "error_key": "", "events": [{"type": "PLACED_MACHINE", "id": mid}]}


static func place_pipe_path(state: BrineState, points: Array[Vector2i]) -> Dictionary:
	if points.is_empty():
		return _fail("BW_ERR_BLOCKED")
	var placed: int = 0
	for pos: Vector2i in points:
		if not state.in_bounds(pos):
			continue
		if state.is_corroded(pos):
			continue
		if state.machine_at.has(pos):
			continue
		if state.pipes.has(pos):
			var existing: Dictionary = state.pipes[pos]
			if bool(existing["disconnected_stub"]):
				existing["disconnected_stub"] = false
				placed += 1
			continue
		state.pipes[pos] = state.create_pipe_record(pos)
		_clear_adjacent_stubs(state, pos)
		placed += 1
	if placed == 0:
		return _fail("BW_ERR_BLOCKED")
	recompute_pipe_masks(state)
	return {"ok": true, "error_key": "", "events": [{"type": "PLACED_PIPE", "count": placed}]}


static func remove_rect(state: BrineState, p0: Vector2i, p1: Vector2i) -> Dictionary:
	var lo: Vector2i = Vector2i(mini(p0.x, p1.x), mini(p0.y, p1.y))
	var hi: Vector2i = Vector2i(maxi(p0.x, p1.x), maxi(p0.y, p1.y))
	var removed: int = 0
	var hit_immovable: bool = false
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var pos: Vector2i = Vector2i(x, y)
			if state.machine_at.has(pos):
				var mid: int = int(state.machine_at[pos])
				var m: Dictionary = state.machines[mid]
				if BrineTypes.is_immovable(int(m["kind"])):
					hit_immovable = true
					continue
				state.machines.erase(mid)
				state.machine_at.erase(pos)
				removed += 1
			elif state.pipes.has(pos):
				state.pipes.erase(pos)
				removed += 1
	if removed == 0:
		return _fail("BW_ERR_IMMOVABLE" if hit_immovable else "BW_ERR_EMPTY_SEL")
	recompute_pipe_masks(state)
	return {"ok": true, "error_key": "", "events": [{"type": "REMOVED", "count": removed}]}


static func stamp_blueprint(state: BrineState, origin: Vector2i, bp: Dictionary) -> Dictionary:
	var val: Dictionary = BrineBlueprint.validate_stamp(state, origin, bp)
	if not bool(val["ok"]):
		return _fail(str(val["error_key"]))

	var new_ids: Array[int] = []
	for mc: Dictionary in val["machine_cells"]:
		var mid: int = state.next_machine_id
		state.next_machine_id += 1
		var pos: Vector2i = mc["pos"] as Vector2i
		var kind: int = int(mc["kind"])
		state.machines[mid] = state.create_machine_record(mid, kind, pos)
		state.machine_at[pos] = mid
		_clear_adjacent_stubs(state, pos)
		new_ids.append(mid)

	for pp: Vector2i in val["pipe_cells"]:
		if not state.pipes.has(pp):
			state.pipes[pp] = state.create_pipe_record(pp)
		_clear_adjacent_stubs(state, pp)

	recompute_pipe_masks(state)
	return {
		"ok": true,
		"error_key": "",
		"events": [{"type": "STAMPED_BLUEPRINT", "ids": new_ids}],
	}


static func preview_relocate(
	state: BrineState, p0: Vector2i, p1: Vector2i, delta: Vector2i
) -> Dictionary:
	var sel: Dictionary = _collect_selection(state, p0, p1)
	var sel_mids: Array[int] = sel["machine_ids"]
	var sel_pipes: Array[Vector2i] = sel["pipe_positions"]
	var sel_set: Dictionary = sel["cell_set"]

	if sel_mids.is_empty() and sel_pipes.is_empty():
		return _reloc_preview(false, "BW_ERR_EMPTY_SEL", sel_mids, sel_pipes, [])

	var targets: Array[Dictionary] = []
	for mid: int in sel_mids:
		var m: Dictionary = state.machines[mid]
		var dst: Vector2i = (m["pos"] as Vector2i) + delta
		var err: String = _validate_reloc_machine_dst(state, int(m["kind"]), dst, sel_set)
		if err != "":
			return _reloc_preview(false, err, sel_mids, sel_pipes, targets)
		targets.append({"pos": dst, "kind": int(m["kind"]), "is_pipe": false})

	for pp: Vector2i in sel_pipes:
		var dst: Vector2i = pp + delta
		var err: String = _validate_reloc_pipe_dst(state, dst, sel_set)
		if err != "":
			return _reloc_preview(false, err, sel_mids, sel_pipes, targets)
		targets.append({"pos": dst, "kind": -1, "is_pipe": true})

	return _reloc_preview(true, "", sel_mids, sel_pipes, targets)


static func drag_relocate_district(
	state: BrineState, p0: Vector2i, p1: Vector2i, delta: Vector2i
) -> Dictionary:
	if delta == Vector2i.ZERO:
		return _fail("BW_ERR_BLOCKED")
	var preview: Dictionary = preview_relocate(state, p0, p1, delta)
	if not bool(preview["ok"]):
		return _fail(str(preview["error_key"]))

	var sel: Dictionary = _collect_selection(state, p0, p1)
	var sel_mids: Array[int] = sel["machine_ids"]
	var sel_pipes: Array[Vector2i] = sel["pipe_positions"]
	var sel_set: Dictionary = sel["cell_set"]

	var severed_info: Dictionary = _find_exterior_links(state, sel_mids, sel_pipes, sel_set)
	var ext_pipes_to_stub: Array[Vector2i] = severed_info["exterior_pipes"]
	var moved_pipes_with_ext: Dictionary = severed_info["moved_pipes_ext"]

	var moved_machines: Array[Dictionary] = []
	for mid: int in sel_mids:
		var m: Dictionary = state.machines[mid]
		var old_pos: Vector2i = m["pos"] as Vector2i
		state.machine_at.erase(old_pos)
		moved_machines.append(m)

	var moved_pipes: Array[Dictionary] = []
	for pp: Vector2i in sel_pipes:
		var pd: Dictionary = state.pipes[pp]
		state.pipes.erase(pp)
		moved_pipes.append(pd)

	var new_sel_set: Dictionary = {}
	for m: Dictionary in moved_machines:
		var new_pos: Vector2i = (m["pos"] as Vector2i) + delta
		m["pos"] = new_pos
		state.machine_at[new_pos] = int(m["id"])
		new_sel_set[new_pos] = true

	for pd: Dictionary in moved_pipes:
		var old_pos: Vector2i = pd["pos"] as Vector2i
		var new_pos: Vector2i = old_pos + delta
		pd["pos"] = new_pos
		state.pipes[new_pos] = pd
		new_sel_set[new_pos] = true

	# Direct 1-tile port auto-snap: clear stubs where new neighbors snapped; flag severed ones
	for ep: Vector2i in ext_pipes_to_stub:
		if state.pipes.has(ep):
			(state.pipes[ep] as Dictionary)["disconnected_stub"] = true

	var stub_count: int = _update_relocated_stubs(
		state, moved_machines, moved_pipes, moved_pipes_with_ext, new_sel_set, delta
	)
	recompute_pipe_masks(state)
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "RELOCATED_DISTRICT",
				"machines": moved_machines.size(),
				"pipes": moved_pipes.size(),
				"stubs": stub_count,
			}
		],
	}


static func recompute_pipe_masks(state: BrineState) -> void:
	for p: Vector2i in state.get_sorted_pipe_positions():
		var mask: int = 0
		for i: int in range(4):
			var nb: Vector2i = p + BrineTypes.CARDINAL_DIRS[i]
			if state.pipes.has(nb) or state.machine_at.has(nb):
				mask |= BrineTypes.DIR_BITS[i]
		(state.pipes[p] as Dictionary)["dir_mask"] = mask


static func _collect_selection(state: BrineState, p0: Vector2i, p1: Vector2i) -> Dictionary:
	var lo: Vector2i = Vector2i(mini(p0.x, p1.x), mini(p0.y, p1.y))
	var hi: Vector2i = Vector2i(maxi(p0.x, p1.x), maxi(p0.y, p1.y))
	var mids: Array[int] = []
	var ppos: Array[Vector2i] = []
	var cset: Dictionary = {}
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var pos: Vector2i = Vector2i(x, y)
			if state.machine_at.has(pos):
				var mid: int = int(state.machine_at[pos])
				var m: Dictionary = state.machines[mid]
				if not BrineTypes.is_immovable(int(m["kind"])):
					mids.append(mid)
					cset[pos] = true
			elif state.pipes.has(pos):
				ppos.append(pos)
				cset[pos] = true
	mids.sort()
	return {"machine_ids": mids, "pipe_positions": ppos, "cell_set": cset}


static func _validate_reloc_machine_dst(
	state: BrineState, kind: int, dst: Vector2i, sel_set: Dictionary
) -> String:
	if not state.in_bounds(dst):
		return "BW_ERR_BLOCKED"
	if state.is_corroded(dst):
		return "BW_ERR_CORRODED"
	if not BrineTypes.is_valid_elevation(kind, state.get_elev(dst)):
		return "BW_ERR_BLOCKED"
	if not sel_set.has(dst) and (state.machine_at.has(dst) or state.pipes.has(dst)):
		return "BW_ERR_BLOCKED"
	return ""


static func _validate_reloc_pipe_dst(
	state: BrineState, dst: Vector2i, sel_set: Dictionary
) -> String:
	if not state.in_bounds(dst):
		return "BW_ERR_BLOCKED"
	if state.is_corroded(dst):
		return "BW_ERR_CORRODED"
	if not sel_set.has(dst) and (state.machine_at.has(dst) or state.pipes.has(dst)):
		return "BW_ERR_BLOCKED"
	return ""


static func _find_exterior_links(
	state: BrineState, sel_mids: Array[int], sel_pipes: Array[Vector2i], sel_set: Dictionary
) -> Dictionary:
	var ext_pipes: Array[Vector2i] = []
	var ext_seen: Dictionary = {}
	var moved_pipes_ext: Dictionary = {}

	for mid: int in sel_mids:
		var pos: Vector2i = (state.machines[mid] as Dictionary)["pos"] as Vector2i
		for d: Vector2i in BrineTypes.CARDINAL_DIRS:
			var nb: Vector2i = pos + d
			if not sel_set.has(nb) and state.pipes.has(nb) and not ext_seen.has(nb):
				ext_seen[nb] = true
				ext_pipes.append(nb)

	for pp: Vector2i in sel_pipes:
		for d: Vector2i in BrineTypes.CARDINAL_DIRS:
			var nb: Vector2i = pp + d
			if sel_set.has(nb):
				continue
			if state.pipes.has(nb):
				moved_pipes_ext[pp] = true
				if not ext_seen.has(nb):
					ext_seen[nb] = true
					ext_pipes.append(nb)
			elif state.machine_at.has(nb):
				moved_pipes_ext[pp] = true

	return {"exterior_pipes": ext_pipes, "moved_pipes_ext": moved_pipes_ext}


static func _update_relocated_stubs(
	state: BrineState,
	moved_machines: Array[Dictionary],
	moved_pipes: Array[Dictionary],
	moved_pipes_with_ext: Dictionary,
	new_sel_set: Dictionary,
	delta: Vector2i
) -> int:
	var stub_count: int = 0
	for m: Dictionary in moved_machines:
		_clear_adjacent_stubs(state, m["pos"] as Vector2i)
	for pd: Dictionary in moved_pipes:
		var new_pos: Vector2i = pd["pos"] as Vector2i
		var old_pos: Vector2i = new_pos - delta
		_clear_adjacent_stubs(state, new_pos)
		var snapped_ext: bool = _has_exterior_neighbor(state, new_pos, new_sel_set)
		if moved_pipes_with_ext.has(old_pos) and not snapped_ext:
			pd["disconnected_stub"] = true
			stub_count += 1
		elif snapped_ext:
			pd["disconnected_stub"] = false
	for p: Vector2i in state.get_sorted_pipe_positions():
		if bool((state.pipes[p] as Dictionary)["disconnected_stub"]):
			stub_count += 1
	return stub_count


static func _has_exterior_neighbor(
	state: BrineState, pos: Vector2i, new_sel_set: Dictionary
) -> bool:
	for d: Vector2i in BrineTypes.CARDINAL_DIRS:
		var nb: Vector2i = pos + d
		if new_sel_set.has(nb):
			continue
		if state.pipes.has(nb) or state.machine_at.has(nb):
			return true
	return false


static func _clear_adjacent_stubs(state: BrineState, pos: Vector2i) -> void:
	for d: Vector2i in BrineTypes.CARDINAL_DIRS:
		var nb: Vector2i = pos + d
		if state.pipes.has(nb):
			(state.pipes[nb] as Dictionary)["disconnected_stub"] = false


static func _reloc_preview(
	ok: bool, err_key: String, mids: Array[int], ppos: Array[Vector2i], targets: Array[Dictionary]
) -> Dictionary:
	return {
		"ok": ok,
		"error_key": err_key,
		"machine_count": mids.size(),
		"pipe_count": ppos.size(),
		"targets": targets,
	}


static func _fail(err_key: String) -> Dictionary:
	return {"ok": false, "error_key": err_key, "events": []}
