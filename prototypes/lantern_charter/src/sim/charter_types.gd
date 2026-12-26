class_name CharterTypes
extends RefCounted
## Pure integer enums, constants, and coordinate helpers for Lantern Charter simulation.

enum Phase {
	WARD_BUILD,
	EXPEDITION_DISPATCH,
	SEASON_RESOLVE,
	WON,
	LOST,
}

enum BuildingKind {
	NONE,
	KEEP,
	CANAL,
	RUIN,
	FORGE,
	BARRACKS,
	APOTHECARY,
	GRANARY,
	COURTYARD,
}

const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

const RESOURCE_KEYS: Array[String] = [
	"crowns",
	"timber",
	"oil",
	"provisions",
	"gear",
	"antidotes",
	"morale",
]

const BUILDABLE_KINDS: Array[int] = [
	BuildingKind.FORGE,
	BuildingKind.BARRACKS,
	BuildingKind.APOTHECARY,
	BuildingKind.GRANARY,
	BuildingKind.COURTYARD,
]


static func building_to_string(kind: int) -> String:
	match kind:
		BuildingKind.KEEP:
			return "KEEP"
		BuildingKind.CANAL:
			return "CANAL"
		BuildingKind.RUIN:
			return "RUIN"
		BuildingKind.FORGE:
			return "FORGE"
		BuildingKind.BARRACKS:
			return "BARRACKS"
		BuildingKind.APOTHECARY:
			return "APOTHECARY"
		BuildingKind.GRANARY:
			return "GRANARY"
		BuildingKind.COURTYARD:
			return "COURTYARD"
		_:
			return "NONE"


static func string_to_building(raw_name: String) -> int:
	match raw_name.strip_edges().to_upper():
		"KEEP":
			return BuildingKind.KEEP
		"CANAL":
			return BuildingKind.CANAL
		"RUIN":
			return BuildingKind.RUIN
		"FORGE":
			return BuildingKind.FORGE
		"BARRACKS":
			return BuildingKind.BARRACKS
		"APOTHECARY":
			return BuildingKind.APOTHECARY
		"GRANARY":
			return BuildingKind.GRANARY
		"COURTYARD":
			return BuildingKind.COURTYARD
		_:
			return BuildingKind.NONE


static func phase_to_string(phase_val: int) -> String:
	match phase_val:
		Phase.WARD_BUILD:
			return "WARD_BUILD"
		Phase.EXPEDITION_DISPATCH:
			return "EXPEDITION_DISPATCH"
		Phase.SEASON_RESOLVE:
			return "SEASON_RESOLVE"
		Phase.WON:
			return "WON"
		Phase.LOST:
			return "LOST"
		_:
			return "WARD_BUILD"


static func string_to_phase(raw_name: String) -> int:
	match raw_name.strip_edges().to_upper():
		"WARD_BUILD":
			return Phase.WARD_BUILD
		"EXPEDITION_DISPATCH":
			return Phase.EXPEDITION_DISPATCH
		"SEASON_RESOLVE":
			return Phase.SEASON_RESOLVE
		"WON":
			return Phase.WON
		"LOST":
			return Phase.LOST
		_:
			return Phase.WARD_BUILD


static func is_buildable_kind(kind: int) -> bool:
	return kind in BUILDABLE_KINDS


static func pos_to_key(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]


static func key_to_pos(key: String) -> Vector2i:
	var parts: PackedStringArray = key.split(",")
	if parts.size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(int(parts[0]), int(parts[1]))
