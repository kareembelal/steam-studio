class_name BlueprintPane
extends Control
## 1978 Swiss-print Prussian-blue Cutaway Floorplan (R1-R5 + STREET GATE).
## Renders ONLY grounded 1978 telemetry (power blackout 11:10-11:25, phone ring
## 11:14-11:17, safe weight pings, static 11:30 inspection markers) + player theory pins.

signal marker_clicked(evidence_id: String)
signal room_clicked(room_id: String)
signal suspect_clicked(suspect_id: String)

const COL_BG: Color = Color("#1B365D")
const COL_DEEP: Color = Color("#132642")
const COL_GRID: Color = Color("#284B7A")
const COL_PAPER: Color = Color("#F2ECE1")
const COL_MANILA: Color = Color("#E4D8C1")
const COL_INK: Color = Color("#1D1F21")
const COL_RED: Color = Color("#C9302C")
const COL_BRASS: Color = Color("#C59B38")
const COL_GREEN: Color = Color("#2E7D5B")
const COL_OUTAGE: Color = Color("#4A5568")

var _sim: DocketSim = null
var _case: DocketCase = null
var _font_ui: Font = null
var _font_mono: Font = null

var _textures: Dictionary = {}
var _room_rects: Dictionary = {}
var _marker_rects: Dictionary = {}
var _pawn_visual_pos: Dictionary = {}
var _pawn_hit_rects: Dictionary = {}
var _highlighted_room: String = ""
var _selected_hypo_suspect: String = ""
var _pulse_time: float = 0.0
var _recon_override: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	_font_ui = I18nFontManager.load_studio_font()
	_font_mono = I18nFontManager.load_mono_font()
	_load_textures()


func bind_sim(sim: DocketSim) -> void:
	_sim = sim
	_case = sim.case_data
	_pawn_visual_pos.clear()
	_recompute_layout()
	queue_redraw()


func set_highlighted_room(room_id: String) -> void:
	_highlighted_room = room_id
	queue_redraw()


func set_selected_hypo_suspect(suspect_id: String) -> void:
	_selected_hypo_suspect = suspect_id
	queue_redraw()


func set_reconstruction_override(override_data: Dictionary) -> void:
	_recon_override = override_data.duplicate(true)
	queue_redraw()


func clear_reconstruction_override() -> void:
	_recon_override.clear()
	queue_redraw()


func get_evidence_anchor_global(ev_id: String) -> Vector2:
	_recompute_layout()
	if _marker_rects.has(ev_id):
		var mr: Rect2 = _marker_rects[ev_id] as Rect2
		return global_position + mr.get_center()
	if _case != null and _case.evidence_by_id.has(ev_id):
		var ev: Dictionary = _case.get_evidence(ev_id)
		var rid: String = str(ev.get("room_id", "R2"))
		if _room_rects.has(rid):
			var rr: Rect2 = _room_rects[rid] as Rect2
			return global_position + rr.get_center()
	return global_position + size * 0.5


func _process(delta: float) -> void:
	_pulse_time += delta
	if _sim == null or _case == null:
		return
	_recompute_layout()
	var moved: bool = false
	var target_min: int = _get_display_minute()
	for s_idx: int in range(_case.suspects.size()):
		var sus: Dictionary = _case.suspects[s_idx]
		var sid: String = str(sus.get("id", ""))
		var target_pos: Vector2 = _compute_pawn_target(sid, s_idx, target_min)
		if not _pawn_visual_pos.has(sid):
			_pawn_visual_pos[sid] = target_pos
			moved = true
		else:
			var cur: Vector2 = _pawn_visual_pos[sid] as Vector2
			if cur.distance_squared_to(target_pos) > 0.5:
				_pawn_visual_pos[sid] = cur.lerp(target_pos, minf(1.0, delta * 11.0))
				moved = true
	if (
		moved
		or _case.is_phone_active_at(target_min)
		or target_min == 15
		or not _recon_override.is_empty()
		or _selected_hypo_suspect != ""
	):
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var pos: Vector2 = mb.position
	# 1. Check 11:30 Crime Scene Inspection markers first
	for eid: Variant in _marker_rects.keys():
		var r: Rect2 = _marker_rects[eid] as Rect2
		if r.has_point(pos):
			marker_clicked.emit(str(eid))
			accept_event()
			return
	# 2. Check suspect pawns (unless currently placing a selected hypo pawn)
	if _selected_hypo_suspect == "":
		for sid: Variant in _pawn_hit_rects.keys():
			var pr: Rect2 = _pawn_hit_rects[sid] as Rect2
			if pr.has_point(pos):
				suspect_clicked.emit(str(sid))
				accept_event()
				return
	# 3. Check rooms (for placing theory pawn or focusing room)
	for rid: Variant in _room_rects.keys():
		var rr: Rect2 = _room_rects[rid] as Rect2
		if rr.has_point(pos):
			room_clicked.emit(str(rid))
			accept_event()
			return


func _draw() -> void:
	if _sim == null or _case == null:
		return
	_recompute_layout()
	var disp_min: int = _get_display_minute()
	_draw_drafting_table_bg()
	_draw_rooms(disp_min)
	_draw_vent_connection(disp_min)
	_draw_room_fixtures(disp_min)
	_draw_inspection_markers()
	_draw_logged_pawns(disp_min)
	_draw_hypo_pawns()
	_draw_footer_legend()


func _draw_drafting_table_bg() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COL_DEEP)
	# Subtle banker's-lamp warm drafting frame border
	var inner: Rect2 = Rect2(6.0, 6.0, size.x - 12.0, size.y - 12.0)
	draw_rect(inner, COL_BG)
	# Subtle dimetric blueprint floor motif tiled across floorplan center
	if _textures.has("tile_bp"):
		var tile: Texture2D = _textures["tile_bp"] as Texture2D
		var cols: int = int(ceil(size.x / 128.0)) + 1
		var rows: int = int(ceil(size.y / 64.0)) + 1
		for gy: int in range(rows):
			for gx: int in range(cols):
				var ox: float = float(gx * 128) + (64.0 if gy % 2 == 1 else 0.0) - 64.0
				var oy: float = float(gy * 64) - 16.0
				draw_texture(tile, Vector2(ox, oy), Color(1.0, 1.0, 1.0, 0.22))
	# Crisp CAD drafting grid lines
	var step: float = 32.0
	var x: float = 12.0
	while x < size.x - 12.0:
		draw_line(Vector2(x, 10.0), Vector2(x, size.y - 10.0), Color(COL_GRID, 0.28), 1.0)
		x += step
	var y: float = 12.0
	while y < size.y - 12.0:
		draw_line(Vector2(10.0, y), Vector2(size.x - 10.0, y), Color(COL_GRID, 0.28), 1.0)
		y += step
	# Warm banker's lamp amber corner wash
	draw_rect(
		Rect2(6.0, 6.0, size.x - 12.0, 30.0), Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, 0.09)
	)
	draw_rect(inner, COL_BRASS, false, 2.0)


func _draw_rooms(disp_min: int) -> void:
	var focus_room: String = str(_recon_override.get("focus_room", _highlighted_room))
	for room: Dictionary in _case.rooms:
		var rid: String = str(room.get("id", ""))
		if not _room_rects.has(rid):
			continue
		var r: Rect2 = _room_rects[rid] as Rect2
		var is_offsite: bool = bool(room.get("is_offsite", false))
		var powered: bool = _case.is_room_powered_at(rid, disp_min)
		var fill: Color = COL_BG
		if is_offsite:
			fill = Color("#2E3136")
		elif rid == "R4" and not powered:
			fill = Color("#132642").darkened(0.45)
		elif rid == "R4":
			fill = Color("#132642")
		else:
			fill = Color("#1B365D").lightened(0.05)

		draw_rect(r, fill)
		if rid == "R4" and _textures.has("tile_vault"):
			var vt: Texture2D = _textures["tile_vault"] as Texture2D
			draw_texture_rect(vt, r.grow(-8.0), false, Color(1.0, 1.0, 1.0, 0.28))

		# Architectural double blueprint wall border
		var border_col: Color = COL_PAPER
		var bw: float = 2.2
		if rid == "R4" and not powered:
			border_col = COL_RED
			bw = 3.0
		elif rid == focus_room:
			border_col = COL_BRASS
			bw = 3.2
		elif is_offsite:
			border_col = COL_MANILA
		draw_rect(r, border_col, false, bw)
		draw_rect(r.grow(-4.0), Color(border_col, 0.28), false, 1.0)

		# Room title header bar
		var hdr: Rect2 = Rect2(r.position.x + 2.0, r.position.y + 2.0, r.size.x - 4.0, 24.0)
		var hdr_bg: Color = (
			Color(COL_RED, 0.85) if (rid == "R4" and not powered) else Color(COL_DEEP, 0.88)
		)
		draw_rect(hdr, hdr_bg)
		draw_string(
			_font_mono,
			Vector2(hdr.position.x + 8.0, hdr.position.y + 17.0),
			tr(str(room.get("name_key", rid))),
			HORIZONTAL_ALIGNMENT_LEFT,
			hdr.size.x - 14.0,
			14,
			COL_PAPER
		)

		# Fixture subtitle
		draw_string(
			_font_ui,
			Vector2(r.position.x + 8.0, r.position.y + 42.0),
			tr(str(room.get("fixture_key", ""))),
			HORIZONTAL_ALIGNMENT_LEFT,
			r.size.x - 16.0,
			13,
			Color(COL_MANILA, 0.86)
		)

		_draw_room_telemetry_badges(rid, r, disp_min, powered)


func _draw_room_telemetry_badges(rid: String, r: Rect2, disp_min: int, powered: bool) -> void:
	var y_bot: float = r.position.y + r.size.y - 10.0
	if rid == "R4":
		var pwr_txt: String = tr("RD_BP_POWER_ON") if powered else tr("RD_BP_POWER_OFF")
		var pwr_col: Color = COL_GREEN if powered else COL_RED
		_draw_pill(Vector2(r.position.x + 8.0, y_bot - 46.0), r.size.x - 16.0, pwr_txt, pwr_col)

		var safe_state: String = _case.get_safe_status_at(disp_min)
		var safe_key: String = "RD_BP_SAFE_STANDBY"
		var safe_col: Color = COL_OUTAGE
		if safe_state == "PRESENT_420G":
			safe_key = "RD_BP_SAFE_420G"
			safe_col = COL_GREEN
		elif safe_state == "ALARM_OFF_B4":
			safe_key = "RD_BP_SAFE_ALARMOFF"
			safe_col = COL_BRASS
		elif safe_state == "EMPTY_0G":
			safe_key = "RD_BP_SAFE_EMPTY"
			safe_col = COL_RED
		_draw_pill(
			Vector2(r.position.x + 8.0, y_bot - 22.0), r.size.x - 16.0, tr(safe_key), safe_col
		)

		_draw_pill(
			Vector2(r.position.x + 8.0, r.position.y + 52.0),
			r.size.x - 16.0,
			tr("RD_BP_REED_SEALED"),
			COL_GREEN
		)
	elif rid == "R2" and _case.is_phone_active_at(disp_min):
		var alpha: float = 0.70 + 0.30 * sin(_pulse_time * 7.0)
		_draw_pill(
			Vector2(r.position.x + 8.0, y_bot - 22.0),
			r.size.x - 16.0,
			tr("RD_BP_PHONE_CALL"),
			Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, alpha)
		)
	elif rid == "R1" and disp_min == 15:
		var a2: float = 0.72 + 0.28 * sin(_pulse_time * 8.0)
		_draw_pill(
			Vector2(r.position.x + 8.0, y_bot - 22.0),
			r.size.x - 16.0,
			tr("RD_BP_ANOMALY_1115"),
			Color(COL_RED.r, COL_RED.g, COL_RED.b, a2)
		)


func _draw_pill(pos: Vector2, width: float, text: String, col: Color) -> void:
	var pill_rect: Rect2 = Rect2(pos.x, pos.y, width, 20.0)
	draw_rect(pill_rect, Color(col.r, col.g, col.b, 0.26))
	draw_rect(pill_rect, col, false, 1.5)
	draw_string(
		_font_mono,
		Vector2(pos.x + 6.0, pos.y + 15.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		width - 10.0,
		12,
		COL_PAPER
	)


func _draw_vent_connection(disp_min: int) -> void:
	if not _room_rects.has("R3") or not _room_rects.has("R4"):
		return
	var r3: Rect2 = _room_rects["R3"] as Rect2
	var r4: Rect2 = _room_rects["R4"] as Rect2
	var vx: float = r3.position.x + r3.size.x * 0.5
	var vy_top: float = r3.position.y + r3.size.y - 6.0
	var vy_bot: float = r4.position.y + 6.0
	var vent_rect: Rect2 = Rect2(vx - 20.0, vy_top - 8.0, 40.0, (vy_bot - vy_top) + 16.0)
	var recon_vent: bool = bool(_recon_override.get("highlight_vent", false))
	draw_rect(vent_rect, COL_RED if recon_vent else COL_DEEP)
	draw_rect(vent_rect, COL_BRASS, false, 2.0)
	if _textures.has("vent"):
		var vtex: Texture2D = _textures["vent"] as Texture2D
		draw_texture_rect(vtex, Rect2(vx - 16.0, (vy_top + vy_bot) * 0.5 - 16.0, 32.0, 32.0), false)
	# Also draw doorway notches between R1-R2, R2-R3, R2-R5, R2-R4 (sealed)
	if _room_rects.has("R1") and _room_rects.has("R2"):
		var r1: Rect2 = _room_rects["R1"] as Rect2
		var dy: float = r1.position.y + r1.size.y * 0.52
		draw_line(
			Vector2(r1.end.x - 3.0, dy - 14.0), Vector2(r1.end.x + 11.0, dy - 14.0), COL_MANILA, 2.0
		)
		draw_line(
			Vector2(r1.end.x - 3.0, dy + 14.0), Vector2(r1.end.x + 11.0, dy + 14.0), COL_MANILA, 2.0
		)
	if _room_rects.has("R2") and _room_rects.has("R4"):
		var r2: Rect2 = _room_rects["R2"] as Rect2
		var lock_col: Color = COL_GREEN if disp_min >= 0 else COL_PAPER
		draw_line(
			Vector2(r2.end.x - 2.0, r4.position.y + 24.0),
			Vector2(r4.position.x + 2.0, r4.position.y + 24.0),
			lock_col,
			4.0
		)


func _draw_room_fixtures(disp_min: int) -> void:
	var fixture_map: Dictionary = {
		"R1": "tape",
		"R2": "phone",
		"R4": "safe",
		"R5": "breaker",
	}
	for rid: Variant in fixture_map.keys():
		var r_key: String = str(rid)
		var tex_key: String = str(fixture_map[r_key])
		if not _room_rects.has(r_key) or not _textures.has(tex_key):
			continue
		var r: Rect2 = _room_rects[r_key] as Rect2
		var tex: Texture2D = _textures[tex_key] as Texture2D
		var icon_sz: Vector2 = Vector2(54.0, 42.0) if tex_key != "phone" else Vector2(36.0, 36.0)
		var y_off: float = 76.0 if r_key == "R4" else 44.0
		var pos: Vector2 = Vector2(r.end.x - icon_sz.x - 10.0, r.position.y + y_off)
		var tint: Color = Color.WHITE
		if r_key == "R4" and not _case.is_room_powered_at("R4", disp_min):
			tint = Color(0.55, 0.62, 0.72, 0.9)
		draw_texture_rect(tex, Rect2(pos, icon_sz), false, tint)


func _draw_inspection_markers() -> void:
	for eid: Variant in _marker_rects.keys():
		var key: String = str(eid)
		var mr: Rect2 = _marker_rects[key] as Rect2
		var is_inspected: bool = _sim.inspected_ids.has(key)
		var bg: Color = COL_BRASS if is_inspected else COL_RED
		draw_rect(mr, Color(COL_DEEP, 0.94))
		draw_rect(mr, bg, false, 2.2)
		if _textures.has("loupe"):
			draw_texture_rect(
				_textures["loupe"] as Texture2D,
				Rect2(mr.position + Vector2(3.0, 3.0), Vector2(22.0, 22.0)),
				false
			)
		draw_string(
			_font_mono,
			Vector2(mr.position.x + 27.0, mr.position.y + 18.0),
			key,
			HORIZONTAL_ALIGNMENT_LEFT,
			mr.size.x - 30.0,
			12,
			COL_PAPER
		)


func _draw_logged_pawns(disp_min: int) -> void:
	_pawn_hit_rects.clear()
	for s_idx: int in range(_case.suspects.size()):
		var sus: Dictionary = _case.suspects[s_idx]
		var sid: String = str(sus.get("id", ""))
		var pos: Vector2 = (
			_pawn_visual_pos.get(sid, _compute_pawn_target(sid, s_idx, disp_min)) as Vector2
		)
		var is_selected: bool = sid == _selected_hypo_suspect
		var hit: Rect2 = Rect2(pos - Vector2(24.0, 26.0), Vector2(48.0, 56.0))
		_pawn_hit_rects[sid] = hit

		if is_selected:
			draw_circle(pos, 25.0, Color(COL_BRASS.r, COL_BRASS.g, COL_BRASS.b, 0.32))
			draw_arc(pos, 25.0, 0.0, TAU, 24, COL_BRASS, 2.4)

		var tex: Texture2D = _textures.get("pawn_" + sid.to_lower(), null) as Texture2D
		if tex != null:
			draw_texture_rect(tex, Rect2(pos - Vector2(22.0, 24.0), Vector2(44.0, 44.0)), false)
		else:
			draw_circle(pos, 16.0, Color(str(sus.get("color_hex", "#C59B38"))))

		# Crisp Swiss-print nameplate pill below pawn
		var tag_w: float = 64.0
		var tag_rect: Rect2 = Rect2(pos.x - tag_w * 0.5, pos.y + 18.0, tag_w, 16.0)
		draw_rect(tag_rect, Color(COL_INK, 0.92))
		draw_rect(tag_rect, Color(str(sus.get("color_hex", "#F2ECE1"))), false, 1.5)
		draw_string(
			_font_mono,
			Vector2(tag_rect.position.x + 3.0, tag_rect.position.y + 12.0),
			sid.substr(0, 6),
			HORIZONTAL_ALIGNMENT_CENTER,
			tag_w - 6.0,
			11,
			COL_PAPER
		)


func _draw_hypo_pawns() -> void:
	for sid_var: Variant in _sim.player_hypothetical_pins.keys():
		var sid: String = str(sid_var)
		var info: Dictionary = _sim.player_hypothetical_pins[sid] as Dictionary
		var rid: String = str(info.get("room_id", ""))
		if not _room_rects.has(rid):
			continue
		var r: Rect2 = _room_rects[rid] as Rect2
		var hp: Vector2 = Vector2(r.position.x + r.size.x * 0.76, r.position.y + r.size.y * 0.56)
		var sus: Dictionary = _case.suspects_by_id.get(sid, {}) as Dictionary
		var col: Color = Color(str(sus.get("color_hex", "#C59B38")))
		# Dashed circle outline distinguishing hypothesis from logged pawn!
		for seg: int in range(12):
			var a0: float = (float(seg) / 12.0) * TAU
			var a1: float = a0 + (TAU / 24.0)
			draw_arc(hp, 20.0, a0, a1, 6, col, 2.5)
		var tex: Texture2D = _textures.get("pawn_" + sid.to_lower(), null) as Texture2D
		if tex != null:
			draw_texture_rect(
				tex,
				Rect2(hp - Vector2(16.0, 18.0), Vector2(32.0, 32.0)),
				false,
				Color(1.0, 1.0, 1.0, 0.62)
			)
		draw_string(
			_font_mono,
			Vector2(hp.x - 24.0, hp.y + 24.0),
			tr("RD_BP_HYPO_TAG"),
			HORIZONTAL_ALIGNMENT_CENTER,
			48.0,
			11,
			COL_BRASS
		)


func _draw_footer_legend() -> void:
	var bar: Rect2 = Rect2(10.0, size.y - 26.0, size.x - 20.0, 20.0)
	draw_rect(bar, Color(COL_INK, 0.85))
	var msg: String = tr("RD_BP_LEGEND")
	if _selected_hypo_suspect != "":
		msg = tr("RD_BP_HYPO_SELECTED_FMT") % [_selected_hypo_suspect]
	draw_string(
		_font_mono,
		Vector2(bar.position.x + 8.0, bar.position.y + 15.0),
		msg,
		HORIZONTAL_ALIGNMENT_LEFT,
		bar.size.x - 16.0,
		12,
		COL_BRASS if _selected_hypo_suspect != "" else COL_MANILA
	)


func _get_display_minute() -> int:
	if _recon_override.has("minute"):
		return int(_recon_override["minute"])
	return _sim.current_minute


func _compute_pawn_target(sid: String, s_idx: int, disp_min: int) -> Vector2:
	var rid: String = _case.get_suspect_room_at(sid, disp_min)
	if _recon_override.has("pawn_rooms"):
		var pr: Dictionary = _recon_override["pawn_rooms"] as Dictionary
		if pr.has(sid):
			rid = str(pr[sid])
	if not _room_rects.has(rid):
		return size * 0.5
	var r: Rect2 = _room_rects[rid] as Rect2
	var ox: float = 0.22 + float(s_idx % 2) * 0.34
	var oy: float = 0.45 + float(s_idx / 2) * 0.25
	return Vector2(r.position.x + r.size.x * ox, r.position.y + r.size.y * oy)


func _recompute_layout() -> void:
	_room_rects.clear()
	_marker_rects.clear()
	var pad_x: float = 16.0
	var pad_top: float = 16.0
	var pad_bot: float = 34.0
	var gap: float = 14.0
	var avail_w: float = maxf(240.0, size.x - pad_x * 2.0 - gap * 2.0)
	var avail_h: float = maxf(200.0, size.y - pad_top - pad_bot - gap)

	var col_w0: float = avail_w * 0.30
	var col_w1: float = avail_w * 0.36
	var col_w2: float = avail_w * 0.34
	var row_h: float = avail_h * 0.50

	var x0: float = pad_x
	var x1: float = x0 + col_w0 + gap
	var x2: float = x1 + col_w1 + gap
	var y0: float = pad_top
	var y1: float = y0 + row_h + gap

	_room_rects["R1"] = Rect2(x0, y0, col_w0, row_h)
	_room_rects["R2"] = Rect2(x1, y0, col_w1, row_h)
	_room_rects["R3"] = Rect2(x2, y0, col_w2, row_h)
	_room_rects["STREET"] = Rect2(x0, y1, col_w0, row_h)
	_room_rects["R5"] = Rect2(x1, y1, col_w1, row_h)
	_room_rects["R4"] = Rect2(x2, y1, col_w2, row_h)

	# Static 11:30 inspection clickable badges (BP-R3R4 on R3-R4 vent wall, BP-R1 on R1 recorder)
	var r3: Rect2 = _room_rects["R3"] as Rect2
	var r4: Rect2 = _room_rects["R4"] as Rect2
	var r1: Rect2 = _room_rects["R1"] as Rect2
	_marker_rects["BP-R3R4"] = Rect2(
		r3.position.x + r3.size.x * 0.5 + 24.0, (r3.end.y + r4.position.y) * 0.5 - 14.0, 96.0, 28.0
	)
	_marker_rects["BP-R1"] = Rect2(r1.end.x - 94.0, r1.position.y + 88.0, 84.0, 28.0)


func _load_textures() -> void:
	var paths: Dictionary = {
		"tile_bp": "res://assets/sprites/tile_blueprint_floor.png",
		"tile_vault": "res://assets/sprites/tile_vault_floor.png",
		"safe": "res://assets/sprites/prop_vault_safe.png",
		"breaker": "res://assets/sprites/prop_breaker_panel.png",
		"tape": "res://assets/sprites/prop_tape_recorder.png",
		"vent": "res://assets/sprites/prop_vent_hatch.png",
		"phone": "res://assets/sprites/icon_phone_ring.png",
		"loupe": "res://assets/sprites/icon_magnifier.png",
		"pawn_kramer": "res://assets/sprites/pawn_kramer.png",
		"pawn_sato": "res://assets/sprites/pawn_sato.png",
		"pawn_vance": "res://assets/sprites/pawn_vance.png",
		"pawn_brenner": "res://assets/sprites/pawn_brenner.png",
	}
	for k: Variant in paths.keys():
		var p: String = str(paths[k])
		if ResourceLoader.exists(p):
			_textures[str(k)] = ResourceLoader.load(p) as Texture2D
