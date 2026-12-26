class_name CharterAdjacency
extends RefCounted
## Shared Ward Adjacency & Yield Evaluator used identically by hover preview AND commit.


static func evaluate_ward(
	ward_grid: Dictionary,
	grid_size: Vector2i,
	config: Dictionary,
) -> Dictionary:
	var season_yield: Dictionary = {
		"crowns": 0,
		"timber": 0,
		"oil": 0,
		"provisions": 0,
		"gear": 0,
		"antidotes": 0,
	}
	var ward_morale_delta: int = 0
	var base_grit: int = int(config.get("base_squad_grit", 4))
	var max_grit: int = base_grit
	var squad_cap: int = 1
	var fatigue_heal: int = 0
	var soot_count: int = 0
	var buffered_soot_count: int = 0
	var synergy_links: Array[Dictionary] = []

	var bldgs_cfg: Dictionary = config.get("buildings", {})
	var keep_cfg: Dictionary = config.get("keep", {})
	var sorted_cells: Array[Vector2i] = _get_sorted_positions(ward_grid)

	for pos: Vector2i in sorted_cells:
		var kind: int = int(ward_grid.get(pos, CharterTypes.BuildingKind.NONE))
		if kind == CharterTypes.BuildingKind.KEEP:
			var k_yield: Dictionary = keep_cfg.get("season_yield", {})
			season_yield["crowns"] = int(season_yield["crowns"]) + int(k_yield.get("crowns", 10))
			season_yield["oil"] = int(season_yield["oil"]) + int(k_yield.get("oil", 1))
		elif kind == CharterTypes.BuildingKind.FORGE:
			var f_res: Dictionary = _eval_forge(pos, ward_grid, grid_size, bldgs_cfg)
			season_yield["gear"] = int(season_yield["gear"]) + int(f_res["gear"])
			ward_morale_delta += int(f_res["morale"])
			soot_count += int(f_res["soot_count"])
			buffered_soot_count += int(f_res["buffered_soot_count"])
			for lnk: Dictionary in f_res["links"]:
				synergy_links.append(lnk)
		elif kind == CharterTypes.BuildingKind.BARRACKS:
			var b_cfg: Dictionary = bldgs_cfg.get("BARRACKS", {})
			var bonus: int = int(b_cfg.get("grit_bonus", 2))
			max_grit = maxi(max_grit, base_grit + bonus)
			if bool(b_cfg.get("unlocks_squad_2", true)):
				squad_cap = maxi(squad_cap, 2)
		elif kind == CharterTypes.BuildingKind.APOTHECARY:
			var a_cfg: Dictionary = bldgs_cfg.get("APOTHECARY", {})
			var a_yield: Dictionary = a_cfg.get("season_yield", {})
			season_yield["antidotes"] = (
				int(season_yield["antidotes"]) + int(a_yield.get("antidotes", 1))
			)
			fatigue_heal += int(a_cfg.get("season_fatigue_heal", 2))
		elif kind == CharterTypes.BuildingKind.GRANARY:
			var g_res: Dictionary = _eval_granary(pos, ward_grid, grid_size, bldgs_cfg)
			season_yield["provisions"] = int(season_yield["provisions"]) + int(g_res["provisions"])
			for lnk: Dictionary in g_res["links"]:
				synergy_links.append(lnk)
		elif kind == CharterTypes.BuildingKind.COURTYARD:
			var c_res: Dictionary = _eval_courtyard(pos, ward_grid, grid_size, bldgs_cfg)
			ward_morale_delta += int(c_res["morale"])
			for lnk: Dictionary in c_res["links"]:
				synergy_links.append(lnk)

	return {
		"season_yield": season_yield,
		"ward_morale_delta": ward_morale_delta,
		"max_grit": max_grit,
		"squad_cap": squad_cap,
		"fatigue_heal": fatigue_heal,
		"synergy_links": synergy_links,
		"soot_count": soot_count,
		"buffered_soot_count": buffered_soot_count,
	}


static func _eval_forge(
	pos: Vector2i,
	ward_grid: Dictionary,
	grid_size: Vector2i,
	bldgs_cfg: Dictionary,
) -> Dictionary:
	var f_cfg: Dictionary = bldgs_cfg.get("FORGE", {})
	var base_yield: Dictionary = f_cfg.get("season_yield", {})
	var gear: int = int(base_yield.get("gear", 2))
	var adj_gear_bonus: int = int(f_cfg.get("adj_barracks_gear", 1))
	var soot_pen: int = int(f_cfg.get("soot_morale_penalty", -2))
	var morale: int = 0
	var soot_count: int = 0
	var buffered_count: int = 0
	var links: Array[Dictionary] = []

	for npos: Vector2i in _cardinal_neighbors(pos, grid_size):
		var nkind: int = int(ward_grid.get(npos, CharterTypes.BuildingKind.NONE))
		if nkind == CharterTypes.BuildingKind.BARRACKS:
			gear += adj_gear_bonus
			(
				links
				. append(
					{
						"from": pos,
						"to": npos,
						"kind": "gear_combo",
						"resource": "gear",
						"amount": adj_gear_bonus,
					}
				)
			)
		elif (
			nkind == CharterTypes.BuildingKind.APOTHECARY
			or nkind == CharterTypes.BuildingKind.GRANARY
		):
			var buf_pos: Vector2i = _find_soot_buffer(pos, npos, ward_grid, grid_size)
			if buf_pos != Vector2i(-1, -1):
				buffered_count += 1
				(
					links
					. append(
						{
							"from": pos,
							"to": buf_pos,
							"kind": "soot_buffered",
							"resource": "morale",
							"amount": 0,
						}
					)
				)
			else:
				soot_count += 1
				morale += soot_pen
				(
					links
					. append(
						{
							"from": pos,
							"to": npos,
							"kind": "soot_penalty",
							"resource": "morale",
							"amount": soot_pen,
						}
					)
				)

	return {
		"gear": gear,
		"morale": morale,
		"soot_count": soot_count,
		"buffered_soot_count": buffered_count,
		"links": links,
	}


static func _eval_granary(
	pos: Vector2i,
	ward_grid: Dictionary,
	grid_size: Vector2i,
	bldgs_cfg: Dictionary,
) -> Dictionary:
	var g_cfg: Dictionary = bldgs_cfg.get("GRANARY", {})
	var base_yield: Dictionary = g_cfg.get("season_yield", {})
	var prov: int = int(base_yield.get("provisions", 4))
	var bonus: int = int(g_cfg.get("adj_canal_provisions", 2))
	var links: Array[Dictionary] = []
	for npos: Vector2i in _cardinal_neighbors(pos, grid_size):
		if (
			int(ward_grid.get(npos, CharterTypes.BuildingKind.NONE))
			== CharterTypes.BuildingKind.CANAL
		):
			prov += bonus
			(
				links
				. append(
					{
						"from": pos,
						"to": npos,
						"kind": "canal_granary",
						"resource": "provisions",
						"amount": bonus,
					}
				)
			)
			break
	return {"provisions": prov, "links": links}


static func _eval_courtyard(
	pos: Vector2i,
	ward_grid: Dictionary,
	grid_size: Vector2i,
	bldgs_cfg: Dictionary,
) -> Dictionary:
	var c_cfg: Dictionary = bldgs_cfg.get("COURTYARD", {})
	var morale: int = int(c_cfg.get("morale_base", 1))
	var adj_bonus: int = int(c_cfg.get("morale_adj_bonus", 1))
	var links: Array[Dictionary] = []
	for npos: Vector2i in _cardinal_neighbors(pos, grid_size):
		var nkind: int = int(ward_grid.get(npos, CharterTypes.BuildingKind.NONE))
		if nkind == CharterTypes.BuildingKind.APOTHECARY or nkind == CharterTypes.BuildingKind.KEEP:
			morale += adj_bonus
			(
				links
				. append(
					{
						"from": pos,
						"to": npos,
						"kind": "morale_synergy",
						"resource": "morale",
						"amount": adj_bonus,
					}
				)
			)
			break
	return {"morale": morale, "links": links}


static func _find_soot_buffer(
	forge_pos: Vector2i,
	sensitive_pos: Vector2i,
	ward_grid: Dictionary,
	grid_size: Vector2i,
) -> Vector2i:
	for check_pos: Vector2i in [forge_pos, sensitive_pos]:
		for npos: Vector2i in _cardinal_neighbors(check_pos, grid_size):
			var nkind: int = int(ward_grid.get(npos, CharterTypes.BuildingKind.NONE))
			if (
				nkind == CharterTypes.BuildingKind.COURTYARD
				or nkind == CharterTypes.BuildingKind.CANAL
			):
				return npos
	return Vector2i(-1, -1)


static func _cardinal_neighbors(pos: Vector2i, grid_size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in CharterTypes.CARDINAL_DIRS:
		var np: Vector2i = pos + d
		if np.x >= 0 and np.y >= 0 and np.x < grid_size.x and np.y < grid_size.y:
			out.append(np)
	return out


static func _get_sorted_positions(ward_grid: Dictionary) -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for k: Variant in ward_grid.keys():
		positions.append(k as Vector2i)
	positions.sort_custom(_compare_pos)
	return positions


static func _compare_pos(a: Vector2i, b: Vector2i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	return a.x < b.x
