class_name BrineState
extends RefCounted
## Pure integer/Vector2i deterministic world state for BRINEWORKS (zero SceneTree/Node deps).

const DEFAULT_ISLAND_PATH: String = "res://data/island_00_tidegate.json"

var island_id: String = "island_00_tidegate"
var grid_size: Vector2i = Vector2i(16, 16)
var elevation: PackedByteArray = PackedByteArray()
var corroded: PackedByteArray = PackedByteArray()

var tide_level: int = 0
var cycle: int = 1
var tick_in_cycle: int = 0
var salt_boost_active: bool = false
var salt_boost_paused_reason: String = "NO_SALT"

var dome_integrity: int = 100
var cycle_water_received: int = 0
var cycle_salt_received: int = 0
var last_cycle_water_received: int = 2
var last_cycle_water_demand: int = 2
var floodgate_delivered: int = 0
var outcome: int = BrineTypes.Outcome.PLAYING
var win_cycle: int = 0

var next_machine_id: int = 1
# Schema: { int machine_id -> Dictionary }
# Machine dict keys: id, kind, pos(Vector2i), amphibious, in_buf(int->int), out_buf(int->int),
# craft_progress_ticks, stall_ticks, bittern_stall_cycles, flooded
var machines: Dictionary = {}
# Spatial index: { Vector2i -> int machine_id }
var machine_at: Dictionary = {}
# Schema: { Vector2i -> Dictionary }
# Pipe dict keys: pos(Vector2i), dir_mask, cargo_res, cargo_qty, disconnected_stub,
# flow_rate_ema, last_move_tick
var pipes: Dictionary = {}


func init_empty(width: int, height: int, default_elev: int = BrineTypes.TileElev.HIGH) -> void:
	grid_size = Vector2i(width, height)
	var total: int = width * height
	elevation = PackedByteArray()
	elevation.resize(total)
	corroded = PackedByteArray()
	corroded.resize(total)
	for i: int in range(total):
		elevation[i] = default_elev
		corroded[i] = 0
	reset_counters()


func reset_counters() -> void:
	tide_level = 0
	cycle = 1
	tick_in_cycle = 0
	salt_boost_active = false
	salt_boost_paused_reason = "NO_SALT"
	dome_integrity = 100
	cycle_water_received = 0
	cycle_salt_received = 0
	last_cycle_water_received = BrineTypes.DOME_WATER_T1
	last_cycle_water_demand = BrineTypes.DOME_WATER_T1
	floodgate_delivered = 0
	outcome = BrineTypes.Outcome.PLAYING
	win_cycle = 0
	next_machine_id = 1
	machines.clear()
	machine_at.clear()
	pipes.clear()


func in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < grid_size.x and pos.y < grid_size.y


func tile_index(pos: Vector2i) -> int:
	return pos.y * grid_size.x + pos.x


func get_elev(pos: Vector2i) -> int:
	if not in_bounds(pos):
		return BrineTypes.TileElev.SEA
	return int(elevation[tile_index(pos)])


func set_elev(pos: Vector2i, elev: int) -> void:
	if in_bounds(pos):
		elevation[tile_index(pos)] = elev


func is_corroded(pos: Vector2i) -> bool:
	if not in_bounds(pos):
		return false
	return int(corroded[tile_index(pos)]) != 0


func set_corroded(pos: Vector2i, value: bool) -> void:
	if in_bounds(pos):
		corroded[tile_index(pos)] = 1 if value else 0


func create_machine_record(id: int, kind: int, pos: Vector2i) -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"pos": pos,
		"amphibious": BrineTypes.is_amphibious(kind),
		"in_buf": {},
		"out_buf": {},
		"craft_progress_ticks": 0,
		"stall_ticks": 0,
		"bittern_stall_cycles": 0,
		"flooded": false,
	}


func create_pipe_record(pos: Vector2i) -> Dictionary:
	return {
		"pos": pos,
		"dir_mask": 0,
		"cargo_res": BrineTypes.ResId.NONE,
		"cargo_qty": 0,
		"disconnected_stub": false,
		"flow_rate_ema": 0,
		"last_move_tick": -1,
	}


func get_sorted_machine_ids() -> Array[int]:
	var ids: Array[int] = []
	for k: Variant in machines.keys():
		ids.append(int(k))
	ids.sort()
	return ids


func get_sorted_pipe_positions() -> Array[Vector2i]:
	var indexed: Array[int] = []
	var w: int = grid_size.x
	for k: Variant in pipes.keys():
		var p: Vector2i = k as Vector2i
		indexed.append(p.y * w + p.x)
	indexed.sort()
	var out: Array[Vector2i] = []
	for idx: int in indexed:
		out.append(Vector2i(idx % w, idx / w))
	return out


func count_total_mass() -> int:
	var total: int = 0
	for m_id: int in get_sorted_machine_ids():
		var m: Dictionary = machines[m_id]
		var in_b: Dictionary = m["in_buf"]
		for k: Variant in in_b.keys():
			total += int(in_b[k])
		var out_b: Dictionary = m["out_buf"]
		for k: Variant in out_b.keys():
			total += int(out_b[k])
	for p: Vector2i in get_sorted_pipe_positions():
		var pipe: Dictionary = pipes[p]
		total += int(pipe["cargo_qty"])
	return total


func load_island_json(path: String = DEFAULT_ISLAND_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return load_island_dict(parsed as Dictionary)


func load_island_dict(data: Dictionary) -> bool:
	var w: int = int(data.get("grid_width", 16))
	var h: int = int(data.get("grid_height", 16))
	init_empty(w, h, BrineTypes.TileElev.SEA)
	island_id = str(data.get("island_id", "island_00_tidegate"))

	var rows: Variant = data.get("elevation_rows", [])
	if typeof(rows) != TYPE_ARRAY or (rows as Array).size() != h:
		return false
	for y: int in range(h):
		var row_str: String = str((rows as Array)[y])
		for x: int in range(mini(w, row_str.length())):
			var elev: int = int(row_str.substr(x, 1))
			set_elev(Vector2i(x, y), elev)

	var max_id: int = 0
	var raw_machines: Variant = data.get("starter_machines", [])
	if typeof(raw_machines) == TYPE_ARRAY:
		for item: Variant in raw_machines as Array:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var md: Dictionary = item as Dictionary
			var mid: int = int(md.get("id", max_id + 1))
			var kind: int = BrineTypes.kind_from_name(str(md.get("kind", "")))
			var pos: Vector2i = Vector2i(int(md.get("x", 0)), int(md.get("y", 0)))
			var rec: Dictionary = create_machine_record(mid, kind, pos)
			rec["craft_progress_ticks"] = int(md.get("craft_progress_ticks", 0))
			rec["in_buf"] = _parse_int_map(md.get("in_buf", {}))
			rec["out_buf"] = _parse_int_map(md.get("out_buf", {}))
			machines[mid] = rec
			machine_at[pos] = mid
			max_id = maxi(max_id, mid)
	next_machine_id = max_id + 1

	var raw_pipes: Variant = data.get("starter_pipes", [])
	if typeof(raw_pipes) == TYPE_ARRAY:
		for item: Variant in raw_pipes as Array:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var pd: Dictionary = item as Dictionary
			var pos: Vector2i = Vector2i(int(pd.get("x", 0)), int(pd.get("y", 0)))
			var pipe: Dictionary = create_pipe_record(pos)
			pipe["cargo_res"] = int(pd.get("cargo_res", BrineTypes.ResId.NONE))
			pipe["cargo_qty"] = int(pd.get("cargo_qty", 0))
			pipes[pos] = pipe
	return true


func to_dict() -> Dictionary:
	var elev_list: Array[int] = []
	for i: int in range(elevation.size()):
		elev_list.append(int(elevation[i]))
	var corr_list: Array[int] = []
	for i: int in range(corroded.size()):
		if int(corroded[i]) != 0:
			corr_list.append(i)

	var mach_arr: Array[Dictionary] = []
	for mid: int in get_sorted_machine_ids():
		var m: Dictionary = machines[mid]
		var pos: Vector2i = m["pos"] as Vector2i
		(
			mach_arr
			. append(
				{
					"id": int(m["id"]),
					"kind": int(m["kind"]),
					"x": pos.x,
					"y": pos.y,
					"in": _serialize_int_map(m["in_buf"]),
					"out": _serialize_int_map(m["out_buf"]),
					"prog": int(m["craft_progress_ticks"]),
					"stall": int(m["stall_ticks"]),
					"bit_cyc": int(m["bittern_stall_cycles"]),
					"flood": bool(m["flooded"]),
				}
			)
		)

	var pipe_arr: Array[Dictionary] = []
	for p: Vector2i in get_sorted_pipe_positions():
		var pd: Dictionary = pipes[p]
		(
			pipe_arr
			. append(
				{
					"x": p.x,
					"y": p.y,
					"mask": int(pd["dir_mask"]),
					"res": int(pd["cargo_res"]),
					"qty": int(pd["cargo_qty"]),
					"stub": bool(pd["disconnected_stub"]),
					"ema": int(pd["flow_rate_ema"]),
					"lmt": int(pd["last_move_tick"]),
				}
			)
		)

	return {
		"island_id": island_id,
		"w": grid_size.x,
		"h": grid_size.y,
		"elev": elev_list,
		"corroded_tiles": corr_list,
		"tide_level": tide_level,
		"cycle": cycle,
		"tick_in_cycle": tick_in_cycle,
		"salt_boost_active": salt_boost_active,
		"salt_boost_paused_reason": salt_boost_paused_reason,
		"dome_integrity": dome_integrity,
		"cycle_water_received": cycle_water_received,
		"cycle_salt_received": cycle_salt_received,
		"last_cycle_water_received": last_cycle_water_received,
		"last_cycle_water_demand": last_cycle_water_demand,
		"floodgate_delivered": floodgate_delivered,
		"outcome": outcome,
		"win_cycle": win_cycle,
		"next_machine_id": next_machine_id,
		"machines": mach_arr,
		"pipes": pipe_arr,
	}


func from_dict(data: Dictionary) -> bool:
	var w: int = int(data.get("w", 16))
	var h: int = int(data.get("h", 16))
	init_empty(w, h, BrineTypes.TileElev.SEA)
	island_id = str(data.get("island_id", "island_00_tidegate"))

	var raw_elev: Variant = data.get("elev", [])
	if typeof(raw_elev) == TYPE_ARRAY:
		var arr: Array = raw_elev as Array
		for i: int in range(mini(elevation.size(), arr.size())):
			elevation[i] = int(arr[i])

	var raw_corr: Variant = data.get("corroded_tiles", [])
	if typeof(raw_corr) == TYPE_ARRAY:
		for idx_v: Variant in raw_corr as Array:
			var idx: int = int(idx_v)
			if idx >= 0 and idx < corroded.size():
				corroded[idx] = 1

	tide_level = int(data.get("tide_level", 0))
	cycle = int(data.get("cycle", 1))
	tick_in_cycle = int(data.get("tick_in_cycle", 0))
	salt_boost_active = bool(data.get("salt_boost_active", false))
	salt_boost_paused_reason = str(data.get("salt_boost_paused_reason", "NO_SALT"))
	dome_integrity = int(data.get("dome_integrity", 100))
	cycle_water_received = int(data.get("cycle_water_received", 0))
	cycle_salt_received = int(data.get("cycle_salt_received", 0))
	last_cycle_water_received = int(data.get("last_cycle_water_received", 2))
	last_cycle_water_demand = int(data.get("last_cycle_water_demand", 2))
	floodgate_delivered = int(data.get("floodgate_delivered", 0))
	outcome = int(data.get("outcome", BrineTypes.Outcome.PLAYING))
	win_cycle = int(data.get("win_cycle", 0))
	next_machine_id = int(data.get("next_machine_id", 1))

	var raw_machs: Variant = data.get("machines", [])
	if typeof(raw_machs) == TYPE_ARRAY:
		for mv: Variant in raw_machs as Array:
			if typeof(mv) != TYPE_DICTIONARY:
				continue
			var md: Dictionary = mv as Dictionary
			var mid: int = int(md.get("id", 0))
			var kind: int = int(md.get("kind", 0))
			var pos: Vector2i = Vector2i(int(md.get("x", 0)), int(md.get("y", 0)))
			var rec: Dictionary = create_machine_record(mid, kind, pos)
			rec["in_buf"] = _parse_int_map(md.get("in", {}))
			rec["out_buf"] = _parse_int_map(md.get("out", {}))
			rec["craft_progress_ticks"] = int(md.get("prog", 0))
			rec["stall_ticks"] = int(md.get("stall", 0))
			rec["bittern_stall_cycles"] = int(md.get("bit_cyc", 0))
			rec["flooded"] = bool(md.get("flood", false))
			machines[mid] = rec
			machine_at[pos] = mid

	var raw_pipes: Variant = data.get("pipes", [])
	if typeof(raw_pipes) == TYPE_ARRAY:
		for pv: Variant in raw_pipes as Array:
			if typeof(pv) != TYPE_DICTIONARY:
				continue
			var pd: Dictionary = pv as Dictionary
			var pos: Vector2i = Vector2i(int(pd.get("x", 0)), int(pd.get("y", 0)))
			var pipe: Dictionary = create_pipe_record(pos)
			pipe["dir_mask"] = int(pd.get("mask", 0))
			pipe["cargo_res"] = int(pd.get("res", BrineTypes.ResId.NONE))
			pipe["cargo_qty"] = int(pd.get("qty", 0))
			pipe["disconnected_stub"] = bool(pd.get("stub", false))
			pipe["flow_rate_ema"] = int(pd.get("ema", 0))
			pipe["last_move_tick"] = int(pd.get("lmt", -1))
			pipes[pos] = pipe
	return true


static func _parse_int_map(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for k: Variant in (raw as Dictionary).keys():
		var iv: int = int((raw as Dictionary)[k])
		if iv > 0:
			out[int(k)] = iv
	return out


static func _serialize_int_map(raw: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var keys: Array[int] = []
	for k: Variant in raw.keys():
		keys.append(int(k))
	keys.sort()
	for ik: int in keys:
		var iv: int = int(raw[ik])
		if iv > 0:
			out[str(ik)] = iv
	return out
