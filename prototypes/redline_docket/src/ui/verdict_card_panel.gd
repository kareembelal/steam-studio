class_name VerdictCardPanel
extends PanelContainer
## 1-Click Causal Indictment Verdict Card (zero mandatory drag-and-drop).
## Supports 4 slots (thief, accomplice, method, coverup), optional proof citation chips,
## grounded Contradiction Notice banner, and heavy brass STAMP VERDICT button.

signal slot_selected(slot: String, value: String)
signal citation_selected(slot: String, evidence_id: String)
signal stamp_requested

const COL_MANILA: Color = Color("#E4D8C1")
const COL_PAPER: Color = Color("#F2ECE1")
const COL_INK: Color = Color("#1D1F21")
const COL_RED: Color = Color("#C9302C")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")
const COL_NAVY: Color = Color("#1B365D")

const METHOD_LABEL_KEYS: Dictionary = {
	"R3_VENT": "RD_METH_R3_VENT",
	"VAULT_DOOR_KEYCARD": "RD_METH_VAULT_DOOR_KEYCARD",
	"VAULT_DOOR_MAGLOCK_FAIL": "RD_METH_VAULT_DOOR_MAGLOCK_FAIL",
	"PRE_BLACKOUT_THEFT": "RD_METH_PRE_BLACKOUT_THEFT",
}
const COVERUP_LABEL_KEYS: Dictionary = {
	"FORGED_BADGE04_R1": "RD_COV_FORGED_BADGE04_R1",
	"GENUINE_BADGE04_ENTRY": "RD_COV_GENUINE_BADGE04_ENTRY",
	"B4_MANUAL_RESTORE_BY_GUARD": "RD_COV_B4_MANUAL_RESTORE_BY_GUARD",
	"NO_COVERUP_SENSOR_GLITCH": "RD_COV_NO_COVERUP_SENSOR_GLITCH",
}
const SLOT_TITLE_KEYS: Dictionary = {
	"thief": "RD_SLOT_THIEF",
	"accomplice": "RD_SLOT_ACCOMPLICE",
	"method": "RD_SLOT_METHOD",
	"coverup": "RD_SLOT_COVERUP",
}

var _sim: DocketSim = null
var _header_lbl: Label = null
var _slot_headers: Dictionary = {}
var _slot_buttons: Dictionary = {}
var _cite_labels: Dictionary = {}
var _cite_options: Dictionary = {}
var _contra_panel: PanelContainer = null
var _contra_title_lbl: Label = null
var _contra_body_lbl: Label = null
var _stamp_btn: Button = null
var _error_lbl: Label = null


func _ready() -> void:
	_apply_panel_style()
	_build_ui()


func bind_sim(sim: DocketSim) -> void:
	_sim = sim
	_populate_slot_controls()
	refresh_from_sim()


func show_inline_error(error_key: String) -> void:
	if _error_lbl != null:
		_error_lbl.text = tr(error_key)
		_error_lbl.visible = error_key != ""


func refresh_from_sim() -> void:
	if _sim == null or _sim.case_data == null:
		return
	if _header_lbl != null:
		_header_lbl.text = tr("RD_VERDICT_HEADER")
	if _stamp_btn != null:
		_stamp_btn.text = tr("RD_STAMP_BTN")
		_stamp_btn.disabled = _sim.status != "ACTIVE"

	for slot: String in DocketSim.VERDICT_SLOTS:
		if _slot_headers.has(slot):
			(_slot_headers[slot] as Label).text = tr(str(SLOT_TITLE_KEYS.get(slot, slot)))
		if _cite_labels.has(slot):
			(_cite_labels[slot] as Label).text = tr("RD_CITE_PREFIX")
		var active_val: String = str(_sim.verdict_draft.get(slot, ""))
		var btn_map: Dictionary = _slot_buttons.get(slot, {}) as Dictionary
		for opt_val: Variant in btn_map.keys():
			var val_str: String = str(opt_val)
			var btn: Button = btn_map[val_str] as Button
			btn.text = _get_option_label(slot, val_str)
			btn.button_pressed = val_str == active_val
			_style_choice_button(btn, val_str == active_val)
		_refresh_citation_picker(slot)

	_refresh_contradiction_banner()


func _apply_panel_style() -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_MANILA
	sb.border_color = COL_INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	add_theme_stylebox_override("panel", sb)


func _build_ui() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(vbox)

	_header_lbl = Label.new()
	_header_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_header_lbl.add_theme_font_size_override("font_size", 15)
	_header_lbl.add_theme_color_override("font_color", COL_INK)
	_header_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_header_lbl)

	# Contradiction notice banner (shown when a wrong stamp is disproved)
	_contra_panel = PanelContainer.new()
	_contra_panel.visible = false
	var c_sb: StyleBoxFlat = StyleBoxFlat.new()
	c_sb.bg_color = Color("#F2ECE1")
	c_sb.border_color = COL_RED
	c_sb.set_border_width_all(3)
	c_sb.set_corner_radius_all(3)
	c_sb.content_margin_left = 8
	c_sb.content_margin_right = 8
	c_sb.content_margin_top = 6
	c_sb.content_margin_bottom = 6
	_contra_panel.add_theme_stylebox_override("panel", c_sb)
	vbox.add_child(_contra_panel)

	var cv: VBoxContainer = VBoxContainer.new()
	cv.add_theme_constant_override("separation", 3)
	_contra_panel.add_child(cv)

	_contra_title_lbl = Label.new()
	_contra_title_lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_contra_title_lbl.add_theme_font_size_override("font_size", 14)
	_contra_title_lbl.add_theme_color_override("font_color", COL_RED)
	cv.add_child(_contra_title_lbl)

	_contra_body_lbl = Label.new()
	_contra_body_lbl.add_theme_font_size_override("font_size", 14)
	_contra_body_lbl.add_theme_color_override("font_color", COL_INK)
	_contra_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(_contra_body_lbl)

	# Container populated once sim is bound
	var slots_box: VBoxContainer = VBoxContainer.new()
	slots_box.name = "SlotsBox"
	slots_box.add_theme_constant_override("separation", 8)
	vbox.add_child(slots_box)

	_error_lbl = Label.new()
	_error_lbl.visible = false
	_error_lbl.add_theme_font_size_override("font_size", 14)
	_error_lbl.add_theme_color_override("font_color", COL_RED)
	_error_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_error_lbl)

	_stamp_btn = Button.new()
	_stamp_btn.custom_minimum_size = Vector2(0, 44)
	_stamp_btn.add_theme_font_override("font", I18nFontManager.load_mono_font())
	_stamp_btn.add_theme_font_size_override("font_size", 16)
	var st_sb: StyleBoxFlat = StyleBoxFlat.new()
	st_sb.bg_color = COL_RED
	st_sb.border_color = COL_BRASS
	st_sb.set_border_width_all(2)
	st_sb.set_corner_radius_all(4)
	_stamp_btn.add_theme_stylebox_override("normal", st_sb)
	var st_hov: StyleBoxFlat = st_sb.duplicate() as StyleBoxFlat
	st_hov.bg_color = COL_RED.lightened(0.12)
	_stamp_btn.add_theme_stylebox_override("hover", st_hov)
	_stamp_btn.add_theme_color_override("font_color", COL_PAPER)
	_stamp_btn.pressed.connect(_on_stamp_pressed)
	vbox.add_child(_stamp_btn)


func _populate_slot_controls() -> void:
	var slots_box: VBoxContainer = find_child("SlotsBox", true, false) as VBoxContainer
	if slots_box == null or _sim == null:
		return
	for ch: Node in slots_box.get_children():
		ch.queue_free()
	_slot_headers.clear()
	_slot_buttons.clear()
	_cite_labels.clear()
	_cite_options.clear()

	for slot: String in DocketSim.VERDICT_SLOTS:
		var card: PanelContainer = PanelContainer.new()
		var card_sb: StyleBoxFlat = StyleBoxFlat.new()
		card_sb.bg_color = COL_PAPER
		card_sb.border_color = Color("#CFC0A4")
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(3)
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 8
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", card_sb)
		slots_box.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		card.add_child(cv)

		var lbl: Label = Label.new()
		lbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", COL_NAVY)
		cv.add_child(lbl)
		_slot_headers[slot] = lbl

		var grid: GridContainer = GridContainer.new()
		grid.columns = 2 if (slot == "thief" or slot == "accomplice") else 1
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 4)
		cv.add_child(grid)

		var btn_map: Dictionary = {}
		for opt_val: String in _sim.case_data.get_domain(slot):
			var btn: Button = Button.new()
			btn.toggle_mode = true
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 32)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.add_theme_font_size_override("font_size", 14)
			btn.pressed.connect(_on_slot_choice_pressed.bind(slot, opt_val))
			grid.add_child(btn)
			btn_map[opt_val] = btn
		_slot_buttons[slot] = btn_map

		# 1-Click Evidence Citation chip selector
		var cite_row: HBoxContainer = HBoxContainer.new()
		cite_row.add_theme_constant_override("separation", 6)
		cv.add_child(cite_row)

		var clbl: Label = Label.new()
		clbl.add_theme_font_override("font", I18nFontManager.load_mono_font())
		clbl.add_theme_font_size_override("font_size", 13)
		clbl.add_theme_color_override("font_color", Color("#4A5568"))
		cite_row.add_child(clbl)
		_cite_labels[slot] = clbl

		var picker: OptionButton = OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size = Vector2(0, 28)
		picker.add_theme_font_size_override("font_size", 13)
		picker.item_selected.connect(_on_citation_item_selected.bind(slot, picker))
		cite_row.add_child(picker)
		_cite_options[slot] = picker


func _refresh_citation_picker(slot: String) -> void:
	if not _cite_options.has(slot) or _sim == null:
		return
	var picker: OptionButton = _cite_options[slot] as OptionButton
	var cur_eid: String = str(_sim.verdict_citations.get(slot, ""))
	picker.clear()
	picker.add_item(tr("RD_CITE_NONE"), 0)
	picker.set_item_metadata(0, "")
	var sel_idx: int = 0
	var idx: int = 1
	for ev: Dictionary in _sim.case_data.evidence_items:
		var eid: String = str(ev.get("id", ""))
		picker.add_item(eid, idx)
		picker.set_item_metadata(idx, eid)
		if eid == cur_eid:
			sel_idx = idx
		idx += 1
	picker.selected = sel_idx


func _refresh_contradiction_banner() -> void:
	if _contra_panel == null or _sim == null:
		return
	if _sim.last_contradiction.is_empty():
		_contra_panel.visible = false
		return
	_contra_panel.visible = true
	var eid: String = str(_sim.last_contradiction.get("evidence_id", ""))
	var reason_key: String = str(_sim.last_contradiction.get("reason_key", ""))
	_contra_title_lbl.text = tr("RD_CONTRA_TITLE") % [eid]
	_contra_body_lbl.text = tr(reason_key)


func _get_option_label(slot: String, val: String) -> String:
	if slot == "thief" or slot == "accomplice":
		if _sim != null and _sim.case_data.suspects_by_id.has(val):
			var sus: Dictionary = _sim.case_data.suspects_by_id[val] as Dictionary
			return "%s %s" % [str(sus.get("badge", "")), tr(str(sus.get("name_key", val)))]
		return val
	if slot == "method":
		return tr(str(METHOD_LABEL_KEYS.get(val, val)))
	if slot == "coverup":
		return tr(str(COVERUP_LABEL_KEYS.get(val, val)))
	return val


func _style_choice_button(btn: Button, selected: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = COL_NAVY if selected else Color("#E4D8C1")
	sb.border_color = COL_BRASS if selected else Color("#8C6B20")
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 6
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	var hov: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	hov.bg_color = sb.bg_color.lightened(0.08)
	btn.add_theme_stylebox_override("hover", hov)
	var fg: Color = COL_PAPER if selected else COL_INK
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_pressed_color", COL_PAPER)
	btn.add_theme_color_override("font_hover_color", fg)


func _on_slot_choice_pressed(slot: String, opt_val: String) -> void:
	show_inline_error("")
	slot_selected.emit(slot, opt_val)


func _on_citation_item_selected(index: int, slot: String, picker: OptionButton) -> void:
	var eid: String = str(picker.get_item_metadata(index))
	citation_selected.emit(slot, eid)


func _on_stamp_pressed() -> void:
	stamp_requested.emit()
