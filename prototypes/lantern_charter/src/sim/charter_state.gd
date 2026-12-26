class_name CharterState
extends RefCounted
## Pure integer/Vector2i serializable state container for Lantern Charter (zero SceneTree deps).

var scenario_id: String = "ironmarsh_s1_3"
var grid_size: Vector2i = Vector2i(10, 10)
var max_seasons: int = 3
var season: int = 1
var phase: int = CharterTypes.Phase.WARD_BUILD

# Vector2i -> int (CharterTypes.BuildingKind)
var ward_grid: Dictionary = {}
# String resource key -> int quantity
var resources: Dictionary = {}

var base_morale: int = 5
var event_morale_delta: int = 0
var morale_min: int = 0
var morale_max: int = 8
var base_squad_grit: int = 4
var exchange_used_this_season: bool = false

# Array of { "id": int, "name_key": String, "node_id": String, "fatigue": int,
#            "max_grit": int, "dispatched_this_season": bool }
var squads: Array[Dictionary] = []

# String node_id -> bool
var claimed_nodes: Dictionary = {}
var visited_nodes: Dictionary = {}

var n2_reinforced: bool = false
var shrine_lit: bool = false
var beacon_lit: bool = false

var loss_reason_key: String = ""
# String requirement key -> Dictionary { "have": int, "need": int }
var loss_shortfalls: Dictionary = {}
var archetype_badge: String = ""

# Building name -> int count built by player
var placed_counts: Dictionary = {}
# Branch name ("marsh" / "crag") -> int visits
var visited_branches: Dictionary = {}


func init_from_config(config: Dictionary) -> void:
	scenario_id = str(config.get("scenario_id", "ironmarsh_s1_3"))
	var gs: Variant = config.get("grid_size", [10, 10])
	if typeof(gs) == TYPE_ARRAY and (gs as Array).size() >= 2:
		grid_size = Vector2i(int(gs[0]), int(gs[1]))
	else:
		grid_size = Vector2i(10, 10)

	max_seasons = int(config.get("max_seasons", 3))
	season = 1
	phase = CharterTypes.Phase.WARD_BUILD
	morale_min = int(config.get("morale_min", 0))
	morale_max = int(config.get("morale_max", 8))
	base_squad_grit = int(config.get("base_squad_grit", 4))

	resources.clear()
	var start_res: Dictionary = config.get("starting_resources", {})
	for key: String in CharterTypes.RESOURCE_KEYS:
		resources[key] = int(start_res.get(key, 0))
	base_morale = int(resources.get("morale", 5))
	event_morale_delta = 0
	exchange_used_this_season = false

	ward_grid.clear()
	var keep_cfg: Dictionary = config.get("keep", {})
	var keep_pos_arr: Variant = keep_cfg.get("pos", [4, 4])
	if typeof(keep_pos_arr) == TYPE_ARRAY and (keep_pos_arr as Array).size() >= 2:
		var kpos: Vector2i = Vector2i(int(keep_pos_arr[0]), int(keep_pos_arr[1]))
		ward_grid[kpos] = CharterTypes.BuildingKind.KEEP

	for tile_raw: Variant in config.get("canal_tiles", []):
		if typeof(tile_raw) == TYPE_ARRAY and (tile_raw as Array).size() >= 2:
			var cpos: Vector2i = Vector2i(int(tile_raw[0]), int(tile_raw[1]))
			ward_grid[cpos] = CharterTypes.BuildingKind.CANAL

	for tile_raw: Variant in config.get("ruin_tiles", []):
		if typeof(tile_raw) == TYPE_ARRAY and (tile_raw as Array).size() >= 2:
			var rpos: Vector2i = Vector2i(int(tile_raw[0]), int(tile_raw[1]))
			ward_grid[rpos] = CharterTypes.BuildingKind.RUIN

	squads.clear()
	(
		squads
		. append(
			{
				"id": 1,
				"name_key": "LC_SQUAD_1",
				"node_id": "N0",
				"fatigue": 0,
				"max_grit": base_squad_grit,
				"dispatched_this_season": false,
			}
		)
	)

	claimed_nodes = {"N0": true}
	visited_nodes = {"N0": true}
	n2_reinforced = false
	shrine_lit = false
	beacon_lit = false
	loss_reason_key = ""
	loss_shortfalls.clear()
	archetype_badge = ""
	placed_counts = {
		"FORGE": 0,
		"BARRACKS": 0,
		"APOTHECARY": 0,
		"GRANARY": 0,
		"COURTYARD": 0,
	}
	visited_branches = {"marsh": 0, "crag": 0}


func is_in_bounds(pos: Vector2i) -> bool:
	return pos.x >= 0 and pos.y >= 0 and pos.x < grid_size.x and pos.y < grid_size.y


func get_cell(pos: Vector2i) -> int:
	return int(ward_grid.get(pos, CharterTypes.BuildingKind.NONE))


func count_building(kind: int) -> int:
	var total: int = 0
	for k: Variant in ward_grid.values():
		if int(k) == kind:
			total += 1
	return total


func get_squad_index_by_id(squad_id: int) -> int:
	for idx: int in range(squads.size()):
		if int(squads[idx].get("id", 0)) == squad_id:
			return idx
	return -1


func to_dict() -> Dictionary:
	var grid_serialized: Dictionary = {}
	for pos: Variant in ward_grid.keys():
		var v: Vector2i = pos as Vector2i
		grid_serialized[CharterTypes.pos_to_key(v)] = int(ward_grid[pos])

	var res_copy: Dictionary = {}
	for key: String in CharterTypes.RESOURCE_KEYS:
		res_copy[key] = int(resources.get(key, 0))

	var squads_copy: Array[Dictionary] = []
	for sq: Dictionary in squads:
		(
			squads_copy
			. append(
				{
					"id": int(sq.get("id", 1)),
					"name_key": str(sq.get("name_key", "LC_SQUAD_1")),
					"node_id": str(sq.get("node_id", "N0")),
					"fatigue": int(sq.get("fatigue", 0)),
					"max_grit": int(sq.get("max_grit", base_squad_grit)),
					"dispatched_this_season": bool(sq.get("dispatched_this_season", false)),
				}
			)
		)

	return {
		"scenario_id": scenario_id,
		"grid_size": [grid_size.x, grid_size.y],
		"max_seasons": max_seasons,
		"season": season,
		"phase": CharterTypes.phase_to_string(phase),
		"ward_grid": grid_serialized,
		"resources": res_copy,
		"base_morale": base_morale,
		"event_morale_delta": event_morale_delta,
		"morale_min": morale_min,
		"morale_max": morale_max,
		"base_squad_grit": base_squad_grit,
		"exchange_used_this_season": exchange_used_this_season,
		"squads": squads_copy,
		"claimed_nodes": claimed_nodes.duplicate(true),
		"visited_nodes": visited_nodes.duplicate(true),
		"n2_reinforced": n2_reinforced,
		"shrine_lit": shrine_lit,
		"beacon_lit": beacon_lit,
		"loss_reason_key": loss_reason_key,
		"loss_shortfalls": loss_shortfalls.duplicate(true),
		"archetype_badge": archetype_badge,
		"placed_counts": placed_counts.duplicate(true),
		"visited_branches": visited_branches.duplicate(true),
	}


func from_dict(data: Dictionary) -> bool:
	if not data.has("ward_grid") or not data.has("resources"):
		return false
	scenario_id = str(data.get("scenario_id", "ironmarsh_s1_3"))
	var gs: Variant = data.get("grid_size", [10, 10])
	if typeof(gs) == TYPE_ARRAY and (gs as Array).size() >= 2:
		grid_size = Vector2i(int(gs[0]), int(gs[1]))
	else:
		grid_size = Vector2i(10, 10)

	max_seasons = int(data.get("max_seasons", 3))
	season = int(data.get("season", 1))
	phase = CharterTypes.string_to_phase(str(data.get("phase", "WARD_BUILD")))
	base_morale = int(data.get("base_morale", 5))
	event_morale_delta = int(data.get("event_morale_delta", 0))
	morale_min = int(data.get("morale_min", 0))
	morale_max = int(data.get("morale_max", 8))
	base_squad_grit = int(data.get("base_squad_grit", 4))
	exchange_used_this_season = bool(data.get("exchange_used_this_season", false))

	ward_grid.clear()
	var raw_grid: Dictionary = data.get("ward_grid", {})
	for key_str: Variant in raw_grid.keys():
		var pos: Vector2i = CharterTypes.key_to_pos(str(key_str))
		if pos.x >= 0 and pos.y >= 0:
			ward_grid[pos] = int(raw_grid[key_str])

	resources.clear()
	var raw_res: Dictionary = data.get("resources", {})
	for key: String in CharterTypes.RESOURCE_KEYS:
		resources[key] = int(raw_res.get(key, 0))

	squads.clear()
	var raw_squads: Variant = data.get("squads", [])
	if typeof(raw_squads) == TYPE_ARRAY:
		for sq_raw: Variant in raw_squads:
			if typeof(sq_raw) == TYPE_DICTIONARY:
				var sq: Dictionary = sq_raw as Dictionary
				(
					squads
					. append(
						{
							"id": int(sq.get("id", 1)),
							"name_key": str(sq.get("name_key", "LC_SQUAD_1")),
							"node_id": str(sq.get("node_id", "N0")),
							"fatigue": int(sq.get("fatigue", 0)),
							"max_grit": int(sq.get("max_grit", base_squad_grit)),
							"dispatched_this_season": bool(sq.get("dispatched_this_season", false)),
						}
					)
				)

	claimed_nodes = _copy_bool_dict(data.get("claimed_nodes", {"N0": true}))
	visited_nodes = _copy_bool_dict(data.get("visited_nodes", {"N0": true}))
	n2_reinforced = bool(data.get("n2_reinforced", false))
	shrine_lit = bool(data.get("shrine_lit", false))
	beacon_lit = bool(data.get("beacon_lit", false))
	loss_reason_key = str(data.get("loss_reason_key", ""))
	loss_shortfalls = _copy_dict(data.get("loss_shortfalls", {}))
	archetype_badge = str(data.get("archetype_badge", ""))
	placed_counts = _copy_int_dict(data.get("placed_counts", {}))
	visited_branches = _copy_int_dict(data.get("visited_branches", {}))
	return true


static func _copy_bool_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) == TYPE_DICTIONARY:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = bool((raw as Dictionary)[k])
	return out


static func _copy_int_dict(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) == TYPE_DICTIONARY:
		for k: Variant in (raw as Dictionary).keys():
			out[str(k)] = int((raw as Dictionary)[k])
	return out


static func _copy_dict(raw: Variant) -> Dictionary:
	if typeof(raw) == TYPE_DICTIONARY:
		return (raw as Dictionary).duplicate(true)
	return {}
