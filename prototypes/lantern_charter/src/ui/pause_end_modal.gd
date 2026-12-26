class_name PauseEndModal
extends Control
## Unified Welcome, ESC Pause/Settings/Atomic Save & Quit, and Win/Loss Charter Seal modal.

signal start_new_requested(tester_id: String, skip_hints: bool)
signal continue_save_requested(tester_id: String, skip_hints: bool)
signal resume_requested
signal save_and_quit_requested
signal restart_requested
signal retry_season3_requested
signal settings_changed(ui_scale: float, skip_hints: bool, volume: float, locale: String)
signal copy_telemetry_requested
signal download_telemetry_requested

var _backdrop: ColorRect = null
var _card: PanelContainer = null
var _vbox: VBoxContainer = null
var _title_lbl: Label = null
var _body_lbl: Label = null
var _status_lbl: Label = null

# Welcome controls
var _welcome_box: VBoxContainer = null
var _tester_lbl: Label = null
var _tester_input: LineEdit = null
var _welcome_skip_cb: CheckBox = null
var _continue_btn: Button = null
var _new_btn: Button = null

# Pause controls
var _pause_box: VBoxContainer = null
var _scale_lbl: Label = null
var _scale_slider: HSlider = null
var _vol_lbl: Label = null
var _vol_slider: HSlider = null
var _locale_lbl: Label = null
var _locale_opt: OptionButton = null
var _pause_skip_cb: CheckBox = null
var _resume_btn: Button = null
var _save_quit_btn: Button = null

# End controls
var _end_box: VBoxContainer = null
var _retry_s3_btn: Button = null
var _restart_btn: Button = null
var _copy_tel_btn: Button = null
var _dl_tel_btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.05, 0.07, 0.09, 0.78)
	add_child(_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(540.0, 360.0)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.145, 0.19, 0.98)
	style.border_color = Color(0.949, 0.663, 0.231, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	_card.add_theme_stylebox_override("panel", style)
	center.add_child(_card)

	_vbox = VBoxContainer.new()
	_vbox.add_theme_constant_override("separation", 12)
	_card.add_child(_vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.827, 0.49))
	_vbox.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 15)
	_body_lbl.add_theme_color_override("font_color", Color(0.937, 0.898, 0.82))
	_vbox.add_child(_body_lbl)

	_build_welcome_section()
	_build_pause_section()
	_build_end_section()

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.471, 0.702, 0.498))
	_vbox.add_child(_status_lbl)


func _build_welcome_section() -> void:
	_welcome_box = VBoxContainer.new()
	_welcome_box.add_theme_constant_override("separation", 10)
	_vbox.add_child(_welcome_box)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_welcome_box.add_child(row)

	_tester_lbl = Label.new()
	_tester_lbl.add_theme_font_size_override("font_size", 15)
	row.add_child(_tester_lbl)

	_tester_input = LineEdit.new()
	_tester_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var default_tid: String = "T-01"
	_tester_input.text = default_tid
	row.add_child(_tester_input)

	_welcome_skip_cb = CheckBox.new()
	_welcome_box.add_child(_welcome_skip_cb)

	_continue_btn = Button.new()
	_continue_btn.custom_minimum_size = Vector2(300.0, 42.0)
	_continue_btn.pressed.connect(_on_continue_pressed)
	_welcome_box.add_child(_continue_btn)

	_new_btn = Button.new()
	_new_btn.custom_minimum_size = Vector2(300.0, 44.0)
	_new_btn.pressed.connect(_on_new_pressed)
	_welcome_box.add_child(_new_btn)


func _build_pause_section() -> void:
	_pause_box = VBoxContainer.new()
	_pause_box.add_theme_constant_override("separation", 10)
	_vbox.add_child(_pause_box)

	_scale_lbl = Label.new()
	_pause_box.add_child(_scale_lbl)

	_scale_slider = HSlider.new()
	_scale_slider.min_value = 85.0
	_scale_slider.max_value = 140.0
	_scale_slider.step = 5.0
	_scale_slider.value_changed.connect(_on_setting_widget_changed)
	_pause_box.add_child(_scale_slider)

	_vol_lbl = Label.new()
	_pause_box.add_child(_vol_lbl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 100.0
	_vol_slider.step = 5.0
	_vol_slider.value_changed.connect(_on_setting_widget_changed)
	_pause_box.add_child(_vol_slider)

	var loc_row: HBoxContainer = HBoxContainer.new()
	loc_row.add_theme_constant_override("separation", 8)
	_pause_box.add_child(loc_row)

	_locale_lbl = Label.new()
	loc_row.add_child(_locale_lbl)

	_locale_opt = OptionButton.new()
	for loc_code: String in I18nFontManager.get_supported_phase3_locales():
		_locale_opt.add_item(loc_code)
	_locale_opt.item_selected.connect(_on_locale_selected)
	loc_row.add_child(_locale_opt)

	_pause_skip_cb = CheckBox.new()
	_pause_skip_cb.toggled.connect(_on_skip_toggled)
	_pause_box.add_child(_pause_skip_cb)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	_pause_box.add_child(btn_row)

	_resume_btn = Button.new()
	_resume_btn.custom_minimum_size = Vector2(210.0, 42.0)
	_resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	btn_row.add_child(_resume_btn)

	_save_quit_btn = Button.new()
	_save_quit_btn.custom_minimum_size = Vector2(210.0, 42.0)
	_save_quit_btn.pressed.connect(func() -> void: save_and_quit_requested.emit())
	btn_row.add_child(_save_quit_btn)


func _build_end_section() -> void:
	_end_box = VBoxContainer.new()
	_end_box.add_theme_constant_override("separation", 10)
	_vbox.add_child(_end_box)

	var row1: HBoxContainer = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	_end_box.add_child(row1)

	_retry_s3_btn = Button.new()
	_retry_s3_btn.custom_minimum_size = Vector2(220.0, 44.0)
	_retry_s3_btn.pressed.connect(func() -> void: retry_season3_requested.emit())
	row1.add_child(_retry_s3_btn)

	_restart_btn = Button.new()
	_restart_btn.custom_minimum_size = Vector2(220.0, 44.0)
	_restart_btn.pressed.connect(func() -> void: restart_requested.emit())
	row1.add_child(_restart_btn)

	var row2: HBoxContainer = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	_end_box.add_child(row2)

	_copy_tel_btn = Button.new()
	_copy_tel_btn.custom_minimum_size = Vector2(220.0, 38.0)
	_copy_tel_btn.pressed.connect(func() -> void: copy_telemetry_requested.emit())
	row2.add_child(_copy_tel_btn)

	_dl_tel_btn = Button.new()
	_dl_tel_btn.custom_minimum_size = Vector2(220.0, 38.0)
	_dl_tel_btn.pressed.connect(func() -> void: download_telemetry_requested.emit())
	row2.add_child(_dl_tel_btn)


func show_welcome(has_save: bool, tester_id: String, skip_hints: bool) -> void:
	visible = true
	_welcome_box.visible = true
	_pause_box.visible = false
	_end_box.visible = false
	_status_lbl.text = ""
	_title_lbl.text = tr("LC_TITLE")
	_body_lbl.text = "%s\n%s" % [tr("LC_SUBTITLE"), tr("LC_WELCOME_PITCH")]
	_tester_lbl.text = tr("LC_TESTER_ID_LABEL")
	_tester_input.text = tester_id
	_welcome_skip_cb.text = tr("LC_SKIP_HINTS_LABEL")
	_welcome_skip_cb.button_pressed = skip_hints
	_continue_btn.text = tr("LC_BTN_CONTINUE")
	_continue_btn.visible = has_save
	_new_btn.text = tr("LC_BTN_NEW_CHARTER")


func show_pause(settings: AppSettings) -> void:
	visible = true
	_welcome_box.visible = false
	_pause_box.visible = true
	_end_box.visible = false
	_status_lbl.text = ""
	_title_lbl.text = tr("LC_PAUSE_TITLE")
	_body_lbl.text = tr("LC_SUBTITLE")

	var scale_pct: int = int(round(settings.ui_scale * 100.0))
	var vol_pct: int = int(round(settings.master_volume * 100.0))
	_scale_slider.set_value_no_signal(float(scale_pct))
	_vol_slider.set_value_no_signal(float(vol_pct))
	_scale_lbl.text = tr("LC_UI_SCALE_FMT") % [scale_pct]
	_vol_lbl.text = tr("LC_VOLUME_FMT") % [vol_pct]
	_locale_lbl.text = tr("LC_LOCALE_LABEL")
	var locales: PackedStringArray = I18nFontManager.get_supported_phase3_locales()
	for i: int in range(locales.size()):
		if locales[i] == settings.locale:
			_locale_opt.select(i)
	_pause_skip_cb.text = tr("LC_SKIP_HINTS_LABEL")
	_pause_skip_cb.set_pressed_no_signal(settings.skip_hints)
	_resume_btn.text = tr("LC_BTN_RESUME")
	_save_quit_btn.text = tr("LC_BTN_SAVE_EXIT")


func show_end_report(sim: CharterSim, can_retry_s3: bool) -> void:
	visible = true
	_welcome_box.visible = false
	_pause_box.visible = false
	_end_box.visible = true
	_status_lbl.text = ""

	if sim.state.phase == CharterTypes.Phase.WON:
		_title_lbl.text = tr("LC_WIN_TITLE")
		var arch_str: String = tr(sim.state.archetype_badge)
		_body_lbl.text = tr("LC_WIN_BODY_FMT") % [arch_str, sim.compute_surplus_score()]
		_retry_s3_btn.visible = false
	else:
		_title_lbl.text = tr("LC_LOSS_TITLE")
		var lines: PackedStringArray = PackedStringArray()
		lines.append(tr(sim.state.loss_reason_key))
		for key_raw: Variant in sim.state.loss_shortfalls.keys():
			var d: Dictionary = sim.state.loss_shortfalls[key_raw]
			lines.append(
				(
					tr("LC_SHORTFALL_FMT")
					% [str(key_raw), int(d.get("have", 0)), int(d.get("need", 0))]
				)
			)
		var loss_body: String = "\n".join(lines)
		_body_lbl.text = loss_body
		_retry_s3_btn.visible = can_retry_s3

	_retry_s3_btn.text = tr("LC_BTN_RETRY_S3")
	_restart_btn.text = tr("LC_BTN_RESTART")
	_copy_tel_btn.text = tr("LC_BTN_COPY_TELEMETRY")
	_dl_tel_btn.text = tr("LC_BTN_DOWNLOAD_TELEMETRY")


func set_status_key(msg_key: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = tr(msg_key)


func _on_new_pressed() -> void:
	start_new_requested.emit(_tester_input.text.strip_edges(), _welcome_skip_cb.button_pressed)


func _on_continue_pressed() -> void:
	continue_save_requested.emit(_tester_input.text.strip_edges(), _welcome_skip_cb.button_pressed)


func _on_setting_widget_changed(_val: float) -> void:
	_emit_settings()


func _on_locale_selected(_idx: int) -> void:
	_emit_settings()


func _on_skip_toggled(_pressed: bool) -> void:
	_emit_settings()


func _emit_settings() -> void:
	var scale_pct: int = int(round(_scale_slider.value))
	var vol_pct: int = int(round(_vol_slider.value))
	_scale_lbl.text = tr("LC_UI_SCALE_FMT") % [scale_pct]
	_vol_lbl.text = tr("LC_VOLUME_FMT") % [vol_pct]
	var loc: String = _locale_opt.get_item_text(_locale_opt.selected)
	(
		settings_changed
		. emit(
			float(scale_pct) / 100.0,
			_pause_skip_cb.button_pressed,
			float(vol_pct) / 100.0,
			loc,
		)
	)
