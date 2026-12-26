class_name TimelineScrubber
extends PanelContainer
## Interactive 11:00-11:30 brass timeline scrubber with key-minute notches,
## -1m/+1m step buttons, play/pause scrub toggle, and grounded status banner.

signal minute_changed(minute: int)

const KEY_MINUTES: Array[int] = [0, 2, 4, 5, 6, 8, 9, 10, 13, 14, 15, 17, 19, 25, 26, 30]
const COL_BG: Color = Color("#132642")
const COL_BORDER: Color = Color("#C59B38")
const COL_PAPER: Color = Color("#F2ECE1")
const COL_RED: Color = Color("#C9302C")
const COL_GREEN: Color = Color("#2E7D5B")
const COL_BRASS: Color = Color("#C59B38")

var _current_minute: int = 0
var _playing: bool = false
var _play_accum: float = 0.0
var _suppress_slider: bool = false

var _btn_prev: Button = null
var _btn_play: Button = null
var _btn_next: Button = null
var _slider: HSlider = null
var _tick_strip: Control = null
var _clock_lbl: Label = null
var _status_lbl: Label = null


func _ready() -> void:
	custom_minimum_size = Vector2(0, 74)
	_apply_panel_style()
	_build_controls()
	refresh_texts()


func _process(delta: float) -> void:
	if not _playing:
		return
	_play_accum += delta
	if _play_accum >= 0.45:
		_play_accum = 0.0
		var next_m: int = _current_minute + 1
		if next_m > 30:
			next_m = 0
			_playing = false
			refresh_texts()
		set_minute(next_m, true)


func set_minute(minute: int, emit_sig: bool = false) -> void:
	var clamped: int = clampi(minute, 0, 30)
	_current_minute = clamped
	if _slider != null:
		_suppress_slider = true
		_slider.value = float(clamped)
		_suppress_slider = false
	if _clock_lbl != null:
		_clock_lbl.text = tr("RD_CLOCK_FMT") % [clamped]
	_update_status_badge()
	if _tick_strip != null:
		_tick_strip.queue_redraw()
	if emit_sig:
		minute_changed.emit(clamped)


func step_minute(delta_m: int) -> void:
	_playing = false
	refresh_texts()
	set_minute(_current_minute + delta_m, true)


func toggle_play() -> void:
	_playing = not _playing
	_play_accum = 0.0
	if _playing and _current_minute >= 30:
		set_minute(0, true)
	refresh_texts()


func stop_play() -> void:
	_playing = false
	refresh_texts()


func refresh_texts() -> void:
	if _btn_prev != null:
		_btn_prev.text = tr("RD_TIME_PREV_BTN")
	if _btn_next != null:
		_btn_next.text = tr("RD_TIME_NEXT_BTN")
	if _btn_play != null:
		_btn_play.text = tr("RD_TIME_PAUSE_BTN") if _playing else tr("RD_TIME_PLAY_BTN")
	_update_status_badge()


func _apply_panel_style() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_BG
	sb.border_color = COL_BORDER
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	add_theme_stylebox_override("panel", sb)


func _build_controls() -> void:
	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 4)
	add_child(root_v)

	var top_h: HBoxContainer = HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	root_v.add_child(top_h)

	_clock_lbl = Label.new()
	_clock_lbl.custom_minimum_size = Vector2(76, 26)
	_clock_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_clock_lbl.add_theme_font_size_override("font_size", 20)
	_clock_lbl.add_theme_color_override("font_color", COL_BRASS)
	_clock_lbl.text = "11:00"
	top_h.add_child(_clock_lbl)

	_status_lbl = Label.new()
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.clip_text = true
	top_h.add_child(_status_lbl)

	_btn_prev = Button.new()
	_btn_prev.custom_minimum_size = Vector2(54, 28)
	_btn_prev.pressed.connect(_on_prev_pressed)
	top_h.add_child(_btn_prev)

	_btn_play = Button.new()
	_btn_play.custom_minimum_size = Vector2(72, 28)
	_btn_play.pressed.connect(toggle_play)
	top_h.add_child(_btn_play)

	_btn_next = Button.new()
	_btn_next.custom_minimum_size = Vector2(54, 28)
	_btn_next.pressed.connect(_on_next_pressed)
	top_h.add_child(_btn_next)

	var slider_wrap: VBoxContainer = VBoxContainer.new()
	slider_wrap.add_theme_constant_override("separation", 1)
	root_v.add_child(slider_wrap)

	_slider = HSlider.new()
	_slider.min_value = 0.0
	_slider.max_value = 30.0
	_slider.step = 1.0
	_slider.value = 0.0
	_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slider.custom_minimum_size = Vector2(0, 20)
	_slider.value_changed.connect(_on_slider_value_changed)
	slider_wrap.add_child(_slider)

	_tick_strip = Control.new()
	_tick_strip.custom_minimum_size = Vector2(0, 14)
	_tick_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tick_strip.draw.connect(_draw_tick_strip)
	slider_wrap.add_child(_tick_strip)


func _on_prev_pressed() -> void:
	step_minute(-1)


func _on_next_pressed() -> void:
	step_minute(1)


func _on_slider_value_changed(val: float) -> void:
	if _suppress_slider:
		return
	_playing = false
	refresh_texts()
	set_minute(int(round(val)), true)


func _update_status_badge() -> void:
	if _status_lbl == null:
		return
	if _current_minute == 15:
		_status_lbl.text = tr("RD_TIME_STATUS_ANOMALY")
		_status_lbl.add_theme_color_override("font_color", COL_RED)
	elif _current_minute >= 10 and _current_minute < 25:
		_status_lbl.text = tr("RD_TIME_STATUS_BLACKOUT")
		_status_lbl.add_theme_color_override("font_color", COL_BRASS)
	elif _current_minute == 25:
		_status_lbl.text = tr("RD_TIME_STATUS_RESTORE")
		_status_lbl.add_theme_color_override("font_color", COL_RED)
	elif _current_minute == 5:
		_status_lbl.text = tr("RD_TIME_STATUS_PING")
		_status_lbl.add_theme_color_override("font_color", COL_GREEN)
	elif _current_minute == 30:
		_status_lbl.text = tr("RD_TIME_STATUS_INSPECT")
		_status_lbl.add_theme_color_override("font_color", COL_BRASS)
	else:
		_status_lbl.text = tr("RD_TIME_STATUS_NORMAL")
		_status_lbl.add_theme_color_override("font_color", COL_PAPER)


func _draw_tick_strip() -> void:
	if _tick_strip == null:
		return
	var w: float = _tick_strip.size.x
	var h: float = _tick_strip.size.y
	if w <= 20.0:
		return
	var pad: float = 8.0
	var span: float = w - pad * 2.0
	# Highlight 11:10-11:25 B-4 Blackout zone on the ruler
	var x10: float = pad + (10.0 / 30.0) * span
	var x25: float = pad + (25.0 / 30.0) * span
	_tick_strip.draw_rect(Rect2(x10, 0.0, x25 - x10, h), Color(0.788, 0.188, 0.173, 0.30))

	for m: int in range(31):
		var x: float = pad + (float(m) / 30.0) * span
		var is_key: bool = KEY_MINUTES.has(m)
		var col: Color = COL_BRASS if is_key else Color(0.55, 0.65, 0.78, 0.45)
		if m == 15:
			col = COL_RED
		var tick_h: float = h if is_key else h * 0.45
		_tick_strip.draw_line(
			Vector2(x, 0.0), Vector2(x, tick_h), col, 2.0 if m == _current_minute else 1.2
		)
