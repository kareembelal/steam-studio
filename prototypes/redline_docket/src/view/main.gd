class_name RedlineDocketMain
extends Control
## Top-level 1978 Analog Forensics Split-Pane Workbench for REDLINE DOCKET.
## Strictly presentation/input shell over pure deterministic DocketSim (src/sim/).

const COL_DESK_BG: Color = Color("#1D1F21")
const COL_BAR_BG: Color = Color("#132642")
const COL_PAPER: Color = Color("#F2ECE1")
const COL_MANILA: Color = Color("#E4D8C1")
const COL_RED: Color = Color("#C9302C")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")

var _sim: DocketSim = null
var _settings: AppSettings = AppSettings.new()
var _telemetry: TelemetryLogger = TelemetryLogger.new()
var _sfx: SfxPlayer = null

var _blueprint: BlueprintPane = null
var _scrubber: TimelineScrubber = null
var _instrument: InstrumentPane = null
var _thread_overlay: RedThreadOverlay = null
var _resolution: ResolutionOverlay = null
var _pause_modal: PauseSettingsModal = null

var _title_lbl: Label = null
var _stamps_lbl: Label = null
var _facts_lbl: Label = null
var _btn_pin_mode: Button = null
var _btn_clear_hypo: Button = null
var _btn_undo: Button = null
var _btn_hint: Button = null
var _btn_menu: Button = null

var _orient_bar: PanelContainer = null
var _orient_lbl: Label = null
var _orient_hide_btn: Button = null
var _toast_bar: PanelContainer = null
var _toast_lbl: Label = null

var _pin_anchor_id: String = ""
var _pin_picking_first: bool = false
var _selected_hypo_suspect: String = ""
var _toast_timer: float = 0.0
var _orient_dismissed: bool = false
var _tester_id: String = "T-00"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ensure_translations_loaded()
	_settings.load_from_disk()
	_apply_runtime_settings()
	theme = I18nFontManager.build_studio_theme(15)

	_sim = DocketSim.new(null, 1978)
	if SaveManager.has_save(DocketSim.PROTO_ID_CONST, 0):
		SaveManager.load_into_sim(_sim, 0)
		if _sim.status != "ACTIVE":
			_sim = DocketSim.new(null, 1978)

	_telemetry.start_session(DocketSim.PROTO_ID_CONST, _tester_id, 1, "live")
	_build_workbench()
	_bind_all_views()
	_refresh_ui(false)


func _process(delta: float) -> void:
	_telemetry.record_frame_delta(delta)
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _pin_anchor_id == "":
			_toast_bar.visible = false
	_sync_red_threads_overlay(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_auto_save_and_flush("QUIT")
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var act: String = DeckInputMap.decode_input_action(event)
	if act == "":
		return
	_handle_deck_action(act)
	get_viewport().set_input_as_handled()


func _handle_deck_action(act: String) -> void:
	if act == "TOGGLE_PAUSE":
		if _selected_hypo_suspect != "":
			_selected_hypo_suspect = ""
			_blueprint.set_selected_hypo_suspect("")
			return
		if _pin_anchor_id != "":
			_cancel_pin_mode()
			return
		if _pause_modal.visible:
			_pause_modal.close_modal()
		else:
			_scrubber.stop_play()
			_pause_modal.open_modal()
		return

	if _pause_modal.visible:
		return

	match act:
		"SCRUB_PREV":
			_scrubber.step_minute(-1)
		"SCRUB_NEXT":
			_scrubber.step_minute(1)
		"TOGGLE_PLAY":
			_scrubber.toggle_play()
		"TOGGLE_PIN_MODE":
			_on_pin_mode_toggled()
		"UNDO":
			_on_undo_pressed()
		"TAB_0":
			_instrument.set_active_tab(0)
		"TAB_1":
			_instrument.set_active_tab(1)
		"TAB_2":
			_instrument.set_active_tab(2)
		"TAB_3":
			_instrument.set_active_tab(3)
		"TAB_PREV":
			_instrument.set_active_tab((_instrument.get_active_tab() + 3) % 4)
		"TAB_NEXT":
			_instrument.set_active_tab((_instrument.get_active_tab() + 1) % 4)


func _build_workbench() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_DESK_BG
	add_child(bg)

	_sfx = SfxPlayer.new()
	_sfx.name = "SfxPlayer"
	add_child(_sfx)

	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_v.offset_left = 8
	root_v.offset_right = -8
	root_v.offset_top = 6
	root_v.offset_bottom = -6
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	root_v.add_child(_build_top_header())
	root_v.add_child(_build_orient_strip())
	root_v.add_child(_build_toast_strip())

	# Locked 58% / 42% Split-Pane Desk (zero floating modals!)
	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 8)
	root_v.add_child(split)

	var left_v: VBoxContainer = VBoxContainer.new()
	left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.size_flags_stretch_ratio = 0.58
	left_v.add_theme_constant_override("separation", 6)
	split.add_child(left_v)

	_blueprint = BlueprintPane.new()
	_blueprint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blueprint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_blueprint.marker_clicked.connect(_on_evidence_clicked)
	_blueprint.suspect_clicked.connect(_on_suspect_clicked)
	_blueprint.room_clicked.connect(_on_room_clicked)
	left_v.add_child(_blueprint)

	_scrubber = TimelineScrubber.new()
	_scrubber.minute_changed.connect(_on_scrubber_minute_changed)
	left_v.add_child(_scrubber)

	_instrument = InstrumentPane.new()
	_instrument.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_instrument.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_instrument.size_flags_stretch_ratio = 0.42
	_instrument.evidence_clicked.connect(_on_evidence_clicked)
	_instrument.pin_button_clicked.connect(_on_pin_evidence_clicked)
	_instrument.unpin_requested.connect(_on_unpin_requested)
	_instrument.verdict_slot_selected.connect(_on_verdict_slot_selected)
	_instrument.verdict_citation_selected.connect(_on_verdict_citation_selected)
	_instrument.verdict_stamp_requested.connect(_on_verdict_stamp_requested)
	_instrument.tab_switched.connect(_on_tab_switched)
	split.add_child(_instrument)

	_thread_overlay = RedThreadOverlay.new()
	add_child(_thread_overlay)

	_resolution = ResolutionOverlay.new()
	_resolution.reconstruction_frame.connect(_on_recon_frame)
	_resolution.reconstruction_finished.connect(_on_recon_finished)
	_resolution.replay_recon_requested.connect(_on_replay_recon)
	_resolution.retry_requested.connect(_on_retry_case)
	_resolution.reset_requested.connect(_on_reset_case)
	_resolution.copy_telemetry_requested.connect(_on_copy_telemetry)
	add_child(_resolution)

	_pause_modal = PauseSettingsModal.new()
	_pause_modal.resume_requested.connect(func() -> void: _pause_modal.close_modal())
	_pause_modal.save_requested.connect(_on_manual_save)
	_pause_modal.save_and_quit_requested.connect(_on_save_and_quit)
	_pause_modal.reset_requested.connect(_on_reset_case)
	_pause_modal.settings_changed.connect(_on_settings_changed)
	_pause_modal.tester_id_changed.connect(_on_tester_id_changed)
	_pause_modal.copy_telemetry_requested.connect(_on_copy_telemetry)
	add_child(_pause_modal)


func _build_top_header() -> PanelContainer:
	var bar: PanelContainer = PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 48)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_BAR_BG
	sb.border_color = COL_BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	bar.add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	bar.add_child(hb)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_title_lbl.add_theme_font_size_override("font_size", 16)
	_title_lbl.add_theme_color_override("font_color", COL_PAPER)
	_title_lbl.clip_text = true
	hb.add_child(_title_lbl)

	_stamps_lbl = Label.new()
	_stamps_lbl.custom_minimum_size = Vector2(118, 28)
	_stamps_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_stamps_lbl.add_theme_font_size_override("font_size", 14)
	_stamps_lbl.add_theme_color_override("font_color", COL_RED)
	hb.add_child(_stamps_lbl)

	_facts_lbl = Label.new()
	_facts_lbl.custom_minimum_size = Vector2(104, 28)
	_facts_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_facts_lbl.add_theme_font_size_override("font_size", 14)
	_facts_lbl.add_theme_color_override("font_color", COL_GREEN)
	hb.add_child(_facts_lbl)

	_btn_pin_mode = _make_header_btn(_on_pin_mode_toggled, 128)
	hb.add_child(_btn_pin_mode)

	_btn_clear_hypo = _make_header_btn(_on_clear_hypo_pressed, 108)
	hb.add_child(_btn_clear_hypo)

	_btn_undo = _make_header_btn(_on_undo_pressed, 88)
	hb.add_child(_btn_undo)

	_btn_hint = _make_header_btn(_on_hint_pressed, 68)
	hb.add_child(_btn_hint)

	_btn_menu = _make_header_btn(func() -> void: _pause_modal.open_modal(), 138)
	hb.add_child(_btn_menu)
	return bar


func _make_header_btn(cb: Callable, min_w: float) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(min_w, 32)
	btn.add_theme_font_override("font", I18nFontManager.load_mono_font())
	btn.add_theme_font_size_override("font_size", 13)
	btn.pressed.connect(cb)
	return btn


func _build_orient_strip() -> PanelContainer:
	_orient_bar = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#2E3136")
	sb.border_color = COL_BRASS
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_orient_bar.add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	_orient_bar.add_child(hb)

	_orient_lbl = Label.new()
	_orient_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_orient_lbl.add_theme_font_size_override("font_size", 14)
	_orient_lbl.add_theme_color_override("font_color", COL_MANILA)
	_orient_lbl.clip_text = true
	hb.add_child(_orient_lbl)

	_orient_hide_btn = Button.new()
	_orient_hide_btn.custom_minimum_size = Vector2(60, 24)
	_orient_hide_btn.pressed.connect(_on_orient_hide_pressed)
	hb.add_child(_orient_hide_btn)
	return _orient_bar


func _on_orient_hide_pressed() -> void:
	_orient_dismissed = true
	_orient_bar.visible = false


func _build_toast_strip() -> PanelContainer:
	_toast_bar = PanelContainer.new()
	_toast_bar.visible = false
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#1B365D")
	sb.border_color = COL_RED
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_toast_bar.add_theme_stylebox_override("panel", sb)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_font_size_override("font_size", 14)
	_toast_lbl.add_theme_color_override("font_color", COL_PAPER)
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_bar.add_child(_toast_lbl)
	return _toast_bar


func _bind_all_views() -> void:
	_blueprint.bind_sim(_sim)
	_instrument.bind_sim(_sim)
	_scrubber.set_minute(_sim.current_minute, false)
	_pause_modal.bind_settings(_settings, _tester_id)
	_sfx.set_volume(_settings.sfx_volume)


func _refresh_ui(trigger_thread_snap: bool) -> void:
	_title_lbl.text = tr(_sim.case_data.title_key)
	_stamps_lbl.text = tr("RD_STAMPS_FMT") % [_sim.stamps_remaining, _sim.case_data.max_stamps]
	_facts_lbl.text = (
		tr("RD_FACTS_FMT") % [_sim.unlocked_facts.size(), _sim.case_data.contradiction_rules.size()]
	)
	_btn_pin_mode.text = tr("RD_PIN_ACTIVE_BTN") if _pin_anchor_id != "" else tr("RD_PIN_MODE_BTN")
	_btn_clear_hypo.text = tr("RD_HYPO_CLEAR_BTN")
	_btn_clear_hypo.visible = not _sim.player_hypothetical_pins.is_empty()
	_btn_undo.text = tr("RD_UNDO_BTN")
	_btn_undo.disabled = _sim.undo_stack.is_empty()
	_btn_hint.text = tr("RD_HINT_BTN")
	_btn_hint.visible = not _settings.skip_hints
	_btn_menu.text = tr("RD_MENU_BTN")
	_orient_lbl.text = tr("RD_ORIENT_STRIP")
	_orient_hide_btn.text = tr("RD_DISMISS_BTN")
	_orient_bar.visible = (not _settings.skip_hints) and (not _orient_dismissed)

	_scrubber.set_minute(_sim.current_minute, false)
	_scrubber.refresh_texts()
	_instrument.set_pin_anchor(_pin_anchor_id)
	_blueprint.queue_redraw()
	_resolution.refresh_texts()
	_sync_red_threads_overlay(trigger_thread_snap)


func _sync_red_threads_overlay(trigger_snap: bool) -> void:
	if _thread_overlay == null or _sim == null:
		return
	var segs: Array[Dictionary] = []
	for pair: Vector2i in _sim.pinned_threads:
		var ea: String = _sim.case_data.get_evidence_id_by_index(pair.x)
		var eb: String = _sim.case_data.get_evidence_id_by_index(pair.y)
		var pt_a: Vector2 = _resolve_anchor_point(ea, true)
		var pt_b: Vector2 = _resolve_anchor_point(eb, false)
		var is_fact: bool = not _sim.case_data.match_contradiction_rule(ea, eb).is_empty()
		segs.append({"from": pt_a, "to": pt_b, "is_fact": is_fact})
	_thread_overlay.set_threads(segs, trigger_snap)
	if _pin_anchor_id != "":
		_thread_overlay.set_preview(true, _resolve_anchor_point(_pin_anchor_id, true))
	else:
		_thread_overlay.set_preview(false)


func _resolve_anchor_point(ev_id: String, prefer_list: bool) -> Vector2:
	if prefer_list:
		var list_pt: Vector2 = _instrument.get_evidence_anchor_global(ev_id)
		if list_pt.x >= 0.0:
			return list_pt
	return _blueprint.get_evidence_anchor_global(ev_id)


func _show_toast(msg: String, duration: float = 4.5) -> void:
	_toast_lbl.text = msg
	_toast_bar.visible = true
	_toast_timer = duration


func _on_scrubber_minute_changed(minute: int) -> void:
	_sim.apply_command({"type": "SCRUB_TIME", "minute": minute})
	_telemetry.record_action("scrub", {"minute": minute})
	_sfx.play_sfx("clack", 0.02)
	_refresh_ui(false)


func _on_evidence_clicked(ev_id: String) -> void:
	if _pin_anchor_id != "" or _pin_picking_first:
		_on_pin_evidence_clicked(ev_id)
		return
	var ev: Dictionary = _sim.case_data.get_evidence(ev_id)
	_sim.apply_command({"type": "INSPECT_EVIDENCE", "evidence_id": ev_id, "jump_time": true})
	_telemetry.record_action("inspect", {"evidence_id": ev_id})
	_blueprint.set_highlighted_room(str(ev.get("room_id", "")))
	_sfx.play_sfx("clack")
	_show_toast("[%s] %s" % [ev_id, tr(str(ev.get("summary_key", ev_id)))], 5.5)
	_refresh_ui(false)


func _on_pin_mode_toggled() -> void:
	if _pin_anchor_id != "" or _pin_picking_first:
		_cancel_pin_mode()
		return
	_pin_picking_first = true
	_show_toast(tr("RD_THREADS_EMPTY"), 6.0)
	_sfx.play_sfx("paper")
	_refresh_ui(false)


func _cancel_pin_mode() -> void:
	_pin_anchor_id = ""
	_pin_picking_first = false
	_toast_bar.visible = false
	_refresh_ui(false)


func _on_pin_evidence_clicked(ev_id: String) -> void:
	if _pin_anchor_id == "":
		_pin_anchor_id = ev_id
		_pin_picking_first = false
		_sfx.play_sfx("pin", -0.05)
		_show_toast(tr("RD_PIN_PROMPT_FMT") % [ev_id], 99.0)
		_refresh_ui(false)
		return
	if _pin_anchor_id == ev_id:
		_cancel_pin_mode()
		return
	var first_id: String = _pin_anchor_id
	_pin_anchor_id = ""
	_pin_picking_first = false
	var res: Dictionary = _sim.apply_command({"type": "PIN_THREAD", "a": first_id, "b": ev_id})
	_telemetry.record_action("pin_thread", {"a": first_id, "b": ev_id})
	if bool(res.get("ok", false)):
		var unlocked_msg: String = ""
		for ev_item: Variant in res.get("events", []):
			if (
				typeof(ev_item) == TYPE_DICTIONARY
				and str(ev_item.get("type", "")) == "FACT_UNLOCKED"
			):
				unlocked_msg = tr(str(ev_item.get("fact_key", "")))
		if unlocked_msg != "":
			_sfx.play_sfx("chime")
			_show_toast(unlocked_msg, 6.5)
		else:
			_sfx.play_sfx("pin", 0.08)
			_toast_bar.visible = false
		SaveManager.save_sim(_sim, 0)
	_refresh_ui(true)


func _on_unpin_requested(ea: String, eb: String) -> void:
	_sim.apply_command({"type": "UNPIN_THREAD", "a": ea, "b": eb})
	_telemetry.record_action("unpin_thread", {"a": ea, "b": eb})
	_sfx.play_sfx("paper")
	SaveManager.save_sim(_sim, 0)
	_refresh_ui(false)


func _on_suspect_clicked(suspect_id: String) -> void:
	_selected_hypo_suspect = suspect_id
	_blueprint.set_selected_hypo_suspect(suspect_id)
	_sfx.play_sfx("paper")


func _on_room_clicked(room_id: String) -> void:
	if _selected_hypo_suspect != "":
		var sid: String = _selected_hypo_suspect
		_selected_hypo_suspect = ""
		_blueprint.set_selected_hypo_suspect("")
		(
			_sim
			. apply_command(
				{
					"type": "PLACE_HYPO_PAWN",
					"suspect_id": sid,
					"room_id": room_id,
					"minute": _sim.current_minute,
				}
			)
		)
		_telemetry.record_action("place_hypo", {"suspect": sid, "room": room_id})
		_sfx.play_sfx("pin")
		SaveManager.save_sim(_sim, 0)
		_refresh_ui(false)
	else:
		_blueprint.set_highlighted_room(room_id)
		_sfx.play_sfx("clack", -0.08)


func _on_clear_hypo_pressed() -> void:
	var keys: Array = _sim.player_hypothetical_pins.keys()
	for k: Variant in keys:
		_sim.apply_command({"type": "CLEAR_HYPO_PAWN", "suspect_id": str(k)})
	_sfx.play_sfx("paper")
	SaveManager.save_sim(_sim, 0)
	_refresh_ui(false)


func _on_verdict_slot_selected(slot: String, value: String) -> void:
	_sim.apply_command({"type": "SET_VERDICT_SLOT", "slot": slot, "value": value})
	_telemetry.record_action("verdict_slot", {"slot": slot, "value": value})
	_sfx.play_sfx("clack")
	SaveManager.save_sim(_sim, 0)
	_refresh_ui(false)


func _on_verdict_citation_selected(slot: String, ev_id: String) -> void:
	_sim.apply_command({"type": "SET_CITATION", "slot": slot, "evidence_id": ev_id})
	_sfx.play_sfx("paper")
	SaveManager.save_sim(_sim, 0)
	_refresh_ui(false)


func _on_verdict_stamp_requested() -> void:
	var res: Dictionary = _sim.apply_command({"type": "STAMP_VERDICT"})
	if not bool(res.get("ok", false)):
		_instrument.show_verdict_error(str(res.get("error_key", "RD_ERR_INCOMPLETE_VERDICT")))
		_sfx.play_sfx("buzzer")
		return
	SaveManager.save_sim(_sim, 0)
	if _sim.status == "WON":
		_scrubber.stop_play()
		_sfx.play_sfx("stamp")
		_sfx.play_sfx("chime")
		_telemetry.record_action("stamp_win", {"stamps_left": _sim.stamps_remaining})
		_auto_save_and_flush("WIN")
		_resolution.start_win_sequence(_build_summary_stats())
	else:
		_sfx.play_sfx("stamp")
		_sfx.play_sfx("buzzer")
		(
			_telemetry
			. record_action(
				"stamp_wrong",
				{
					"evidence_id": str(_sim.last_contradiction.get("evidence_id", "")),
					"stamps_left": _sim.stamps_remaining,
				}
			)
		)
		var eid: String = str(_sim.last_contradiction.get("evidence_id", ""))
		var ev: Dictionary = _sim.case_data.get_evidence(eid)
		_blueprint.set_highlighted_room(str(ev.get("room_id", "")))
		if _sim.status == "LOST":
			_auto_save_and_flush("LOSS")
			var reason: String = tr(str(_sim.last_contradiction.get("reason_key", "")))
			_resolution.show_loss_modal(_build_summary_stats(), reason)
	_refresh_ui(false)


func _on_undo_pressed() -> void:
	var res: Dictionary = _sim.apply_command({"type": "UNDO"})
	if bool(res.get("ok", false)):
		_telemetry.record_action("undo")
		_sfx.play_sfx("paper")
		SaveManager.save_sim(_sim, 0)
		_refresh_ui(false)


func _on_hint_pressed() -> void:
	if _settings.skip_hints:
		_show_toast(tr("RD_HINTS_DISABLED"), 3.5)
		return
	var res: Dictionary = _sim.apply_command({"type": "REQUEST_HINT"})
	if bool(res.get("ok", false)):
		_telemetry.record_action("hint")
		_sfx.play_sfx("paper")
		for ev_item: Variant in res.get("events", []):
			if typeof(ev_item) == TYPE_DICTIONARY and str(ev_item.get("type", "")) == "HINT_SHOWN":
				_show_toast(tr(str(ev_item.get("hint_key", "RD_HINT_1"))), 7.0)
		_refresh_ui(false)


func _on_tab_switched(_idx: int) -> void:
	_sfx.play_sfx("paper", 0.04)


func _on_recon_frame(override_data: Dictionary) -> void:
	_blueprint.set_reconstruction_override(override_data)
	_scrubber.set_minute(int(override_data.get("minute", 10)), false)
	_sfx.play_sfx("clack", -0.05)


func _on_recon_finished() -> void:
	_blueprint.clear_reconstruction_override()
	_sfx.play_sfx("chime")


func _on_replay_recon() -> void:
	_sfx.play_sfx("stamp")
	_resolution.start_win_sequence(_build_summary_stats())


func _on_retry_case() -> void:
	_sim.apply_command({"type": "RETRY_CASE", "keep_threads": true})
	_resolution.hide_overlay()
	_sfx.play_sfx("paper")
	SaveManager.save_sim(_sim, 0)
	_refresh_ui(false)


func _on_reset_case() -> void:
	_pause_modal.close_modal()
	_resolution.hide_overlay()
	_blueprint.clear_reconstruction_override()
	_pin_anchor_id = ""
	_selected_hypo_suspect = ""
	_sim = DocketSim.new(null, 1978)
	SaveManager.save_sim(_sim, 0)
	_telemetry.start_session(DocketSim.PROTO_ID_CONST, _tester_id, 1, "live")
	_bind_all_views()
	_sfx.play_sfx("paper")
	_refresh_ui(false)


func _on_manual_save() -> void:
	SaveManager.save_sim(_sim, 0)
	_pause_modal.show_status_message("RD_SAVED_OK")
	_sfx.play_sfx("clack")


func _on_save_and_quit() -> void:
	_auto_save_and_flush("QUIT")
	if OS.has_feature("web"):
		_pause_modal.show_status_message("RD_SAVED_OK")
	else:
		get_tree().quit()


func _on_settings_changed() -> void:
	_apply_runtime_settings()
	_settings.save_to_disk()
	_sfx.set_volume(_settings.sfx_volume)
	_refresh_ui(false)


func _on_tester_id_changed(new_id: String) -> void:
	var cleaned: String = new_id.strip_edges()
	if cleaned != "":
		_tester_id = cleaned
		_telemetry.tester_id = cleaned


func _on_copy_telemetry() -> void:
	_telemetry.flush_to_disk()
	var json_str: String = _telemetry.get_last_json_string()
	DisplayServer.clipboard_set(json_str)
	if OS.has_feature("web") and JavaScriptBridge.has_method("download_buffer"):
		JavaScriptBridge.download_buffer(
			json_str.to_utf8_buffer(), _telemetry.get_log_filename(), "application/json"
		)
	_resolution.show_telemetry_copied()
	_pause_modal.show_status_message("RD_COPIED_OK")
	_sfx.play_sfx("chime")


func _apply_runtime_settings() -> void:
	_settings.apply_runtime(get_window())


func _auto_save_and_flush(outcome: String) -> void:
	if _sim != null:
		SaveManager.save_sim(_sim, 0)
	_telemetry.set_outcome(outcome)
	_telemetry.flush_to_disk()


func _build_summary_stats() -> Dictionary:
	return {
		"duration_sec": int(round(_telemetry.elapsed_sec)),
		"stamps_remaining": _sim.stamps_remaining,
		"threads": _sim.pinned_threads.size(),
		"facts": _sim.unlocked_facts.size(),
		"hints": _sim.hints_used,
	}


func _ensure_translations_loaded() -> void:
	# Ensure all 4 locales (incl. de_PSEUDO which Godot CSV imports as 'de') work seamlessly
	var csv_path: String = "res://assets/i18n/strings.csv"
	if not FileAccess.file_exists(csv_path):
		return
	var file: FileAccess = FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	if header.size() < 2:
		file.close()
		return
	var trans_by_col: Array[Translation] = []
	for col: int in range(1, header.size()):
		var tr_obj: Translation = Translation.new()
		tr_obj.locale = header[col].strip_edges()
		trans_by_col.append(tr_obj)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2 or row[0].strip_edges() == "":
			continue
		var key: String = row[0].strip_edges()
		for col: int in range(1, mini(row.size(), header.size())):
			trans_by_col[col - 1].add_message(key, row[col])
	file.close()
	for tr_obj: Translation in trans_by_col:
		TranslationServer.add_translation(tr_obj)
