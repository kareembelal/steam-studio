class_name BrineworksMain
extends Node2D
## Root gameplay scene controller connecting pure BrineSim, WorldView, IsoCamera, HUD & Audio.

const FIXED_DT: float = 0.1  # 10 simulation ticks/sec at 1x speed

var sim: BrineSim = BrineSim.new(42019)
var settings: AppSettings = AppSettings.new()
var telemetry: TelemetryLogger = TelemetryLogger.new()

var world_view: WorldView = null
var iso_camera: IsoCamera = null
var hud: HudController = null

var _sfx_players: Dictionary = {}
var _sim_speed: int = 1
var _tick_accum: float = 0.0
var _active_tool: String = "INSPECT"
var _heatmap_on: bool = false
var _tide_on: bool = true
var _recipes_on: bool = false
var _paused_modal_open: bool = false
var _end_modal_shown: bool = false
var _last_saved_cycle: int = 1

# Drag-Relocate & Pipe-Drag interactive state (supports BOTH drag AND click-start/click-end!)
var _pipe_dragging: bool = false
var _pipe_points: Array[Vector2i] = []
var _reloc_dragging_box: bool = false
var _reloc_has_box: bool = false
var _reloc_click_corner1: bool = false
var _reloc_p0: Vector2i = Vector2i(-1, -1)
var _reloc_p1: Vector2i = Vector2i(-1, -1)
var _hovered_cell: Vector2i = Vector2i(-1, -1)


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	settings.load_from_disk()
	settings.apply_runtime(get_window())
	telemetry.start_session("brineworks", "T-01", 1, "live")

	_setup_audio()
	_setup_scene_nodes()
	_connect_hud_signals()

	# Load atomic save if present and still active, else load Tidegate Shoal
	var loaded: bool = SaveManager.load_into_sim(sim, 0)
	if not loaded or sim.state.outcome != BrineTypes.Outcome.PLAYING:
		sim.load_default_island()

	world_view.set_sim(sim)
	iso_camera.center_on_grid(sim.state.grid_size)
	hud.set_skip_hints(settings.skip_hints)
	hud.set_overlay_highlights(_heatmap_on, _tide_on, _recipes_on)
	hud.update_from_sim(sim)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_and_flush_telemetry("QUIT")
		get_tree().quit()


func _process(delta: float) -> void:
	telemetry.record_frame_delta(delta)
	if _paused_modal_open or _end_modal_shown or _sim_speed <= 0:
		return
	if sim.state.outcome != BrineTypes.Outcome.PLAYING:
		_handle_end_state()
		return

	_tick_accum += delta * float(_sim_speed)
	var steps_done: int = 0
	while _tick_accum >= FIXED_DT and steps_done < 4:
		_tick_accum -= FIXED_DT
		steps_done += 1
		var events: Array[Dictionary] = sim.step_tick()
		_handle_sim_events(events)
		if sim.state.outcome != BrineTypes.Outcome.PLAYING:
			break

	if steps_done > 0:
		world_view.sync_from_sim()
		hud.update_from_sim(sim, _current_tool_prompt())
		if sim.state.in_bounds(_hovered_cell):
			hud.recipe_card.show_tile_inspection(sim, _hovered_cell)
		if sim.state.cycle != _last_saved_cycle:
			_last_saved_cycle = sim.state.cycle
			SaveManager.save_sim(sim, 0)
		if sim.state.outcome != BrineTypes.Outcome.PLAYING:
			_handle_end_state()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			_handle_key(ke)
			return

	if event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if jb.pressed:
			_handle_joy_action(DeckInputMap.action_for_joy_button(jb.button_index))
			return

	if _paused_modal_open or _end_modal_shown:
		return

	if iso_camera.handle_pan_zoom_input(event):
		return

	if event is InputEventMouseMotion:
		_on_mouse_motion()
	elif event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)


func _handle_key(ke: InputEventKey) -> void:
	if ke.keycode == KEY_ESCAPE:
		_on_escape_pressed()
		return
	if _paused_modal_open or _end_modal_shown:
		return
	match ke.keycode:
		KEY_SPACE:
			_on_speed_selected(1 if _sim_speed == 0 else 0)
		KEY_Z:
			_on_undo_requested()
		KEY_H:
			_on_heatmap_toggled()
		KEY_T:
			_on_tide_toggled()
		KEY_R:
			_on_recipes_toggled()
		KEY_EQUAL, KEY_KP_ADD:
			iso_camera.adjust_zoom(IsoCamera.ZOOM_STEP)
		KEY_MINUS, KEY_KP_SUBTRACT:
			iso_camera.adjust_zoom(-IsoCamera.ZOOM_STEP)
		_:
			var mapped: String = DeckInputMap.tool_for_keycode(ke.keycode)
			if mapped != "":
				_on_tool_selected(mapped)


func _handle_joy_action(act: String) -> void:
	match act:
		"TOOL_PREV":
			_on_tool_selected(DeckInputMap.cycle_tool(_active_tool, -1))
		"TOOL_NEXT":
			_on_tool_selected(DeckInputMap.cycle_tool(_active_tool, 1))
		"TOGGLE_HEATMAP":
			_on_heatmap_toggled()
		"TOGGLE_TIDE":
			_on_tide_toggled()
		"TOGGLE_RECIPES":
			_on_recipes_toggled()
		"UNDO":
			_on_undo_requested()
		"TOGGLE_PAUSE":
			_on_escape_pressed()
		"DECK_ACT":
			if sim.state.in_bounds(_hovered_cell):
				_apply_click_on_cell(_hovered_cell)


func _on_mouse_motion() -> void:
	var wp: Vector2 = world_view.get_local_mouse_position()
	var cell: Vector2i = WorldView.world_to_grid(wp)
	if cell == _hovered_cell:
		return
	_hovered_cell = cell
	world_view.build_ghost_preview.hovered_cell = cell
	if _pipe_dragging and sim.state.in_bounds(cell):
		if not _pipe_points.has(cell):
			_pipe_points.append(cell)
		world_view.build_ghost_preview.pipe_drag_points = _pipe_points
	world_view.build_ghost_preview.queue_redraw()
	if sim.state.in_bounds(cell):
		hud.recipe_card.show_tile_inspection(sim, cell)


func _on_mouse_button(mb: InputEventMouseButton) -> void:
	var wp: Vector2 = world_view.get_local_mouse_position()
	var cell: Vector2i = WorldView.world_to_grid(wp)
	_hovered_cell = cell
	world_view.build_ghost_preview.hovered_cell = cell

	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		_clear_relocate_state()
		_pipe_dragging = false
		_pipe_points.clear()
		world_view.build_ghost_preview.pipe_drag_points = []
		_on_tool_selected("INSPECT")
		return

	if mb.button_index != MOUSE_BUTTON_LEFT:
		return

	if _active_tool == "PIPE":
		if mb.pressed:
			_pipe_dragging = true
			_pipe_points.clear()
			if sim.state.in_bounds(cell):
				_pipe_points.append(cell)
			world_view.build_ghost_preview.pipe_drag_points = _pipe_points
		else:
			if _pipe_dragging and not _pipe_points.is_empty():
				_commit_pipe_points()
			_pipe_dragging = false
			_pipe_points.clear()
			world_view.build_ghost_preview.pipe_drag_points = []
		world_view.build_ghost_preview.queue_redraw()
		return

	if _active_tool == "RELOCATE":
		_handle_relocate_mouse(mb.pressed, cell)
		return

	if mb.pressed and sim.state.in_bounds(cell):
		_apply_click_on_cell(cell)


func _handle_relocate_mouse(pressed: bool, cell: Vector2i) -> void:
	if not sim.state.in_bounds(cell):
		return
	# Mode A: Destination click once a selection box exists
	if _reloc_has_box:
		if pressed:
			var lo: Vector2i = Vector2i(
				mini(_reloc_p0.x, _reloc_p1.x), mini(_reloc_p0.y, _reloc_p1.y)
			)
			var hi: Vector2i = Vector2i(
				maxi(_reloc_p0.x, _reloc_p1.x), maxi(_reloc_p0.y, _reloc_p1.y)
			)
			var delta: Vector2i = cell - lo
			var res: Dictionary = (
				sim
				. apply_command(
					{
						"type": "DRAG_RELOCATE_DISTRICT",
						"x0": lo.x,
						"y0": lo.y,
						"x1": hi.x,
						"y1": hi.y,
						"dx": delta.x,
						"dy": delta.y,
					}
				)
			)
			if bool(res["ok"]):
				telemetry.record_action("relocate", {"dx": delta.x, "dy": delta.y})
				_play_sfx("stamp")
				hud.show_status_message(tr("BW_STATUS_RELOCATED"))
				_clear_relocate_state()
				world_view.sync_from_sim()
				hud.update_from_sim(sim, _current_tool_prompt())
			else:
				_play_sfx("alarm")
				hud.show_status_message(tr(str(res["error_key"])))
		return

	# Mode B: Supports BOTH click-drag AND click-start/click-end (Steam Deck / Trackpad friendly!)
	if pressed:
		if _reloc_click_corner1:
			_reloc_p1 = cell
			_reloc_click_corner1 = false
			_finalize_relocate_box()
		else:
			_reloc_p0 = cell
			_reloc_p1 = cell
			_reloc_dragging_box = true
			world_view.build_ghost_preview.reloc_p0 = _reloc_p0
			world_view.build_ghost_preview.reloc_selecting_corner2 = true
			world_view.build_ghost_preview.queue_redraw()
	else:
		if _reloc_dragging_box:
			_reloc_dragging_box = false
			if cell != _reloc_p0:
				_reloc_p1 = cell
				_finalize_relocate_box()
			else:
				# Single click started corner 1 -> wait for corner 2 click!
				_reloc_click_corner1 = true
				world_view.build_ghost_preview.reloc_selecting_corner2 = true
				hud.update_from_sim(sim, tr("BW_DECK_BOX_HINT") % [_reloc_p0.x, _reloc_p0.y])


func _finalize_relocate_box() -> void:
	var prev: Dictionary = BrineCommands.preview_relocate(
		sim.state, _reloc_p0, _reloc_p1, Vector2i.ZERO
	)
	if int(prev["machine_count"]) == 0 and int(prev["pipe_count"]) == 0:
		_clear_relocate_state()
		hud.show_status_message(tr("BW_ERR_EMPTY_SEL"))
		_play_sfx("alarm")
		return
	_reloc_has_box = true
	world_view.build_ghost_preview.has_reloc_box = true
	world_view.build_ghost_preview.reloc_selecting_corner2 = false
	world_view.build_ghost_preview.reloc_p0 = _reloc_p0
	world_view.build_ghost_preview.reloc_p1 = _reloc_p1
	world_view.build_ghost_preview.queue_redraw()
	_play_sfx("click")
	hud.update_from_sim(sim, tr("BW_RELOCATE_STEP2") % [int(prev["machine_count"])])


func _apply_click_on_cell(cell: Vector2i) -> void:
	if _active_tool == "INSPECT":
		hud.recipe_card.show_tile_inspection(sim, cell)
		_play_sfx("click")
		return
	if _active_tool == "ERASE":
		var res: Dictionary = sim.apply_command(
			{"type": "REMOVE_RECT", "x0": cell.x, "y0": cell.y, "x1": cell.x, "y1": cell.y}
		)
		_after_cmd(res, "erase", "click")
		return
	if _active_tool == "BLUEPRINT":
		var res: Dictionary = sim.apply_command(
			{"type": "STAMP_BLUEPRINT", "x": cell.x, "y": cell.y}
		)
		_after_cmd(res, "blueprint", "stamp")
		return
	var kind: int = BrineTypes.kind_from_name(_active_tool)
	if kind >= 0:
		var res: Dictionary = sim.apply_command(
			{"type": "PLACE_MACHINE", "kind": kind, "x": cell.x, "y": cell.y}
		)
		_after_cmd(res, "place_" + _active_tool.to_lower(), "stamp")


func _commit_pipe_points() -> void:
	var pts: Array = []
	for p: Vector2i in _pipe_points:
		pts.append([p.x, p.y])
	var res: Dictionary = sim.apply_command({"type": "PLACE_PIPE_PATH", "points": pts})
	_after_cmd(res, "place_pipe", "click")


func _after_cmd(res: Dictionary, action_name: String, sfx_name: String) -> void:
	if bool(res.get("ok", false)):
		telemetry.record_action(action_name, {"cycle": sim.state.cycle})
		_play_sfx(sfx_name)
		world_view.sync_from_sim()
		hud.update_from_sim(sim, _current_tool_prompt())
		if sim.state.in_bounds(_hovered_cell):
			hud.recipe_card.show_tile_inspection(sim, _hovered_cell)
	else:
		_play_sfx("alarm")
		hud.show_status_message(tr(str(res.get("error_key", "BW_ERR_BLOCKED"))))


func _handle_sim_events(events: Array[Dictionary]) -> void:
	for ev: Dictionary in events:
		match str(ev.get("type", "")):
			"SEAGLASS_DELIVERED":
				_play_sfx("clink")
			"TIDE_STARTED", "TIDE_RECEDED":
				_play_sfx("tide")
			"SALT_BOOST_ON":
				_play_sfx("chime")
			"DOME_STARVED", "BITTERN_CORRODE":
				_play_sfx("alarm")


func _handle_end_state() -> void:
	if _end_modal_shown:
		return
	_end_modal_shown = true
	var is_win: bool = sim.state.outcome == BrineTypes.Outcome.WON
	_play_sfx("chime" if is_win else "alarm")
	var flush_res: Dictionary = _save_and_flush_telemetry("WIN" if is_win else "LOSS")
	var path_str: String = str(flush_res.get("path", ""))
	if is_win:
		hud.pause_modal.open_win(sim, path_str)
	else:
		hud.pause_modal.open_loss(sim, path_str)


func _on_tool_selected(tool_name: String) -> void:
	_active_tool = tool_name
	_clear_relocate_state()
	world_view.build_ghost_preview.active_tool = tool_name
	world_view.build_ghost_preview.queue_redraw()
	hud.set_active_tool(tool_name)
	hud.update_from_sim(sim, _current_tool_prompt())
	_play_sfx("click")


func _on_speed_selected(speed_mult: int) -> void:
	_sim_speed = clampi(speed_mult, 0, 2)
	hud.set_speed_highlight(_sim_speed)
	_play_sfx("click")


func _on_undo_requested() -> void:
	var res: Dictionary = sim.apply_command({"type": "UNDO"})
	if bool(res["ok"]):
		telemetry.record_action("undo")
		_clear_relocate_state()
		world_view.sync_from_sim()
		hud.update_from_sim(sim, _current_tool_prompt())
		_play_sfx("click")
	else:
		hud.show_status_message(tr("BW_ERR_NO_UNDO"))


func _on_heatmap_toggled() -> void:
	_heatmap_on = not _heatmap_on
	world_view.set_heatmap_enabled(_heatmap_on)
	hud.set_overlay_highlights(_heatmap_on, _tide_on, _recipes_on)
	_play_sfx("click")


func _on_tide_toggled() -> void:
	_tide_on = not _tide_on
	world_view.set_tide_overlay(_tide_on)
	hud.set_overlay_highlights(_heatmap_on, _tide_on, _recipes_on)
	_play_sfx("click")


func _on_recipes_toggled() -> void:
	_recipes_on = not _recipes_on
	hud.set_overlay_highlights(_heatmap_on, _tide_on, _recipes_on)
	_play_sfx("click")


func _on_escape_pressed() -> void:
	if _end_modal_shown:
		return
	if _recipes_on:
		_on_recipes_toggled()
		return
	if _reloc_has_box or _reloc_click_corner1:
		_clear_relocate_state()
		hud.update_from_sim(sim, _current_tool_prompt())
		return
	if _paused_modal_open:
		_paused_modal_open = false
		hud.pause_modal.visible = false
	else:
		_paused_modal_open = true
		hud.pause_modal.open_pause(settings, SaveManager.has_save("brineworks", 0))


func _clear_relocate_state() -> void:
	_reloc_dragging_box = false
	_reloc_has_box = false
	_reloc_click_corner1 = false
	if world_view != null and world_view.build_ghost_preview != null:
		world_view.build_ghost_preview.has_reloc_box = false
		world_view.build_ghost_preview.reloc_selecting_corner2 = false
		world_view.build_ghost_preview.queue_redraw()


func _current_tool_prompt() -> String:
	if _active_tool == "BLUEPRINT":
		return tr("BW_BP_PROMPT")
	if _active_tool == "RELOCATE":
		if _reloc_click_corner1:
			return tr("BW_DECK_BOX_HINT") % [_reloc_p0.x, _reloc_p0.y]
		if not _reloc_has_box:
			return tr("BW_RELOCATE_STEP1")
	return ""


func _save_and_flush_telemetry(outcome_label: String) -> Dictionary:
	SaveManager.save_sim(sim, 0)
	telemetry.set_outcome(outcome_label)
	return telemetry.flush_to_disk()


func _setup_scene_nodes() -> void:
	var bg_layer: CanvasLayer = CanvasLayer.new()
	bg_layer.layer = -10
	var bg_rect: ColorRect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = Color(0.082, 0.227, 0.294, 1.0)
	bg_layer.add_child(bg_rect)
	add_child(bg_layer)

	world_view = WorldView.new()
	world_view.name = "WorldView"
	add_child(world_view)

	iso_camera = IsoCamera.new()
	iso_camera.name = "IsoCamera"
	iso_camera.enabled = true
	add_child(iso_camera)

	hud = HudController.new()
	hud.name = "HudLayer"
	add_child(hud)


func _connect_hud_signals() -> void:
	hud.tool_selected.connect(_on_tool_selected)
	hud.speed_selected.connect(_on_speed_selected)
	hud.undo_requested.connect(_on_undo_requested)
	hud.heatmap_toggled.connect(_on_heatmap_toggled)
	hud.tide_toggled.connect(_on_tide_toggled)
	hud.recipes_toggled.connect(_on_recipes_toggled)
	hud.resource_trace_requested.connect(_on_recipes_toggled)
	hud.menu_requested.connect(_on_escape_pressed)

	var pm: PauseEndModal = hud.pause_modal
	pm.resume_requested.connect(_on_escape_pressed)
	pm.save_now_requested.connect(_on_save_now)
	pm.load_save_requested.connect(_on_load_save)
	pm.save_quit_requested.connect(_on_save_and_quit)
	pm.rewind_requested.connect(_on_rewind_cycles)
	pm.restart_requested.connect(_on_restart_island)
	pm.ui_scale_changed.connect(_on_ui_scale_changed)
	pm.skip_hints_toggled.connect(_on_skip_hints_toggled)
	pm.locale_changed.connect(_on_locale_changed)
	pm.copy_telemetry_requested.connect(_on_copy_telemetry)


func _on_save_now() -> void:
	SaveManager.save_sim(sim, 0)
	hud.pause_modal.set_telemetry_feedback("BW_STATUS_SAVED")
	_play_sfx("click")


func _on_load_save() -> void:
	if SaveManager.load_into_sim(sim, 0):
		_paused_modal_open = false
		_end_modal_shown = false
		hud.pause_modal.visible = false
		world_view.sync_from_sim()
		hud.update_from_sim(sim)
		hud.show_status_message(tr("BW_STATUS_LOADED"))
		_play_sfx("click")


func _on_save_and_quit() -> void:
	_save_and_flush_telemetry("QUIT")
	hud.pause_modal.set_telemetry_feedback("BW_STATUS_SAVED")
	if not OS.has_feature("web"):
		get_tree().quit()


func _on_rewind_cycles() -> void:
	var res: Dictionary = sim.apply_command({"type": "REWIND_SNAPSHOT", "cycles": 2})
	if bool(res["ok"]):
		_paused_modal_open = false
		_end_modal_shown = false
		hud.pause_modal.visible = false
		world_view.sync_from_sim()
		hud.update_from_sim(sim)
		hud.show_status_message(tr("BW_STATUS_REWOUND"))
		_play_sfx("click")


func _on_restart_island() -> void:
	SaveManager.delete_save("brineworks", 0)
	sim.load_default_island()
	telemetry.start_session("brineworks", "T-01", 1, "live")
	_paused_modal_open = false
	_end_modal_shown = false
	_last_saved_cycle = 1
	hud.pause_modal.visible = false
	world_view.set_sim(sim)
	hud.update_from_sim(sim)
	_play_sfx("click")


func _on_ui_scale_changed(scale_val: float) -> void:
	settings.set_ui_scale(scale_val)
	settings.apply_runtime(get_window())
	settings.save_to_disk()


func _on_skip_hints_toggled(enabled: bool) -> void:
	settings.set_skip_hints(enabled)
	settings.save_to_disk()
	hud.set_skip_hints(enabled)


func _on_locale_changed(locale_code: String) -> void:
	settings.set_locale(locale_code)
	settings.apply_runtime(get_window())
	settings.save_to_disk()
	hud.refresh_translations()
	hud.update_from_sim(sim, _current_tool_prompt())


func _on_copy_telemetry() -> void:
	telemetry.flush_to_disk()
	DisplayServer.clipboard_set(telemetry.get_last_json_string())
	hud.pause_modal.set_telemetry_feedback("BW_STATUS_COPIED")
	_play_sfx("click")


func _setup_audio() -> void:
	var map: Dictionary = {
		"click": "res://assets/audio/sfx_click.wav",
		"stamp": "res://assets/audio/sfx_stamp.wav",
		"tide": "res://assets/audio/sfx_tide.wav",
		"clink": "res://assets/audio/sfx_clink.wav",
		"chime": "res://assets/audio/sfx_chime.wav",
		"alarm": "res://assets/audio/sfx_alarm.wav",
	}
	for k: Variant in map.keys():
		var path: String = str(map[k])
		if not ResourceLoader.exists(path):
			continue
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.stream = ResourceLoader.load(path) as AudioStream
		p.volume_db = -6.0
		add_child(p)
		_sfx_players[str(k)] = p


func _play_sfx(sfx_key: String) -> void:
	if _sfx_players.has(sfx_key):
		var player: AudioStreamPlayer = _sfx_players[sfx_key] as AudioStreamPlayer
		player.play()
