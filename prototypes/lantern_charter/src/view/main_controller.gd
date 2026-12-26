class_name MainController
extends Node2D
## Root presentation controller orchestrating CharterSim, Ward/Frontier stages, HUD, Audio & Save.

const STRINGS_CSV_PATH: String = "res://assets/i18n/strings.csv"
const NODE_ORDER: Array[String] = ["N0", "N1", "N2", "N3", "N4", "N5"]

var sim: CharterSim = null
var settings: AppSettings = AppSettings.new()
var telemetry: TelemetryLogger = TelemetryLogger.new()

var stage_switcher: Node2D = null
var ward_view: WardIsoView = null
var frontier_view: FrontierHexView = null
var hud_layer: CanvasLayer = null
var hud: HudController = null
var modal: PauseEndModal = null
var deck_input: DeckInputMap = null

var _sfx_players: Dictionary = {}
var _is_ward_stage: bool = true
var _selected_building: int = CharterTypes.BuildingKind.FORGE
var _active_squad_id: int = 1
var _cursor_tile: Vector2i = Vector2i(3, 3)
var _frontier_cursor_idx: int = 1
var _tester_id: String = "T-01"
var _session_active: bool = false
var _modal_mode: String = "welcome"


func _ready() -> void:
	_load_csv_translations()
	settings.load_from_disk()
	settings.apply_runtime(get_window())
	get_tree().set_auto_accept_quit(false)

	sim = CharterSim.new(1042)
	_build_scene_tree()
	_setup_audio()
	_connect_signals()
	_sync_all_views()

	var has_save: bool = SaveManager.has_save(sim.proto_id, 0)
	_modal_mode = "welcome"
	modal.show_welcome(has_save, _tester_id, settings.skip_hints)


func _process(delta: float) -> void:
	if _session_active and not modal.visible:
		telemetry.record_frame_delta(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_perform_atomic_save_and_flush()
		get_tree().quit()


func _build_scene_tree() -> void:
	var bg_layer: CanvasLayer = CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	var bg_rect: ColorRect = ColorRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = Color(0.118, 0.149, 0.188, 1.0)
	bg_layer.add_child(bg_rect)

	stage_switcher = Node2D.new()
	stage_switcher.name = "StageSwitcher"
	add_child(stage_switcher)

	ward_view = WardIsoView.new()
	ward_view.name = "WardIsometricView"
	stage_switcher.add_child(ward_view)

	frontier_view = FrontierHexView.new()
	frontier_view.name = "FrontierHexView"
	frontier_view.visible = false
	frontier_view.modulate.a = 0.0
	stage_switcher.add_child(frontier_view)

	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	add_child(hud_layer)

	var studio_theme: Theme = I18nFontManager.build_studio_theme(15)
	hud = HudController.new()
	hud.name = "HudController"
	hud.theme = studio_theme
	hud_layer.add_child(hud)

	modal = PauseEndModal.new()
	modal.name = "PauseEndModal"
	modal.theme = studio_theme
	hud_layer.add_child(modal)

	deck_input = DeckInputMap.new()
	deck_input.name = "DeckInputMap"
	add_child(deck_input)


func _setup_audio() -> void:
	var audio_map: Dictionary = {
		"wood": "res://assets/audio/sfx_wood_thud.wav",
		"ignite": "res://assets/audio/sfx_lantern_ignite.wav",
		"combo": "res://assets/audio/sfx_combo_chime.wav",
		"horn": "res://assets/audio/sfx_march_horn.wav",
		"flip": "res://assets/audio/sfx_parchment_flip.wav",
		"seal": "res://assets/audio/sfx_seal_stamp.wav",
	}
	for key: Variant in audio_map.keys():
		var path: String = str(audio_map[key])
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		if ResourceLoader.exists(path):
			player.stream = ResourceLoader.load(path) as AudioStream
		add_child(player)
		_sfx_players[str(key)] = player


func _play_sfx(sfx_key: String) -> void:
	if not _sfx_players.has(sfx_key):
		return
	var p: AudioStreamPlayer = _sfx_players[sfx_key] as AudioStreamPlayer
	if p != null and p.stream != null:
		p.volume_db = linear_to_db(maxf(settings.sfx_volume, 0.0001))
		p.play()


func _connect_signals() -> void:
	ward_view.tile_hovered.connect(_on_ward_tile_hovered)
	ward_view.tile_clicked.connect(_on_ward_tile_clicked)
	frontier_view.node_hovered.connect(_on_frontier_node_hovered)
	frontier_view.node_clicked.connect(_on_frontier_node_clicked)

	hud.building_selected.connect(_on_building_selected)
	hud.exchange_requested.connect(_on_exchange_requested)
	hud.undo_requested.connect(_on_undo_requested)
	hud.commit_ward_requested.connect(_on_commit_ward_requested)
	hud.end_season_requested.connect(_on_end_season_requested)
	hud.light_beacon_requested.connect(_on_light_beacon_requested)
	hud.squad_selected.connect(_on_squad_selected)
	hud.stage_toggle_requested.connect(_on_stage_toggle_requested)
	hud.pause_requested.connect(_on_pause_requested)
	hud.n2_choice_selected.connect(_on_n2_choice_selected)

	modal.start_new_requested.connect(_on_start_new_charter)
	modal.continue_save_requested.connect(_on_continue_saved_charter)
	modal.resume_requested.connect(_on_resume_requested)
	modal.save_and_quit_requested.connect(_on_save_and_quit_requested)
	modal.restart_requested.connect(_on_restart_requested)
	modal.retry_season3_requested.connect(_on_retry_season3_requested)
	modal.settings_changed.connect(_on_settings_changed)
	modal.copy_telemetry_requested.connect(_on_copy_telemetry)
	modal.download_telemetry_requested.connect(_on_download_telemetry)

	deck_input.cursor_moved.connect(_on_deck_cursor_moved)
	deck_input.confirm_pressed.connect(_on_deck_confirm_pressed)
	deck_input.undo_pressed.connect(_on_undo_requested)
	deck_input.toggle_stage_pressed.connect(_on_stage_toggle_requested)
	deck_input.pause_pressed.connect(_on_pause_requested)
	deck_input.cycle_selection.connect(_on_deck_cycle_selection)
	deck_input.select_hotkey.connect(_on_deck_select_hotkey)
	deck_input.commit_shortcut_pressed.connect(_on_commit_shortcut)


func _on_start_new_charter(tester_id: String, skip_hints: bool) -> void:
	_tester_id = tester_id if tester_id != "" else "T-01"
	settings.set_skip_hints(skip_hints)
	settings.save_to_disk()
	sim = CharterSim.new(1042)
	telemetry.start_session("lantern_charter", _tester_id, 1, "live")
	_session_active = true
	_modal_mode = ""
	modal.visible = false
	_switch_stage(true)
	_sync_all_views()
	_play_sfx("flip")


func _on_continue_saved_charter(tester_id: String, skip_hints: bool) -> void:
	_tester_id = tester_id if tester_id != "" else "T-01"
	settings.set_skip_hints(skip_hints)
	settings.save_to_disk()
	sim = CharterSim.new(1042)
	if not SaveManager.load_into_sim(sim, 0):
		sim = CharterSim.new(1042)
	telemetry.start_session("lantern_charter", _tester_id, 1, "live")
	_session_active = true
	_modal_mode = ""
	modal.visible = false
	_switch_stage(sim.state.phase == CharterTypes.Phase.WARD_BUILD)
	_sync_all_views()
	_play_sfx("flip")


func _on_building_selected(kind: int) -> void:
	_selected_building = kind
	ward_view.set_selected_building(kind)
	_sync_hud_only()


func _on_ward_tile_hovered(pos: Vector2i) -> void:
	if modal.visible:
		return
	if sim.state.is_in_bounds(pos) and sim.state.phase == CharterTypes.Phase.WARD_BUILD:
		var prev: Dictionary = sim.preview_placement(pos, _selected_building)
		hud.preview_card.show_ward_preview(prev, sim)
	else:
		hud.preview_card.show_idle(true, sim)


func _on_ward_tile_clicked(pos: Vector2i) -> void:
	if modal.visible or sim.state.phase != CharterTypes.Phase.WARD_BUILD:
		return
	var res: Dictionary = sim.apply_command(
		{"type": "PLACE_BUILDING", "pos": pos, "kind": _selected_building}
	)
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("place_building", {"kind": _selected_building, "x": pos.x, "y": pos.y})
	_sync_all_views()
	var evs: Array = res.get("events", [])
	if not evs.is_empty():
		var ev: Dictionary = evs[0] as Dictionary
		ward_view.play_placement_juice(pos, ev)
		var links: Array = ev.get("new_links", [])
		_play_sfx("combo" if not links.is_empty() else "wood")
	else:
		_play_sfx("wood")
	SaveManager.save_sim(sim, 0)


func _on_exchange_requested(receive_key: String) -> void:
	if modal.visible:
		return
	var res: Dictionary = sim.apply_command({"type": "USE_SUPPLY_EXCHANGE", "receive": receive_key})
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("supply_exchange", {"receive": receive_key})
	_play_sfx("combo")
	_sync_all_views()
	SaveManager.save_sim(sim, 0)


func _on_undo_requested() -> void:
	if modal.visible:
		return
	hud.hide_n2_popover()
	var res: Dictionary = sim.apply_command({"type": "UNDO_BUILD"})
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("undo", {"season": sim.state.season})
	_play_sfx("flip")
	_switch_stage(sim.state.phase == CharterTypes.Phase.WARD_BUILD)
	_sync_all_views()
	SaveManager.save_sim(sim, 0)


func _on_commit_ward_requested() -> void:
	if modal.visible:
		return
	var res: Dictionary = sim.apply_command({"type": "COMMIT_WARD_PHASE"})
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("commit_ward", {"season": sim.state.season})
	_play_sfx("horn")
	SaveManager.save_sim(sim, 0)
	if sim.state.phase == CharterTypes.Phase.LOST:
		_handle_run_ended()
		return
	_switch_stage(false)
	_sync_all_views()


func _on_squad_selected(squad_id: int) -> void:
	_active_squad_id = squad_id
	_sync_all_views()


func _on_frontier_node_hovered(node_id: String) -> void:
	if modal.visible:
		return
	if node_id == "":
		hud.preview_card.show_idle(false, sim)
		return
	var prev: Dictionary = sim.preview_dispatch(_active_squad_id, node_id, "")
	hud.preview_card.show_frontier_preview(prev, node_id, sim)


func _on_frontier_node_clicked(node_id: String) -> void:
	if modal.visible or sim.state.phase != CharterTypes.Phase.EXPEDITION_DISPATCH:
		return
	hud.hide_n2_popover()

	if (
		node_id == "N2"
		and not sim.state.n2_reinforced
		and not bool(sim.state.claimed_nodes.get("N2", false))
	):
		var p_toll: Dictionary = sim.preview_dispatch(_active_squad_id, "N2", "toll")
		var p_reinf: Dictionary = sim.preview_dispatch(_active_squad_id, "N2", "reinforce")
		if bool(p_toll["ok"]) or bool(p_reinf["ok"]):
			(
				hud
				. show_n2_popover(
					frontier_view.get_node_screen_pos("N2"),
					bool(p_toll["ok"]),
					bool(p_reinf["ok"]),
				)
			)
			return

	_execute_dispatch(node_id, "")


func _on_n2_choice_selected(choice: String) -> void:
	_execute_dispatch("N2", choice)


func _execute_dispatch(target_node: String, choice: String) -> void:
	var res: Dictionary = (
		sim
		. apply_command(
			{
				"type": "DISPATCH_SQUAD",
				"squad_id": _active_squad_id,
				"target_node": target_node,
				"choice": choice,
			}
		)
	)
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return

	telemetry.record_action(
		"dispatch", {"squad_id": _active_squad_id, "node": target_node, "choice": choice}
	)
	var evs: Array = res.get("events", [])
	if not evs.is_empty():
		var ev: Dictionary = evs[0] as Dictionary
		frontier_view.animate_squad_march(
			_active_squad_id, str(ev["from_node"]), str(ev["target_node"])
		)
		if bool(ev.get("shrine_lit", false)):
			frontier_view.trigger_shrine_flare()
			_play_sfx("ignite")
		else:
			_play_sfx("horn")
	else:
		_play_sfx("horn")

	_auto_select_next_ready_squad()
	_sync_all_views()
	SaveManager.save_sim(sim, 0)


func _on_light_beacon_requested() -> void:
	if modal.visible:
		return
	var res: Dictionary = sim.apply_command({"type": "LIGHT_BEACON"})
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("light_beacon", {"archetype": sim.state.archetype_badge})
	frontier_view.trigger_beacon_climax_flare()
	_play_sfx("seal")
	_play_sfx("ignite")
	_sync_all_views()
	_handle_run_ended()


func _on_end_season_requested() -> void:
	if modal.visible:
		return
	hud.hide_n2_popover()
	var res: Dictionary = sim.apply_command({"type": "END_SEASON"})
	if not bool(res["ok"]):
		hud.show_toast("LC_" + str(res["error_key"]))
		return
	telemetry.record_action("end_season", {"season": sim.state.season})
	_play_sfx("flip")
	SaveManager.save_sim(sim, 0)
	if sim.state.phase == CharterTypes.Phase.LOST:
		_handle_run_ended()
		return
	_active_squad_id = 1
	_switch_stage(true)
	_sync_all_views()


func _handle_run_ended() -> void:
	var outcome: String = "WIN" if sim.state.phase == CharterTypes.Phase.WON else "LOSS"
	telemetry.set_outcome(outcome)
	telemetry.flush_to_disk()
	SaveManager.save_sim(sim, 0)
	_modal_mode = "end"
	modal.show_end_report(sim, not sim.season3_start_snapshot.is_empty())


func _on_stage_toggle_requested() -> void:
	if modal.visible:
		return
	hud.hide_n2_popover()
	_switch_stage(not _is_ward_stage)
	_play_sfx("flip")
	_sync_hud_only()


func _switch_stage(to_ward: bool) -> void:
	_is_ward_stage = to_ward
	var fade_in: Node2D = ward_view if to_ward else frontier_view
	var fade_out: Node2D = frontier_view if to_ward else ward_view
	fade_in.visible = true
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(fade_in, "modulate:a", 1.0, 0.15)
	tw.tween_property(fade_out, "modulate:a", 0.0, 0.15)
	tw.chain().tween_callback(_hide_stage_node.bind(fade_out))
	hud.preview_card.show_idle(to_ward, sim)


func _hide_stage_node(node_ref: Node2D) -> void:
	if node_ref == ward_view and not _is_ward_stage:
		ward_view.visible = false
	elif node_ref == frontier_view and _is_ward_stage:
		frontier_view.visible = false


func _on_pause_requested() -> void:
	if hud.is_n2_popover_open():
		hud.hide_n2_popover()
		return
	if _modal_mode == "welcome" or _modal_mode == "end":
		return
	if modal.visible and _modal_mode == "pause":
		_on_resume_requested()
		return
	_modal_mode = "pause"
	modal.show_pause(settings)
	_play_sfx("flip")


func _on_resume_requested() -> void:
	_modal_mode = ""
	modal.visible = false
	_play_sfx("flip")


func _on_save_and_quit_requested() -> void:
	_perform_atomic_save_and_flush()
	modal.set_status_key("LC_SAVE_CONFIRMED")
	_play_sfx("seal")
	if not OS.has_feature("web"):
		get_tree().quit()


func _on_restart_requested() -> void:
	sim.apply_command({"type": "RESTART_RUN", "seed": sim.rng_seed + 1})
	telemetry.start_session("lantern_charter", _tester_id, 1, "live")
	_active_squad_id = 1
	_modal_mode = ""
	modal.visible = false
	_switch_stage(true)
	_sync_all_views()
	_play_sfx("flip")


func _on_retry_season3_requested() -> void:
	var res: Dictionary = sim.apply_command({"type": "RETRY_SEASON_3"})
	if not bool(res["ok"]):
		_on_restart_requested()
		return
	_active_squad_id = 1
	_modal_mode = ""
	modal.visible = false
	_switch_stage(true)
	_sync_all_views()
	_play_sfx("flip")


func _on_settings_changed(
	ui_scale: float,
	skip_hints: bool,
	volume: float,
	locale: String,
) -> void:
	settings.set_ui_scale(ui_scale)
	settings.set_skip_hints(skip_hints)
	settings.set_master_volume(volume)
	settings.set_sfx_volume(volume)
	settings.set_locale(locale)
	settings.apply_runtime(get_window())
	settings.save_to_disk()
	_sync_all_views()
	if modal.visible and _modal_mode == "pause":
		modal.show_pause(settings)


func _on_copy_telemetry() -> void:
	telemetry.flush_to_disk()
	DisplayServer.clipboard_set(telemetry.get_last_json_string())
	modal.set_status_key("LC_TELEMETRY_COPIED")


func _on_download_telemetry() -> void:
	telemetry.flush_to_disk()
	var json_str: String = telemetry.get_last_json_string()
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		JavaScriptBridge.download_buffer(
			json_str.to_utf8_buffer(), telemetry.get_log_filename(), "application/json"
		)
	else:
		DisplayServer.clipboard_set(telemetry.get_log_dir_path())
	modal.set_status_key("LC_TELEMETRY_COPIED")


func _on_deck_cursor_moved(delta: Vector2i) -> void:
	if modal.visible:
		return
	if _is_ward_stage:
		_cursor_tile = Vector2i(
			clampi(_cursor_tile.x + delta.x, 0, sim.state.grid_size.x - 1),
			clampi(_cursor_tile.y + delta.y, 0, sim.state.grid_size.y - 1),
		)
		ward_view.set_cursor_tile(_cursor_tile)
	else:
		var step: int = 1 if (delta.x > 0 or delta.y > 0) else -1
		_frontier_cursor_idx = posmod(_frontier_cursor_idx + step, NODE_ORDER.size())
		var nid: String = NODE_ORDER[_frontier_cursor_idx]
		frontier_view.set_hovered_node(nid)
		_on_frontier_node_hovered(nid)


func _on_deck_confirm_pressed() -> void:
	if modal.visible:
		return
	if _is_ward_stage:
		_on_ward_tile_clicked(_cursor_tile)
	else:
		_on_frontier_node_clicked(NODE_ORDER[_frontier_cursor_idx])


func _on_deck_cycle_selection(direction: int) -> void:
	if modal.visible:
		return
	if _is_ward_stage:
		var idx: int = CharterTypes.BUILDABLE_KINDS.find(_selected_building)
		var next_idx: int = posmod(idx + direction, CharterTypes.BUILDABLE_KINDS.size())
		_on_building_selected(CharterTypes.BUILDABLE_KINDS[next_idx])
	elif sim.state.squads.size() > 1:
		_active_squad_id = 2 if _active_squad_id == 1 else 1
		_sync_all_views()


func _on_deck_select_hotkey(index: int) -> void:
	if modal.visible or not _is_ward_stage:
		return
	if index >= 0 and index < CharterTypes.BUILDABLE_KINDS.size():
		_on_building_selected(CharterTypes.BUILDABLE_KINDS[index])


func _on_commit_shortcut() -> void:
	if modal.visible:
		return
	if sim.state.phase == CharterTypes.Phase.WARD_BUILD:
		_on_commit_ward_requested()
	elif sim.state.phase == CharterTypes.Phase.EXPEDITION_DISPATCH:
		_on_end_season_requested()


func _auto_select_next_ready_squad() -> void:
	for sq: Dictionary in sim.state.squads:
		if not bool(sq.get("dispatched_this_season", false)):
			_active_squad_id = int(sq["id"])
			return


func _sync_all_views() -> void:
	ward_view.sync_from_sim(sim)
	ward_view.set_selected_building(_selected_building)
	frontier_view.sync_from_sim(sim, _active_squad_id)
	_sync_hud_only()
	hud.preview_card.show_idle(_is_ward_stage, sim)


func _sync_hud_only() -> void:
	hud.refresh(sim, _is_ward_stage, _selected_building, _active_squad_id, settings.skip_hints)


func _perform_atomic_save_and_flush() -> void:
	if sim != null:
		SaveManager.save_sim(sim, 0)
	if _session_active:
		telemetry.flush_to_disk()


func _load_csv_translations() -> void:
	if not FileAccess.file_exists(STRINGS_CSV_PATH):
		return
	var file: FileAccess = FileAccess.open(STRINGS_CSV_PATH, FileAccess.READ)
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	if header.size() < 2:
		file.close()
		return
	var trans_by_col: Array[Translation] = []
	for col: int in range(1, header.size()):
		var tr_res: Translation = Translation.new()
		tr_res.locale = header[col].strip_edges()
		trans_by_col.append(tr_res)

	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 2 or row[0].strip_edges() == "":
			continue
		var key: String = row[0].strip_edges()
		for col: int in range(1, mini(row.size(), header.size())):
			trans_by_col[col - 1].add_message(key, row[col])
	file.close()

	for tr_res: Translation in trans_by_col:
		TranslationServer.add_translation(tr_res)
