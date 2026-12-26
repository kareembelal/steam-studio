class_name PauseEndModal
extends Control
## Pause/Settings/Atomic Save-Anywhere AND Win/Loss Charter Report Modal (ESC close).

signal resume_requested
signal save_now_requested
signal load_save_requested
signal save_quit_requested
signal rewind_requested
signal restart_requested
signal ui_scale_changed(scale_val: float)
signal skip_hints_toggled(enabled: bool)
signal locale_changed(locale_code: String)
signal copy_telemetry_requested

const LOCALE_CODES: Array[String] = ["en", "de", "zh_CN", "ja"]
const LOCALE_LABELS: Array[String] = ["EN", "de_PSEUDO (+35%)", "ZH-CN", "JA"]

var _card: PanelContainer = null
var _title_lbl: Label = null
var _summary_lbl: Label = null
var _telemetry_note_lbl: Label = null
var _resume_btn: Button = null
var _save_now_btn: Button = null
var _load_save_btn: Button = null
var _save_quit_btn: Button = null
var _rewind_btn: Button = null
var _restart_btn: Button = null
var _copy_tel_btn: Button = null
var _scale_lbl: Label = null
var _scale_slider: HSlider = null
var _hints_check: CheckButton = null
var _locale_lbl: Label = null
var _locale_opt: OptionButton = null
var _settings_box: VBoxContainer = null
var _mode: String = "PAUSE"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_modal()
	refresh_translations()


func open_pause(settings: AppSettings, has_existing_save: bool) -> void:
	_mode = "PAUSE"
	visible = true
	_settings_box.visible = true
	_resume_btn.visible = true
	_save_now_btn.visible = true
	_load_save_btn.visible = has_existing_save
	_save_quit_btn.visible = true
	_rewind_btn.visible = true
	_summary_lbl.visible = false
	_telemetry_note_lbl.text = ""
	if settings != null:
		_scale_slider.value = settings.ui_scale
		_hints_check.button_pressed = settings.skip_hints
		var idx: int = LOCALE_CODES.find(settings.locale)
		if idx >= 0:
			_locale_opt.select(idx)
	refresh_translations()


func open_win(sim: BrineSim, tel_path: String) -> void:
	_mode = "WIN"
	visible = true
	_settings_box.visible = false
	_resume_btn.visible = false
	_save_now_btn.visible = false
	_load_save_btn.visible = false
	_save_quit_btn.visible = false
	_rewind_btn.visible = false
	_summary_lbl.visible = true
	var rank_str: String = tr(sim.get_par_rank_key())
	_summary_lbl.text = (
		tr("BW_WIN_SUMMARY")
		% [sim.state.floodgate_delivered, sim.state.win_cycle, sim.state.dome_integrity, rank_str]
	)
	_telemetry_note_lbl.text = tel_path
	refresh_translations()


func open_loss(sim: BrineSim, tel_path: String) -> void:
	_mode = "LOSS"
	visible = true
	_settings_box.visible = false
	_resume_btn.visible = false
	_save_now_btn.visible = false
	_load_save_btn.visible = false
	_save_quit_btn.visible = false
	_rewind_btn.visible = true
	_summary_lbl.visible = true
	if sim.state.outcome == BrineTypes.Outcome.LOST_DOME:
		_summary_lbl.text = tr("BW_LOSS_DOME") % [sim.state.cycle]
	else:
		_summary_lbl.text = tr("BW_LOSS_SURGE") % [sim.state.floodgate_delivered]
	_telemetry_note_lbl.text = tel_path
	refresh_translations()


func set_telemetry_feedback(msg_key: String) -> void:
	_telemetry_note_lbl.text = tr(msg_key)


func refresh_translations() -> void:
	if _mode == "WIN":
		_title_lbl.text = tr("BW_WIN_TITLE")
		_restart_btn.text = tr("BW_REPLAY_PAR_BTN")
	elif _mode == "LOSS":
		_title_lbl.text = tr("BW_LOSS_TITLE")
		_restart_btn.text = tr("BW_RESTART_BTN")
	else:
		_title_lbl.text = tr("BW_PAUSE_TITLE")
		_restart_btn.text = tr("BW_RESTART_BTN")

	_resume_btn.text = tr("BW_RESUME_BTN")
	_save_now_btn.text = tr("BW_SAVE_NOW_BTN")
	_load_save_btn.text = tr("BW_LOAD_SAVE_BTN")
	_save_quit_btn.text = tr("BW_SAVE_QUIT_BTN")
	_rewind_btn.text = tr("BW_REWIND_BTN")
	_copy_tel_btn.text = tr("BW_COPY_TELEMETRY_BTN")
	_hints_check.text = tr("BW_SETTINGS_HINTS_BTN")
	_locale_lbl.text = tr("BW_SETTINGS_LOCALE_LABEL")
	_scale_lbl.text = tr("BW_SETTINGS_SCALE_LABEL") % [int(round(_scale_slider.value * 100.0))]


func _build_modal() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.09, 0.12, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(520, 380)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.16, 0.20, 0.98)
	sb.border_color = Color(0.83, 0.63, 0.26, 1.0)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	_card.add_theme_stylebox_override("panel", sb)
	center.add_child(_card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_card.add_child(margin)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 22)
	_title_lbl.add_theme_color_override("font_color", Color(0.93, 0.77, 0.43, 1.0))
	root_v.add_child(_title_lbl)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.add_theme_font_size_override("font_size", 16)
	_summary_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.89, 1.0))
	root_v.add_child(_summary_lbl)

	_build_settings_section(root_v)
	_build_buttons_section(root_v)

	_telemetry_note_lbl = Label.new()
	_telemetry_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telemetry_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_telemetry_note_lbl.add_theme_font_size_override("font_size", 14)
	_telemetry_note_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.92, 0.95))
	root_v.add_child(_telemetry_note_lbl)


func _build_settings_section(parent: VBoxContainer) -> void:
	_settings_box = VBoxContainer.new()
	_settings_box.add_theme_constant_override("separation", 8)
	parent.add_child(_settings_box)

	var scale_row: HBoxContainer = HBoxContainer.new()
	scale_row.add_theme_constant_override("separation", 10)
	_settings_box.add_child(scale_row)

	_scale_lbl = Label.new()
	_scale_lbl.custom_minimum_size = Vector2(160, 28)
	scale_row.add_child(_scale_lbl)

	_scale_slider = HSlider.new()
	_scale_slider.min_value = AppSettings.MIN_UI_SCALE
	_scale_slider.max_value = AppSettings.MAX_UI_SCALE
	_scale_slider.step = 0.05
	_scale_slider.value = 1.0
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.value_changed.connect(_on_scale_changed)
	scale_row.add_child(_scale_slider)

	var opt_row: HBoxContainer = HBoxContainer.new()
	opt_row.add_theme_constant_override("separation", 12)
	_settings_box.add_child(opt_row)

	_hints_check = CheckButton.new()
	_hints_check.toggled.connect(func(v: bool) -> void: skip_hints_toggled.emit(v))
	opt_row.add_child(_hints_check)

	_locale_lbl = Label.new()
	opt_row.add_child(_locale_lbl)

	_locale_opt = OptionButton.new()
	_locale_opt.custom_minimum_size = Vector2(150, 30)
	for lbl: String in LOCALE_LABELS:
		_locale_opt.add_item(lbl)
	_locale_opt.item_selected.connect(_on_locale_selected)
	opt_row.add_child(_locale_opt)


func _build_buttons_section(parent: VBoxContainer) -> void:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)

	_resume_btn = _make_btn(grid, func() -> void: resume_requested.emit())
	_save_now_btn = _make_btn(grid, func() -> void: save_now_requested.emit())
	_load_save_btn = _make_btn(grid, func() -> void: load_save_requested.emit())
	_save_quit_btn = _make_btn(grid, func() -> void: save_quit_requested.emit())
	_rewind_btn = _make_btn(grid, func() -> void: rewind_requested.emit())
	_restart_btn = _make_btn(grid, func() -> void: restart_requested.emit())

	_copy_tel_btn = Button.new()
	_copy_tel_btn.custom_minimum_size = Vector2(220, 36)
	_copy_tel_btn.pressed.connect(func() -> void: copy_telemetry_requested.emit())
	parent.add_child(_copy_tel_btn)


func _make_btn(parent: Control, cb: Callable) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(220, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _on_scale_changed(v: float) -> void:
	_scale_lbl.text = tr("BW_SETTINGS_SCALE_LABEL") % [int(round(v * 100.0))]
	ui_scale_changed.emit(v)


func _on_locale_selected(idx: int) -> void:
	if idx >= 0 and idx < LOCALE_CODES.size():
		locale_changed.emit(LOCALE_CODES[idx])
