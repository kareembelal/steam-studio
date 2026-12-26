extends TestRunnerBase
## Headless unit tests for atomic SaveManager & AppSettings (SH-03).


class TestSim:
	extends BaseSim

	var gold: int = 10
	var tile: Vector2i = Vector2i(3, 4)

	func _init(p_seed: int = 99) -> void:
		super(p_seed)
		proto_id = "test_save_proto"

	func apply_command(cmd: Dictionary) -> Dictionary:
		if str(cmd.get("action", "")) == "STEP":
			gold += rng.randi_range(1, 5)
			tile += Vector2i(1, 0)
			step_index += 1
			command_log.append(cmd.duplicate(true))
			return {"ok": true, "error_key": "", "events": []}
		return {"ok": false, "error_key": "ERR", "events": []}

	func get_state_dict() -> Dictionary:
		return {"gold": gold, "tile_x": tile.x, "tile_y": tile.y}

	func apply_state_dict(state: Dictionary) -> bool:
		gold = int(state.get("gold", 0))
		tile = Vector2i(int(state.get("tile_x", 0)), int(state.get("tile_y", 0)))
		return true


func _init() -> void:
	_test_atomic_save_reload_and_backup_recovery()
	_test_app_settings_persistence()
	finish_suite("SH-03 test_save_manager")


func _test_atomic_save_reload_and_backup_recovery() -> void:
	SaveManager.delete_save("test_save_proto", 0)
	var sim_a: TestSim = TestSim.new(2026)
	sim_a.apply_command({"action": "STEP"})
	sim_a.apply_command({"action": "STEP"})
	var hash_1: String = sim_a.compute_state_hash()

	var res_1: Dictionary = SaveManager.save_sim(sim_a, 0)
	assert_true(bool(res_1.get("ok", false)), "First atomic save succeeds")

	# Advance & save again so .bak holds state 1
	sim_a.apply_command({"action": "STEP"})
	var hash_2: String = sim_a.compute_state_hash()
	var res_2: Dictionary = SaveManager.save_sim(sim_a, 0)
	assert_true(bool(res_2.get("ok", false)), "Second atomic save rotates backup cleanly")

	# Reload into fresh sim and verify identical hash + deterministic continuation
	var sim_b: TestSim = TestSim.new(1)
	assert_true(SaveManager.load_into_sim(sim_b, 0), "Reload into fresh sim succeeds")
	assert_eq(sim_b.compute_state_hash(), hash_2, "Reloaded state matches exact SHA-256 hash")
	sim_a.apply_command({"action": "STEP"})
	sim_b.apply_command({"action": "STEP"})
	assert_eq(
		sim_a.compute_state_hash(),
		sim_b.compute_state_hash(),
		"Post-reload RNG continuation stays bit-identical"
	)

	# Simulate corrupted primary save file -> verify fallback recovers valid .bak (state 1)
	var corrupt_file: FileAccess = FileAccess.open(
		SaveManager.get_save_path("test_save_proto", 0), FileAccess.WRITE
	)
	corrupt_file.store_string("{TRUNCATED_JSON_CRASH")
	corrupt_file.close()

	var sim_recover: TestSim = TestSim.new(1)
	assert_true(
		SaveManager.load_into_sim(sim_recover, 0),
		"Corrupted primary save transparently recovers from .bak"
	)
	assert_eq(
		sim_recover.compute_state_hash(), hash_1, "Recovered backup matches previous valid hash"
	)
	SaveManager.delete_save("test_save_proto", 0)


func _test_app_settings_persistence() -> void:
	var path: String = "user://test_settings_sh03.json"
	var s1: AppSettings = AppSettings.new()
	s1.set_ui_scale(1.85)
	assert_eq(s1.ui_scale, AppSettings.MAX_UI_SCALE, "UI scale clamps at 1.40")
	s1.set_ui_scale(0.50)
	assert_eq(s1.ui_scale, AppSettings.MIN_UI_SCALE, "UI scale clamps at 0.85")
	s1.set_ui_scale(1.25)
	s1.set_skip_hints(true)
	s1.set_locale("ja")
	assert_true(s1.save_to_disk(path), "AppSettings writes cleanly to disk")

	var s2: AppSettings = AppSettings.new()
	assert_true(s2.load_from_disk(path), "AppSettings reloads cleanly from disk")
	assert_eq(s2.ui_scale, 1.25, "UI scale round-trips")
	assert_true(s2.skip_hints, "Skip hints round-trips")
	assert_eq(s2.locale, "ja", "Locale round-trips")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
