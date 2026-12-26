class_name DeterministicPreviewCard
extends PanelContainer
## Fixed-anchor right-hand inspector showing exact Before->After deltas for Ward & Frontier.

var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _body_lbl: Label = null
var _links_lbl: Label = null
var _beacon_lbl: Label = null


func _ready() -> void:
	custom_minimum_size = Vector2(324.0, 520.0)
	_apply_panel_style()
	_build_layout()


func _apply_panel_style() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.105, 0.135, 0.175, 0.96)
	box.border_color = Color(0.62, 0.43, 0.14, 0.95)
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(14)
	add_theme_stylebox_override("panel", box)


func _build_layout() -> void:
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	add_child(vbox)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 16)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.827, 0.49))
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_title_lbl)

	var sep1: HSeparator = HSeparator.new()
	vbox.add_child(sep1)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.add_theme_font_size_override("font_size", 15)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.937, 0.898, 0.82))
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_subtitle_lbl)

	_body_lbl = Label.new()
	_body_lbl.add_theme_font_size_override("font_size", 14)
	_body_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.90))
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_body_lbl)

	_links_lbl = Label.new()
	_links_lbl.add_theme_font_size_override("font_size", 14)
	_links_lbl.add_theme_color_override("font_color", Color(0.471, 0.702, 0.498))
	_links_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_links_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var sep2: HSeparator = HSeparator.new()
	vbox.add_child(sep2)

	_beacon_lbl = Label.new()
	_beacon_lbl.add_theme_font_size_override("font_size", 14)
	_beacon_lbl.add_theme_color_override("font_color", Color(0.949, 0.663, 0.231))
	_beacon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_beacon_lbl)


func show_idle(is_ward_stage: bool, sim: CharterSim) -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = tr("LC_PREVIEW_HEADER")
	_subtitle_lbl.text = (
		tr("LC_PREVIEW_IDLE_WARD") if is_ward_stage else tr("LC_PREVIEW_IDLE_FRONTIER")
	)
	var eval_res: Dictionary = sim.evaluate_current_ward()
	var sy: Dictionary = eval_res["season_yield"]
	_body_lbl.text = (
		tr("LC_PREVIEW_YIELD_FMT")
		% [
			int(sy["crowns"]),
			int(sy["oil"]),
			int(sy["gear"]),
			int(sy["provisions"]),
			int(sy["antidotes"]),
		]
	)
	_links_lbl.text = ""
	_update_beacon_footer(sim)


func show_ward_preview(prev: Dictionary, sim: CharterSim) -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = tr("LC_PREVIEW_HEADER")
	var kind: int = int(prev.get("kind", CharterTypes.BuildingKind.NONE))
	var bkey: String = "LC_BLDG_" + CharterTypes.building_to_string(kind)
	var pos: Vector2i = prev.get("pos", Vector2i.ZERO) as Vector2i
	_subtitle_lbl.text = "%s (%d, %d)" % [tr(bkey), pos.x, pos.y]

	if not bool(prev.get("ok", false)):
		var err_key: String = "LC_" + str(prev.get("error_key", "ERR_WRONG_PHASE"))
		_body_lbl.text = tr(err_key)
		_links_lbl.add_theme_color_override("font_color", Color(0.88, 0.36, 0.36))
		_links_lbl.text = tr("LC_TIP_" + CharterTypes.building_to_string(kind))
		_update_beacon_footer(sim)
		return

	var lines: PackedStringArray = PackedStringArray()
	var cost: Dictionary = prev["cost"]
	lines.append(tr("LC_PREVIEW_COST_FMT") % [int(cost["crowns"]), int(cost["timber"])])

	var ya: Dictionary = prev["season_yield_after"]
	(
		lines
		. append(
			(
				tr("LC_PREVIEW_YIELD_FMT")
				% [
					int(ya["crowns"]),
					int(ya["oil"]),
					int(ya["gear"]),
					int(ya["provisions"]),
					int(ya["antidotes"]),
				]
			)
		)
	)
	var mb: int = int(prev["before_resources"]["morale"])
	var ma: int = int(prev["after_resources"]["morale"])
	var md: int = int(prev["morale_delta"])
	var md_str: String = "+%d" % [md] if md >= 0 else "%d" % [md]
	lines.append(tr("LC_PREVIEW_MORALE_FMT") % [mb, ma, md_str])
	if int(prev["grit_delta"]) > 0:
		lines.append(tr("LC_PREVIEW_GRIT_FMT") % [6])
	var body_joined: String = "\n".join(lines)
	_body_lbl.text = body_joined

	var link_lines: PackedStringArray = PackedStringArray()
	var has_soot: bool = false
	for item: Variant in prev.get("new_links", []):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var lkind: String = str((item as Dictionary).get("kind", ""))
		if lkind == "soot_penalty":
			has_soot = true
		link_lines.append(tr("LC_LINK_" + lkind.to_upper()))
	if link_lines.is_empty():
		link_lines.append(tr("LC_TIP_" + CharterTypes.building_to_string(kind)))
	var lcol: Color = Color(0.92, 0.36, 0.36) if has_soot else Color(0.471, 0.702, 0.498)
	_links_lbl.add_theme_color_override("font_color", lcol)
	var links_joined: String = "\n".join(link_lines)
	_links_lbl.text = links_joined
	_update_beacon_footer(sim)


func show_frontier_preview(prev: Dictionary, node_id: String, sim: CharterSim) -> void:
	if _title_lbl == null:
		return
	_title_lbl.text = tr("LC_PREVIEW_HEADER")
	var ncfg: Dictionary = sim.config.get("frontier", {}).get("nodes", {}).get(node_id, {})
	_subtitle_lbl.text = tr(str(ncfg.get("name_key", node_id)))

	var hop: Dictionary = prev.get("hop_cost", {"oil": 1, "provisions": 1})
	var lines: PackedStringArray = PackedStringArray()
	lines.append(tr("LC_PREVIEW_HOP_FMT") % [int(hop["oil"]), int(hop["provisions"])])

	if not bool(prev.get("ok", false)):
		var err_k: String = "LC_" + str(prev.get("error_key", "ERR_NODE_NOT_ADJACENT"))
		var err_body: String = "\n".join(lines)
		_body_lbl.text = err_body
		_links_lbl.add_theme_color_override("font_color", Color(0.92, 0.38, 0.38))
		_links_lbl.text = tr(err_k)
		_update_beacon_footer(sim)
		return

	lines.append(
		(
			tr("LC_PREVIEW_FATIGUE_FMT")
			% [int(prev["fatigue_before"]), int(prev["fatigue_after"]), int(prev["max_grit"])]
		)
	)
	var before: Dictionary = prev["before"]
	var after: Dictionary = prev["after"]
	for rk: String in ["crowns", "timber", "oil", "provisions", "gear", "antidotes", "morale"]:
		var bval: int = int(before.get(rk, 0))
		var aval: int = int(after.get(rk, 0))
		if bval != aval:
			var rlbl: String = tr(_res_key_to_i18n(rk))
			lines.append("%s: %d -> %d" % [rlbl, bval, aval])
	var frontier_body: String = "\n".join(lines)
	_body_lbl.text = frontier_body

	var notes: PackedStringArray = PackedStringArray()
	if bool(prev.get("antidote_used", false)):
		notes.append(tr("LC_PREVIEW_ANTIDOTE_USED"))
	if bool(prev.get("will_light_shrine", false)):
		notes.append(tr("LC_PREVIEW_SHRINE_CLEAR"))
	if node_id == "N5":
		notes.append(tr("LC_PREVIEW_BEACON_REQ"))
	_links_lbl.add_theme_color_override("font_color", Color(0.471, 0.702, 0.498))
	var notes_joined: String = "\n".join(notes)
	_links_lbl.text = notes_joined
	_update_beacon_footer(sim)


func _update_beacon_footer(sim: CharterSim) -> void:
	var bprev: Dictionary = sim.preview_beacon()
	if bool(bprev["ok"]):
		_beacon_lbl.add_theme_color_override("font_color", Color(0.471, 0.702, 0.498))
		_beacon_lbl.text = tr("LC_PREVIEW_BEACON_READY")
		return
	_beacon_lbl.add_theme_color_override("font_color", Color(0.949, 0.663, 0.231))
	var r: Dictionary = sim.state.resources
	_beacon_lbl.text = (
		"%s\n%s %d/8 | %s %d/3 | %s %d/2 | %s %d/3"
		% [
			tr("LC_PREVIEW_BEACON_REQ"),
			tr("LC_RES_TIMBER"),
			int(r["timber"]),
			tr("LC_RES_OIL"),
			int(r["oil"]),
			tr("LC_RES_GEAR"),
			int(r["gear"]),
			tr("LC_RES_MORALE"),
			int(r["morale"]),
		]
	)


static func _res_key_to_i18n(rk: String) -> String:
	match rk:
		"crowns":
			return "LC_RES_CROWNS"
		"timber":
			return "LC_RES_TIMBER"
		"oil":
			return "LC_RES_OIL"
		"provisions":
			return "LC_RES_PROV"
		"gear":
			return "LC_RES_GEAR"
		"antidotes":
			return "LC_RES_ANTIDOTE"
		"morale":
			return "LC_RES_MORALE"
		_:
			return "LC_RES_CROWNS"
