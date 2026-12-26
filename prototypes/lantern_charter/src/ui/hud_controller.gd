class_name HudController
extends Control
## Fixed-anchor TopResourceLedger, HintBanner, PhaseActionTray, and inline N2 Toll popover.

signal building_selected(kind: int)
signal exchange_requested(receive_key: String)
signal undo_requested
signal commit_ward_requested
signal end_season_requested
signal light_beacon_requested
signal squad_selected(squad_id: int)
signal stage_toggle_requested
signal pause_requested
signal n2_choice_selected(choice: String)

var preview_card: DeterministicPreviewCard = null

var _season_lbl: Label = null
var _phase_lbl: Label = null
var _forecast_lbl: Label = null
var _res_labels: Dictionary = {}
var _stage_btn: Button = null
var _pause_btn: Button = null

var _hint_panel: PanelContainer = null
var _hint_lbl: Label = null

var _ward_tray: HBoxContainer = null
var _frontier_tray: HBoxContainer = null
var _bldg_buttons: Dictionary = {}
var _ex_tim_btn: Button = null
var _ex_oil_btn: Button = null
var _undo_ward_btn: Button = null
var _commit_btn: Button = null

var _squad_btns: Array[Button] = []
var _undo_frontier_btn: Button = null
var _beacon_btn: Button = null
var _end_season_btn: Button = null

var _n2_popover: PanelContainer = null
var _n2_title_lbl: Label = null
var _n2_toll_btn: Button = null
var _n2_reinf_btn: Button = null
var _n2_cancel_btn: Button = null

var _selected_kind: int = CharterTypes.BuildingKind.FORGE
var _active_squad_id: int = 1
var _toast_timer: float = 0.0
var _toast_msg: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top_bar()
	_build_hint_banner()
	_build_preview_card()
	_build_bottom_tray()
	_build_n2_popover()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_msg = ""


func _build_top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_bottom = 52.0
	bar.add_theme_stylebox_override("panel", _make_panel_box(Color(0.09, 0.115, 0.15, 0.96)))
	add_child(bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	bar.add_child(hbox)

	_season_lbl = _make_chip_label(Color(1.0, 0.827, 0.49), 96.0)
	hbox.add_child(_season_lbl)

	_phase_lbl = _make_chip_label(Color(0.937, 0.898, 0.82), 165.0)
	hbox.add_child(_phase_lbl)

	var res_specs: Array[Array] = [
		["crowns", "res://assets/ui/icon_crowns.svg"],
		["timber", "res://assets/ui/icon_timber.svg"],
		["oil", "res://assets/ui/icon_oil.svg"],
		["provisions", "res://assets/ui/icon_provisions.svg"],
		["gear", "res://assets/ui/icon_gear.svg"],
		["antidotes", "res://assets/ui/icon_antidote.svg"],
		["morale", "res://assets/ui/icon_morale.svg"],
	]
	for spec: Array in res_specs:
		var rkey: String = str(spec[0])
		var icon_path: String = str(spec[1])
		var chip: HBoxContainer = HBoxContainer.new()
		chip.custom_minimum_size = Vector2(74.0, 32.0)
		chip.add_theme_constant_override("separation", 4)
		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(20.0, 20.0)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if ResourceLoader.exists(icon_path):
			icon_rect.texture = ResourceLoader.load(icon_path) as Texture2D
		chip.add_child(icon_rect)
		var lbl: Label = Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
		chip.add_child(lbl)
		hbox.add_child(chip)
		_res_labels[rkey] = lbl

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	_forecast_lbl = _make_chip_label(Color(0.60, 0.80, 0.86), 205.0)
	hbox.add_child(_forecast_lbl)

	_stage_btn = Button.new()
	_stage_btn.custom_minimum_size = Vector2(110.0, 34.0)
	_stage_btn.pressed.connect(func() -> void: stage_toggle_requested.emit())
	hbox.add_child(_stage_btn)

	_pause_btn = Button.new()
	_pause_btn.custom_minimum_size = Vector2(96.0, 34.0)
	_pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	hbox.add_child(_pause_btn)


func _build_hint_banner() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.anchor_left = 0.0
	_hint_panel.anchor_right = 1.0
	_hint_panel.anchor_top = 0.0
	_hint_panel.anchor_bottom = 0.0
	_hint_panel.offset_top = 54.0
	_hint_panel.offset_bottom = 82.0
	_hint_panel.offset_left = 12.0
	_hint_panel.offset_right = -346.0
	_hint_panel.add_theme_stylebox_override("panel", _make_panel_box(Color(0.14, 0.18, 0.23, 0.90)))
	add_child(_hint_panel)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 14)
	_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.56))
	_hint_panel.add_child(_hint_lbl)


func _build_preview_card() -> void:
	preview_card = DeterministicPreviewCard.new()
	preview_card.anchor_left = 1.0
	preview_card.anchor_right = 1.0
	preview_card.anchor_top = 0.0
	preview_card.anchor_bottom = 1.0
	preview_card.offset_left = -336.0
	preview_card.offset_right = -10.0
	preview_card.offset_top = 56.0
	preview_card.offset_bottom = -110.0
	add_child(preview_card)


func _build_bottom_tray() -> void:
	var tray: PanelContainer = PanelContainer.new()
	tray.anchor_left = 0.0
	tray.anchor_right = 1.0
	tray.anchor_top = 1.0
	tray.anchor_bottom = 1.0
	tray.offset_top = -102.0
	tray.add_theme_stylebox_override("panel", _make_panel_box(Color(0.09, 0.115, 0.15, 0.97)))
	add_child(tray)

	_ward_tray = HBoxContainer.new()
	_ward_tray.add_theme_constant_override("separation", 8)
	tray.add_child(_ward_tray)

	var hotkeys: Array[String] = ["1", "2", "3", "4", "5"]
	for i: int in range(CharterTypes.BUILDABLE_KINDS.size()):
		var kind: int = CharterTypes.BUILDABLE_KINDS[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(132.0, 76.0)
		btn.toggle_mode = true
		btn.pressed.connect(_on_bldg_btn_pressed.bind(kind))
		btn.set_meta("hotkey", hotkeys[i])
		_ward_tray.add_child(btn)
		_bldg_buttons[kind] = btn

	var ex_col: VBoxContainer = VBoxContainer.new()
	ex_col.add_theme_constant_override("separation", 4)
	_ward_tray.add_child(ex_col)

	_ex_tim_btn = Button.new()
	_ex_tim_btn.custom_minimum_size = Vector2(182.0, 36.0)
	_ex_tim_btn.pressed.connect(_on_exchange_pressed.bind("timber"))
	ex_col.add_child(_ex_tim_btn)

	_ex_oil_btn = Button.new()
	_ex_oil_btn.custom_minimum_size = Vector2(182.0, 36.0)
	_ex_oil_btn.pressed.connect(_on_exchange_pressed.bind("oil"))
	ex_col.add_child(_ex_oil_btn)

	var sp1: Control = Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ward_tray.add_child(sp1)

	_undo_ward_btn = Button.new()
	_undo_ward_btn.custom_minimum_size = Vector2(96.0, 72.0)
	_undo_ward_btn.pressed.connect(func() -> void: undo_requested.emit())
	_ward_tray.add_child(_undo_ward_btn)

	_commit_btn = Button.new()
	_commit_btn.custom_minimum_size = Vector2(174.0, 72.0)
	_commit_btn.add_theme_color_override("font_color", Color(1.0, 0.87, 0.55))
	_commit_btn.pressed.connect(func() -> void: commit_ward_requested.emit())
	_ward_tray.add_child(_commit_btn)

	# Expedition Phase B tray
	_frontier_tray = HBoxContainer.new()
	_frontier_tray.visible = false
	_frontier_tray.add_theme_constant_override("separation", 10)
	tray.add_child(_frontier_tray)

	for sq_id: int in [1, 2]:
		var sbtn: Button = Button.new()
		sbtn.custom_minimum_size = Vector2(220.0, 72.0)
		sbtn.toggle_mode = true
		sbtn.pressed.connect(_on_squad_btn_pressed.bind(sq_id))
		_frontier_tray.add_child(sbtn)
		_squad_btns.append(sbtn)

	var sp2: Control = Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frontier_tray.add_child(sp2)

	_undo_frontier_btn = Button.new()
	_undo_frontier_btn.custom_minimum_size = Vector2(96.0, 72.0)
	_undo_frontier_btn.pressed.connect(func() -> void: undo_requested.emit())
	_frontier_tray.add_child(_undo_frontier_btn)

	_beacon_btn = Button.new()
	_beacon_btn.custom_minimum_size = Vector2(215.0, 72.0)
	_beacon_btn.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
	_beacon_btn.pressed.connect(func() -> void: light_beacon_requested.emit())
	_frontier_tray.add_child(_beacon_btn)

	_end_season_btn = Button.new()
	_end_season_btn.custom_minimum_size = Vector2(150.0, 72.0)
	_end_season_btn.pressed.connect(func() -> void: end_season_requested.emit())
	_frontier_tray.add_child(_end_season_btn)


func _build_n2_popover() -> void:
	_n2_popover = PanelContainer.new()
	_n2_popover.visible = false
	_n2_popover.custom_minimum_size = Vector2(248.0, 152.0)
	_n2_popover.add_theme_stylebox_override("panel", _make_panel_box(Color(0.12, 0.16, 0.21, 0.98)))
	add_child(_n2_popover)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_n2_popover.add_child(vbox)

	_n2_title_lbl = Label.new()
	_n2_title_lbl.add_theme_font_size_override("font_size", 15)
	_n2_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.827, 0.49))
	vbox.add_child(_n2_title_lbl)

	_n2_reinf_btn = Button.new()
	_n2_reinf_btn.custom_minimum_size = Vector2(220.0, 34.0)
	_n2_reinf_btn.pressed.connect(_on_n2_choice.bind("reinforce"))
	vbox.add_child(_n2_reinf_btn)

	_n2_toll_btn = Button.new()
	_n2_toll_btn.custom_minimum_size = Vector2(220.0, 34.0)
	_n2_toll_btn.pressed.connect(_on_n2_choice.bind("toll"))
	vbox.add_child(_n2_toll_btn)

	_n2_cancel_btn = Button.new()
	_n2_cancel_btn.custom_minimum_size = Vector2(220.0, 30.0)
	_n2_cancel_btn.pressed.connect(hide_n2_popover)
	vbox.add_child(_n2_cancel_btn)


func show_n2_popover(screen_pos: Vector2, can_toll: bool, can_reinf: bool) -> void:
	_n2_title_lbl.text = tr("LC_N2_CHOICE_TITLE")
	_n2_toll_btn.text = tr("LC_N2_BTN_TOLL")
	_n2_reinf_btn.text = tr("LC_N2_BTN_REINFORCE")
	_n2_cancel_btn.text = tr("LC_BTN_CANCEL")
	_n2_toll_btn.disabled = not can_toll
	_n2_reinf_btn.disabled = not can_reinf
	_n2_popover.position = Vector2(
		clampf(screen_pos.x - 120.0, 24.0, 680.0),
		clampf(screen_pos.y - 80.0, 96.0, 440.0),
	)
	_n2_popover.visible = true


func hide_n2_popover() -> void:
	if _n2_popover != null:
		_n2_popover.visible = false


func is_n2_popover_open() -> bool:
	return _n2_popover != null and _n2_popover.visible


func show_toast(msg_key: String) -> void:
	_toast_msg = tr(msg_key)
	_toast_timer = 2.6
	if _hint_lbl != null:
		_hint_lbl.text = _toast_msg
		_hint_panel.visible = true


func refresh(
	sim: CharterSim,
	is_ward_stage: bool,
	selected_kind: int,
	active_squad_id: int,
	skip_hints: bool,
) -> void:
	_selected_kind = selected_kind
	_active_squad_id = active_squad_id
	_season_lbl.text = tr("LC_SEASON_FMT") % [sim.state.season, sim.state.max_seasons]
	_phase_lbl.text = _phase_text(sim.state.phase)

	var res: Dictionary = sim.state.resources
	for rk: String in _res_labels.keys():
		var lbl: Label = _res_labels[rk] as Label
		var num_str: String = (
			"%d/%d" % [int(res[rk]), sim.state.morale_max] if rk == "morale" else str(int(res[rk]))
		)
		lbl.text = num_str

	_forecast_lbl.text = _forecast_text(sim)
	_stage_btn.text = tr("LC_BTN_STAGE_FRONTIER") if is_ward_stage else tr("LC_BTN_STAGE_WARD")
	_pause_btn.text = tr("LC_BTN_PAUSE")

	if _toast_timer > 0.0 and _toast_msg != "":
		_hint_panel.visible = true
		_hint_lbl.text = _toast_msg
	else:
		_hint_panel.visible = not skip_hints
		_hint_lbl.text = _hint_text(sim)

	var in_ward_phase: bool = sim.state.phase == CharterTypes.Phase.WARD_BUILD
	_ward_tray.visible = in_ward_phase
	_frontier_tray.visible = not in_ward_phase

	if in_ward_phase:
		_refresh_ward_tray(sim)
	else:
		_refresh_frontier_tray(sim)


func _refresh_ward_tray(sim: CharterSim) -> void:
	for kind: int in CharterTypes.BUILDABLE_KINDS:
		var btn: Button = _bldg_buttons[kind] as Button
		var bname: String = CharterTypes.building_to_string(kind)
		var cost: Dictionary = sim.get_building_cost(kind)
		var hk: String = str(btn.get_meta("hotkey", ""))
		btn.text = (
			"[%s] %s\n%d%s %d%s"
			% [
				hk,
				tr("LC_BLDG_" + bname),
				int(cost["crowns"]),
				tr("LC_RES_CROWNS"),
				int(cost["timber"]),
				tr("LC_RES_TIMBER"),
			]
		)
		btn.tooltip_text = tr("LC_TIP_" + bname)
		btn.button_pressed = kind == _selected_kind
		var can_pay: bool = (
			int(sim.state.resources["crowns"]) >= int(cost["crowns"])
			and int(sim.state.resources["timber"]) >= int(cost["timber"])
		)
		btn.disabled = not can_pay

	var ex_used: bool = sim.state.exchange_used_this_season
	var can_ex: bool = not ex_used and int(sim.state.resources["crowns"]) >= 10
	_ex_tim_btn.text = tr("LC_EXCHANGE_USED") if ex_used else tr("LC_BTN_EXCHANGE_TIM")
	_ex_oil_btn.text = tr("LC_EXCHANGE_USED") if ex_used else tr("LC_BTN_EXCHANGE_OIL")
	_ex_tim_btn.disabled = not can_ex
	_ex_oil_btn.disabled = not can_ex
	_undo_ward_btn.text = tr("LC_BTN_UNDO")
	_undo_ward_btn.disabled = sim.undo_stack.is_empty()
	_commit_btn.text = tr("LC_BTN_COMMIT_WARD")


func _refresh_frontier_tray(sim: CharterSim) -> void:
	for i: int in range(_squad_btns.size()):
		var btn: Button = _squad_btns[i]
		if i < sim.state.squads.size():
			var sq: Dictionary = sim.state.squads[i]
			var sname: String = tr(str(sq["name_key"]))
			var nid: String = str(sq["node_id"])
			if bool(sq["dispatched_this_season"]):
				btn.text = tr("LC_SQUAD_DONE_FMT") % [sname, nid]
			else:
				btn.text = (
					tr("LC_SQUAD_BTN_FMT") % [sname, nid, int(sq["fatigue"]), int(sq["max_grit"])]
				)
			btn.visible = true
			btn.button_pressed = int(sq["id"]) == _active_squad_id
		else:
			btn.visible = false

	_undo_frontier_btn.text = tr("LC_BTN_UNDO")
	_undo_frontier_btn.disabled = sim.undo_stack.is_empty()
	var bprev: Dictionary = sim.preview_beacon()
	_beacon_btn.text = tr("LC_BTN_LIGHT_BEACON")
	_beacon_btn.disabled = not bool(bprev["ok"])
	_end_season_btn.text = tr("LC_BTN_END_SEASON")
	_end_season_btn.disabled = sim.state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH


func _on_bldg_btn_pressed(kind: int) -> void:
	building_selected.emit(kind)


func _on_exchange_pressed(receive_key: String) -> void:
	exchange_requested.emit(receive_key)


func _on_squad_btn_pressed(squad_id: int) -> void:
	squad_selected.emit(squad_id)


func _on_n2_choice(choice: String) -> void:
	hide_n2_popover()
	n2_choice_selected.emit(choice)


static func _make_panel_box(bg: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = Color(0.55, 0.39, 0.14, 0.85)
	box.set_border_width_all(1)
	box.set_content_margin_all(8)
	return box


static func _make_chip_label(col: Color, min_w: float) -> Label:
	var lbl: Label = Label.new()
	lbl.custom_minimum_size = Vector2(min_w, 28.0)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _phase_text(phase_val: int) -> String:
	match phase_val:
		CharterTypes.Phase.WARD_BUILD:
			return tr("LC_PHASE_WARD")
		CharterTypes.Phase.EXPEDITION_DISPATCH:
			return tr("LC_PHASE_EXPEDITION")
		CharterTypes.Phase.WON:
			return tr("LC_PHASE_WON")
		CharterTypes.Phase.LOST:
			return tr("LC_PHASE_LOST")
		_:
			return tr("LC_PHASE_WARD")


func _forecast_text(sim: CharterSim) -> String:
	if sim.state.season == 1:
		return tr("LC_FORECAST_S1")
	if sim.state.season == 2:
		return tr("LC_FORECAST_S2_CLEAR") if sim.state.shrine_lit else tr("LC_FORECAST_S2_FOG")
	return tr("LC_FORECAST_S3")


func _hint_text(sim: CharterSim) -> String:
	var is_ward: bool = sim.state.phase == CharterTypes.Phase.WARD_BUILD
	if sim.state.season == 1:
		return tr("LC_HINT_S1_WARD") if is_ward else tr("LC_HINT_S1_MARCH")
	if sim.state.season == 2:
		return tr("LC_HINT_S2_WARD") if is_ward else tr("LC_HINT_S2_MARCH")
	return tr("LC_HINT_S3_WARD") if is_ward else tr("LC_HINT_S3_MARCH")
