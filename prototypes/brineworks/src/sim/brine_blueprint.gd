class_name BrineBlueprint
extends RefCounted
## Minute-1 Blueprint data & shared placement validator for BRINEWORKS (zero SceneTree deps).


static func get_default_refinery_trio() -> Dictionary:
	# Unlocked at Tick 0: Still (0,0) -> Pipe (0,1) -> Evaporator (0,2) -> Pipe (1,2) -> Kiln (2,2)
	return {
		"id": "bp_refinery_trio",
		"name_key": "BW_BP_REFINERY_TRIO",
		"machines":
		[
			{"kind": BrineTypes.MachineKind.STILL, "dx": 0, "dy": 0},
			{"kind": BrineTypes.MachineKind.EVAPORATOR, "dx": 0, "dy": 2},
			{"kind": BrineTypes.MachineKind.KILN, "dx": 2, "dy": 2},
		],
		"pipes":
		[
			{"dx": 0, "dy": 1},
			{"dx": 1, "dy": 2},
		],
	}


static func capture_from_rect(
	state: BrineState, min_pos: Vector2i, max_pos: Vector2i
) -> Dictionary:
	var lo: Vector2i = Vector2i(mini(min_pos.x, max_pos.x), mini(min_pos.y, max_pos.y))
	var hi: Vector2i = Vector2i(maxi(min_pos.x, max_pos.x), maxi(min_pos.y, max_pos.y))
	var mach_entries: Array[Dictionary] = []
	var pipe_entries: Array[Dictionary] = []
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			var p: Vector2i = Vector2i(x, y)
			if state.machine_at.has(p):
				var mid: int = int(state.machine_at[p])
				var m: Dictionary = state.machines[mid]
				var kind: int = int(m["kind"])
				if not BrineTypes.is_immovable(kind):
					mach_entries.append({"kind": kind, "dx": x - lo.x, "dy": y - lo.y})
			elif state.pipes.has(p):
				pipe_entries.append({"dx": x - lo.x, "dy": y - lo.y})
	return {
		"id": "bp_custom",
		"name_key": "BW_BP_REFINERY_TRIO",
		"machines": mach_entries,
		"pipes": pipe_entries,
	}


static func validate_stamp(state: BrineState, origin: Vector2i, bp: Dictionary) -> Dictionary:
	# Returns { "ok": bool, "error_key": String, "machine_cells": Array, "pipe_cells": Array }
	var machine_cells: Array[Dictionary] = []
	var pipe_cells: Array[Vector2i] = []
	var occupied_new: Dictionary = {}

	var raw_machs: Variant = bp.get("machines", [])
	if typeof(raw_machs) != TYPE_ARRAY or (raw_machs as Array).is_empty():
		return {
			"ok": false,
			"error_key": "BW_ERR_EMPTY_SEL",
			"machine_cells": [],
			"pipe_cells": [],
		}

	for item: Variant in raw_machs as Array:
		var md: Dictionary = item as Dictionary
		var kind: int = int(md.get("kind", -1))
		var pos: Vector2i = origin + Vector2i(int(md.get("dx", 0)), int(md.get("dy", 0)))
		var check_err: String = _validate_machine_tile(state, kind, pos, occupied_new)
		if check_err != "":
			return {
				"ok": false,
				"error_key": check_err,
				"machine_cells": machine_cells,
				"pipe_cells": pipe_cells,
			}
		occupied_new[pos] = true
		machine_cells.append({"kind": kind, "pos": pos})

	var raw_pipes: Variant = bp.get("pipes", [])
	if typeof(raw_pipes) == TYPE_ARRAY:
		for item: Variant in raw_pipes as Array:
			var pd: Dictionary = item as Dictionary
			var pos: Vector2i = origin + Vector2i(int(pd.get("dx", 0)), int(pd.get("dy", 0)))
			if not state.in_bounds(pos) or state.machine_at.has(pos) or occupied_new.has(pos):
				return {
					"ok": false,
					"error_key": "BW_ERR_BLOCKED",
					"machine_cells": machine_cells,
					"pipe_cells": pipe_cells,
				}
			if state.is_corroded(pos):
				return {
					"ok": false,
					"error_key": "BW_ERR_CORRODED",
					"machine_cells": machine_cells,
					"pipe_cells": pipe_cells,
				}
			occupied_new[pos] = true
			pipe_cells.append(pos)

	return {
		"ok": true,
		"error_key": "",
		"machine_cells": machine_cells,
		"pipe_cells": pipe_cells,
	}


static func _validate_machine_tile(
	state: BrineState, kind: int, pos: Vector2i, occupied_new: Dictionary
) -> String:
	if not state.in_bounds(pos):
		return "BW_ERR_BLOCKED"
	if state.is_corroded(pos):
		return "BW_ERR_CORRODED"
	if not BrineTypes.is_valid_elevation(kind, state.get_elev(pos)):
		return "BW_ERR_BLOCKED"
	if state.machine_at.has(pos) or state.pipes.has(pos) or occupied_new.has(pos):
		return "BW_ERR_BLOCKED"
	return ""
