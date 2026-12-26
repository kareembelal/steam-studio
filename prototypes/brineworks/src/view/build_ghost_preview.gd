class_name BuildGhostPreview
extends Node2D
## Translucent preview for single placements, Blueprint [B], and Drag-Relocate [M] confirm.

const OK_FILL: Color = Color(0.28, 0.78, 0.62, 0.42)
const OK_EDGE: Color = Color(0.84, 0.94, 0.92, 0.95)
const BAD_FILL: Color = Color(0.79, 0.23, 0.23, 0.48)
const BAD_EDGE: Color = Color(1.0, 0.42, 0.42, 0.95)
const SEL_FILL: Color = Color(0.83, 0.63, 0.26, 0.32)
const SEL_EDGE: Color = Color(0.93, 0.77, 0.43, 0.95)
const PIPE_FILL: Color = Color(0.83, 0.63, 0.26, 0.55)

var sim: BrineSim = null
var active_tool: String = "INSPECT"
var hovered_cell: Vector2i = Vector2i(-1, -1)
var has_reloc_box: bool = false
var reloc_p0: Vector2i = Vector2i(-1, -1)
var reloc_p1: Vector2i = Vector2i(-1, -1)
var reloc_selecting_corner2: bool = false
var pipe_drag_points: Array[Vector2i] = []


func set_sim(target_sim: BrineSim) -> void:
	sim = target_sim
	queue_redraw()


func _draw() -> void:
	if sim == null or not sim.state.in_bounds(hovered_cell):
		return

	if active_tool == "RELOCATE":
		_draw_relocate_preview()
		return
	if active_tool == "BLUEPRINT":
		_draw_blueprint_preview()
		return
	if active_tool == "PIPE":
		_draw_pipe_preview()
		return
	if active_tool == "ERASE":
		_draw_diamond(hovered_cell, BAD_FILL, BAD_EDGE)
		return
	if active_tool == "INSPECT":
		_draw_diamond(hovered_cell, Color(0.93, 0.77, 0.43, 0.22), SEL_EDGE)
		return

	var kind: int = BrineTypes.kind_from_name(active_tool)
	if kind >= 0:
		var valid: bool = _can_place_single(kind, hovered_cell)
		_draw_diamond(hovered_cell, OK_FILL if valid else BAD_FILL, OK_EDGE if valid else BAD_EDGE)


func _draw_pipe_preview() -> void:
	if pipe_drag_points.is_empty():
		var ok: bool = (
			not sim.state.is_corroded(hovered_cell) and not sim.state.machine_at.has(hovered_cell)
		)
		_draw_diamond(hovered_cell, PIPE_FILL if ok else BAD_FILL, OK_EDGE if ok else BAD_EDGE)
		return
	for p: Vector2i in pipe_drag_points:
		var ok: bool = not sim.state.is_corroded(p) and not sim.state.machine_at.has(p)
		_draw_diamond(p, PIPE_FILL if ok else BAD_FILL, OK_EDGE if ok else BAD_EDGE)


func _draw_blueprint_preview() -> void:
	var bp: Dictionary = BrineBlueprint.get_default_refinery_trio()
	var val: Dictionary = BrineBlueprint.validate_stamp(sim.state, hovered_cell, bp)
	var all_ok: bool = bool(val["ok"])
	for item: Variant in bp["machines"]:
		var md: Dictionary = item as Dictionary
		var pos: Vector2i = hovered_cell + Vector2i(int(md["dx"]), int(md["dy"]))
		_draw_diamond(pos, OK_FILL if all_ok else BAD_FILL, OK_EDGE if all_ok else BAD_EDGE)
	for item: Variant in bp["pipes"]:
		var pd: Dictionary = item as Dictionary
		var pos: Vector2i = hovered_cell + Vector2i(int(pd["dx"]), int(pd["dy"]))
		_draw_diamond(pos, PIPE_FILL if all_ok else BAD_FILL, SEL_EDGE if all_ok else BAD_EDGE)


func _draw_relocate_preview() -> void:
	if reloc_selecting_corner2:
		var lo: Vector2i = Vector2i(
			mini(reloc_p0.x, hovered_cell.x), mini(reloc_p0.y, hovered_cell.y)
		)
		var hi: Vector2i = Vector2i(
			maxi(reloc_p0.x, hovered_cell.x), maxi(reloc_p0.y, hovered_cell.y)
		)
		for y: int in range(lo.y, hi.y + 1):
			for x: int in range(lo.x, hi.x + 1):
				_draw_diamond(Vector2i(x, y), SEL_FILL, SEL_EDGE)
		return

	if not has_reloc_box:
		_draw_diamond(hovered_cell, SEL_FILL, SEL_EDGE)
		return

	# Draw original selected cluster box in brass highlight
	var lo: Vector2i = Vector2i(mini(reloc_p0.x, reloc_p1.x), mini(reloc_p0.y, reloc_p1.y))
	var hi: Vector2i = Vector2i(maxi(reloc_p0.x, reloc_p1.x), maxi(reloc_p0.y, reloc_p1.y))
	for y: int in range(lo.y, hi.y + 1):
		for x: int in range(lo.x, hi.x + 1):
			_draw_diamond(Vector2i(x, y), SEL_FILL, SEL_EDGE)

	# Draw destination ghost cluster shifted by delta = hovered_cell - lo
	var delta: Vector2i = hovered_cell - lo
	var prev: Dictionary = BrineCommands.preview_relocate(sim.state, lo, hi, delta)
	var ok: bool = bool(prev["ok"]) and delta != Vector2i.ZERO
	for item: Variant in prev["targets"]:
		var td: Dictionary = item as Dictionary
		var dst: Vector2i = td["pos"] as Vector2i
		var fill_c: Color = OK_FILL if ok else BAD_FILL
		if bool(td["is_pipe"]) and ok:
			fill_c = PIPE_FILL
		_draw_diamond(dst, fill_c, OK_EDGE if ok else BAD_EDGE)

	# Draw crisp directional arrow from source cluster to destination cluster
	var from_w: Vector2 = _grid_to_world(lo)
	var to_w: Vector2 = _grid_to_world(hovered_cell)
	draw_line(from_w, to_w, OK_EDGE if ok else BAD_EDGE, 3.0, true)


func _can_place_single(kind: int, pos: Vector2i) -> bool:
	if not sim.state.in_bounds(pos) or sim.state.is_corroded(pos):
		return false
	if sim.state.machine_at.has(pos) or sim.state.pipes.has(pos):
		return false
	return BrineTypes.is_valid_elevation(kind, sim.state.get_elev(pos))


func _draw_diamond(cell: Vector2i, fill_c: Color, edge_c: Color) -> void:
	var c: Vector2 = _grid_to_world(cell)
	var pts: PackedVector2Array = PackedVector2Array(
		[
			c + Vector2(0.0, -31.0),
			c + Vector2(62.0, 0.0),
			c + Vector2(0.0, 31.0),
			c + Vector2(-62.0, 0.0),
		]
	)
	draw_colored_polygon(pts, fill_c)
	pts.append(pts[0])
	draw_polyline(pts, edge_c, 2.5, true)


static func _grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x - cell.y) * 64.0, float(cell.x + cell.y) * 32.0)
