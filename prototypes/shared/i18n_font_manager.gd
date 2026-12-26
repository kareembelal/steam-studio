class_name I18nFontManager
extends RefCounted
## Manages Latin + CJK fallback font chains and locale switching across all prototypes.

const STUDIO_FONT_PATH: String = "res://fonts/studio_font_chain.tres"
const MONO_FONT_PATH: String = "res://fonts/mono_font_chain.tres"
const MIN_LOGICAL_FONT_SIZE: int = 14


static func load_studio_font() -> Font:
	if ResourceLoader.exists(STUDIO_FONT_PATH):
		var res: Resource = ResourceLoader.load(STUDIO_FONT_PATH)
		if res is Font:
			return res as Font
	return ThemeDB.fallback_font


static func load_mono_font() -> Font:
	if ResourceLoader.exists(MONO_FONT_PATH):
		var res: Resource = ResourceLoader.load(MONO_FONT_PATH)
		if res is Font:
			return res as Font
	return load_studio_font()


static func build_studio_theme(base_font_size: int = 15) -> Theme:
	var theme: Theme = Theme.new()
	var clamped_size: int = maxi(base_font_size, MIN_LOGICAL_FONT_SIZE)
	theme.default_font = load_studio_font()
	theme.default_font_size = clamped_size
	return theme


static func apply_locale(locale_code: String) -> void:
	if locale_code.strip_edges() != "":
		TranslationServer.set_locale(locale_code.strip_edges())


static func get_supported_phase3_locales() -> PackedStringArray:
	return PackedStringArray(["en", "de_PSEUDO", "zh_CN", "ja"])
