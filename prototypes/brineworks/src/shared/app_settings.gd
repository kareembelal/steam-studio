class_name AppSettings
extends RefCounted
## Persistent user preferences: UI scale (85%–140%), Skip Hints toggle, audio, and locale.

const SETTINGS_PATH: String = "user://settings.json"
const MIN_UI_SCALE: float = 0.85
const MAX_UI_SCALE: float = 1.40

var ui_scale: float = 1.0
var skip_hints: bool = false
var master_volume: float = 0.85
var sfx_volume: float = 0.85
var locale: String = "en"


func set_ui_scale(scale_value: float) -> void:
	ui_scale = clampf(scale_value, MIN_UI_SCALE, MAX_UI_SCALE)


func set_skip_hints(enabled: bool) -> void:
	skip_hints = enabled


func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)


func set_sfx_volume(vol: float) -> void:
	sfx_volume = clampf(vol, 0.0, 1.0)


func set_locale(new_locale: String) -> void:
	if new_locale.strip_edges() != "":
		locale = new_locale.strip_edges()


func apply_runtime(window: Window = null) -> void:
	TranslationServer.set_locale(locale)
	if window != null:
		window.content_scale_factor = ui_scale
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.0001)))
		AudioServer.set_bus_mute(master_idx, master_volume <= 0.001)


func to_dict() -> Dictionary:
	return {
		"ui_scale": ui_scale,
		"skip_hints": skip_hints,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"locale": locale,
	}


func from_dict(data: Dictionary) -> void:
	set_ui_scale(float(data.get("ui_scale", 1.0)))
	skip_hints = bool(data.get("skip_hints", false))
	set_master_volume(float(data.get("master_volume", 0.85)))
	set_sfx_volume(float(data.get("sfx_volume", 0.85)))
	set_locale(str(data.get("locale", "en")))


func save_to_disk(path: String = SETTINGS_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.flush()
	file.close()
	return true


func load_from_disk(path: String = SETTINGS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_dict(parsed as Dictionary)
	return true
