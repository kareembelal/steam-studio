class_name DocketCase
extends Resource
## Pure declarative case definition loaded from data/case_00_blackout.json.
## Zero Node, SceneTree, Input, or rendering dependencies.

const DEFAULT_CASE_PATH: String = "res://data/case_00_blackout.json"

var schema_version: int = 1
var case_id: String = ""
var title_key: String = ""
var subtitle_key: String = ""
var date_label: String = ""
var base_hour: int = 11
var start_minute: int = 0
var end_minute: int = 30
var max_stamps: int = 3

var blackout_window: Dictionary = {}
var safe_audit: Dictionary = {}
var rooms: Array[Dictionary] = []
var rooms_by_id: Dictionary = {}
var suspects: Array[Dictionary] = []
var suspects_by_id: Dictionary = {}
var verdict_domains: Dictionary = {}
var evidence_items: Array[Dictionary] = []
var evidence_by_id: Dictionary = {}
var evidence_index_by_id: Dictionary = {}
var contradiction_rules: Array[Dictionary] = []
var slot_corroboration: Dictionary = {}
var hint_ladder: Array[Dictionary] = []
var reconstruction_beats: Array[Dictionary] = []


static func load_from_json(path: String = DEFAULT_CASE_PATH) -> DocketCase:
	var inst: DocketCase = DocketCase.new()
	if not FileAccess.file_exists(path):
		return inst
	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if typeof(parsed) == TYPE_DICTIONARY:
		inst.populate_from_dict(parsed as Dictionary)
	return inst


func populate_from_dict(data: Dictionary) -> void:
	schema_version = int(data.get("schema_version", 1))
	case_id = str(data.get("case_id", ""))
	title_key = str(data.get("title_key", ""))
	subtitle_key = str(data.get("subtitle_key", ""))
	date_label = str(data.get("date_label", ""))
	base_hour = int(data.get("base_hour", 11))
	start_minute = int(data.get("start_minute", 0))
	end_minute = int(data.get("end_minute", 30))
	max_stamps = int(data.get("max_stamps", 3))
	blackout_window = (data.get("blackout_window", {}) as Dictionary).duplicate(true)
	safe_audit = (data.get("safe_audit", {}) as Dictionary).duplicate(true)
	verdict_domains = (data.get("verdict_domains", {}) as Dictionary).duplicate(true)
	slot_corroboration = (data.get("slot_corroboration", {}) as Dictionary).duplicate(true)

	rooms.clear()
	rooms_by_id.clear()
	for entry: Variant in data.get("rooms", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var r: Dictionary = (entry as Dictionary).duplicate(true)
			rooms.append(r)
			rooms_by_id[str(r.get("id", ""))] = r

	suspects.clear()
	suspects_by_id.clear()
	for entry: Variant in data.get("suspects", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var s: Dictionary = (entry as Dictionary).duplicate(true)
			suspects.append(s)
			suspects_by_id[str(s.get("id", ""))] = s

	evidence_items.clear()
	evidence_by_id.clear()
	evidence_index_by_id.clear()
	var idx: int = 0
	for entry: Variant in data.get("evidence_items", []):
		if typeof(entry) == TYPE_DICTIONARY:
			var ev: Dictionary = (entry as Dictionary).duplicate(true)
			var eid: String = str(ev.get("id", ""))
			ev["index"] = idx
			evidence_items.append(ev)
			evidence_by_id[eid] = ev
			evidence_index_by_id[eid] = idx
			idx += 1

	contradiction_rules.clear()
	for entry: Variant in data.get("contradiction_rules", []):
		if typeof(entry) == TYPE_DICTIONARY:
			contradiction_rules.append((entry as Dictionary).duplicate(true))

	hint_ladder.clear()
	for entry: Variant in data.get("hint_ladder", []):
		if typeof(entry) == TYPE_DICTIONARY:
			hint_ladder.append((entry as Dictionary).duplicate(true))

	reconstruction_beats.clear()
	for entry: Variant in data.get("reconstruction_beats", []):
		if typeof(entry) == TYPE_DICTIONARY:
			reconstruction_beats.append((entry as Dictionary).duplicate(true))


func is_valid_loaded() -> bool:
	return case_id != "" and suspects.size() > 0 and evidence_items.size() > 0


func get_evidence(ev_id: String) -> Dictionary:
	if evidence_by_id.has(ev_id):
		return evidence_by_id[ev_id] as Dictionary
	return {}


func get_evidence_index(ev_id: String) -> int:
	if evidence_index_by_id.has(ev_id):
		return int(evidence_index_by_id[ev_id])
	return -1


func get_evidence_id_by_index(idx: int) -> String:
	if idx >= 0 and idx < evidence_items.size():
		return str(evidence_items[idx].get("id", ""))
	return ""


func get_evidence_by_category(category: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev: Dictionary in evidence_items:
		if str(ev.get("category", "")) == category:
			out.append(ev)
	return out


func format_minute(minute: int) -> String:
	var clamped: int = clampi(minute, start_minute, end_minute)
	return "%02d:%02d" % [base_hour, clamped]


func get_suspect_room_at(suspect_id: String, minute: int) -> String:
	if not suspects_by_id.has(suspect_id):
		return ""
	var sus: Dictionary = suspects_by_id[suspect_id] as Dictionary
	var current_room: String = str(sus.get("initial_room", ""))
	var clamped: int = clampi(minute, start_minute, end_minute)
	# Strictly follow genuine logged physical transits (ignore forged logs).
	var transits: Array[Dictionary] = []
	for ev: Dictionary in evidence_items:
		var pred: String = str(ev.get("predicate", ""))
		if pred != "KEYCARD_TRANSIT" and pred != "STREET_EXIT":
			continue
		if bool(ev.get("is_forged", false)):
			continue
		if str(ev.get("suspect_id", "")) != suspect_id:
			continue
		transits.append(ev)
	transits.sort_custom(_sort_by_minute)
	for tr_ev: Dictionary in transits:
		if int(tr_ev.get("minute", 0)) <= clamped:
			current_room = str(tr_ev.get("to_room", current_room))
	return current_room


func get_room_occupants_at(room_id: String, minute: int) -> Array[String]:
	var out: Array[String] = []
	for sus: Dictionary in suspects:
		var sid: String = str(sus.get("id", ""))
		if get_suspect_room_at(sid, minute) == room_id:
			out.append(sid)
	out.sort()
	return out


func is_room_powered_at(room_id: String, minute: int) -> bool:
	var target_room: String = str(blackout_window.get("room_id", "R4"))
	if room_id != target_room:
		return true
	var b_start: int = int(blackout_window.get("start_minute", 10))
	var b_end: int = int(blackout_window.get("end_minute", 25))
	return minute < b_start or minute >= b_end


func is_phone_active_at(minute: int) -> bool:
	for ev: Dictionary in evidence_items:
		if str(ev.get("predicate", "")) == "PHONE_CALL":
			var p_start: int = int(ev.get("start_minute", 14))
			var p_end: int = int(ev.get("end_minute", 17))
			return minute >= p_start and minute <= p_end
	return false


func get_safe_status_at(minute: int) -> String:
	var present_min: int = int(safe_audit.get("present_minute", 5))
	var b_start: int = int(blackout_window.get("start_minute", 10))
	var b_end: int = int(blackout_window.get("end_minute", 25))
	if minute < present_min:
		return "STANDBY"
	if minute < b_start:
		return "PRESENT_420G"
	if minute < b_end:
		return "ALARM_OFF_B4"
	return "EMPTY_0G"


func match_contradiction_rule(ev_a: String, ev_b: String) -> Dictionary:
	for rule: Dictionary in contradiction_rules:
		var pairs: Variant = rule.get("pairs", [])
		if typeof(pairs) != TYPE_ARRAY:
			continue
		for pair: Variant in pairs:
			if typeof(pair) != TYPE_ARRAY or (pair as Array).size() != 2:
				continue
			var p0: String = str((pair as Array)[0])
			var p1: String = str((pair as Array)[1])
			if (ev_a == p0 and ev_b == p1) or (ev_a == p1 and ev_b == p0):
				return rule
	return {}


func get_domain(slot: String) -> Array[String]:
	var out: Array[String] = []
	var raw: Variant = verdict_domains.get(slot, [])
	if typeof(raw) == TYPE_ARRAY:
		for item: Variant in raw:
			out.append(str(item))
	return out


static func _sort_by_minute(a: Dictionary, b: Dictionary) -> bool:
	var ma: int = int(a.get("minute", 0))
	var mb: int = int(b.get("minute", 0))
	if ma != mb:
		return ma < mb
	return int(a.get("index", 0)) < int(b.get("index", 0))
