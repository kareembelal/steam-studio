class_name PauseSettingsModal
extends Control
## Anchored Pause, Atomic Save & Exit Anywhere, UI Scale (85%-140%), Skip Hints,
## Locale Switcher (en / de_PSEUDO / zh_CN / ja), and Telemetry Export Modal [ESC].

signal resume_requested
signal save_requested
signal save_and_quit_requested
signal reset_requested
signal settings_changed
signal tester_id_changed(new_id: String)
signal copy_telemetry_requested

const COL_MANILA: Color = Color("#E4D8C1")
const COL_INK: Color = Color("#1D1F21")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")
const COL_NAVY: Color = Color("#1B365D")

var _settings: AppSettings = null
var _title_lbl: Label = null
var _status_lbl: Label = null
var _scale_lbl: Label = null
var _scale_slider: HSlider = null
var _skip_hints_chk: CheckBox = null
var _locale_lbl: Label = null
var _locale_picker: OptionButton = null
var _tester_lbl: Label = null
var _tester_edit: LineEdit = null
var _shortcuts_lbl: Label = null
var _btn_resume: Button = null
var _btn_save: Button = null
var _btn_save_quit: Button = null
var _btn_copy_tel: Button = null
var _btn_reset: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func bind_settings(settings: AppSettings, current_tester_id: String) -> void:
	_settings = settings
	if _scale_slider != null:
		_scale_slider.set_value_no_signal(round(settings.ui_scale * 100.0))
	if _skip_hints_chk != null:
		_skip_hints_chk.button_pressed = settings.skip_hints
	if _tester_edit != null:
		_tester_edit.text = current_tester_id
	_sync_locale_picker()
	refresh_texts()


func open_modal() -> void:
	visible = true
	if _status_lbl != null:
		_status_lbl.visible = false
	refresh_texts()


func close_modal() -> void:
	visible = false


func show_status_message(msg_key: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = tr(msg_key)
		_status_lbl.visible = true


func refresh_texts() -> void:
	if _title_lbl != null:
		_title_lbl.text = tr("RD_PAUSE_TITLE")
	if _scale_lbl != null and _settings != null:
		_scale_lbl.text = tr("RD_UI_SCALE_LABEL") % [int(round(_settings.ui_scale * 100.0))]
	if _skip_hints_chk != null:
		_skip_hints_chk.text = tr("RD_SKIP_HINTS_LABEL")
	if _locale_lbl != null:
		_locale_lbl.text = tr("RD_LOCALE_LABEL")
	if _tester_lbl != null:
		_tester_lbl.text = tr("RD_TESTER_ID_LABEL")
	if _shortcuts_lbl != null:
		_shortcuts_lbl.text = tr("RD_SHORTCUTS_TIP")
	if _btn_resume != null:
		_btn_resume.text = tr("RD_RESUME_BTN")
	if _btn_save != null:
		_btn_save.text = tr("RD_SAVE_NOW_BTN")
	if _btn_save_quit != null:
		_btn_save_quit.text = tr("RD_SAVE_QUIT_BTN")
	if _btn_copy_tel != null:
		_btn_copy_tel.text = tr("RD_COPY_TEL_BTN")
	if _btn_reset != null:
		_btn_reset.text = tr("RD_RESET_BTN")


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.07, 0.08, 0.10, 0.78)
	add_child(bg)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 410)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_MANILA
	sb.border_color = COL_BRASS
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", COL_NAVY)
	vb.add_child(_title_lbl)

	# UI Scale 85-140%
	var scale_box: VBoxContainer = VBoxContainer.new()
	vb.add_child(scale_box)
	_scale_lbl = Label.new()
	_scale_lbl.add_theme_font_size_override("font_size", 14)
	_scale_lbl.add_theme_color_override("font_color", COL_INK)
	scale_box.add_child(_scale_lbl)

	_scale_slider = HSlider.new()
	_scale_slider.min_value = 85.0
	_scale_slider.max_value = 140.0
	_scale_slider.step = 5.0
	_scale_slider.value = 100.0
	_scale_slider.value_changed.connect(_on_scale_changed)
	scale_box.add_child(_scale_slider)

	# Skip Hints toggle
	_skip_hints_chk = CheckBox.new()
	_skip_hints_chk.add_theme_font_size_override("font_size", 14)
	_skip_hints_chk.add_theme_color_override("font_color", COL_INK)
	_skip_hints_chk.toggled.connect(_on_skip_hints_toggled)
	vb.add_child(_skip_hints_chk)

	# Locale selector
	var loc_row: HBoxContainer = HBoxContainer.new()
	loc_row.add_theme_constant_override("separation", 10)
	vb.add_child(loc_row)
	_locale_lbl = Label.new()
	_locale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_locale_lbl.add_theme_font_size_override("font_size", 14)
	_locale_lbl.add_theme_color_override("font_color", COL_INK)
	loc_row.add_child(_locale_lbl)

	_locale_picker = OptionButton.new()
	_locale_picker.custom_minimum_size = Vector2(180, 32)
	for loc: String in I18nFontManager.get_supported_phase3_locales():
		_locale_picker.add_item(loc)
	_locale_picker.item_selected.connect(_on_locale_selected)
	loc_row.add_child(_locale_picker)

	# Playtester ID
	var tid_row: HBoxContainer = HBoxContainer.new()
	tid_row.add_theme_constant_override("separation", 10)
	vb.add_child(tid_row)
	_tester_lbl = Label.new()
	_tester_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tester_lbl.add_theme_font_size_override("font_size", 14)
	_tester_lbl.add_theme_color_override("font_color", COL_INK)
	tid_row.add_child(_tester_lbl)

	_tester_edit = LineEdit.new()
	_tester_edit.custom_minimum_size = Vector2(180, 32)
	_tester_edit.text = tr("RD_DEFAULT_TESTER_ID")
	_tester_edit.text_submitted.connect(func(nt: String) -> void: tester_id_changed.emit(nt))
	_tester_edit.focus_exited.connect(func() -> void: tester_id_changed.emit(_tester_edit.text))
	tid_row.add_child(_tester_edit)

	_status_lbl = Label.new()
	_status_lbl.visible = false
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", COL_GREEN)
	vb.add_child(_status_lbl)

	_shortcuts_lbl = Label.new()
	_shortcuts_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shortcuts_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_shortcuts_lbl.add_theme_font_size_override("font_size", 12)
	_shortcuts_lbl.add_theme_color_override("font_color", Color("#4A5568"))
	vb.add_child(_shortcuts_lbl)

	var r1: HBoxContainer = HBoxContainer.new()
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	r1.add_theme_constant_override("separation", 10)
	vb.add_child(r1)

	_btn_resume = Button.new()
	_btn_resume.custom_minimum_size = Vector2(150, 38)
	_btn_resume.pressed.connect(func() -> void: resume_requested.emit())
	r1.add_child(_btn_resume)

	_btn_save = Button.new()
	_btn_save.custom_minimum_size = Vector2(150, 38)
	_btn_save.pressed.connect(func() -> void: save_requested.emit())
	r1.add_child(_btn_save)

	_btn_save_quit = Button.new()
	_btn_save_quit.custom_minimum_size = Vector2(150, 38)
	_btn_save_quit.pressed.connect(func() -> void: save_and_quit_requested.emit())
	r1.add_child(_btn_save_quit)

	var r2: HBoxContainer = HBoxContainer.new()
	r2.alignment = BoxContainer.ALIGNMENT_CENTER
	r2.add_theme_constant_override("separation", 10)
	vb.add_child(r2)

	_btn_copy_tel = Button.new()
	_btn_copy_tel.custom_minimum_size = Vector2(210, 36)
	_btn_copy_tel.pressed.connect(func() -> void: copy_telemetry_requested.emit())
	r2.add_child(_btn_copy_tel)

	_btn_reset = Button.new()
	_btn_reset.custom_minimum_size = Vector2(170, 36)
	_btn_reset.pressed.connect(func() -> void: reset_requested.emit())
	r2.add_child(_btn_reset)


func _sync_locale_picker() -> void:
	if _locale_picker == null or _settings == null:
		return
	var locales: PackedStringArray = I18nFontManager.get_supported_phase3_locales()
	for i: int in range(locales.size()):
		if locales[i] == _settings.locale:
			_locale_picker.selected = i
			return


func _on_scale_changed(val: float) -> void:
	if _settings == null:
		return
	_settings.set_ui_scale(val / 100.0)
	refresh_texts()
	settings_changed.emit()


func _on_skip_hints_toggled(enabled: bool) -> void:
	if _settings == null:
		return
	_settings.set_skip_hints(enabled)
	settings_changed.emit()


func _on_locale_selected(idx: int) -> void:
	if _settings == null:
		return
	var locales: PackedStringArray = I18nFontManager.get_supported_phase3_locales()
	if idx >= 0 and idx < locales.size():
		_settings.set_locale(locales[idx])
		settings_changed.emit()
		refresh_texts()
