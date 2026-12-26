class_name FlowHeatmapLayer
extends Node2D
## Custom _draw() bottleneck heatmap overlay [H]: green flowing, amber stalled, crimson flooded.

const COLOR_FLOW_OK: Color = Color(0.24, 0.78, 0.56, 0.45)
const COLOR_WARN_AMBER: Color = Color(0.88, 0.62, 0.12, 0.58)
const COLOR_ALERT_CRIMSON: Color = Color(0.79, 0.23, 0.23, 0.65)
const COLOR_IDLE_BLUE: Color = Color(0.22, 0.55, 0.66, 0.34)

var sim: BrineSim = null
var enabled: bool = false


func set_sim(target_sim: BrineSim) -> void:
	sim = target_sim
	queue_redraw()


func set_enabled(active: bool) -> void:
	enabled = active
	visible = active
	queue_redraw()


func _draw() -> void:
	if not enabled or sim == null:
		return

	var st: BrineState = sim.state
	# 1. Corroded tiles (crimson)
	for y: int in range(st.grid_size.y):
		for x: int in range(st.grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			if st.is_corroded(pos):
				_draw_diamond(pos, COLOR_ALERT_CRIMSON, Color(0.79, 0.23, 0.23, 0.95))

	# 2. Pipes colored by flow_rate_ema & disconnected_stub
	for p: Vector2i in st.get_sorted_pipe_positions():
		var pd: Dictionary = st.pipes[p]
		var fill_c: Color = COLOR_IDLE_BLUE
		var edge_c: Color = Color(0.31, 0.63, 0.66, 0.8)
		if bool(pd["disconnected_stub"]):
			fill_c = COLOR_WARN_AMBER
			edge_c = Color(0.95, 0.72, 0.18, 1.0)
		elif int(pd["flow_rate_ema"]) >= 18:
			fill_c = COLOR_FLOW_OK
			edge_c = Color(0.35, 0.92, 0.68, 0.9)
		elif int(pd["cargo_qty"]) > 0:
			fill_c = COLOR_WARN_AMBER
			edge_c = Color(0.95, 0.72, 0.18, 0.95)
		_draw_diamond(p, fill_c, edge_c)

	# 3. Machines colored by flooded / stalled / Bittern warning / running
	for mid: int in st.get_sorted_machine_ids():
		var m: Dictionary = st.machines[mid]
		var pos: Vector2i = m["pos"] as Vector2i
		var fill_c: Color = COLOR_FLOW_OK
		var edge_c: Color = Color(0.35, 0.92, 0.68, 0.95)
		var out_b: Dictionary = m["out_buf"]
		var bittern_warn: bool = (
			int(m["kind"]) == BrineTypes.MachineKind.EVAPORATOR
			and int(out_b.get(BrineTypes.ResId.BITTERN, 0)) >= 2
		)
		if bool(m["flooded"]):
			fill_c = COLOR_ALERT_CRIMSON
			edge_c = Color(1.0, 0.35, 0.35, 1.0)
		elif int(m["stall_ticks"]) > 10 or bittern_warn:
			fill_c = COLOR_WARN_AMBER
			edge_c = Color(1.0, 0.78, 0.22, 1.0)
		elif int(m["craft_progress_ticks"]) == 0 and int(m["kind"]) <= BrineTypes.MachineKind.KILN:
			fill_c = COLOR_IDLE_BLUE
			edge_c = Color(0.5, 0.8, 0.9, 0.9)
		_draw_diamond(pos, fill_c, edge_c)


func _draw_diamond(cell: Vector2i, fill_c: Color, edge_c: Color) -> void:
	var c: Vector2 = _grid_to_world(cell)
	var pts: PackedVector2Array = PackedVector2Array(
		[
			c + Vector2(0.0, -30.0),
			c + Vector2(60.0, 0.0),
			c + Vector2(0.0, 30.0),
			c + Vector2(-60.0, 0.0),
		]
	)
	draw_colored_polygon(pts, fill_c)
	pts.append(pts[0])
	draw_polyline(pts, edge_c, 2.5, true)


static func _grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x - cell.y) * 64.0, float(cell.x + cell.y) * 32.0)
