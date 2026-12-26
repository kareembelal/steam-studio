class_name HudController
extends CanvasLayer
## Fixed-anchor HUD: TopBar (Cycle, Tide, Dome, Glass, Speed), Diegetic Hints, BottomToolbar.

signal tool_selected(tool_name: String)
signal speed_selected(speed_mult: int)
signal undo_requested
signal heatmap_toggled
signal tide_toggled
signal recipes_toggled
signal menu_requested
signal resource_trace_requested

const TOOL_SPECS: Array[Dictionary] = [
	{"id": "INSPECT", "btn": "BW_TOOL_INSPECT_BTN", "tip": "BW_INSPECT_TOOLTIP", "icon": ""},
	{
		"id": "PUMP",
		"btn": "BW_TOOL_PUMP_BTN",
		"tip": "BW_PUMP_TOOLTIP",
		"icon": "res://assets/ui/icon_brine.svg",
	},
	{
		"id": "STILL",
		"btn": "BW_TOOL_STILL_BTN",
		"tip": "BW_STILL_TOOLTIP",
		"icon": "res://assets/ui/icon_water.svg",
	},
	{
		"id": "EVAPORATOR",
		"btn": "BW_TOOL_EVAP_BTN",
		"tip": "BW_EVAP_TOOLTIP",
		"icon": "res://assets/ui/icon_salt.svg",
	},
	{
		"id": "DREDGER",
		"btn": "BW_TOOL_DREDGER_BTN",
		"tip": "BW_DREDGER_TOOLTIP",
		"icon": "res://assets/ui/icon_silt.svg",
	},
	{
		"id": "KILN",
		"btn": "BW_TOOL_KILN_BTN",
		"tip": "BW_KILN_TOOLTIP",
		"icon": "res://assets/ui/icon_seaglass.svg",
	},
	{"id": "PIPE", "btn": "BW_TOOL_PIPE_BTN", "tip": "BW_PIPE_TOOLTIP", "icon": ""},
	{"id": "ERASE", "btn": "BW_TOOL_ERASE_BTN", "tip": "BW_ERASE_TOOLTIP", "icon": ""},
	{"id": "BLUEPRINT", "btn": "BW_TOOL_BLUEPRINT_BTN", "tip": "BW_BLUEPRINT_TOOLTIP", "icon": ""},
	{"id": "RELOCATE", "btn": "BW_TOOL_RELOCATE_BTN", "tip": "BW_RELOCATE_TOOLTIP", "icon": ""},
]

var recipe_card: RecipeTooltipCard = null
var pause_modal: PauseEndModal = null

var _root_control: Control = null
var _cycle_lbl: Label = null
var _tide_lbl: Label = null
var _dome_lbl: Label = null
var _salt_lbl: Label = null
var _glass_btn: Button = null
var _glass_bar: ProgressBar = null
var _speed_btns: Dictionary = {}
var _menu_btn: Button = null

var _hint_panel: PanelContainer = null
var _hint_lbl: Label = null
var _status_panel: PanelContainer = null
var _status_lbl: Label = null
var _footer_lbl: Label = null

var _tool_buttons: Dictionary = {}
var _undo_btn: Button = null
var _heatmap_btn: Button = null
var _tide_btn: Button = null
var _recipes_btn: Button = null

var _active_tool: String = "INSPECT"
var _skip_hints: bool = false
var _status_timer: float = 0.0
var _active_style: StyleBoxFlat = null
var _normal_style: StyleBoxFlat = null


func _ready() -> void:
	_build_styles()
	_root_control = Control.new()
	_root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.theme = I18nFontManager.build_studio_theme(15)
	add_child(_root_control)

	_build_top_bar()
	_build_hint_and_status()
	_build_bottom_toolbar()

	recipe_card = RecipeTooltipCard.new()
	recipe_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	recipe_card.offset_left = -380
	recipe_card.offset_right = -14
	recipe_card.offset_top = -238
	recipe_card.offset_bottom = -104
	recipe_card.close_requested.connect(func() -> void: recipes_toggled.emit())
	_root_control.add_child(recipe_card)

	pause_modal = PauseEndModal.new()
	_root_control.add_child(pause_modal)

	refresh_translations()
	set_active_tool("INSPECT")
	set_speed_highlight(1)


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer -= delta
		if _status_timer <= 0.0 and _status_panel != null:
			_status_panel.visible = false


func set_skip_hints(skip: bool) -> void:
	_skip_hints = skip
	if _hint_panel != null:
		_hint_panel.visible = not skip


func set_active_tool(tool_name: String) -> void:
	_active_tool = tool_name
	for tid: Variant in _tool_buttons.keys():
		var btn: Button = _tool_buttons[tid] as Button
		var is_sel: bool = str(tid) == tool_name
		btn.add_theme_stylebox_override("normal", _active_style if is_sel else _normal_style)
	for spec: Dictionary in TOOL_SPECS:
		if str(spec["id"]) == tool_name and recipe_card != null:
			recipe_card.show_tool_tip(str(spec["tip"]))
			break


func set_speed_highlight(speed_mult: int) -> void:
	for k: Variant in _speed_btns.keys():
		var btn: Button = _speed_btns[k] as Button
		var is_sel: bool = int(k) == speed_mult
		btn.add_theme_stylebox_override("normal", _active_style if is_sel else _normal_style)


func set_overlay_highlights(heatmap_on: bool, tide_on: bool, recipes_on: bool) -> void:
	_heatmap_btn.add_theme_stylebox_override(
		"normal", _active_style if heatmap_on else _normal_style
	)
	_tide_btn.add_theme_stylebox_override("normal", _active_style if tide_on else _normal_style)
	_recipes_btn.add_theme_stylebox_override(
		"normal", _active_style if recipes_on else _normal_style
	)
	if recipe_card != null:
		recipe_card.set_recipe_graph_visible(recipes_on)
		if recipes_on:
			recipe_card.offset_left = -560
			recipe_card.offset_top = -430
		else:
			recipe_card.offset_left = -380
			recipe_card.offset_top = -238


func show_status_message(msg: String, duration: float = 3.2) -> void:
	_status_lbl.text = msg
	_status_panel.visible = msg != ""
	_status_timer = duration


func update_from_sim(sim: BrineSim, custom_prompt: String = "") -> void:
	if sim == null:
		return
	var st: BrineState = sim.state
	_cycle_lbl.text = tr("BW_HUD_CYCLE") % [st.cycle, BrineTypes.MAX_CYCLES]

	if st.tide_level == 1:
		_tide_lbl.text = tr("BW_HUD_TIDE_ACTIVE") % [st.cycle]
		_tide_lbl.add_theme_color_override("font_color", Color(0.98, 0.45, 0.35, 1.0))
	elif st.cycle < BrineTypes.SPRING_TIDE_START:
		var rem: int = BrineTypes.SPRING_TIDE_START - st.cycle
		_tide_lbl.text = tr("BW_HUD_TIDE_COUNTDOWN") % [rem]
		_tide_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.92, 1.0))
	else:
		_tide_lbl.text = tr("BW_HUD_TIDE_RECEDED")
		_tide_lbl.add_theme_color_override("font_color", Color(0.93, 0.77, 0.43, 1.0))

	var cur_demand: int = BrineTypes.get_dome_water_demand(st.cycle)
	var shown_w: int = maxi(st.cycle_water_received, st.last_cycle_water_received)
	_dome_lbl.text = tr("BW_HUD_DOME") % [st.dome_integrity, shown_w, cur_demand]
	_dome_lbl.add_theme_color_override(
		"font_color",
		Color(0.95, 0.35, 0.35, 1.0) if st.dome_integrity < 100 else Color(0.84, 0.94, 0.92, 1.0)
	)

	if st.salt_boost_active:
		_salt_lbl.text = tr("BW_HUD_SALT_ON")
		_salt_lbl.add_theme_color_override("font_color", Color(0.93, 0.77, 0.43, 1.0))
	elif (
		st.salt_boost_paused_reason == "DOME_DAMAGED"
		or st.salt_boost_paused_reason == "MACHINES_FLOODED"
	):
		_salt_lbl.text = tr("BW_HUD_SALT_PAUSED")
		_salt_lbl.add_theme_color_override("font_color", Color(0.98, 0.52, 0.28, 1.0))
	else:
		_salt_lbl.text = tr("BW_HUD_SALT_OFF")
		_salt_lbl.add_theme_color_override("font_color", Color(0.75, 0.80, 0.82, 1.0))

	_glass_btn.text = tr("BW_HUD_GLASS") % [st.floodgate_delivered, BrineTypes.TARGET_SEAGLASS]
	_glass_bar.value = float(st.floodgate_delivered)

	if not _skip_hints:
		_hint_panel.visible = true
		_hint_lbl.text = custom_prompt if custom_prompt != "" else tr(_pick_diegetic_hint_key(sim))
	elif custom_prompt != "":
		_hint_panel.visible = true
		_hint_lbl.text = custom_prompt
	else:
		_hint_panel.visible = false


func refresh_translations() -> void:
	for spec: Dictionary in TOOL_SPECS:
		var tid: String = str(spec["id"])
		var btn: Button = _tool_buttons[tid] as Button
		btn.text = tr(str(spec["btn"]))
		btn.tooltip_text = tr(str(spec["tip"]))
	_undo_btn.text = tr("BW_TOOL_UNDO_BTN")
	_undo_btn.tooltip_text = tr("BW_UNDO_TOOLTIP")
	_heatmap_btn.text = tr("BW_TOOL_HEATMAP_BTN")
	_heatmap_btn.tooltip_text = tr("BW_HEATMAP_TOOLTIP")
	_tide_btn.text = tr("BW_TOOL_TIDE_BTN")
	_tide_btn.tooltip_text = tr("BW_TIDE_TOOLTIP")
	_recipes_btn.text = tr("BW_TOOL_RECIPES_BTN")
	_recipes_btn.tooltip_text = tr("BW_RECIPES_TOOLTIP")
	(_speed_btns[0] as Button).text = tr("BW_SPEED_PAUSE_BTN")
	(_speed_btns[1] as Button).text = tr("BW_SPEED_1X_BTN")
	(_speed_btns[2] as Button).text = tr("BW_SPEED_2X_BTN")
	_menu_btn.text = tr("BW_MENU_BTN")
	_footer_lbl.text = tr("BW_CONTROLS_FOOTER")
	if recipe_card != null:
		recipe_card.refresh_translations()
	if pause_modal != null:
		pause_modal.refresh_translations()


func _pick_diegetic_hint_key(sim: BrineSim) -> String:
	var kiln_count: int = 0
	var still_count: int = 0
	var shoal_risk: int = 0
	for mid: int in sim.state.get_sorted_machine_ids():
		var m: Dictionary = sim.state.machines[mid]
		var kind: int = int(m["kind"])
		if kind == BrineTypes.MachineKind.KILN:
			kiln_count += 1
		elif kind == BrineTypes.MachineKind.STILL:
			still_count += 1
		if not bool(m["amphibious"]) and not BrineTypes.is_immovable(kind):
			if sim.state.get_elev(m["pos"] as Vector2i) == BrineTypes.TileElev.SHOAL:
				shoal_risk += 1
	if kiln_count == 0:
		return "BW_HINT_CLOSE_BITTERN"
	if still_count < 2:
		return "BW_HINT_BLUEPRINT"
	if shoal_risk > 0 and sim.state.cycle <= BrineTypes.SPRING_TIDE_END:
		return "BW_HINT_RELOCATE"
	if not sim.state.salt_boost_active and sim.state.dome_integrity == 100:
		return "BW_HINT_SALT"
	return "BW_HINT_GOLD_PUSH"


func _build_styles() -> void:
	_normal_style = StyleBoxFlat.new()
	_normal_style.bg_color = Color(0.14, 0.21, 0.25, 0.94)
	_normal_style.border_color = Color(0.45, 0.53, 0.56, 0.8)
	_normal_style.set_border_width_all(1)
	_normal_style.set_corner_radius_all(4)
	_normal_style.content_margin_left = 8
	_normal_style.content_margin_right = 8

	_active_style = StyleBoxFlat.new()
	_active_style.bg_color = Color(0.78, 0.39, 0.26, 0.96)
	_active_style.border_color = Color(0.93, 0.77, 0.43, 1.0)
	_active_style.set_border_width_all(2)
	_active_style.set_corner_radius_all(4)
	_active_style.content_margin_left = 8
	_active_style.content_margin_right = 8


func _build_top_bar() -> void:
	var bar: PanelContainer = _make_bar_panel()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.custom_minimum_size = Vector2(0, 54)
	bar.offset_bottom = 54
	_root_control.add_child(bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	bar.add_child(hbox)

	_cycle_lbl = _make_hud_lbl(hbox, 108, Color(0.96, 0.94, 0.89, 1.0))
	_tide_lbl = _make_hud_lbl(hbox, 210, Color(0.84, 0.94, 0.92, 1.0))
	_dome_lbl = _make_hud_lbl(hbox, 210, Color(0.84, 0.94, 0.92, 1.0))
	_salt_lbl = _make_hud_lbl(hbox, 150, Color(0.93, 0.77, 0.43, 1.0))

	_glass_btn = Button.new()
	_glass_btn.custom_minimum_size = Vector2(168, 34)
	if ResourceLoader.exists("res://assets/ui/icon_seaglass.svg"):
		_glass_btn.icon = ResourceLoader.load("res://assets/ui/icon_seaglass.svg") as Texture2D
		_glass_btn.expand_icon = true
	_glass_btn.pressed.connect(func() -> void: resource_trace_requested.emit())
	hbox.add_child(_glass_btn)

	_glass_bar = ProgressBar.new()
	_glass_bar.min_value = 0.0
	_glass_bar.max_value = float(BrineTypes.TARGET_SEAGLASS)
	_glass_bar.show_percentage = false
	_glass_bar.custom_minimum_size = Vector2(88, 18)
	_glass_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(_glass_bar)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	for spd: int in [0, 1, 2]:
		var sb: Button = Button.new()
		sb.custom_minimum_size = Vector2(54, 34)
		sb.pressed.connect(func() -> void: speed_selected.emit(spd))
		hbox.add_child(sb)
		_speed_btns[spd] = sb

	_menu_btn = Button.new()
	_menu_btn.custom_minimum_size = Vector2(106, 34)
	_menu_btn.pressed.connect(func() -> void: menu_requested.emit())
	hbox.add_child(_menu_btn)


func _build_hint_and_status() -> void:
	_hint_panel = _make_bar_panel()
	_hint_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint_panel.offset_top = 58
	_hint_panel.offset_bottom = 94
	_hint_panel.offset_left = 14
	_hint_panel.offset_right = -14
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.add_child(_hint_panel)

	_hint_lbl = Label.new()
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 14)
	_hint_lbl.add_theme_color_override("font_color", Color(0.96, 0.91, 0.76, 1.0))
	_hint_panel.add_child(_hint_lbl)

	_status_panel = _make_bar_panel()
	_status_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_status_panel.offset_top = 100
	_status_panel.offset_bottom = 136
	_status_panel.offset_left = -260
	_status_panel.offset_right = 260
	_status_panel.visible = false
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_control.add_child(_status_panel)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.82, 0.36, 1.0))
	_status_panel.add_child(_status_lbl)


func _build_bottom_toolbar() -> void:
	var bar: PanelContainer = _make_bar_panel()
	bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -94
	bar.offset_bottom = 0
	_root_control.add_child(bar)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	bar.add_child(vbox)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	vbox.add_child(hbox)

	for spec: Dictionary in TOOL_SPECS:
		var tid: String = str(spec["id"])
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(82, 42)
		var icon_p: String = str(spec["icon"])
		if icon_p != "" and ResourceLoader.exists(icon_p):
			btn.icon = ResourceLoader.load(icon_p) as Texture2D
			btn.expand_icon = true
		btn.pressed.connect(func() -> void: tool_selected.emit(tid))
		hbox.add_child(btn)
		_tool_buttons[tid] = btn

	_undo_btn = _make_action_btn(hbox, func() -> void: undo_requested.emit())
	_heatmap_btn = _make_action_btn(hbox, func() -> void: heatmap_toggled.emit())
	_tide_btn = _make_action_btn(hbox, func() -> void: tide_toggled.emit())
	_recipes_btn = _make_action_btn(hbox, func() -> void: recipes_toggled.emit())

	_footer_lbl = Label.new()
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.add_theme_font_size_override("font_size", 14)
	_footer_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.82, 0.92))
	vbox.add_child(_footer_lbl)


func _make_action_btn(parent: Control, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(84, 42)
	b.add_theme_stylebox_override("normal", _normal_style)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _make_hud_lbl(parent: Control, min_w: float, col: Color) -> Label:
	var l: Label = Label.new()
	l.custom_minimum_size = Vector2(min_w, 30)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


func _make_bar_panel() -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.14, 0.18, 0.94)
	sb.border_color = Color(0.83, 0.63, 0.26, 0.85)
	sb.set_border_width_all(1)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	p.add_theme_stylebox_override("panel", sb)
	return p
