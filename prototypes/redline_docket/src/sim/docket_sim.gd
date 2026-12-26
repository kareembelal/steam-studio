class_name DocketSim
extends BaseSim
## Pure deterministic deduction simulation for REDLINE DOCKET.
## Inherits BaseSim (RefCounted). Zero Node, SceneTree, Input, or rendering deps.

const PROTO_ID_CONST: String = "redline_docket"
const VERDICT_SLOTS: Array[String] = ["thief", "accomplice", "method", "coverup"]

var case_data: DocketCase = null
var case_id: String = "case_00_blackout"
var current_minute: int = 0
var pinned_threads: Array[Vector2i] = []
var player_hypothetical_pins: Dictionary = {}
var unlocked_facts: Array[String] = []
var verdict_draft: Dictionary = {}
var verdict_citations: Dictionary = {}
var stamps_remaining: int = 3
var wrong_stamps_count: int = 0
var hints_used: int = 0
var status: String = "ACTIVE"
var last_contradiction: Dictionary = {}
var inspected_ids: Array[String] = []


func _init(p_case: DocketCase = null, initial_seed: int = 1978) -> void:
	super(initial_seed)
	proto_id = PROTO_ID_CONST
	if p_case != null:
		case_data = p_case
	else:
		case_data = DocketCase.load_from_json()
	_reset_mutable_state()


func _reset_mutable_state() -> void:
	case_id = case_data.case_id if case_data != null else "case_00_blackout"
	current_minute = case_data.start_minute if case_data != null else 0
	pinned_threads.clear()
	player_hypothetical_pins.clear()
	unlocked_facts.clear()
	verdict_draft = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
	verdict_citations = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
	stamps_remaining = case_data.max_stamps if case_data != null else 3
	wrong_stamps_count = 0
	hints_used = 0
	status = "ACTIVE"
	last_contradiction = {}
	inspected_ids.clear()
	step_index = 0
	command_log.clear()
	undo_stack.clear()


func apply_command(cmd: Dictionary) -> Dictionary:
	var cmd_type: String = str(cmd.get("type", "")).to_upper()
	if cmd_type == "UNDO":
		var undone: bool = undo_last()
		return {
			"ok": undone,
			"error_key": "" if undone else "RD_ERR_NOTHING_TO_UNDO",
			"events": [{"type": "UNDONE"}] if undone else [],
		}

	if cmd_type == "RETRY_CASE":
		return _cmd_retry_case(cmd)

	if cmd_type == "RESET_CASE":
		push_undo_snapshot(serialize_to_dict())
		var saved_undo: Array[Dictionary] = undo_stack.duplicate(true)
		_reset_mutable_state()
		undo_stack = saved_undo
		step_index += 1
		return {"ok": true, "error_key": "", "events": [{"type": "CASE_RESET"}]}

	var result: Dictionary = _dispatch_active_command(cmd_type, cmd)
	return result


func _dispatch_active_command(cmd_type: String, cmd: Dictionary) -> Dictionary:
	var out: Dictionary = {"ok": false, "error_key": "RD_ERR_UNKNOWN_CMD", "events": []}
	match cmd_type:
		"SCRUB_TIME":
			out = _cmd_scrub_time(cmd)
		"INSPECT_EVIDENCE":
			out = _cmd_inspect_evidence(cmd)
		"PLACE_HYPO_PAWN":
			out = _cmd_place_hypo_pawn(cmd)
		"CLEAR_HYPO_PAWN":
			out = _cmd_clear_hypo_pawn(cmd)
		"PIN_THREAD":
			out = _cmd_pin_thread(cmd)
		"UNPIN_THREAD":
			out = _cmd_unpin_thread(cmd)
		"SET_VERDICT_SLOT":
			out = _cmd_set_verdict_slot(cmd)
		"SET_CITATION":
			out = _cmd_set_citation(cmd)
		"STAMP_VERDICT":
			out = _cmd_stamp_verdict(cmd)
		"REQUEST_HINT":
			out = _cmd_request_hint(cmd)
	return out


func _record_commit(cmd: Dictionary) -> void:
	step_index += 1
	command_log.append(cmd.duplicate(true))


func _cmd_scrub_time(cmd: Dictionary) -> Dictionary:
	var target_min: int = clampi(
		int(cmd.get("minute", current_minute)), case_data.start_minute, case_data.end_minute
	)
	if target_min == current_minute:
		return {"ok": true, "error_key": "", "events": [{"type": "TIME_SET", "minute": target_min}]}
	push_undo_snapshot(serialize_to_dict())
	current_minute = target_min
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": [{"type": "TIME_SET", "minute": current_minute}]}


func _cmd_inspect_evidence(cmd: Dictionary) -> Dictionary:
	var eid: String = str(cmd.get("evidence_id", ""))
	if not case_data.evidence_by_id.has(eid):
		return {"ok": false, "error_key": "RD_ERR_BAD_EVIDENCE", "events": []}
	push_undo_snapshot(serialize_to_dict())
	if not inspected_ids.has(eid):
		inspected_ids.append(eid)
		inspected_ids.sort()
	var ev: Dictionary = case_data.get_evidence(eid)
	var events: Array[Dictionary] = [{"type": "EVIDENCE_INSPECTED", "evidence_id": eid}]
	if bool(cmd.get("jump_time", true)):
		var ev_min: int = clampi(
			int(ev.get("minute", current_minute)), case_data.start_minute, case_data.end_minute
		)
		current_minute = ev_min
		events.append({"type": "TIME_SET", "minute": current_minute})
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": events}


func _cmd_place_hypo_pawn(cmd: Dictionary) -> Dictionary:
	var sid: String = str(cmd.get("suspect_id", ""))
	var rid: String = str(cmd.get("room_id", ""))
	if not case_data.suspects_by_id.has(sid) or not case_data.rooms_by_id.has(rid):
		return {"ok": false, "error_key": "RD_ERR_BAD_HYPO", "events": []}
	var pin_min: int = clampi(
		int(cmd.get("minute", current_minute)), case_data.start_minute, case_data.end_minute
	)
	push_undo_snapshot(serialize_to_dict())
	player_hypothetical_pins[sid] = {"room_id": rid, "minute": pin_min}
	_record_commit(cmd)
	return {
		"ok": true,
		"error_key": "",
		"events": [{"type": "HYPO_PLACED", "suspect_id": sid, "room_id": rid, "minute": pin_min}],
	}


func _cmd_clear_hypo_pawn(cmd: Dictionary) -> Dictionary:
	var sid: String = str(cmd.get("suspect_id", ""))
	if not player_hypothetical_pins.has(sid):
		return {"ok": true, "error_key": "", "events": []}
	push_undo_snapshot(serialize_to_dict())
	player_hypothetical_pins.erase(sid)
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": [{"type": "HYPO_CLEARED", "suspect_id": sid}]}


func _cmd_pin_thread(cmd: Dictionary) -> Dictionary:
	var pair: Vector2i = _resolve_thread_pair(cmd)
	if pair.x < 0 or pair.y < 0 or pair.x == pair.y:
		return {"ok": false, "error_key": "RD_ERR_BAD_THREAD", "events": []}
	if pinned_threads.has(pair):
		return {"ok": true, "error_key": "", "events": [{"type": "THREAD_EXISTS", "pair": pair}]}
	push_undo_snapshot(serialize_to_dict())
	pinned_threads.append(pair)
	pinned_threads.sort_custom(_sort_vec2i)
	var eid_a: String = case_data.get_evidence_id_by_index(pair.x)
	var eid_b: String = case_data.get_evidence_id_by_index(pair.y)
	var events: Array[Dictionary] = [{"type": "THREAD_PINNED", "a": eid_a, "b": eid_b}]
	var rule: Dictionary = case_data.match_contradiction_rule(eid_a, eid_b)
	if not rule.is_empty():
		var fact_id: String = str(rule.get("fact_id", ""))
		if fact_id != "" and not unlocked_facts.has(fact_id):
			unlocked_facts.append(fact_id)
			unlocked_facts.sort()
			(
				events
				. append(
					{
						"type": "FACT_UNLOCKED",
						"fact_id": fact_id,
						"fact_key": str(rule.get("fact_key", "")),
					}
				)
			)
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": events}


func _cmd_unpin_thread(cmd: Dictionary) -> Dictionary:
	var pair: Vector2i = _resolve_thread_pair(cmd)
	var pos: int = pinned_threads.find(pair)
	if pos < 0:
		return {"ok": false, "error_key": "RD_ERR_THREAD_NOT_FOUND", "events": []}
	push_undo_snapshot(serialize_to_dict())
	pinned_threads.remove_at(pos)
	_recompute_unlocked_facts()
	_record_commit(cmd)
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "THREAD_UNPINNED",
				"a": case_data.get_evidence_id_by_index(pair.x),
				"b": case_data.get_evidence_id_by_index(pair.y),
			}
		],
	}


func _cmd_set_verdict_slot(cmd: Dictionary) -> Dictionary:
	if status != "ACTIVE":
		return {"ok": false, "error_key": "RD_ERR_CASE_CLOSED", "events": []}
	var slot: String = str(cmd.get("slot", ""))
	var val: String = str(cmd.get("value", ""))
	if not VERDICT_SLOTS.has(slot):
		return {"ok": false, "error_key": "RD_ERR_BAD_SLOT", "events": []}
	var domain: Array[String] = case_data.get_domain(slot)
	if val != "" and not domain.has(val):
		return {"ok": false, "error_key": "RD_ERR_BAD_VALUE", "events": []}
	push_undo_snapshot(serialize_to_dict())
	verdict_draft[slot] = val
	_record_commit(cmd)
	return {
		"ok": true,
		"error_key": "",
		"events": [{"type": "VERDICT_SLOT_SET", "slot": slot, "value": val}],
	}


func _cmd_set_citation(cmd: Dictionary) -> Dictionary:
	if status != "ACTIVE":
		return {"ok": false, "error_key": "RD_ERR_CASE_CLOSED", "events": []}
	var slot: String = str(cmd.get("slot", ""))
	var eid: String = str(cmd.get("evidence_id", ""))
	if not VERDICT_SLOTS.has(slot):
		return {"ok": false, "error_key": "RD_ERR_BAD_SLOT", "events": []}
	if eid != "" and not case_data.evidence_by_id.has(eid):
		return {"ok": false, "error_key": "RD_ERR_BAD_EVIDENCE", "events": []}
	push_undo_snapshot(serialize_to_dict())
	verdict_citations[slot] = eid
	_record_commit(cmd)
	return {
		"ok": true,
		"error_key": "",
		"events": [{"type": "CITATION_SET", "slot": slot, "evidence_id": eid}],
	}


func _cmd_stamp_verdict(cmd: Dictionary) -> Dictionary:
	if status != "ACTIVE":
		return {"ok": false, "error_key": "RD_ERR_CASE_CLOSED", "events": []}
	var th: String = str(verdict_draft.get("thief", ""))
	var acc: String = str(verdict_draft.get("accomplice", ""))
	var meth: String = str(verdict_draft.get("method", ""))
	var cov: String = str(verdict_draft.get("coverup", ""))
	if th == "" or acc == "" or meth == "" or cov == "":
		return {"ok": false, "error_key": "RD_ERR_INCOMPLETE_VERDICT", "events": []}

	push_undo_snapshot(serialize_to_dict())
	var eval: Dictionary = DocketSolver.evaluate_verdict(case_data, th, acc, meth, cov)
	if bool(eval.get("valid", false)):
		status = "WON"
		last_contradiction = {}
		_record_commit(cmd)
		return {
			"ok": true,
			"error_key": "",
			"events": [{"type": "CASE_WON", "verdict": verdict_draft.duplicate(true)}],
		}

	stamps_remaining = maxi(0, stamps_remaining - 1)
	wrong_stamps_count += 1
	last_contradiction = {
		"failed_slot": str(eval.get("failed_slot", "")),
		"evidence_id": str(eval.get("disproving_evidence_id", "")),
		"reason_key": str(eval.get("reason_key", "")),
		"focus_minute": int(eval.get("focus_minute", 15)),
	}
	current_minute = clampi(
		int(last_contradiction.get("focus_minute", current_minute)),
		case_data.start_minute,
		case_data.end_minute
	)
	var events: Array[Dictionary] = [
		{
			"type": "VERDICT_REJECTED",
			"contradiction": last_contradiction.duplicate(true),
			"stamps_remaining": stamps_remaining,
		}
	]
	if stamps_remaining <= 0:
		status = "LOST"
		events.append({"type": "CASE_DISMISSED"})
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": events}


func _cmd_retry_case(cmd: Dictionary) -> Dictionary:
	push_undo_snapshot(serialize_to_dict())
	var keep_threads: bool = bool(cmd.get("keep_threads", true))
	stamps_remaining = case_data.max_stamps
	status = "ACTIVE"
	last_contradiction = {}
	if not keep_threads:
		pinned_threads.clear()
		player_hypothetical_pins.clear()
		unlocked_facts.clear()
		verdict_draft = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
		verdict_citations = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
	_record_commit(cmd)
	return {"ok": true, "error_key": "", "events": [{"type": "CASE_RETRIED"}]}


func _cmd_request_hint(cmd: Dictionary) -> Dictionary:
	if status != "ACTIVE":
		return {"ok": false, "error_key": "RD_ERR_CASE_CLOSED", "events": []}
	var chosen: Dictionary = {}
	for h: Dictionary in case_data.hint_ladder:
		var fid: String = str(h.get("fact_id", ""))
		if not unlocked_facts.has(fid):
			chosen = h
			break
	if chosen.is_empty() and not case_data.hint_ladder.is_empty():
		chosen = case_data.hint_ladder[case_data.hint_ladder.size() - 1]
	push_undo_snapshot(serialize_to_dict())
	hints_used += 1
	var fmin: int = clampi(
		int(chosen.get("focus_minute", current_minute)),
		case_data.start_minute,
		case_data.end_minute
	)
	current_minute = fmin
	_record_commit(cmd)
	return {
		"ok": true,
		"error_key": "",
		"events":
		[
			{
				"type": "HINT_SHOWN",
				"hint_key": str(chosen.get("hint_key", "RD_HINT_1")),
				"focus_minute": fmin,
				"evidence_pair": (chosen.get("evidence_pair", []) as Array).duplicate(),
			}
		],
	}


func get_state_dict() -> Dictionary:
	var threads_ser: Array[Array] = []
	for p: Vector2i in pinned_threads:
		threads_ser.append([p.x, p.y])
	return {
		"case_id": case_id,
		"current_minute": current_minute,
		"pinned_threads": threads_ser,
		"player_hypothetical_pins": player_hypothetical_pins.duplicate(true),
		"unlocked_facts": unlocked_facts.duplicate(),
		"verdict_draft": verdict_draft.duplicate(true),
		"verdict_citations": verdict_citations.duplicate(true),
		"stamps_remaining": stamps_remaining,
		"wrong_stamps_count": wrong_stamps_count,
		"hints_used": hints_used,
		"status": status,
		"last_contradiction": last_contradiction.duplicate(true),
		"inspected_ids": inspected_ids.duplicate(),
	}


func apply_state_dict(state: Dictionary) -> bool:
	case_id = str(state.get("case_id", case_id))
	current_minute = clampi(
		int(state.get("current_minute", 0)), case_data.start_minute, case_data.end_minute
	)
	pinned_threads.clear()
	var raw_threads: Variant = state.get("pinned_threads", [])
	if typeof(raw_threads) == TYPE_ARRAY:
		var ev_count: int = case_data.evidence_items.size()
		for item: Variant in raw_threads as Array:
			if typeof(item) == TYPE_ARRAY and (item as Array).size() == 2:
				var a: int = int((item as Array)[0])
				var b: int = int((item as Array)[1])
				if a >= 0 and b >= 0 and a < ev_count and b < ev_count and a != b:
					var pair: Vector2i = Vector2i(mini(a, b), maxi(a, b))
					if not pinned_threads.has(pair):
						pinned_threads.append(pair)
	pinned_threads.sort_custom(_sort_vec2i)

	player_hypothetical_pins.clear()
	var raw_hypos: Variant = state.get("player_hypothetical_pins", {})
	if typeof(raw_hypos) == TYPE_DICTIONARY:
		for sid: Variant in (raw_hypos as Dictionary).keys():
			var s_key: String = str(sid)
			var info: Variant = (raw_hypos as Dictionary)[sid]
			if typeof(info) == TYPE_DICTIONARY and case_data.suspects_by_id.has(s_key):
				var rid: String = str((info as Dictionary).get("room_id", ""))
				if case_data.rooms_by_id.has(rid):
					player_hypothetical_pins[s_key] = {
						"room_id": rid,
						"minute": int((info as Dictionary).get("minute", 0)),
					}

	unlocked_facts.clear()
	var raw_facts: Variant = state.get("unlocked_facts", [])
	if typeof(raw_facts) == TYPE_ARRAY:
		for f: Variant in raw_facts as Array:
			var fs: String = str(f)
			if not unlocked_facts.has(fs):
				unlocked_facts.append(fs)
	unlocked_facts.sort()

	verdict_draft = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
	var raw_vd: Variant = state.get("verdict_draft", {})
	if typeof(raw_vd) == TYPE_DICTIONARY:
		for slot: String in VERDICT_SLOTS:
			verdict_draft[slot] = str((raw_vd as Dictionary).get(slot, ""))

	verdict_citations = {"thief": "", "accomplice": "", "method": "", "coverup": ""}
	var raw_vc: Variant = state.get("verdict_citations", {})
	if typeof(raw_vc) == TYPE_DICTIONARY:
		for slot: String in VERDICT_SLOTS:
			verdict_citations[slot] = str((raw_vc as Dictionary).get(slot, ""))

	stamps_remaining = clampi(int(state.get("stamps_remaining", 3)), 0, case_data.max_stamps)
	wrong_stamps_count = maxi(0, int(state.get("wrong_stamps_count", 0)))
	hints_used = maxi(0, int(state.get("hints_used", 0)))
	status = str(state.get("status", "ACTIVE"))
	var raw_contra: Variant = state.get("last_contradiction", {})
	if typeof(raw_contra) == TYPE_DICTIONARY and not (raw_contra as Dictionary).is_empty():
		var rc: Dictionary = raw_contra as Dictionary
		last_contradiction = {
			"failed_slot": str(rc.get("failed_slot", "")),
			"evidence_id": str(rc.get("evidence_id", "")),
			"reason_key": str(rc.get("reason_key", "")),
			"focus_minute": int(rc.get("focus_minute", 15)),
		}
	else:
		last_contradiction = {}

	inspected_ids.clear()
	var raw_insp: Variant = state.get("inspected_ids", [])
	if typeof(raw_insp) == TYPE_ARRAY:
		for iid: Variant in raw_insp as Array:
			var is_str: String = str(iid)
			if case_data.evidence_by_id.has(is_str) and not inspected_ids.has(is_str):
				inspected_ids.append(is_str)
	inspected_ids.sort()
	return true


func _resolve_thread_pair(cmd: Dictionary) -> Vector2i:
	var idx_a: int = -1
	var idx_b: int = -1
	if cmd.has("idx_a") and cmd.has("idx_b"):
		idx_a = int(cmd.get("idx_a", -1))
		idx_b = int(cmd.get("idx_b", -1))
	else:
		idx_a = case_data.get_evidence_index(str(cmd.get("a", "")))
		idx_b = case_data.get_evidence_index(str(cmd.get("b", "")))
	var ev_count: int = case_data.evidence_items.size()
	if idx_a < 0 or idx_b < 0 or idx_a >= ev_count or idx_b >= ev_count:
		return Vector2i(-1, -1)
	return Vector2i(mini(idx_a, idx_b), maxi(idx_a, idx_b))


func _recompute_unlocked_facts() -> void:
	unlocked_facts.clear()
	for pair: Vector2i in pinned_threads:
		var eid_a: String = case_data.get_evidence_id_by_index(pair.x)
		var eid_b: String = case_data.get_evidence_id_by_index(pair.y)
		var rule: Dictionary = case_data.match_contradiction_rule(eid_a, eid_b)
		if not rule.is_empty():
			var fid: String = str(rule.get("fact_id", ""))
			if fid != "" and not unlocked_facts.has(fid):
				unlocked_facts.append(fid)
	unlocked_facts.sort()


static func _sort_vec2i(a: Vector2i, b: Vector2i) -> bool:
	if a.x != b.x:
		return a.x < b.x
	return a.y < b.y
