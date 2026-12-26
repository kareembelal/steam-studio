class_name TelemetryLogger
extends RefCounted
## Strictly local playtest telemetry logger (zero network sockets or HTTP imports).
## Writes user://playtest_logs/playtest_<proto>_<tester_id>.json

const LOG_DIR: String = "user://playtest_logs"
const FIRST_3MIN_SEC: float = 180.0
const STUCK_THRESHOLD_SEC: float = 90.0
const IDLE_THRESHOLD_SEC: float = 30.0

var proto_id: String = "unknown"
var tester_id: String = "T-00"
var play_order: int = 1
var session_mode: String = "live"
var elapsed_sec: float = 0.0
var first_action_latency_sec: float = -1.0
var last_action_sec: float = 0.0
var stuck_events_first_3min: int = 0
var idle_intervals_gt_30s: int = 0
var undo_count: int = 0
var blueprint_count: int = 0
var relocate_count: int = 0
var hint_count: int = 0
var win_loss_outcome: String = "QUIT"
var frame_times_ms: Array[float] = []
var action_events: Array[Dictionary] = []
var _last_flushed_json: String = ""
var _last_flushed_path: String = ""


func start_session(
	p_proto_id: String,
	p_tester_id: String = "T-00",
	p_play_order: int = 1,
	p_session_mode: String = "live"
) -> void:
	proto_id = _sanitize_token(p_proto_id)
	tester_id = _sanitize_token(p_tester_id)
	play_order = p_play_order
	session_mode = p_session_mode
	elapsed_sec = 0.0
	first_action_latency_sec = -1.0
	last_action_sec = 0.0
	stuck_events_first_3min = 0
	idle_intervals_gt_30s = 0
	undo_count = 0
	blueprint_count = 0
	relocate_count = 0
	hint_count = 0
	win_loss_outcome = "QUIT"
	frame_times_ms.clear()
	action_events.clear()
	_last_flushed_json = ""
	_last_flushed_path = ""


func record_frame_delta(delta_sec: float) -> void:
	if delta_sec <= 0.0:
		return
	elapsed_sec += delta_sec
	var frame_ms: float = delta_sec * 1000.0
	frame_times_ms.append(frame_ms)
	if frame_times_ms.size() > 6000:
		frame_times_ms.pop_front()


func record_action(action_type: String, metadata: Dictionary = {}) -> void:
	if first_action_latency_sec < 0.0:
		first_action_latency_sec = elapsed_sec
	var gap: float = elapsed_sec - last_action_sec
	if gap > IDLE_THRESHOLD_SEC:
		idle_intervals_gt_30s += 1
	if elapsed_sec <= FIRST_3MIN_SEC and gap > STUCK_THRESHOLD_SEC:
		stuck_events_first_3min += 1
	last_action_sec = elapsed_sec

	var lower: String = action_type.to_lower()
	if lower == "undo":
		undo_count += 1
	elif lower == "blueprint":
		blueprint_count += 1
	elif lower == "relocate":
		relocate_count += 1
	elif lower == "hint":
		hint_count += 1
		if elapsed_sec <= FIRST_3MIN_SEC:
			stuck_events_first_3min += 1

	(
		action_events
		. append(
			{
				"t_sec": snappedf(elapsed_sec, 0.01),
				"action": action_type,
				"meta": metadata.duplicate(true),
			}
		)
	)


func set_outcome(outcome: String) -> void:
	win_loss_outcome = outcome


func compute_p99_frame_ms() -> float:
	if frame_times_ms.is_empty():
		return 0.0
	var sorted: Array[float] = frame_times_ms.duplicate()
	sorted.sort()
	var idx: int = int(ceil(float(sorted.size()) * 0.99)) - 1
	idx = clampi(idx, 0, sorted.size() - 1)
	return snappedf(sorted[idx], 0.01)


func get_log_filename() -> String:
	return "playtest_%s_%s.json" % [proto_id, tester_id]


func get_log_path() -> String:
	return "%s/%s" % [LOG_DIR, get_log_filename()]


func get_log_dir_path() -> String:
	return ProjectSettings.globalize_path(LOG_DIR)


func build_payload() -> Dictionary:
	var p99_ms: float = compute_p99_frame_ms()
	var p99_fps: float = 0.0
	if p99_ms > 0.0:
		p99_fps = snappedf(1000.0 / p99_ms, 0.1)
	return {
		"schema_version": 1,
		"proto_id": proto_id,
		"tester_id": tester_id,
		"play_order": play_order,
		"session_mode": session_mode,
		"session_duration_sec": snappedf(elapsed_sec, 0.01),
		"first_action_latency_sec": snappedf(maxf(first_action_latency_sec, 0.0), 0.01),
		"stuck_events_first_3min": stuck_events_first_3min,
		"idle_intervals_gt_30s": idle_intervals_gt_30s,
		"undo_count": undo_count,
		"blueprint_count": blueprint_count,
		"relocate_count": relocate_count,
		"hint_count": hint_count,
		"win_loss_outcome": win_loss_outcome,
		"p99_frame_ms": p99_ms,
		"p99_fps": p99_fps,
		"action_count": action_events.size(),
		"actions": action_events.duplicate(true),
	}


func flush_to_disk() -> Dictionary:
	DirAccess.make_dir_recursive_absolute(get_log_dir_path())
	var payload: Dictionary = build_payload()
	var json_str: String = JSON.stringify(payload, "\t")
	var out_path: String = get_log_path()
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		return {"ok": false, "error": "ERR_OPEN_LOG_WRITE", "path": out_path}
	file.store_string(json_str)
	file.flush()
	file.close()
	_last_flushed_json = json_str
	_last_flushed_path = out_path
	return {"ok": true, "error": "", "path": out_path}


func get_last_json_string() -> String:
	if _last_flushed_json != "":
		return _last_flushed_json
	return JSON.stringify(build_payload(), "\t")


func get_last_flushed_path() -> String:
	return _last_flushed_path


static func _sanitize_token(raw: String) -> String:
	var cleaned: String = raw.strip_edges()
	var out: String = ""
	for i: int in range(cleaned.length()):
		var ch: String = cleaned.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var is_alnum: bool = (
			(code >= 48 and code <= 57)
			or (code >= 65 and code <= 90)
			or (code >= 97 and code <= 122)
		)
		if is_alnum or ch == "_" or ch == "-":
			out += ch
		else:
			out += "_"
	return out if out != "" else "unknown"
