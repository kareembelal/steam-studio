class_name AdjacencyHaloLayer
extends Node2D
## Draws live isometric placement halos, brass-arc combo-pop VFX, soot warnings, and delta popups.

const TILE_W: float = 82.0
const TILE_H: float = 41.0
const ORIGIN: Vector2 = Vector2(470.0, 145.0)

const COL_GOLD: Color = Color(0.949, 0.663, 0.231, 0.95)
const COL_HEARTH: Color = Color(1.0, 0.827, 0.49, 0.9)
const COL_EMERALD: Color = Color(0.471, 0.702, 0.498, 0.95)
const COL_CRIMSON: Color = Color(0.722, 0.231, 0.231, 0.95)
const COL_TEAL: Color = Color(0.435, 0.643, 0.682, 0.95)
const COL_DARK_BG: Color = Color(0.075, 0.094, 0.125, 0.88)

var hover_tile: Vector2i = Vector2i(-1, -1)
var cursor_tile: Vector2i = Vector2i(4, 4)
var hover_preview: Dictionary = {}
var persistent_links: Array[Dictionary] = []
var lantern_positions: Array[Vector2i] = []

var _time: float = 0.0
# Active particles: { pos, vel, life, max_life, col }
var _sparks: Array[Dictionary] = []
# Active floating popups: { pos, text, col, life, max_life }
var _popups: Array[Dictionary] = []
# Active combo arcs: { from, to, col, life, max_life }
var _flash_arcs: Array[Dictionary] = []
var _label_font: Font = null


static func iso_to_screen(pos: Vector2i) -> Vector2:
	var x: float = ORIGIN.x + float(pos.x - pos.y) * (TILE_W * 0.5)
	var y: float = ORIGIN.y + float(pos.x + pos.y) * (TILE_H * 0.5)
	return Vector2(x, y)


static func screen_to_iso(local_pos: Vector2) -> Vector2i:
	var dx: float = local_pos.x - ORIGIN.x
	var dy: float = local_pos.y - ORIGIN.y
	var half_w: float = TILE_W * 0.5
	var half_h: float = TILE_H * 0.5
	var gx: float = (dx / half_w + dy / half_h) * 0.5
	var gy: float = (dy / half_h - dx / half_w) * 0.5
	return Vector2i(int(floor(gx + 0.5)), int(floor(gy + 0.5)))


func _ready() -> void:
	_label_font = I18nFontManager.load_studio_font()


func _process(delta: float) -> void:
	_time += delta
	_step_effects(delta)
	queue_redraw()


func set_board_overlays(
	links: Array,
	lit_tiles: Array[Vector2i],
) -> void:
	persistent_links.clear()
	for lnk: Variant in links:
		if typeof(lnk) == TYPE_DICTIONARY:
			persistent_links.append(lnk as Dictionary)
	lantern_positions = lit_tiles.duplicate()
	queue_redraw()


func set_hover_state(pos: Vector2i, preview: Dictionary) -> void:
	hover_tile = pos
	hover_preview = preview
	queue_redraw()


func trigger_combo_pop(
	from_tile: Vector2i,
	to_tile: Vector2i,
	popup_text: String,
	color: Color,
) -> void:
	var p_from: Vector2 = iso_to_screen(from_tile)
	var p_to: Vector2 = iso_to_screen(to_tile)
	_flash_arcs.append({"from": p_from, "to": p_to, "col": color, "life": 0.95, "max_life": 0.95})
	var mid: Vector2 = (p_from + p_to) * 0.5 + Vector2(0.0, -26.0)
	_popups.append({"pos": mid, "text": popup_text, "col": color, "life": 1.45, "max_life": 1.45})
	for i: int in range(10):
		var ang: float = TAU * float(i) / 10.0
		var spd: float = 42.0 + float((i * 19) % 35)
		(
			_sparks
			. append(
				{
					"pos": p_from + Vector2(0.0, -14.0),
					"vel": Vector2(cos(ang) * spd, sin(ang) * spd - 24.0),
					"life": 0.55,
					"max_life": 0.55,
					"col": color,
				}
			)
		)


func trigger_tile_popup(tile: Vector2i, popup_text: String, color: Color) -> void:
	var p: Vector2 = iso_to_screen(tile) + Vector2(0.0, -34.0)
	_popups.append({"pos": p, "text": popup_text, "col": color, "life": 1.35, "max_life": 1.35})


func _step_effects(delta: float) -> void:
	for i: int in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["life"] = float(sp["life"]) - delta
		if float(sp["life"]) <= 0.0:
			_sparks.remove_at(i)
		else:
			var vel: Vector2 = sp["vel"]
			vel.y += 95.0 * delta
			sp["vel"] = vel
			sp["pos"] = (sp["pos"] as Vector2) + vel * delta
			_sparks[i] = sp

	for i: int in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) - delta
		if float(pop["life"]) <= 0.0:
			_popups.remove_at(i)
		else:
			pop["pos"] = (pop["pos"] as Vector2) + Vector2(0.0, -26.0 * delta)
			_popups[i] = pop

	for i: int in range(_flash_arcs.size() - 1, -1, -1):
		var arc: Dictionary = _flash_arcs[i]
		arc["life"] = float(arc["life"]) - delta
		if float(arc["life"]) <= 0.0:
			_flash_arcs.remove_at(i)
		else:
			_flash_arcs[i] = arc


func _draw() -> void:
	_draw_lantern_glows()
	_draw_persistent_links()
	_draw_hover_halo()
	_draw_flash_arcs()
	_draw_sparks()
	_draw_popups()


func _draw_lantern_glows() -> void:
	var pulse: float = 0.88 + 0.12 * sin(_time * 2.8)
	for pos: Vector2i in lantern_positions:
		var c: Vector2 = iso_to_screen(pos) + Vector2(0.0, -6.0)
		draw_circle(c, 36.0 * pulse, Color(0.949, 0.663, 0.231, 0.09))
		draw_circle(c, 22.0 * pulse, Color(1.0, 0.827, 0.49, 0.12))


func _draw_persistent_links() -> void:
	for lnk: Dictionary in persistent_links:
		var p1: Vector2 = iso_to_screen(lnk.get("from", Vector2i.ZERO) as Vector2i)
		var p2: Vector2 = iso_to_screen(lnk.get("to", Vector2i.ZERO) as Vector2i)
		var col: Color = link_color(str(lnk.get("kind", "")))
		col.a = 0.55
		_draw_brass_arc(p1 + Vector2(0.0, -10.0), p2 + Vector2(0.0, -10.0), col, 2.2)


func _draw_hover_halo() -> void:
	if hover_tile.x < 0 or hover_tile.y < 0:
		return
	var ok: bool = bool(hover_preview.get("ok", false))
	var morale_delta: int = int(hover_preview.get("morale_delta", 0))
	var fill_col: Color = COL_EMERALD if ok else COL_CRIMSON
	if ok and morale_delta < 0:
		fill_col = COL_CRIMSON

	var center: Vector2 = iso_to_screen(hover_tile)
	var pts: PackedVector2Array = _diamond_points(center)
	var fill_t: Color = fill_col
	fill_t.a = 0.28 + 0.08 * sin(_time * 6.0)
	draw_colored_polygon(pts, fill_t)
	var outline: PackedVector2Array = PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
	draw_polyline(outline, fill_col, 2.5, true)

	if ok and hover_preview.has("new_links"):
		for lnk: Variant in hover_preview["new_links"]:
			if typeof(lnk) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = lnk as Dictionary
			var pf: Vector2 = iso_to_screen(d["from"] as Vector2i) + Vector2(0.0, -14.0)
			var pt: Vector2 = iso_to_screen(d["to"] as Vector2i) + Vector2(0.0, -14.0)
			var lc: Color = link_color(str(d.get("kind", "")))
			_draw_brass_arc(pf, pt, lc, 3.2)

	var badge: String = _build_hover_badge(hover_preview)
	if badge != "" and _label_font != null:
		var pos_txt: Vector2 = center + Vector2(-46.0, -44.0)
		var rect_bg: Rect2 = Rect2(pos_txt + Vector2(-6.0, -16.0), Vector2(124.0, 22.0))
		draw_rect(rect_bg, COL_DARK_BG, true)
		draw_rect(rect_bg, fill_col, false, 1.4)
		draw_string(_label_font, pos_txt, badge, HORIZONTAL_ALIGNMENT_LEFT, 118.0, 14, fill_col)


func _draw_flash_arcs() -> void:
	for arc: Dictionary in _flash_arcs:
		var ratio: float = clampf(float(arc["life"]) / float(arc["max_life"]), 0.0, 1.0)
		var col: Color = arc["col"]
		col.a = ratio
		_draw_brass_arc(
			(arc["from"] as Vector2) + Vector2(0.0, -16.0),
			(arc["to"] as Vector2) + Vector2(0.0, -16.0),
			col,
			4.0 * ratio + 1.5,
		)


func _draw_sparks() -> void:
	for sp: Dictionary in _sparks:
		var ratio: float = clampf(float(sp["life"]) / float(sp["max_life"]), 0.0, 1.0)
		var col: Color = sp["col"]
		col.a = ratio
		draw_circle(sp["pos"] as Vector2, 3.2 * ratio + 1.0, col)


func _draw_popups() -> void:
	if _label_font == null:
		return
	for pop: Dictionary in _popups:
		var ratio: float = clampf(float(pop["life"]) / float(pop["max_life"]), 0.0, 1.0)
		var col: Color = pop["col"]
		col.a = ratio
		var pos: Vector2 = pop["pos"] as Vector2
		var txt: String = str(pop["text"])
		var shadow: Color = Color(0.05, 0.06, 0.08, ratio * 0.85)
		draw_string(
			_label_font,
			pos + Vector2(1.0, 1.0),
			txt,
			HORIZONTAL_ALIGNMENT_CENTER,
			140.0,
			15,
			shadow
		)
		draw_string(_label_font, pos, txt, HORIZONTAL_ALIGNMENT_CENTER, 140.0, 15, col)


func _draw_brass_arc(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	var ctrl: Vector2 = (a + b) * 0.5 + Vector2(0.0, -28.0)
	var pts: PackedVector2Array = PackedVector2Array()
	var steps: int = 12
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var u: float = 1.0 - t
		var pt: Vector2 = (u * u) * a + (2.0 * u * t) * ctrl + (t * t) * b
		pts.append(pt)
	draw_polyline(pts, col, width, true)
	draw_circle(b, width + 1.2, col)


func _diamond_points(center: Vector2) -> PackedVector2Array:
	var hw: float = TILE_W * 0.5
	var hh: float = TILE_H * 0.5
	return PackedVector2Array(
		[
			center + Vector2(0.0, -hh),
			center + Vector2(hw, 0.0),
			center + Vector2(0.0, hh),
			center + Vector2(-hw, 0.0),
		]
	)


static func link_color(kind: String) -> Color:
	match kind:
		"gear_combo":
			return COL_GOLD
		"canal_granary":
			return COL_TEAL
		"morale_synergy":
			return COL_EMERALD
		"soot_penalty":
			return COL_CRIMSON
		"soot_buffered":
			return COL_TEAL
		_:
			return COL_HEARTH


static func _build_hover_badge(prev: Dictionary) -> String:
	if not bool(prev.get("ok", false)):
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var yd: Dictionary = prev.get("season_yield_delta", {})
	if int(yd.get("gear", 0)) > 0:
		parts.append("+%d Gear" % [int(yd["gear"])])
	if int(yd.get("provisions", 0)) > 0:
		parts.append("+%d Prov" % [int(yd["provisions"])])
	if int(yd.get("antidotes", 0)) > 0:
		parts.append("+%d Ant" % [int(yd["antidotes"])])
	var md: int = int(prev.get("morale_delta", 0))
	if md > 0:
		parts.append("+%d Mor" % [md])
	elif md < 0:
		parts.append("%d Mor!" % [md])
	if int(prev.get("grit_delta", 0)) > 0:
		parts.append("+%d Grit" % [int(prev["grit_delta"])])
	return " ".join(parts)
