class_name WorldView
extends Node2D
## Decoupled 2D 2:1 dimetric isometric renderer for BRINEWORKS (TileMapLayer + Y-sorted sprites).
## Zero simulation logic; reads BrineState snapshots cleanly.

const TILE_W: int = 128
const TILE_H: int = 64

const RES_COLORS: Dictionary = {
	BrineTypes.ResId.BRINE: Color(0.16, 0.48, 0.53, 1.0),
	BrineTypes.ResId.WATER: Color(0.84, 0.94, 0.92, 1.0),
	BrineTypes.ResId.HEAVY_BRINE: Color(0.12, 0.34, 0.42, 1.0),
	BrineTypes.ResId.SALT: Color(0.96, 0.94, 0.89, 1.0),
	BrineTypes.ResId.BITTERN: Color(0.88, 0.62, 0.12, 1.0),
	BrineTypes.ResId.SILT: Color(0.72, 0.62, 0.47, 1.0),
	BrineTypes.ResId.SEAGLASS: Color(0.31, 0.63, 0.66, 1.0),
}

var sim: BrineSim = null
var tide_overlay_enabled: bool = true

var terrain_layer: TileMapLayer = null
var tide_water_layer: TileMapLayer = null
var pipe_canal_layer: Node2D = null
var tide_forecast_layer: Node2D = null
var entity_sort_root: Node2D = null
var barge_tokens_layer: Node2D = null
var flow_heatmap_layer: FlowHeatmapLayer = null
var build_ghost_preview: BuildGhostPreview = null

var _tile_textures: Dictionary = {}
var _machine_textures: Dictionary = {}
var _machine_sprites: Dictionary = {}
var _overlay_font: Font = null
var _anim_time: float = 0.0
var _wave_frame: int = 0
var _wave_timer: float = 0.0
var _last_terrain_sig: String = ""
var _pulse_phase: float = 0.0


func _ready() -> void:
	_overlay_font = I18nFontManager.load_studio_font()
	_load_textures()
	_build_layers()


func _process(delta: float) -> void:
	_anim_time += delta
	_pulse_phase = 0.5 + 0.5 * sin(_anim_time * 5.0)
	_wave_timer += delta
	if _wave_timer >= 0.65:
		_wave_timer = 0.0
		_wave_frame = 1 - _wave_frame
		_refresh_tide_water_layer()
	_animate_machines()
	if pipe_canal_layer != null:
		pipe_canal_layer.queue_redraw()
	if barge_tokens_layer != null:
		barge_tokens_layer.queue_redraw()
	if tide_forecast_layer != null and tide_overlay_enabled:
		tide_forecast_layer.queue_redraw()


func set_sim(target_sim: BrineSim) -> void:
	sim = target_sim
	if flow_heatmap_layer != null:
		flow_heatmap_layer.set_sim(sim)
	if build_ghost_preview != null:
		build_ghost_preview.set_sim(sim)
	_last_terrain_sig = ""
	sync_from_sim()


func set_tide_overlay(enabled: bool) -> void:
	tide_overlay_enabled = enabled
	if tide_forecast_layer != null:
		tide_forecast_layer.visible = enabled
		tide_forecast_layer.queue_redraw()


func set_heatmap_enabled(enabled: bool) -> void:
	if flow_heatmap_layer != null:
		flow_heatmap_layer.set_enabled(enabled)


func sync_from_sim() -> void:
	if sim == null:
		return
	_refresh_terrain_if_needed()
	_refresh_tide_water_layer()
	_sync_machine_sprites()
	if pipe_canal_layer != null:
		pipe_canal_layer.queue_redraw()
	if barge_tokens_layer != null:
		barge_tokens_layer.queue_redraw()
	if flow_heatmap_layer != null and flow_heatmap_layer.enabled:
		flow_heatmap_layer.queue_redraw()
	if tide_forecast_layer != null and tide_overlay_enabled:
		tide_forecast_layer.queue_redraw()
	if build_ghost_preview != null:
		build_ghost_preview.queue_redraw()


static func grid_to_world(cell: Vector2i) -> Vector2:
	return Vector2(float(cell.x - cell.y) * 64.0, float(cell.x + cell.y) * 32.0)


static func world_to_grid(wp: Vector2) -> Vector2i:
	var gx: float = (wp.x / 64.0 + wp.y / 32.0) * 0.5
	var gy: float = (wp.y / 32.0 - wp.x / 64.0) * 0.5
	return Vector2i(floori(gx + 0.5), floori(gy + 0.5))


func _load_textures() -> void:
	_tile_textures = {
		"sea": _load_tex("res://assets/sprites/tile_sea.png"),
		"sea_wave": _load_tex("res://assets/sprites/tile_sea_wave.png"),
		"shoal": _load_tex("res://assets/sprites/tile_shoal.png"),
		"high": _load_tex("res://assets/sprites/tile_high.png"),
		"corroded": _load_tex("res://assets/sprites/tile_corroded.png"),
	}
	_machine_textures = {
		BrineTypes.MachineKind.PUMP: _load_tex("res://assets/sprites/machine_pump.png"),
		BrineTypes.MachineKind.STILL: _load_tex("res://assets/sprites/machine_still.png"),
		BrineTypes.MachineKind.EVAPORATOR: _load_tex("res://assets/sprites/machine_evaporator.png"),
		BrineTypes.MachineKind.DREDGER: _load_tex("res://assets/sprites/machine_dredger.png"),
		BrineTypes.MachineKind.KILN: _load_tex("res://assets/sprites/machine_kiln.png"),
		BrineTypes.MachineKind.DOME: _load_tex("res://assets/sprites/machine_dome.png"),
		BrineTypes.MachineKind.FLOODGATE: _load_tex("res://assets/sprites/machine_floodgate.png"),
	}


static func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.8, 0.5, 0.3, 1.0))
	return ImageTexture.create_from_image(img)


func _build_tileset() -> TileSet:
	var ts: TileSet = TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(TILE_W, TILE_H)
	var keys: Array[String] = ["sea", "sea_wave", "shoal", "high", "corroded"]
	for idx: int in range(keys.size()):
		var src: TileSetAtlasSource = TileSetAtlasSource.new()
		src.texture = _tile_textures[keys[idx]] as Texture2D
		src.texture_region_size = Vector2i(TILE_W, TILE_H)
		src.create_tile(Vector2i(0, 0))
		ts.add_source(src, idx)
	return ts


func _build_layers() -> void:
	var ts: TileSet = _build_tileset()

	terrain_layer = TileMapLayer.new()
	terrain_layer.name = "TerrainLayer"
	terrain_layer.tile_set = ts
	add_child(terrain_layer)

	tide_water_layer = TileMapLayer.new()
	tide_water_layer.name = "TideWaterLayer"
	tide_water_layer.tile_set = ts
	tide_water_layer.modulate = Color(1.0, 1.0, 1.0, 0.85)
	add_child(tide_water_layer)

	tide_forecast_layer = Node2D.new()
	tide_forecast_layer.name = "TideForecastOverlay"
	tide_forecast_layer.draw.connect(_draw_tide_forecast)
	add_child(tide_forecast_layer)

	pipe_canal_layer = Node2D.new()
	pipe_canal_layer.name = "PipeCanalLayer"
	pipe_canal_layer.draw.connect(_draw_pipes)
	add_child(pipe_canal_layer)

	entity_sort_root = Node2D.new()
	entity_sort_root.name = "EntitySortRoot"
	entity_sort_root.y_sort_enabled = true
	add_child(entity_sort_root)

	barge_tokens_layer = Node2D.new()
	barge_tokens_layer.name = "BargeTokens"
	barge_tokens_layer.draw.connect(_draw_barge_tokens_and_badges)
	add_child(barge_tokens_layer)

	flow_heatmap_layer = FlowHeatmapLayer.new()
	flow_heatmap_layer.name = "FlowHeatmapLayer"
	flow_heatmap_layer.visible = false
	add_child(flow_heatmap_layer)

	build_ghost_preview = BuildGhostPreview.new()
	build_ghost_preview.name = "BuildGhostPreview"
	add_child(build_ghost_preview)


func _refresh_terrain_if_needed() -> void:
	var st: BrineState = sim.state
	var corr_count: int = 0
	for i: int in range(st.corroded.size()):
		if int(st.corroded[i]) != 0:
			corr_count += 1
	var sig: String = "%s:%d:%d:%d" % [st.island_id, st.grid_size.x, st.grid_size.y, corr_count]
	if sig == _last_terrain_sig:
		return
	_last_terrain_sig = sig
	terrain_layer.clear()
	for y: int in range(st.grid_size.y):
		for x: int in range(st.grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			var src_id: int = 0
			if st.is_corroded(pos):
				src_id = 4
			else:
				var elev: int = st.get_elev(pos)
				if elev == BrineTypes.TileElev.SHOAL:
					src_id = 2
				elif elev == BrineTypes.TileElev.HIGH:
					src_id = 3
			terrain_layer.set_cell(pos, src_id, Vector2i(0, 0))


func _refresh_tide_water_layer() -> void:
	if sim == null or tide_water_layer == null:
		return
	tide_water_layer.clear()
	var st: BrineState = sim.state
	var sea_src: int = 1 if _wave_frame == 1 else 0
	for y: int in range(st.grid_size.y):
		for x: int in range(st.grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			var elev: int = st.get_elev(pos)
			if elev == BrineTypes.TileElev.SEA:
				tide_water_layer.set_cell(pos, sea_src, Vector2i(0, 0))
			elif st.tide_level == 1 and elev == BrineTypes.TileElev.SHOAL:
				# Spring Tide actively inundates all elev=1 Shoal tiles
				tide_water_layer.set_cell(pos, 1, Vector2i(0, 0))


func _sync_machine_sprites() -> void:
	var st: BrineState = sim.state
	var active_ids: Dictionary = {}
	for mid: int in st.get_sorted_machine_ids():
		active_ids[mid] = true
		var m: Dictionary = st.machines[mid]
		var spr: Sprite2D = _machine_sprites.get(mid, null) as Sprite2D
		if spr == null:
			spr = Sprite2D.new()
			spr.texture = _machine_textures[int(m["kind"])] as Texture2D
			spr.centered = true
			spr.offset = Vector2(0.0, -32.0)
			entity_sort_root.add_child(spr)
			_machine_sprites[mid] = spr
		var wp: Vector2 = grid_to_world(m["pos"] as Vector2i)
		spr.position = wp
		spr.modulate = Color(0.75, 0.88, 1.0, 0.92) if bool(m["flooded"]) else Color.WHITE

	var to_remove: Array[int] = []
	for old_id: Variant in _machine_sprites.keys():
		if not active_ids.has(old_id):
			to_remove.append(int(old_id))
	for rid: int in to_remove:
		var old_spr: Sprite2D = _machine_sprites[rid] as Sprite2D
		old_spr.queue_free()
		_machine_sprites.erase(rid)


func _animate_machines() -> void:
	if sim == null:
		return
	for mid: int in sim.state.get_sorted_machine_ids():
		var m: Dictionary = sim.state.machines[mid]
		var spr: Sprite2D = _machine_sprites.get(mid, null) as Sprite2D
		if spr == null:
			continue
		var base_pos: Vector2 = grid_to_world(m["pos"] as Vector2i)
		var kind: int = int(m["kind"])
		if kind == BrineTypes.MachineKind.DREDGER:
			# Amphibious Silt Dredger bobs visibly on waves (stronger bob during Spring Tide!)
			var amp: float = 4.2 if sim.state.tide_level == 1 else 2.2
			spr.position = base_pos + Vector2(0.0, sin(_anim_time * 3.4 + float(mid)) * amp)
		elif kind == BrineTypes.MachineKind.PUMP:
			spr.position = base_pos + Vector2(0.0, sin(_anim_time * 4.2 + float(mid)) * 1.4)
		else:
			spr.position = base_pos


func _draw_tide_forecast() -> void:
	if sim == null or not tide_overlay_enabled:
		return
	var st: BrineState = sim.state
	var is_flooding: bool = st.tide_level == 1
	var edge_c: Color = (
		Color(0.84, 0.94, 0.92, 0.72 + 0.2 * _pulse_phase)
		if is_flooding
		else Color(0.16, 0.56, 0.64, 0.65)
	)
	var fill_c: Color = (
		Color(0.16, 0.48, 0.53, 0.25) if is_flooding else Color(0.16, 0.48, 0.53, 0.16)
	)
	var badge: String = tr("BW_TIDE_BADGE_C6")
	for y: int in range(st.grid_size.y):
		for x: int in range(st.grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			if st.get_elev(pos) != BrineTypes.TileElev.SHOAL:
				continue
			var c: Vector2 = grid_to_world(pos)
			var pts: PackedVector2Array = PackedVector2Array(
				[
					c + Vector2(0.0, -28.0),
					c + Vector2(56.0, 0.0),
					c + Vector2(0.0, 28.0),
					c + Vector2(-56.0, 0.0),
				]
			)
			tide_forecast_layer.draw_colored_polygon(pts, fill_c)
			pts.append(pts[0])
			tide_forecast_layer.draw_polyline(pts, edge_c, 1.8, true)
			if not is_flooding and st.cycle < BrineTypes.SPRING_TIDE_START:
				if not st.machine_at.has(pos) and not st.pipes.has(pos):
					tide_forecast_layer.draw_string(
						_overlay_font,
						c + Vector2(-10.0, 5.0),
						badge,
						HORIZONTAL_ALIGNMENT_CENTER,
						-1,
						12,
						Color(0.10, 0.25, 0.32, 0.82)
					)


func _draw_pipes() -> void:
	if sim == null:
		return
	var st: BrineState = sim.state
	var brass_dark: Color = Color(0.32, 0.23, 0.09, 1.0)
	var brass_main: Color = Color(0.83, 0.63, 0.26, 1.0)
	var brass_hi: Color = Color(0.93, 0.77, 0.43, 1.0)

	for p: Vector2i in st.get_sorted_pipe_positions():
		var pd: Dictionary = st.pipes[p]
		var c: Vector2 = grid_to_world(p)
		var mask: int = int(pd["dir_mask"])
		for i: int in range(4):
			if (mask & BrineTypes.DIR_BITS[i]) == 0:
				continue
			var nb: Vector2i = p + BrineTypes.CARDINAL_DIRS[i]
			var mid: Vector2 = (c + grid_to_world(nb)) * 0.5
			pipe_canal_layer.draw_line(c, mid, brass_dark, 11.0, true)
			pipe_canal_layer.draw_line(c, mid, brass_main, 7.0, true)
			pipe_canal_layer.draw_line(
				c + Vector2(0.0, -1.5), mid + Vector2(0.0, -1.5), brass_hi, 2.0, true
			)
		pipe_canal_layer.draw_circle(c, 7.0, brass_dark)
		pipe_canal_layer.draw_circle(c, 5.0, brass_main)

		if bool(pd["disconnected_stub"]):
			var r: float = 11.0 + 4.0 * _pulse_phase
			var amb: Color = Color(0.95, 0.68, 0.14, 0.95)
			pipe_canal_layer.draw_arc(c, r, 0.0, TAU, 20, amb, 3.0, true)
			pipe_canal_layer.draw_circle(c + Vector2(0.0, -14.0), 5.0, Color(0.88, 0.62, 0.12, 1.0))


func _draw_barge_tokens_and_badges() -> void:
	if sim == null:
		return
	var st: BrineState = sim.state
	# 1. Resource cargo packets gliding cleanly on brass pipes
	for p: Vector2i in st.get_sorted_pipe_positions():
		var pd: Dictionary = st.pipes[p]
		if int(pd["cargo_qty"]) <= 0:
			continue
		var res_id: int = int(pd["cargo_res"])
		var col: Color = RES_COLORS.get(res_id, Color.WHITE) as Color
		var c: Vector2 = grid_to_world(p) + Vector2(0.0, -4.0)
		barge_tokens_layer.draw_circle(c, 7.5, Color(0.13, 0.15, 0.16, 1.0))
		barge_tokens_layer.draw_circle(c, 5.5, col)

	# 2. Crisp diegetic machine craft bars, Flooded alerts, and Bittern warnings
	for mid: int in st.get_sorted_machine_ids():
		var m: Dictionary = st.machines[mid]
		var c: Vector2 = grid_to_world(m["pos"] as Vector2i)
		var kind: int = int(m["kind"])

		if bool(m["flooded"]):
			var red_c: Color = Color(0.85, 0.22, 0.22, 0.85 + 0.15 * _pulse_phase)
			barge_tokens_layer.draw_arc(
				c + Vector2(0.0, -34.0), 18.0, 0.0, TAU, 20, red_c, 3.5, true
			)
			barge_tokens_layer.draw_circle(c + Vector2(0.0, -54.0), 8.0, red_c)
			continue

		if kind == BrineTypes.MachineKind.EVAPORATOR:
			var out_b: Dictionary = m["out_buf"]
			if int(out_b.get(BrineTypes.ResId.BITTERN, 0)) >= 2:
				var amb: Color = Color(0.95, 0.68, 0.14, 0.75 + 0.25 * _pulse_phase)
				barge_tokens_layer.draw_arc(c + Vector2(0.0, -28.0), 22.0, 0.0, TAU, 24, amb, 3.0)

		var period: int = BrineTypes.get_craft_period(kind, st.salt_boost_active)
		if period > 0 and int(m["craft_progress_ticks"]) > 0:
			var frac: float = clampf(float(m["craft_progress_ticks"]) / float(period), 0.0, 1.0)
			var bar_pos: Vector2 = c + Vector2(-20.0, 14.0)
			barge_tokens_layer.draw_rect(
				Rect2(bar_pos, Vector2(40.0, 5.0)), Color(0.13, 0.15, 0.16, 0.85)
			)
			var bar_col: Color = (
				Color(0.93, 0.77, 0.43, 1.0)
				if (
					st.salt_boost_active
					and kind != BrineTypes.MachineKind.PUMP
					and kind != BrineTypes.MachineKind.DREDGER
				)
				else Color(0.31, 0.63, 0.66, 1.0)
			)
			barge_tokens_layer.draw_rect(Rect2(bar_pos, Vector2(40.0 * frac, 5.0)), bar_col)
