class_name RecipeTooltipCard
extends PanelContainer
## Fixed-anchor hover/click inspector AND Click-to-Trace Recipe Graph card (zero UI jump).

signal close_requested

var _title_lbl: Label = null
var _body_box: VBoxContainer = null
var _inspect_lbl: Label = null
var _buffer_lbl: Label = null
var _recipe_panel: VBoxContainer = null
var _close_btn: Button = null
var _recipe_rows: Array[Label] = []
var _recipe_mode: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(360, 130)
	_apply_panel_style()
	_build_layout()
	refresh_translations()


func set_recipe_graph_visible(show_graph: bool) -> void:
	_recipe_mode = show_graph
	_recipe_panel.visible = show_graph
	_close_btn.visible = show_graph
	custom_minimum_size = Vector2(540, 320) if show_graph else Vector2(360, 118)
	refresh_translations()


func is_recipe_graph_visible() -> bool:
	return _recipe_mode


func show_tile_inspection(sim: BrineSim, cell: Vector2i) -> void:
	if sim == null or not sim.state.in_bounds(cell):
		return
	var st: BrineState = sim.state
	if st.machine_at.has(cell):
		var mid: int = int(st.machine_at[cell])
		var m: Dictionary = st.machines[mid]
		var kind: int = int(m["kind"])
		var mname: String = tr(BrineTypes.kind_to_i18n_key(kind))
		var status_key: String = _machine_status_key(m)
		var period: int = BrineTypes.get_craft_period(kind, st.salt_boost_active)
		_inspect_lbl.text = (
			tr("BW_INSPECT_MACHINE")
			% [mname, mid, tr(status_key), int(m["craft_progress_ticks"]), period]
		)
		_buffer_lbl.text = _format_machine_buffers(m)
		return

	if st.pipes.has(cell):
		var pd: Dictionary = st.pipes[cell]
		var stub_str: String = tr(
			"BW_PIPE_STUB_WARN" if bool(pd["disconnected_stub"]) else "BW_PIPE_CONNECTED"
		)
		_inspect_lbl.text = (
			tr("BW_INSPECT_PIPE") % [cell.x, cell.y, int(pd["flow_rate_ema"]), stub_str]
		)
		var qty: int = int(pd["cargo_qty"])
		if qty > 0:
			var rname: String = tr(BrineTypes.res_to_i18n_key(int(pd["cargo_res"])))
			_buffer_lbl.text = rname + ": " + str(qty)
		else:
			_buffer_lbl.text = ""
		return

	var elev_key: String = "BW_ELEV_SEA"
	var elev: int = st.get_elev(cell)
	if elev == BrineTypes.TileElev.SHOAL:
		elev_key = "BW_ELEV_SHOAL"
	elif elev == BrineTypes.TileElev.HIGH:
		elev_key = "BW_ELEV_HIGH"
	_inspect_lbl.text = tr("BW_INSPECT_EMPTY") % [cell.x, cell.y, tr(elev_key)]
	_buffer_lbl.text = tr("BW_ERR_CORRODED") if st.is_corroded(cell) else ""


func show_tool_tip(tooltip_key: String) -> void:
	if tooltip_key != "":
		_buffer_lbl.text = tr(tooltip_key)


func refresh_translations() -> void:
	_title_lbl.text = tr("BW_RECIPE_TITLE")
	_close_btn.text = tr("BW_RECIPE_CLOSE_BTN")
	var line_keys: Array[String] = [
		"BW_RECIPE_LINE_PUMP",
		"BW_RECIPE_LINE_STILL",
		"BW_RECIPE_LINE_EVAP",
		"BW_RECIPE_LINE_DREDGER",
		"BW_RECIPE_LINE_KILN",
		"BW_RECIPE_LINE_DOME",
	]
	for i: int in range(mini(line_keys.size(), _recipe_rows.size())):
		_recipe_rows[i].text = tr(line_keys[i])


func _build_layout() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	_body_box = VBoxContainer.new()
	_body_box.add_theme_constant_override("separation", 6)
	margin.add_child(_body_box)

	var hdr: HBoxContainer = HBoxContainer.new()
	_body_box.add_child(hdr)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 15)
	_title_lbl.add_theme_color_override("font_color", Color(0.93, 0.77, 0.43, 1.0))
	hdr.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.visible = false
	_close_btn.custom_minimum_size = Vector2(88, 28)
	_close_btn.pressed.connect(func() -> void: close_requested.emit())
	hdr.add_child(_close_btn)

	_inspect_lbl = Label.new()
	_inspect_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_lbl.add_theme_font_size_override("font_size", 14)
	_inspect_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.89, 1.0))
	_body_box.add_child(_inspect_lbl)

	_buffer_lbl = Label.new()
	_buffer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buffer_lbl.add_theme_font_size_override("font_size", 14)
	_buffer_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.92, 1.0))
	_body_box.add_child(_buffer_lbl)

	_recipe_panel = VBoxContainer.new()
	_recipe_panel.visible = false
	_recipe_panel.add_theme_constant_override("separation", 5)
	_body_box.add_child(_recipe_panel)

	var icon_paths: Array[String] = [
		"res://assets/ui/icon_brine.svg",
		"res://assets/ui/icon_water.svg",
		"res://assets/ui/icon_bittern.svg",
		"res://assets/ui/icon_silt.svg",
		"res://assets/ui/icon_seaglass.svg",
		"res://assets/ui/icon_salt.svg",
	]
	for p: String in icon_paths:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_recipe_panel.add_child(row)
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(22, 22)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if ResourceLoader.exists(p):
			icon_rect.texture = ResourceLoader.load(p) as Texture2D
		row.add_child(icon_rect)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82, 1.0))
		row.add_child(lbl)
		_recipe_rows.append(lbl)


func _apply_panel_style() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.16, 0.19, 0.94)
	sb.border_color = Color(0.83, 0.63, 0.26, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", sb)


static func _machine_status_key(m: Dictionary) -> String:
	if bool(m["flooded"]):
		return "BW_STATE_FLOODED"
	if int(m["stall_ticks"]) > 10:
		return "BW_STATE_STALLED"
	if int(m["craft_progress_ticks"]) > 0 or BrineTypes.is_immovable(int(m["kind"])):
		return "BW_STATE_RUNNING"
	return "BW_STATE_WAITING"


func _format_machine_buffers(m: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var in_b: Dictionary = m["in_buf"]
	for k: Variant in in_b.keys():
		parts.append("IN %s:%d" % [tr(BrineTypes.res_to_i18n_key(int(k))), int(in_b[k])])
	var out_b: Dictionary = m["out_buf"]
	for k: Variant in out_b.keys():
		parts.append("OUT %s:%d" % [tr(BrineTypes.res_to_i18n_key(int(k))), int(out_b[k])])
	return " | ".join(parts)
