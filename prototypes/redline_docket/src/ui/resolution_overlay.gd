class_name ResolutionOverlay
extends Control
## Handles heavy CASE CLOSED ink stamp, 10-second animated noir crime-reconstruction
## replay across the live blueprint, Case Dismissed retry, and Telemetry JSON copy/export.

signal reconstruction_frame(override_data: Dictionary)
signal reconstruction_finished
signal replay_recon_requested
signal retry_requested
signal reset_requested
signal copy_telemetry_requested

const RECON_TOTAL_SEC: float = 10.0
const COL_PAPER: Color = Color("#F2ECE1")
const COL_MANILA: Color = Color("#E4D8C1")
const COL_INK: Color = Color("#1D1F21")
const COL_RED: Color = Color("#C9302C")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")

var _mode: String = "HIDDEN"
var _recon_elapsed: float = 0.0
var _last_beat_idx: int = -1
var _stamp_anim: float = 0.0

var _recon_bar: PanelContainer = null
var _recon_title_lbl: Label = null
var _recon_caption_lbl: Label = null
var _recon_progress: ProgressBar = null

var _stamp_banner: PanelContainer = null
var _stamp_lbl: Label = null

var _modal_backdrop: ColorRect = null
var _modal_title_lbl: Label = null
var _modal_summary_lbl: Label = null
var _modal_detail_lbl: Label = null
var _tel_status_lbl: Label = null
var _btn_replay_recon: Button = null
var _btn_retry: Button = null
var _btn_reset: Button = null
var _btn_copy_tel: Button = null

var _summary_stats: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_ui()


func _process(delta: float) -> void:
	if _stamp_anim > 0.0:
		_stamp_anim = maxf(0.0, _stamp_anim - delta * 2.4)
		var sc: float = 1.0 + _stamp_anim * 0.45
		if _stamp_banner != null:
			_stamp_banner.scale = Vector2(sc, sc)
			_stamp_banner.pivot_offset = _stamp_banner.size * 0.5

	if _mode != "RECON":
		return
	_recon_elapsed += delta
	var clamped_t: float = minf(_recon_elapsed, RECON_TOTAL_SEC)
	if _recon_title_lbl != null:
		_recon_title_lbl.text = tr("RD_RECON_BANNER") % [clamped_t]
	if _recon_progress != null:
		_recon_progress.value = (clamped_t / RECON_TOTAL_SEC) * 100.0

	var beat_idx: int = clampi(int(floor(clamped_t / 2.5)), 0, 3)
	if beat_idx != _last_beat_idx:
		_last_beat_idx = beat_idx
		_apply_reconstruction_beat(beat_idx)

	if _recon_elapsed >= RECON_TOTAL_SEC:
		_mode = "WIN_SUMMARY"
		reconstruction_finished.emit()
		_show_summary_modal(true)


func start_win_sequence(stats: Dictionary) -> void:
	_summary_stats = stats.duplicate(true)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode = "RECON"
	_recon_elapsed = 0.0
	_last_beat_idx = -1
	_stamp_anim = 1.0
	_modal_backdrop.visible = false
	_recon_bar.visible = true
	_stamp_banner.visible = true
	_stamp_lbl.text = tr("RD_WIN_STAMP")
	_apply_reconstruction_beat(0)


func show_loss_modal(stats: Dictionary, contra_text: String) -> void:
	_summary_stats = stats.duplicate(true)
	_summary_stats["detail"] = contra_text
	visible = true
	_mode = "LOSS_SUMMARY"
	_recon_bar.visible = false
	_stamp_banner.visible = false
	_show_summary_modal(false)


func hide_overlay() -> void:
	_mode = "HIDDEN"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _recon_bar != null:
		_recon_bar.visible = false
	if _stamp_banner != null:
		_stamp_banner.visible = false
	if _modal_backdrop != null:
		_modal_backdrop.visible = false


func show_telemetry_copied() -> void:
	if _tel_status_lbl != null:
		_tel_status_lbl.text = tr("RD_COPIED_OK")
		_tel_status_lbl.visible = true


func refresh_texts() -> void:
	if _btn_replay_recon != null:
		_btn_replay_recon.text = tr("RD_REPLAY_RECON_BTN")
	if _btn_retry != null:
		_btn_retry.text = tr("RD_RETRY_BTN")
	if _btn_reset != null:
		_btn_reset.text = tr("RD_RESET_BTN")
	if _btn_copy_tel != null:
		_btn_copy_tel.text = tr("RD_COPY_TEL_BTN")


func _apply_reconstruction_beat(beat_idx: int) -> void:
	var override_data: Dictionary = {}
	var cap_key: String = "RD_RECON_BEAT1"
	if beat_idx == 0:
		cap_key = "RD_RECON_BEAT1"
		override_data = {
			"minute": 10,
			"focus_room": "R5",
			"highlight_vent": false,
			"pawn_rooms": {"KRAMER": "STREET", "BRENNER": "R2", "VANCE": "R3", "SATO": "R5"},
		}
	elif beat_idx == 1:
		cap_key = "RD_RECON_BEAT2"
		override_data = {
			"minute": 12,
			"focus_room": "R4",
			"highlight_vent": true,
			"pawn_rooms": {"KRAMER": "STREET", "BRENNER": "R2", "VANCE": "R4", "SATO": "R5"},
		}
	elif beat_idx == 2:
		cap_key = "RD_RECON_BEAT3"
		override_data = {
			"minute": 15,
			"focus_room": "R1",
			"highlight_vent": true,
			"pawn_rooms": {"KRAMER": "STREET", "BRENNER": "R2", "VANCE": "R3", "SATO": "R1"},
		}
	else:
		cap_key = "RD_RECON_BEAT4"
		override_data = {
			"minute": 25,
			"focus_room": "R4",
			"highlight_vent": false,
			"pawn_rooms": {"KRAMER": "STREET", "BRENNER": "R2", "VANCE": "R3", "SATO": "R2"},
		}
	if _recon_caption_lbl != null:
		_recon_caption_lbl.text = tr(cap_key)
	reconstruction_frame.emit(override_data)


func _show_summary_modal(won: bool) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_recon_bar.visible = false
	_stamp_banner.visible = false
	_modal_backdrop.visible = true
	_modal_title_lbl.text = tr("RD_WIN_STAMP") if won else tr("RD_LOSS_STAMP")
	_modal_title_lbl.add_theme_color_override("font_color", COL_GREEN if won else COL_RED)
	_modal_summary_lbl.text = (
		tr("RD_SUMMARY_FMT")
		% [
			int(_summary_stats.get("duration_sec", 0)),
			int(_summary_stats.get("stamps_remaining", 0)),
			int(_summary_stats.get("threads", 0)),
			int(_summary_stats.get("facts", 0)),
			int(_summary_stats.get("hints", 0)),
		]
	)
	var detail: String = str(_summary_stats.get("detail", ""))
	_modal_detail_lbl.text = detail if detail != "" else tr("RD_VERDICT_VALID")
	_tel_status_lbl.visible = false
	_btn_replay_recon.visible = won
	_btn_retry.visible = not won
	refresh_texts()


func _build_ui() -> void:
	# Dramatic crimson CASE CLOSED ink stamp near top center during reconstruction
	_stamp_banner = PanelContainer.new()
	_stamp_banner.visible = false
	_stamp_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_stamp_banner.offset_left = 260
	_stamp_banner.offset_right = -260
	_stamp_banner.offset_top = 64
	_stamp_banner.offset_bottom = 114
	var st_sb: StyleBoxFlat = StyleBoxFlat.new()
	st_sb.bg_color = Color(COL_PAPER.r, COL_PAPER.g, COL_PAPER.b, 0.96)
	st_sb.border_color = COL_RED
	st_sb.set_border_width_all(4)
	st_sb.set_corner_radius_all(4)
	_stamp_banner.add_theme_stylebox_override("panel", st_sb)
	add_child(_stamp_banner)

	_stamp_lbl = Label.new()
	_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_stamp_lbl.add_theme_font_size_override("font_size", 22)
	_stamp_lbl.add_theme_color_override("font_color", COL_RED)
	_stamp_banner.add_child(_stamp_lbl)

	# Bottom crime-reconstruction caption strip (leaves live BlueprintPane fully visible!)
	_recon_bar = PanelContainer.new()
	_recon_bar.visible = false
	_recon_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_recon_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_recon_bar.offset_left = 24
	_recon_bar.offset_right = -24
	_recon_bar.offset_top = -112
	_recon_bar.offset_bottom = -16
	var rb_sb: StyleBoxFlat = StyleBoxFlat.new()
	rb_sb.bg_color = Color(COL_INK.r, COL_INK.g, COL_INK.b, 0.95)
	rb_sb.border_color = COL_BRASS
	rb_sb.set_border_width_all(3)
	rb_sb.set_corner_radius_all(4)
	rb_sb.content_margin_left = 14
	rb_sb.content_margin_right = 14
	rb_sb.content_margin_top = 8
	rb_sb.content_margin_bottom = 8
	_recon_bar.add_theme_stylebox_override("panel", rb_sb)
	add_child(_recon_bar)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 5)
	_recon_bar.add_child(rv)

	_recon_title_lbl = Label.new()
	_recon_title_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_recon_title_lbl.add_theme_font_size_override("font_size", 15)
	_recon_title_lbl.add_theme_color_override("font_color", COL_BRASS)
	rv.add_child(_recon_title_lbl)

	_recon_caption_lbl = Label.new()
	_recon_caption_lbl.add_theme_font_size_override("font_size", 16)
	_recon_caption_lbl.add_theme_color_override("font_color", COL_PAPER)
	_recon_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_recon_caption_lbl)

	_recon_progress = ProgressBar.new()
	_recon_progress.custom_minimum_size = Vector2(0, 12)
	_recon_progress.show_percentage = false
	rv.add_child(_recon_progress)

	# Final summary card modal
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.08, 0.09, 0.11, 0.78)
	add_child(_modal_backdrop)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(580, 300)
	var csb: StyleBoxFlat = StyleBoxFlat.new()
	csb.bg_color = COL_MANILA
	csb.border_color = COL_RED
	csb.set_border_width_all(4)
	csb.set_corner_radius_all(6)
	csb.content_margin_left = 22
	csb.content_margin_right = 22
	csb.content_margin_top = 18
	csb.content_margin_bottom = 18
	card.add_theme_stylebox_override("panel", csb)
	center.add_child(card)

	var mv: VBoxContainer = VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	card.add_child(mv)

	_modal_title_lbl = Label.new()
	_modal_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_title_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_modal_title_lbl.add_theme_font_size_override("font_size", 22)
	mv.add_child(_modal_title_lbl)

	_modal_detail_lbl = Label.new()
	_modal_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_detail_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_detail_lbl.add_theme_font_size_override("font_size", 15)
	_modal_detail_lbl.add_theme_color_override("font_color", COL_INK)
	mv.add_child(_modal_detail_lbl)

	_modal_summary_lbl = Label.new()
	_modal_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modal_summary_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_modal_summary_lbl.add_theme_font_size_override("font_size", 14)
	_modal_summary_lbl.add_theme_color_override("font_color", Color("#1B365D"))
	mv.add_child(_modal_summary_lbl)

	_tel_status_lbl = Label.new()
	_tel_status_lbl.visible = false
	_tel_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tel_status_lbl.add_theme_font_size_override("font_size", 14)
	_tel_status_lbl.add_theme_color_override("font_color", COL_GREEN)
	mv.add_child(_tel_status_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	mv.add_child(btn_row)

	_btn_replay_recon = Button.new()
	_btn_replay_recon.custom_minimum_size = Vector2(150, 38)
	_btn_replay_recon.pressed.connect(func() -> void: replay_recon_requested.emit())
	btn_row.add_child(_btn_replay_recon)

	_btn_retry = Button.new()
	_btn_retry.custom_minimum_size = Vector2(150, 38)
	_btn_retry.pressed.connect(func() -> void: retry_requested.emit())
	btn_row.add_child(_btn_retry)

	_btn_copy_tel = Button.new()
	_btn_copy_tel.custom_minimum_size = Vector2(170, 38)
	_btn_copy_tel.pressed.connect(func() -> void: copy_telemetry_requested.emit())
	btn_row.add_child(_btn_copy_tel)

	_btn_reset = Button.new()
	_btn_reset.custom_minimum_size = Vector2(140, 38)
	_btn_reset.pressed.connect(func() -> void: reset_requested.emit())
	btn_row.add_child(_btn_reset)
