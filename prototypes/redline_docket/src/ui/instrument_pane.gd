class_name InstrumentPane
extends PanelContainer
## Locked right-side desk instrument pane (42% width, zero floating modals).
## Hosts 4 crisp tabs: [1] Punch-Logs, [2] Telex & Scene, [3] Red-Thread, [4] Verdict.

signal evidence_clicked(evidence_id: String)
signal pin_button_clicked(evidence_id: String)
signal unpin_requested(ev_a: String, ev_b: String)
signal verdict_slot_selected(slot: String, value: String)
signal verdict_citation_selected(slot: String, evidence_id: String)
signal verdict_stamp_requested
signal tab_switched(tab_index: int)

const COL_DESK: Color = Color("#2E3136")
const COL_PAPER: Color = Color("#F2ECE1")
const COL_MANILA: Color = Color("#E4D8C1")
const COL_INK: Color = Color("#1D1F21")
const COL_NAVY: Color = Color("#1B365D")
const COL_RED: Color = Color("#C9302C")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")

var _sim: DocketSim = null
var _active_tab: int = 0
var _pin_anchor_id: String = ""

var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _logs_list: VBoxContainer = null
var _telex_list: VBoxContainer = null
var _threads_list: VBoxContainer = null
var _verdict_panel: VerdictCardPanel = null
var _evidence_row_nodes: Dictionary = {}


func _ready() -> void:
	_apply_panel_style()
	_build_structure()


func bind_sim(sim: DocketSim) -> void:
	_sim = sim
	if _verdict_panel != null:
		_verdict_panel.bind_sim(sim)
	refresh_all()


func set_active_tab(idx: int) -> void:
	var clamped: int = clampi(idx, 0, _pages.size() - 1)
	_active_tab = clamped
	for i: int in range(_pages.size()):
		_pages[i].visible = i == clamped
	_update_tab_styles()
	tab_switched.emit(clamped)


func get_active_tab() -> int:
	return _active_tab


func set_pin_anchor(ev_id: String) -> void:
	_pin_anchor_id = ev_id
	refresh_all()


func show_verdict_error(error_key: String) -> void:
	if _verdict_panel != null:
		_verdict_panel.show_inline_error(error_key)


func get_evidence_anchor_global(ev_id: String) -> Vector2:
	if _evidence_row_nodes.has(ev_id):
		var ctrl: Control = _evidence_row_nodes[ev_id] as Control
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
			return ctrl.global_position + Vector2(14.0, ctrl.size.y * 0.5)
	return Vector2(-1.0, -1.0)


func refresh_all() -> void:
	if _sim == null:
		return
	_update_tab_labels()
	_rebuild_logs_page()
	_rebuild_telex_page()
	_rebuild_threads_page()
	if _verdict_panel != null:
		_verdict_panel.refresh_from_sim()


func _apply_panel_style() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_DESK
	sb.border_color = COL_BRASS
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)


func _build_structure() -> void:
	var root_v: VBoxContainer = VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 6)
	add_child(root_v)

	var tab_bar: HBoxContainer = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 4)
	root_v.add_child(tab_bar)

	var tab_keys: Array[String] = [
		"RD_TAB_LOGS", "RD_TAB_TELEX", "RD_TAB_THREADS", "RD_TAB_VERDICT"
	]
	for i: int in range(tab_keys.size()):
		var btn: Button = Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_override("font", I18nFontManager.load_mono_font())
		btn.add_theme_font_size_override("font_size", 14)
		btn.clip_text = true
		btn.pressed.connect(set_active_tab.bind(i))
		tab_bar.add_child(btn)
		_tab_buttons.append(btn)

	# Page 0: Punch-Logs
	var logs_scroll: ScrollContainer = _make_scroll_page()
	_logs_list = VBoxContainer.new()
	_logs_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_logs_list.add_theme_constant_override("separation", 5)
	logs_scroll.add_child(_logs_list)
	root_v.add_child(logs_scroll)
	_pages.append(logs_scroll)

	# Page 1: Telexes & 11:30 Static Crime Scene Inspections
	var telex_scroll: ScrollContainer = _make_scroll_page()
	_telex_list = VBoxContainer.new()
	_telex_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_telex_list.add_theme_constant_override("separation", 8)
	telex_scroll.add_child(_telex_list)
	root_v.add_child(telex_scroll)
	_pages.append(telex_scroll)

	# Page 2: Red-Threads & Corroborated Facts
	var threads_scroll: ScrollContainer = _make_scroll_page()
	_threads_list = VBoxContainer.new()
	_threads_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_threads_list.add_theme_constant_override("separation", 6)
	threads_scroll.add_child(_threads_list)
	root_v.add_child(threads_scroll)
	_pages.append(threads_scroll)

	# Page 3: 1-Click Verdict Card
	_verdict_panel = VerdictCardPanel.new()
	_verdict_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_verdict_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_verdict_panel.slot_selected.connect(
		func(s: String, v: String) -> void: verdict_slot_selected.emit(s, v)
	)
	_verdict_panel.citation_selected.connect(
		func(s: String, e: String) -> void: verdict_citation_selected.emit(s, e)
	)
	_verdict_panel.stamp_requested.connect(func() -> void: verdict_stamp_requested.emit())
	root_v.add_child(_verdict_panel)
	_pages.append(_verdict_panel)

	set_active_tab(0)


func _make_scroll_page() -> ScrollContainer:
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	return sc


func _update_tab_labels() -> void:
	var tab_keys: Array[String] = [
		"RD_TAB_LOGS", "RD_TAB_TELEX", "RD_TAB_THREADS", "RD_TAB_VERDICT"
	]
	for i: int in range(_tab_buttons.size()):
		_tab_buttons[i].text = tr(tab_keys[i])
	_update_tab_styles()


func _update_tab_styles() -> void:
	for i: int in range(_tab_buttons.size()):
		var btn: Button = _tab_buttons[i]
		var active: bool = i == _active_tab
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = COL_MANILA if active else Color("#1D1F21")
		sb.border_color = COL_BRASS if active else Color("#4A5568")
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(3)
		btn.add_theme_stylebox_override("normal", sb)
		var hov: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
		hov.bg_color = sb.bg_color.lightened(0.08)
		btn.add_theme_stylebox_override("hover", hov)
		var fg: Color = COL_INK if active else COL_PAPER
		btn.add_theme_color_override("font_color", fg)
		btn.add_theme_color_override("font_hover_color", fg)


func _rebuild_logs_page() -> void:
	for ch: Node in _logs_list.get_children():
		ch.queue_free()
	_evidence_row_nodes.clear()

	_logs_list.add_child(_make_section_header(tr("RD_SEC_PWR_LOGS")))
	for ev: Dictionary in _sim.case_data.get_evidence_by_category("POWER"):
		var row: Control = _make_log_row(ev, true)
		_logs_list.add_child(row)
		_evidence_row_nodes[str(ev.get("id", ""))] = row

	_logs_list.add_child(_make_section_header(tr("RD_SEC_KEY_LOGS")))
	for ev: Dictionary in _sim.case_data.get_evidence_by_category("KEYCARD"):
		var row: Control = _make_log_row(ev, false)
		_logs_list.add_child(row)
		_evidence_row_nodes[str(ev.get("id", ""))] = row


func _rebuild_telex_page() -> void:
	for ch: Node in _telex_list.get_children():
		ch.queue_free()

	_telex_list.add_child(_make_section_header(tr("RD_SEC_TELEXES")))
	for ev: Dictionary in _sim.case_data.get_evidence_by_category("TELEX"):
		var card: Control = _make_slip_card(ev, false)
		_telex_list.add_child(card)
		_evidence_row_nodes[str(ev.get("id", ""))] = card

	_telex_list.add_child(_make_section_header(tr("RD_SEC_INSPECTIONS")))
	for ev: Dictionary in _sim.case_data.get_evidence_by_category("INSPECTION"):
		var card: Control = _make_slip_card(ev, true)
		_telex_list.add_child(card)
		_evidence_row_nodes[str(ev.get("id", ""))] = card


func _rebuild_threads_page() -> void:
	for ch: Node in _threads_list.get_children():
		ch.queue_free()

	var total_facts: int = _sim.case_data.contradiction_rules.size()
	_threads_list.add_child(
		_make_section_header(tr("RD_FACTS_HEADER") % [_sim.unlocked_facts.size(), total_facts])
	)
	for rule: Dictionary in _sim.case_data.contradiction_rules:
		var fid: String = str(rule.get("fact_id", ""))
		var unlocked: bool = _sim.unlocked_facts.has(fid)
		var fp: PanelContainer = PanelContainer.new()
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = COL_PAPER if unlocked else Color("#1D1F21")
		sb.border_color = COL_GREEN if unlocked else Color("#4A5568")
		sb.set_border_width_all(2 if unlocked else 1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		fp.add_theme_stylebox_override("panel", sb)
		var lbl: Label = Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.text = tr(str(rule.get("fact_key", ""))) if unlocked else tr("RD_FACT_LOCKED")
		lbl.add_theme_color_override("font_color", COL_INK if unlocked else Color("#CFC0A4"))
		fp.add_child(lbl)
		_threads_list.add_child(fp)

	_threads_list.add_child(
		_make_section_header(tr("RD_THREADS_HEADER") % [_sim.pinned_threads.size()])
	)
	if _sim.pinned_threads.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = tr("RD_THREADS_EMPTY")
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", COL_MANILA)
		_threads_list.add_child(empty_lbl)
		return

	for pair: Vector2i in _sim.pinned_threads:
		var ea: String = _sim.case_data.get_evidence_id_by_index(pair.x)
		var eb: String = _sim.case_data.get_evidence_id_by_index(pair.y)
		var rule_match: Dictionary = _sim.case_data.match_contradiction_rule(ea, eb)
		var row_p: PanelContainer = PanelContainer.new()
		var rsb: StyleBoxFlat = StyleBoxFlat.new()
		rsb.bg_color = COL_MANILA
		rsb.border_color = COL_GREEN if not rule_match.is_empty() else COL_RED
		rsb.set_border_width_all(2)
		rsb.set_corner_radius_all(3)
		rsb.content_margin_left = 8
		rsb.content_margin_right = 8
		rsb.content_margin_top = 4
		rsb.content_margin_bottom = 4
		row_p.add_theme_stylebox_override("panel", rsb)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		row_p.add_child(hb)

		var lbl2: Label = Label.new()
		lbl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl2.add_theme_font_override("font", I18nFontManager.load_mono_font())
		lbl2.add_theme_font_size_override("font_size", 14)
		lbl2.add_theme_color_override("font_color", COL_INK)
		lbl2.text = tr("RD_THREAD_PAIR_FMT") % [ea, eb]
		hb.add_child(lbl2)

		var unpin_btn: Button = Button.new()
		unpin_btn.text = tr("RD_UNPIN_BTN")
		unpin_btn.custom_minimum_size = Vector2(70, 28)
		unpin_btn.pressed.connect(func() -> void: unpin_requested.emit(ea, eb))
		hb.add_child(unpin_btn)
		_threads_list.add_child(row_p)


func _make_section_header(title: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = title
	lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", COL_BRASS)
	return lbl


func _make_log_row(ev: Dictionary, is_power: bool) -> Control:
	var eid: String = str(ev.get("id", ""))
	var ev_min: int = int(ev.get("minute", 0))
	var is_now: bool = ev_min == _sim.current_minute
	var is_forged: bool = bool(ev.get("is_forged", false))
	var is_anchor: bool = eid == _pin_anchor_id

	var panel: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	if is_anchor:
		sb.bg_color = Color("#C9302C").darkened(0.45)
	elif is_now:
		sb.bg_color = COL_NAVY
	else:
		sb.bg_color = COL_PAPER if not is_power else COL_MANILA
	sb.border_color = COL_RED if (is_forged or is_anchor) else (COL_BRASS if is_now else COL_INK)
	sb.set_border_width_all(2 if (is_now or is_anchor or is_forged) else 1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	panel.add_child(hb)

	var row_btn: Button = Button.new()
	row_btn.flat = true
	row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row_btn.add_theme_font_override("font", I18nFontManager.load_mono_font())
	row_btn.add_theme_font_size_override("font_size", 14)
	row_btn.text = "[%s] %s" % [eid, tr(str(ev.get("summary_key", eid)))]
	var txt_col: Color = COL_PAPER if (is_now or is_anchor) else (COL_RED if is_forged else COL_INK)
	row_btn.add_theme_color_override("font_color", txt_col)
	row_btn.add_theme_color_override("font_hover_color", COL_BRASS if is_now else COL_NAVY)
	row_btn.pressed.connect(func() -> void: evidence_clicked.emit(eid))
	hb.add_child(row_btn)

	var pin_btn: Button = _make_pin_action_button(eid, is_anchor)
	hb.add_child(pin_btn)
	return panel


func _make_slip_card(ev: Dictionary, is_inspection: bool) -> Control:
	var eid: String = str(ev.get("id", ""))
	var is_anchor: bool = eid == _pin_anchor_id
	var card: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_PAPER if is_inspection else COL_MANILA
	sb.border_color = COL_RED if is_anchor else (COL_BRASS if is_inspection else COL_INK)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vb.add_child(top)

	var ts: String = str(ev.get("timestamp_label", "11:%02d" % int(ev.get("minute", 30))))
	var head: Label = Label.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_override("font", I18nFontManager.load_mono_font())
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", COL_RED if is_inspection else COL_NAVY)
	head.text = tr("RD_SLIP_HEAD_FMT") % [eid, ts]
	top.add_child(head)

	var go_btn: Button = Button.new()
	go_btn.text = tr("RD_ROW_JUMP_BTN")
	go_btn.custom_minimum_size = Vector2(46, 28)
	go_btn.pressed.connect(func() -> void: evidence_clicked.emit(eid))
	top.add_child(go_btn)

	top.add_child(_make_pin_action_button(eid, is_anchor))

	var body: Label = Label.new()
	body.text = tr(str(ev.get("summary_key", eid)))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", COL_INK)
	vb.add_child(body)
	return card


func _make_pin_action_button(eid: String, is_anchor: bool) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(56, 28)
	btn.add_theme_font_override("font", I18nFontManager.load_mono_font())
	btn.add_theme_font_size_override("font_size", 13)
	btn.text = (
		tr("RD_ROW_ANCHOR_BTN")
		if (_pin_anchor_id != "" and not is_anchor)
		else tr("RD_ROW_PIN_BTN")
	)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_RED if (is_anchor or _pin_anchor_id != "") else COL_NAVY
	sb.border_color = COL_BRASS
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_color_override("font_color", COL_PAPER)
	btn.pressed.connect(func() -> void: pin_button_clicked.emit(eid))
	return btn
