class_name WardIsoView
extends Node2D
## 10x10 dimetric isometric ward diorama renderer using TileMapLayer + Y-sorted miniatures.

signal tile_hovered(pos: Vector2i)
signal tile_clicked(pos: Vector2i)

const SPRITE_SCALE: float = AdjacencyHaloLayer.TILE_W / 128.0

var ground_layer: TileMapLayer = null
var building_sort: Node2D = null
var halo_layer: AdjacencyHaloLayer = null
var ghost_sprite: Sprite2D = null

var _textures: Dictionary = {}
var _placed_sprites: Dictionary = {}
var _grid_size: Vector2i = Vector2i(10, 10)
var _selected_kind: int = CharterTypes.BuildingKind.FORGE
var _last_hover: Vector2i = Vector2i(-1, -1)
var _sim_ref: CharterSim = null


func _ready() -> void:
	_load_textures()
	_setup_layers()


func _load_textures() -> void:
	var paths: Dictionary = {
		"cobble": "res://assets/sprites/tile_cobble.png",
		"canal": "res://assets/sprites/tile_canal.png",
		CharterTypes.BuildingKind.RUIN: "res://assets/sprites/tile_ruin.png",
		CharterTypes.BuildingKind.KEEP: "res://assets/sprites/bldg_keep.png",
		CharterTypes.BuildingKind.FORGE: "res://assets/sprites/bldg_forge.png",
		CharterTypes.BuildingKind.BARRACKS: "res://assets/sprites/bldg_barracks.png",
		CharterTypes.BuildingKind.APOTHECARY: "res://assets/sprites/bldg_apothecary.png",
		CharterTypes.BuildingKind.GRANARY: "res://assets/sprites/bldg_granary.png",
		CharterTypes.BuildingKind.COURTYARD: "res://assets/sprites/bldg_courtyard.png",
	}
	for k: Variant in paths.keys():
		var p: String = str(paths[k])
		if ResourceLoader.exists(p):
			_textures[k] = ResourceLoader.load(p)


func _setup_layers() -> void:
	ground_layer = TileMapLayer.new()
	ground_layer.name = "WardGroundLayer"
	var tileset: TileSet = TileSet.new()
	tileset.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	tileset.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	tileset.tile_size = Vector2i(128, 64)

	var cobble_tex: Texture2D = _textures.get("cobble", null) as Texture2D
	if cobble_tex != null:
		var src_c: TileSetAtlasSource = TileSetAtlasSource.new()
		src_c.texture = cobble_tex
		src_c.texture_region_size = Vector2i(128, 64)
		src_c.create_tile(Vector2i(0, 0))
		tileset.add_source(src_c, 0)

	var canal_tex: Texture2D = _textures.get("canal", null) as Texture2D
	if canal_tex != null:
		var src_w: TileSetAtlasSource = TileSetAtlasSource.new()
		src_w.texture = canal_tex
		src_w.texture_region_size = Vector2i(128, 64)
		src_w.create_tile(Vector2i(0, 0))
		tileset.add_source(src_w, 1)

	ground_layer.tile_set = tileset
	ground_layer.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	ground_layer.position = AdjacencyHaloLayer.ORIGIN
	add_child(ground_layer)

	building_sort = Node2D.new()
	building_sort.name = "WardBuildingSort"
	building_sort.y_sort_enabled = true
	add_child(building_sort)

	ghost_sprite = Sprite2D.new()
	ghost_sprite.name = "HoverGhostSprite"
	ghost_sprite.visible = false
	ghost_sprite.z_index = 20
	ghost_sprite.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	add_child(ghost_sprite)

	halo_layer = AdjacencyHaloLayer.new()
	halo_layer.name = "AdjacencyHaloLayer"
	halo_layer.z_index = 30
	add_child(halo_layer)


func sync_from_sim(sim: CharterSim) -> void:
	_sim_ref = sim
	_grid_size = sim.state.grid_size
	if ground_layer == null:
		return

	ground_layer.clear()
	for y: int in range(_grid_size.y):
		for x: int in range(_grid_size.x):
			var pos: Vector2i = Vector2i(x, y)
			var cell_kind: int = sim.state.get_cell(pos)
			var src_id: int = 1 if cell_kind == CharterTypes.BuildingKind.CANAL else 0
			ground_layer.set_cell(pos, src_id, Vector2i(0, 0))

	for child: Node in building_sort.get_children():
		child.queue_free()
	_placed_sprites.clear()

	var lit_tiles: Array[Vector2i] = []
	for pos_raw: Variant in sim.state.ward_grid.keys():
		var pos: Vector2i = pos_raw as Vector2i
		var kind: int = int(sim.state.ward_grid[pos])
		if kind == CharterTypes.BuildingKind.CANAL or kind == CharterTypes.BuildingKind.NONE:
			continue
		var tex: Texture2D = _textures.get(kind, null) as Texture2D
		if tex == null:
			continue
		var spr: Sprite2D = Sprite2D.new()
		spr.texture = tex
		spr.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
		spr.position = _sprite_anchor(pos, tex)
		building_sort.add_child(spr)
		_placed_sprites[pos] = spr
		if kind != CharterTypes.BuildingKind.RUIN:
			lit_tiles.append(pos)

	var eval_res: Dictionary = sim.evaluate_current_ward()
	halo_layer.set_board_overlays(eval_res["synergy_links"], lit_tiles)
	_refresh_hover(_last_hover)


func set_selected_building(kind: int) -> void:
	_selected_kind = kind
	_refresh_hover(_last_hover)


func set_cursor_tile(pos: Vector2i) -> void:
	var clamped: Vector2i = Vector2i(
		clampi(pos.x, 0, _grid_size.x - 1),
		clampi(pos.y, 0, _grid_size.y - 1),
	)
	_last_hover = clamped
	_refresh_hover(clamped)
	tile_hovered.emit(clamped)


func play_placement_juice(pos: Vector2i, event_data: Dictionary) -> void:
	if _placed_sprites.has(pos):
		var spr: Sprite2D = _placed_sprites[pos] as Sprite2D
		spr.scale = Vector2(SPRITE_SCALE * 1.18, SPRITE_SCALE * 0.86)
		var tw: Tween = create_tween()
		(
			tw
			. tween_property(spr, "scale", Vector2(SPRITE_SCALE, SPRITE_SCALE), 0.18)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)

	var links: Array = event_data.get("new_links", [])
	for lnk: Variant in links:
		if typeof(lnk) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = lnk as Dictionary
		var lkind: String = str(d.get("kind", ""))
		var txt: String = _link_popup_label(lkind, int(d.get("amount", 0)))
		var col: Color = AdjacencyHaloLayer.link_color(lkind)
		halo_layer.trigger_combo_pop(
			d.get("from", pos) as Vector2i, d.get("to", pos) as Vector2i, txt, col
		)

	if links.is_empty():
		var yd: Dictionary = event_data.get("yield_delta", {})
		var md: int = int(event_data.get("morale_delta", 0))
		var summary: String = _simple_popup_label(yd, md)
		if summary != "":
			halo_layer.trigger_tile_popup(pos, summary, AdjacencyHaloLayer.COL_HEARTH)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _sim_ref == null:
		return
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var local_pt: Vector2 = to_local(mm.position)
		var grid_p: Vector2i = AdjacencyHaloLayer.screen_to_iso(local_pt)
		if _sim_ref.state.is_in_bounds(grid_p):
			if grid_p != _last_hover:
				_last_hover = grid_p
				_refresh_hover(grid_p)
				tile_hovered.emit(grid_p)
		elif _last_hover != Vector2i(-1, -1):
			_last_hover = Vector2i(-1, -1)
			_refresh_hover(_last_hover)
			tile_hovered.emit(_last_hover)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var local_pt: Vector2 = to_local(mb.position)
			var grid_p: Vector2i = AdjacencyHaloLayer.screen_to_iso(local_pt)
			if _sim_ref.state.is_in_bounds(grid_p):
				_last_hover = grid_p
				tile_clicked.emit(grid_p)


func _refresh_hover(pos: Vector2i) -> void:
	if _sim_ref == null or halo_layer == null:
		return
	if (
		not _sim_ref.state.is_in_bounds(pos)
		or (_sim_ref.state.phase != CharterTypes.Phase.WARD_BUILD)
	):
		halo_layer.set_hover_state(Vector2i(-1, -1), {})
		if ghost_sprite != null:
			ghost_sprite.visible = false
		return

	var prev: Dictionary = _sim_ref.preview_placement(pos, _selected_kind)
	halo_layer.set_hover_state(pos, prev)
	if ghost_sprite != null:
		var tex: Texture2D = _textures.get(_selected_kind, null) as Texture2D
		if tex != null and bool(prev["ok"]):
			ghost_sprite.texture = tex
			ghost_sprite.position = _sprite_anchor(pos, tex)
			var soot: bool = int(prev.get("morale_delta", 0)) < 0
			ghost_sprite.modulate = (
				Color(1.0, 0.55, 0.55, 0.72) if soot else Color(1.0, 0.96, 0.85, 0.72)
			)
			ghost_sprite.visible = true
		else:
			ghost_sprite.visible = false


func _sprite_anchor(pos: Vector2i, tex: Texture2D) -> Vector2:
	var tile_center: Vector2 = AdjacencyHaloLayer.iso_to_screen(pos)
	var half_h: float = tex.get_height() * 0.5 * SPRITE_SCALE
	var base_half_h: float = 32.0 * SPRITE_SCALE
	return tile_center + Vector2(0.0, base_half_h - half_h)


static func _link_popup_label(lkind: String, amount: int) -> String:
	match lkind:
		"gear_combo":
			return "+%d Gear!" % [amount]
		"canal_granary":
			return "+%d Prov!" % [amount]
		"morale_synergy":
			return "+%d Morale!" % [amount]
		"soot_penalty":
			return "%d Morale Soot!" % [amount]
		"soot_buffered":
			return "Soot Buffered!"
		_:
			return ""


static func _simple_popup_label(yd: Dictionary, md: int) -> String:
	if int(yd.get("gear", 0)) > 0:
		return "+%d Gear/s" % [int(yd["gear"])]
	if int(yd.get("provisions", 0)) > 0:
		return "+%d Prov/s" % [int(yd["provisions"])]
	if int(yd.get("antidotes", 0)) > 0:
		return "+%d Ant/s" % [int(yd["antidotes"])]
	if md > 0:
		return "+%d Morale" % [md]
	return ""
