class_name BaseSim
extends RefCounted
## Pure deterministic simulation base contract (zero engine scene/UI/input/global-RNG deps).

const MAX_UNDO_STACK: int = 100
const SCHEMA_VERSION: int = 1

var proto_id: String = "shared_base"
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var rng_seed: int = 1
var step_index: int = 0
var command_log: Array[Dictionary] = []
var undo_stack: Array[Dictionary] = []


func _init(initial_seed: int = 1) -> void:
	reset_rng(initial_seed)


func reset_rng(new_seed: int) -> void:
	rng_seed = new_seed
	rng = RandomNumberGenerator.new()
	rng.seed = new_seed


func apply_command(_cmd: Dictionary) -> Dictionary:
	# Override in subclass. Returns:
	# { "ok": bool, "error_key": String, "events": Array[Dictionary] }
	return {"ok": false, "error_key": "ERR_NOT_IMPLEMENTED", "events": []}


func push_undo_snapshot(snapshot: Dictionary) -> void:
	undo_stack.append(snapshot.duplicate(true))
	while undo_stack.size() > MAX_UNDO_STACK:
		undo_stack.pop_front()


func pop_undo_snapshot() -> Dictionary:
	if undo_stack.is_empty():
		return {}
	var last_entry: Variant = undo_stack.pop_back()
	if typeof(last_entry) == TYPE_DICTIONARY:
		return last_entry
	return {}


func undo_last() -> bool:
	var snap: Dictionary = pop_undo_snapshot()
	if snap.is_empty():
		return false
	return restore_snapshot(snap)


func restore_snapshot(snapshot: Dictionary) -> bool:
	return deserialize_from_dict(snapshot)


func serialize_to_dict() -> Dictionary:
	var state_hi: int = (rng.state >> 32) & 0xFFFFFFFF
	var state_lo: int = rng.state & 0xFFFFFFFF
	return {
		"schema_version": SCHEMA_VERSION,
		"proto_id": proto_id,
		"rng_seed": rng_seed,
		"rng_state_hi": state_hi,
		"rng_state_lo": state_lo,
		"step_index": step_index,
		"state": get_state_dict(),
		"command_log": command_log.duplicate(true),
	}


func deserialize_from_dict(data: Dictionary) -> bool:
	if not data.has("rng_seed") or not data.has("step_index"):
		return false
	rng_seed = int(data.get("rng_seed", 1))
	rng = RandomNumberGenerator.new()
	rng.seed = rng_seed
	if data.has("rng_state_hi") and data.has("rng_state_lo"):
		var hi: int = int(data.get("rng_state_hi", 0)) & 0xFFFFFFFF
		var lo: int = int(data.get("rng_state_lo", 0)) & 0xFFFFFFFF
		rng.state = (hi << 32) | lo
	step_index = int(data.get("step_index", 0))
	proto_id = str(data.get("proto_id", proto_id))
	command_log.clear()
	var raw_log: Variant = data.get("command_log", [])
	if typeof(raw_log) == TYPE_ARRAY:
		for entry: Variant in raw_log:
			if typeof(entry) == TYPE_DICTIONARY:
				command_log.append((entry as Dictionary).duplicate(true))
	var state_payload: Variant = data.get("state", {})
	if typeof(state_payload) == TYPE_DICTIONARY:
		return apply_state_dict(state_payload as Dictionary)
	return true


func get_state_dict() -> Dictionary:
	# Override in subclass to return deterministic state dictionary.
	return {}


func apply_state_dict(_state: Dictionary) -> bool:
	# Override in subclass to hydrate deterministic state dictionary.
	return true


func compute_state_hash() -> String:
	var payload: Dictionary = {
		"proto_id": proto_id,
		"rng_seed": rng_seed,
		"rng_state_hi": (rng.state >> 32) & 0xFFFFFFFF,
		"rng_state_lo": rng.state & 0xFFFFFFFF,
		"step_index": step_index,
		"state": get_state_dict(),
	}
	var canonical: String = canonical_json(payload)
	var ctx: HashingContext = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(canonical.to_utf8_buffer())
	return ctx.finish().hex_encode()


static func canonical_json(value: Variant) -> String:
	var t: int = typeof(value)
	if t == TYPE_NIL:
		return "null"
	if t == TYPE_BOOL:
		return "true" if value else "false"
	if t == TYPE_INT:
		return str(value)
	if t == TYPE_FLOAT:
		return JSON.stringify(value)
	if t == TYPE_STRING or t == TYPE_STRING_NAME:
		return JSON.stringify(str(value))
	if t == TYPE_VECTOR2I:
		var v: Vector2i = value
		return "[%d,%d]" % [v.x, v.y]
	if t == TYPE_ARRAY:
		var parts: PackedStringArray = PackedStringArray()
		for item: Variant in value:
			parts.append(canonical_json(item))
		return "[" + ",".join(parts) + "]"
	if t == TYPE_DICTIONARY:
		var dict: Dictionary = value
		var keys: Array[String] = []
		var key_map: Dictionary = {}
		for k: Variant in dict.keys():
			var ks: String = str(k)
			keys.append(ks)
			key_map[ks] = k
		keys.sort()
		var pairs: PackedStringArray = PackedStringArray()
		for ks: String in keys:
			var orig_k: Variant = key_map[ks]
			pairs.append("%s:%s" % [JSON.stringify(ks), canonical_json(dict[orig_k])])
		return "{" + ",".join(pairs) + "}"
	return JSON.stringify(str(value))
