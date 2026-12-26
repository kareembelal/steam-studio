class_name SaveManager
extends RefCounted
## Atomic Save & Exit Anywhere manager (.tmp write -> parse verify -> .bak -> rename).

const SAVE_DIR: String = "user://saves"
const SCHEMA_VERSION: int = 1


static func get_save_path(proto_id: String, slot: int = 0) -> String:
	return "%s/%s_slot%d.json" % [SAVE_DIR, proto_id, slot]


static func get_backup_path(proto_id: String, slot: int = 0) -> String:
	return "%s/%s_slot%d.json.bak" % [SAVE_DIR, proto_id, slot]


static func get_temp_path(proto_id: String, slot: int = 0) -> String:
	return "%s/%s_slot%d.json.tmp" % [SAVE_DIR, proto_id, slot]


static func ensure_save_dir() -> bool:
	var err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	return err == OK or err == ERR_ALREADY_EXISTS


static func save_sim(sim: BaseSim, slot: int = 0) -> Dictionary:
	var payload: Dictionary = sim.serialize_to_dict()
	payload["state_hash"] = sim.compute_state_hash()
	return save_dict(sim.proto_id, payload, slot)


static func save_dict(proto_id: String, payload: Dictionary, slot: int = 0) -> Dictionary:
	if not ensure_save_dir():
		return {"ok": false, "error": "ERR_MKDIR_FAILED", "path": ""}

	var final_path: String = get_save_path(proto_id, slot)
	var bak_path: String = get_backup_path(proto_id, slot)
	var tmp_path: String = get_temp_path(proto_id, slot)
	var json_text: String = JSON.stringify(payload, "\t")

	if OS.has_feature("web"):
		# Web IndexedDB user:// prefers direct validated writes + backup copy
		if FileAccess.file_exists(final_path):
			var prev_text: String = FileAccess.get_file_as_string(final_path)
			var bak_file: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
			if bak_file != null:
				bak_file.store_string(prev_text)
				bak_file.flush()
				bak_file.close()
		var web_file: FileAccess = FileAccess.open(final_path, FileAccess.WRITE)
		if web_file == null:
			return {"ok": false, "error": "ERR_OPEN_WEB_WRITE", "path": final_path}
		web_file.store_string(json_text)
		web_file.flush()
		web_file.close()
		return {"ok": true, "error": "", "path": final_path}

	# Desktop/Native atomic write: write .tmp -> verify round-trip JSON -> rotate .bak -> rename
	var tmp_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		return {"ok": false, "error": "ERR_OPEN_TMP_WRITE", "path": tmp_path}
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	var verify_text: String = FileAccess.get_file_as_string(tmp_path)
	var parsed: Variant = JSON.parse_string(verify_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return {"ok": false, "error": "ERR_TMP_VERIFY_FAILED", "path": tmp_path}

	var abs_final: String = ProjectSettings.globalize_path(final_path)
	var abs_bak: String = ProjectSettings.globalize_path(bak_path)
	var abs_tmp: String = ProjectSettings.globalize_path(tmp_path)

	if FileAccess.file_exists(final_path):
		var old_bytes: PackedByteArray = FileAccess.get_file_as_bytes(final_path)
		var bak_f: FileAccess = FileAccess.open(bak_path, FileAccess.WRITE)
		if bak_f != null:
			bak_f.store_buffer(old_bytes)
			bak_f.flush()
			bak_f.close()

	if FileAccess.file_exists(final_path):
		DirAccess.remove_absolute(abs_final)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_final)
	if rename_err != OK:
		# Attempt recovery from backup if final disappeared
		if not FileAccess.file_exists(final_path) and FileAccess.file_exists(bak_path):
			DirAccess.rename_absolute(abs_bak, abs_final)
		return {"ok": false, "error": "ERR_ATOMIC_RENAME", "path": final_path}

	return {"ok": true, "error": "", "path": final_path}


static func load_dict(proto_id: String, slot: int = 0) -> Dictionary:
	var final_path: String = get_save_path(proto_id, slot)
	var bak_path: String = get_backup_path(proto_id, slot)
	var data: Dictionary = _read_json_dict(final_path)
	if not data.is_empty():
		return data
	return _read_json_dict(bak_path)


static func load_into_sim(sim: BaseSim, slot: int = 0) -> bool:
	var data: Dictionary = load_dict(sim.proto_id, slot)
	if data.is_empty():
		return false
	var ok: bool = sim.deserialize_from_dict(data)
	if not ok:
		return false
	if data.has("state_hash"):
		var expected_hash: String = str(data.get("state_hash", ""))
		if expected_hash != "" and sim.compute_state_hash() != expected_hash:
			return false
	return true


static func has_save(proto_id: String, slot: int = 0) -> bool:
	return (
		FileAccess.file_exists(get_save_path(proto_id, slot))
		or FileAccess.file_exists(get_backup_path(proto_id, slot))
	)


static func delete_save(proto_id: String, slot: int = 0) -> void:
	for p: String in [
		get_save_path(proto_id, slot),
		get_backup_path(proto_id, slot),
		get_temp_path(proto_id, slot),
	]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


static func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}
