class_name FrontierHexView
extends Node2D
## 6-node deterministic Ironmarsh frontier map with dynamic radial lantern-light fog-carving.

signal node_hovered(node_id: String)
signal node_clicked(node_id: String)

const NODE_RADIUS: float = 36.0
const COL_BG_FOG: Color = Color(0.118, 0.149, 0.188, 1.0)
const COL_HEX_LINE: Color = Color(0.21, 0.27, 0.34, 0.45)
const COL_ROAD_BASE: Color = Color(0.42, 0.47, 0.52, 0.65)
const COL_ROAD_VALID: Color = Color(0.949, 0.663, 0.231, 0.95)
const COL_BRASS: Color = Color(0.949, 0.663, 0.231, 1.0)
const COL_HEARTH: Color = Color(1.0, 0.827, 0.49, 1.0)
const COL_EMERALD: Color = Color(0.471, 0.702, 0.498, 1.0)
const COL_CRIMSON: Color = Color(0.722, 0.231, 0.231, 1.0)
const COL_PARCHMENT: Color = Color(0.937, 0.898, 0.82, 1.0)

var _sim_ref: CharterSim = null
var _active_squad_id: int = 1
var _hover_node: String = ""
var _node_positions: Dictionary = {}
var _valid_dests: Array[String] = []
var _time: float = 0.0
var _font: Font = null

var _tex_stag: Texture2D = null
var _tex_lantern: Texture2D = null
var _tex_beacon: Texture2D = null

# Smoothly animated squad positions (int squad_id -> Vector2)
var _squad_visual_pos: Dictionary = {}
var _trail_sparks: Array[Dictionary] = []
var _flare_rings: Array[Dictionary] = []


func _ready() -> void:
	_font = I18nFontManager.load_studio_font()
	if ResourceLoader.exists("res://assets/ui/token_squad_stag.svg"):
		_tex_stag = ResourceLoader.load("res://assets/ui/token_squad_stag.svg") as Texture2D
	if ResourceLoader.exists("res://assets/ui/token_squad_lantern.svg"):
		_tex_lantern = ResourceLoader.load("res://assets/ui/token_squad_lantern.svg") as Texture2D
	if ResourceLoader.exists("res://assets/sprites/node_beacon.png"):
		_tex_beacon = ResourceLoader.load("res://assets/sprites/node_beacon.png") as Texture2D


func _process(delta: float) -> void:
	_time += delta
	_step_vfx(delta)
	queue_redraw()


func sync_from_sim(sim: CharterSim, active_squad_id: int) -> void:
	_sim_ref = sim
	_active_squad_id = active_squad_id
	_node_positions.clear()
	var nodes_cfg: Dictionary = sim.config.get("frontier", {}).get("nodes", {})
	for nid_raw: Variant in nodes_cfg.keys():
		var nid: String = str(nid_raw)
		var mpos: Array = nodes_cfg[nid].get("map_pos", [450, 310])
		_node_positions[nid] = Vector2(float(mpos[0]), float(mpos[1]))

	for sq: Dictionary in sim.state.squads:
		var sid: int = int(sq["id"])
		var target_p: Vector2 = _get_squad_slot_pos(sid, str(sq["node_id"]))
		if not _squad_visual_pos.has(sid):
			_squad_visual_pos[sid] = target_p

	var sidx: int = sim.state.get_squad_index_by_id(_active_squad_id)
	_valid_dests = CharterExpedition.get_valid_destinations(sim.state, sidx, sim.config)
	queue_redraw()


func animate_squad_march(squad_id: int, from_node: String, to_node: String) -> void:
	var p_from: Vector2 = _get_squad_slot_pos(squad_id, from_node)
	var p_to: Vector2 = _get_squad_slot_pos(squad_id, to_node)
	_squad_visual_pos[squad_id] = p_from
	var tw: Tween = create_tween()
	(
		tw
		. tween_method(_on_squad_tween_step.bind(squad_id), p_from, p_to, 0.42)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_OUT)
	)
	(
		_flare_rings
		. append(
			{
				"pos": p_to,
				"radius": 18.0,
				"max_r": 120.0,
				"life": 0.7,
				"max_life": 0.7,
				"col": COL_BRASS,
			}
		)
	)


func _on_squad_tween_step(val: Vector2, squad_id: int) -> void:
	_squad_visual_pos[squad_id] = val
	_trail_sparks.append({"pos": val, "life": 0.45, "max_life": 0.45, "col": COL_HEARTH})


func trigger_shrine_flare() -> void:
	var p: Vector2 = _node_positions.get("N4", Vector2(640.0, 435.0)) as Vector2
	_flare_rings.append(
		{"pos": p, "radius": 24.0, "max_r": 420.0, "life": 1.1, "max_life": 1.1, "col": COL_HEARTH}
	)


func trigger_beacon_climax_flare() -> void:
	var p: Vector2 = _node_positions.get("N5", Vector2(870.0, 310.0)) as Vector2
	_flare_rings.append(
		{"pos": p, "radius": 28.0, "max_r": 900.0, "life": 1.6, "max_life": 1.6, "col": COL_HEARTH}
	)


func get_node_screen_pos(node_id: String) -> Vector2:
	return _node_positions.get(node_id, Vector2(450.0, 310.0)) as Vector2


func set_hovered_node(node_id: String) -> void:
	_hover_node = node_id
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _sim_ref == null:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var hit: String = _pick_node_at(to_local(mm.position))
		if hit != _hover_node:
			_hover_node = hit
			node_hovered.emit(hit)
			queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var hit: String = _pick_node_at(to_local(mb.position))
			if hit != "":
				node_clicked.emit(hit)


func _pick_node_at(pt: Vector2) -> String:
	for nid_raw: Variant in _node_positions.keys():
		var nid: String = str(nid_raw)
		var pos: Vector2 = _node_positions[nid] as Vector2
		if pt.distance_to(pos) <= NODE_RADIUS + 14.0:
			return nid
	return ""


func _step_vfx(delta: float) -> void:
	for i: int in range(_trail_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _trail_sparks[i]
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) <= 0.0:
			_trail_sparks.remove_at(i)
		else:
			_trail_sparks[i] = sp

	for i: int in range(_flare_rings.size() - 1, -1, -1):
		var fl: Dictionary = _flare_rings[i]
		fl["life"] = float(fl["life"]) - delta
		if float(fl["life"]) <= 0.0:
			_flare_rings.remove_at(i)
		else:
			var prog: float = 1.0 - float(fl["life"]) / float(fl["max_life"])
			fl["radius"] = lerpf(24.0, float(fl["max_r"]), prog)
			_flare_rings[i] = fl


func _draw() -> void:
	if _sim_ref == null:
		return
	_draw_frontier_hex_backdrop()
	_draw_dynamic_lantern_fog_carving()
	_draw_graph_edges()
	_draw_nodes()
	_draw_squad_tokens()
	_draw_vfx_overlays()


func _draw_frontier_hex_backdrop() -> void:
	draw_rect(Rect2(Vector2(12.0, 86.0), Vector2(920.0, 520.0)), COL_BG_FOG, true)
	# Subtle atmospheric tabletop hex lattice
	var r: float = 34.0
	var dx: float = r * 1.5
	var dy: float = r * 1.732
	for col_i: int in range(18):
		for row_i: int in range(9):
			var cx: float = 48.0 + float(col_i) * dx
			var cy: float = 112.0 + float(row_i) * dy + (dy * 0.5 if col_i % 2 == 1 else 0.0)
			if cx > 915.0 or cy > 590.0:
				continue
			_draw_hex_outline(Vector2(cx, cy), r - 2.0, COL_HEX_LINE)


func _draw_dynamic_lantern_fog_carving() -> void:
	var pulse: float = 0.94 + 0.06 * sin(_time * 2.5)
	var beacon_won: bool = _sim_ref.state.beacon_lit
	if beacon_won:
		draw_rect(
			Rect2(Vector2(12.0, 86.0), Vector2(920.0, 520.0)), Color(0.95, 0.72, 0.30, 0.22), true
		)
		return

	# Carve warm radial amber lantern pools around every visited node & active squad token
	var light_centers: Array[Vector2] = []
	for nid_raw: Variant in _sim_ref.state.visited_nodes.keys():
		var nid: String = str(nid_raw)
		if bool(_sim_ref.state.visited_nodes[nid]) and _node_positions.has(nid):
			light_centers.append(_node_positions[nid] as Vector2)

	for sid_raw: Variant in _squad_visual_pos.keys():
		light_centers.append(_squad_visual_pos[sid_raw] as Vector2)

	for lc: Vector2 in light_centers:
		draw_circle(lc, 138.0 * pulse, Color(0.36, 0.29, 0.18, 0.14))
		draw_circle(lc, 96.0 * pulse, Color(0.949, 0.663, 0.231, 0.14))
		draw_circle(lc, 58.0 * pulse, Color(1.0, 0.827, 0.49, 0.18))

	# Season 2 Marsh Fog atmospheric veil (clears permanently when N4 Shrine lit)
	var fog_active: bool = _sim_ref.state.season == 2 and not _sim_ref.state.shrine_lit
	if fog_active:
		var drift: float = sin(_time * 1.1) * 18.0
		for i: int in range(6):
			var fx: float = 280.0 + float(i) * 115.0 + drift * (1.0 if i % 2 == 0 else -1.0)
			var fy: float = 175.0 + float((i * 87) % 310)
			draw_circle(Vector2(fx, fy), 86.0, Color(0.18, 0.24, 0.31, 0.34))


func _draw_graph_edges() -> void:
	var edges: Dictionary = _sim_ref.config.get("frontier", {}).get("edges", {})
	var drawn: Dictionary = {}
	var active_sq_idx: int = _sim_ref.state.get_squad_index_by_id(_active_squad_id)
	var active_node: String = ""
	if active_sq_idx >= 0:
		active_node = str(_sim_ref.state.squads[active_sq_idx].get("node_id", "N0"))

	for a_raw: Variant in edges.keys():
		var a: String = str(a_raw)
		var pa: Vector2 = _node_positions.get(a, Vector2.ZERO) as Vector2
		for b_raw: Variant in edges[a]:
			var b: String = str(b_raw)
			var pair_key: String = "%s_%s" % [a, b] if a < b else "%s_%s" % [b, a]
			if drawn.has(pair_key):
				continue
			drawn[pair_key] = true
			var pb: Vector2 = _node_positions.get(b, Vector2.ZERO) as Vector2
			var is_reachable_edge: bool = (
				(a == active_node and b in _valid_dests) or (b == active_node and a in _valid_dests)
			)
			var is_hovered_edge: bool = is_reachable_edge and (a == _hover_node or b == _hover_node)
			var col: Color = COL_ROAD_BASE
			var w: float = 3.0
			if is_hovered_edge:
				col = COL_HEARTH
				w = 6.0
			elif (
				is_reachable_edge and _sim_ref.state.phase == CharterTypes.Phase.EXPEDITION_DISPATCH
			):
				col = COL_ROAD_VALID
				w = 4.2
			draw_line(pa, pb, col, w, true)


func _draw_nodes() -> void:
	var nodes_cfg: Dictionary = _sim_ref.config.get("frontier", {}).get("nodes", {})
	var hop_cost: Dictionary = CharterExpedition.get_hop_cost(_sim_ref.state, _sim_ref.config)
	for nid_raw: Variant in nodes_cfg.keys():
		var nid: String = str(nid_raw)
		var ncfg: Dictionary = nodes_cfg[nid]
		var pos: Vector2 = _node_positions[nid] as Vector2
		var visited: bool = bool(_sim_ref.state.visited_nodes.get(nid, false))
		var reachable: bool = (
			nid in _valid_dests and _sim_ref.state.phase == CharterTypes.Phase.EXPEDITION_DISPATCH
		)
		var hovered: bool = nid == _hover_node

		var ring_col: Color = COL_BRASS if visited else Color(0.45, 0.52, 0.60, 0.85)
		if reachable:
			var prev: Dictionary = _sim_ref.preview_dispatch(_active_squad_id, nid, "")
			ring_col = COL_EMERALD if bool(prev["ok"]) else COL_CRIMSON
			var pulse_r: float = NODE_RADIUS + 6.0 + 4.0 * sin(_time * 5.0)
			draw_arc(pos, pulse_r, 0.0, TAU, 32, ring_col, 2.8, true)

		var fill_col: Color = Color(0.18, 0.24, 0.30, 0.96)
		if nid == "N5" and _sim_ref.state.beacon_lit:
			fill_col = Color(0.95, 0.68, 0.22, 1.0)
		elif nid == "N4" and _sim_ref.state.shrine_lit:
			fill_col = Color(0.82, 0.56, 0.20, 0.96)
		elif hovered:
			fill_col = Color(0.24, 0.32, 0.40, 0.98)

		draw_circle(pos, NODE_RADIUS, fill_col)
		draw_arc(pos, NODE_RADIUS, 0.0, TAU, 32, ring_col, 3.5 if hovered else 2.5, true)

		if nid == "N5" and _tex_beacon != null:
			var b_rect: Rect2 = Rect2(pos - Vector2(28.0, 34.0), Vector2(56.0, 56.0))
			draw_texture_rect(_tex_beacon, b_rect, false)
		elif _font != null:
			draw_string(
				_font,
				pos + Vector2(-12.0, 6.0),
				nid,
				HORIZONTAL_ALIGNMENT_CENTER,
				24.0,
				17,
				COL_HEARTH
			)

		if _font != null:
			var title: String = tr(str(ncfg.get("name_key", nid)))
			var tag: String = _node_summary_tag(nid, ncfg, hop_cost)
			var box: Rect2 = Rect2(pos + Vector2(-92.0, NODE_RADIUS + 4.0), Vector2(184.0, 40.0))
			draw_rect(box, Color(0.08, 0.10, 0.13, 0.88), true)
			draw_rect(box, ring_col, false, 1.3)
			draw_string(
				_font,
				pos + Vector2(-88.0, NODE_RADIUS + 20.0),
				title,
				HORIZONTAL_ALIGNMENT_CENTER,
				176.0,
				14,
				COL_PARCHMENT,
			)
			draw_string(
				_font,
				pos + Vector2(-88.0, NODE_RADIUS + 38.0),
				tag,
				HORIZONTAL_ALIGNMENT_CENTER,
				176.0,
				14,
				COL_HEARTH if not visited else COL_EMERALD,
			)


func _draw_squad_tokens() -> void:
	for sq: Dictionary in _sim_ref.state.squads:
		var sid: int = int(sq["id"])
		var pos: Vector2 = _squad_visual_pos.get(sid, _get_squad_slot_pos(sid, str(sq["node_id"])))
		var is_active: bool = sid == _active_squad_id
		if is_active:
			draw_arc(pos, 26.0, 0.0, TAU, 24, COL_HEARTH, 3.0, true)
		var tex: Texture2D = _tex_stag if sid == 1 else _tex_lantern
		if tex != null:
			draw_texture_rect(tex, Rect2(pos - Vector2(21.0, 21.0), Vector2(42.0, 42.0)), false)
		else:
			draw_circle(pos, 18.0, COL_BRASS)


func _draw_vfx_overlays() -> void:
	for sp: Dictionary in _trail_sparks:
		var ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var c: Color = sp["col"]
		c.a = ratio * 0.85
		draw_circle(sp["pos"] as Vector2, 4.5 * ratio + 1.2, c)

	for fl: Dictionary in _flare_rings:
		var ratio: float = clampf(float(fl["life"]) / float(fl["max_life"]), 0.0, 1.0)
		var c: Color = fl["col"]
		c.a = ratio * 0.85
		draw_arc(
			fl["pos"] as Vector2, float(fl["radius"]), 0.0, TAU, 48, c, 6.0 * ratio + 1.5, true
		)


func _get_squad_slot_pos(squad_id: int, node_id: String) -> Vector2:
	var base: Vector2 = _node_positions.get(node_id, Vector2(150.0, 310.0)) as Vector2
	var off: Vector2 = Vector2(-22.0, -34.0) if squad_id == 1 else Vector2(22.0, -34.0)
	return base + off


func _draw_hex_outline(center: Vector2, radius: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(7):
		var ang: float = deg_to_rad(60.0 * float(i))
		pts.append(center + Vector2(cos(ang) * radius, sin(ang) * radius))
	draw_polyline(pts, col, 1.0, true)


func _node_summary_tag(nid: String, _ncfg: Dictionary, hop_cost: Dictionary) -> String:
	var oil_c: int = int(hop_cost["oil"])
	var claimed: bool = bool(_sim_ref.state.claimed_nodes.get(nid, false))
	var out: String = ""
	match nid:
		"N0":
			out = "Start"
		"N1":
			out = "Claimed" if claimed else "-%dO -1P | +3Tim (Miasma)" % [oil_c]
		"N2":
			out = "Claimed" if claimed else "-%dO -1P | +4T +3O +2P" % [oil_c]
		"N3":
			out = "Claimed" if claimed else "-%dO -1P | +6Tim +20Cr" % [oil_c]
		"N4":
			out = "Lit!" if _sim_ref.state.shrine_lit else "-%dO -1P | +3O +1Mor" % [oil_c]
		"N5":
			out = "LIT!" if _sim_ref.state.beacon_lit else "8Tim 3Oil 2Gear Mor>=3"
	return out
