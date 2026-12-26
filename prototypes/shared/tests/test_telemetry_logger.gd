extends TestRunnerBase
## Headless unit tests for privacy-safe local TelemetryLogger (SH-04).


func _init() -> void:
	_test_local_telemetry_flush_and_schema()
	_test_zero_network_imports()
	finish_suite("SH-04 test_telemetry_logger")


func _test_local_telemetry_flush_and_schema() -> void:
	var logger: TelemetryLogger = TelemetryLogger.new()
	logger.start_session("brineworks", "T-07", 2, "async")
	assert_eq(
		logger.get_log_filename(),
		"playtest_brineworks_T-07.json",
		"Log filename matches canonical playtest_<proto>_<tester_id>.json"
	)

	# Simulate 100 frames at 16.0ms (62.5 FPS) + 1 slow 25.0ms frame
	for i: int in range(99):
		logger.record_frame_delta(0.016)
	logger.record_frame_delta(0.025)
	logger.record_action("place_machine", {"kind": "KILN"})
	# Simulate 95s stall inside first 3 minutes -> must increment stuck_events & idle_intervals
	logger.record_frame_delta(95.0)
	logger.record_action("hint", {"panel": "recipe"})
	logger.record_action("undo")
	logger.record_action("blueprint")
	logger.record_action("relocate")
	logger.set_outcome("WIN")

	var res: Dictionary = logger.flush_to_disk()
	assert_true(bool(res.get("ok", false)), "Telemetry flush_to_disk succeeds")
	var out_path: String = str(res.get("path", ""))
	assert_true(FileAccess.file_exists(out_path), "Telemetry JSON exists on disk")

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(out_path))
	assert_true(typeof(parsed) == TYPE_DICTIONARY, "Flushed telemetry is valid JSON dict")
	var d: Dictionary = parsed as Dictionary
	assert_eq(str(d.get("proto_id", "")), "brineworks", "proto_id recorded")
	assert_eq(str(d.get("tester_id", "")), "T-07", "tester_id recorded")
	assert_eq(int(d.get("undo_count", 0)), 1, "undo_count recorded")
	assert_eq(int(d.get("blueprint_count", 0)), 1, "blueprint_count recorded")
	assert_eq(int(d.get("relocate_count", 0)), 1, "relocate_count recorded")
	assert_eq(int(d.get("hint_count", 0)), 1, "hint_count recorded")
	assert_ge(int(d.get("stuck_events_first_3min", 0)), 2, "first-3m stall + hint tracked")
	assert_eq(str(d.get("win_loss_outcome", "")), "WIN", "WIN outcome recorded")
	assert_true(logger.get_last_json_string().contains("brineworks"), "Web JSON getter populated")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(out_path))


func _test_zero_network_imports() -> void:
	var src: String = FileAccess.get_file_as_string("res://telemetry_logger.gd")
	var banned: PackedStringArray = PackedStringArray(
		["HTTPRequest", "HTTPClient", "StreamPeer", "WebSocketPeer", "PacketPeer", "ENet"]
	)
	for token: String in banned:
		assert_false(
			src.contains(token), "telemetry_logger.gd must have zero network API: " + token
		)
