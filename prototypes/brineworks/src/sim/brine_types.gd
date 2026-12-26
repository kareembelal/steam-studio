class_name BrineTypes
extends RefCounted
## Pure integer constants, enums, and static recipe lookups for BRINEWORKS (zero Node/SceneTree).

enum TileElev {
	SEA = 0,
	SHOAL = 1,
	HIGH = 2,
}

enum ResId {
	NONE = -1,
	BRINE = 0,
	WATER = 1,
	HEAVY_BRINE = 2,
	SALT = 3,
	BITTERN = 4,
	SILT = 5,
	SEAGLASS = 6,
}

enum MachineKind {
	PUMP = 0,
	STILL = 1,
	EVAPORATOR = 2,
	DREDGER = 3,
	KILN = 4,
	DOME = 5,
	FLOODGATE = 6,
}

enum Outcome {
	PLAYING = 0,
	WON = 1,
	LOST_DOME = 2,
	LOST_SURGE = 3,
}

const TICKS_PER_SECOND: int = 10
const TICKS_PER_CYCLE: int = 180
const BASE_CRAFT_PERIOD: int = 180
const BOOSTED_CRAFT_PERIOD: int = 120
const PUMP_PERIOD: int = 30
const DREDGER_PERIOD: int = 60
const PIPE_TRANSFER_TICKS: int = 20

const OUTPUT_CAP: int = 8
const INPUT_CAP: int = 12
const TARGET_SEAGLASS: int = 20
const MAX_CYCLES: int = 14
const SPRING_TIDE_START: int = 6
const SPRING_TIDE_END: int = 9
const DOME_WATER_T1: int = 2
const DOME_WATER_T2: int = 4
const DOME_STARVE_DAMAGE: int = 25
const DOME_SALT_FOR_BOOST: int = 1
const BITTERN_CORRODE_CYCLES: int = 2
const GOLD_PAR_CYCLE: int = 11
const SILVER_PAR_CYCLE: int = 13

const DIR_N: int = 1
const DIR_E: int = 2
const DIR_S: int = 4
const DIR_W: int = 8

const CARDINAL_DIRS: Array[Vector2i] = [
	Vector2i(0, -1),
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 0),
]

const DIR_BITS: Array[int] = [DIR_N, DIR_E, DIR_S, DIR_W]

const ALL_RESOURCES: Array[int] = [
	ResId.BRINE,
	ResId.WATER,
	ResId.HEAVY_BRINE,
	ResId.SALT,
	ResId.BITTERN,
	ResId.SILT,
	ResId.SEAGLASS,
]


static func kind_from_name(raw_name: String) -> int:
	match raw_name.to_upper():
		"PUMP":
			return MachineKind.PUMP
		"STILL":
			return MachineKind.STILL
		"EVAPORATOR":
			return MachineKind.EVAPORATOR
		"DREDGER":
			return MachineKind.DREDGER
		"KILN":
			return MachineKind.KILN
		"DOME":
			return MachineKind.DOME
		"FLOODGATE":
			return MachineKind.FLOODGATE
	return -1


static func kind_to_name(kind: int) -> String:
	match kind:
		MachineKind.PUMP:
			return "PUMP"
		MachineKind.STILL:
			return "STILL"
		MachineKind.EVAPORATOR:
			return "EVAPORATOR"
		MachineKind.DREDGER:
			return "DREDGER"
		MachineKind.KILN:
			return "KILN"
		MachineKind.DOME:
			return "DOME"
		MachineKind.FLOODGATE:
			return "FLOODGATE"
	return "UNKNOWN"


static func kind_to_i18n_key(kind: int) -> String:
	return "BW_MACH_" + kind_to_name(kind)


static func res_to_i18n_key(res_id: int) -> String:
	match res_id:
		ResId.BRINE:
			return "BW_RES_BRINE"
		ResId.WATER:
			return "BW_RES_WATER"
		ResId.HEAVY_BRINE:
			return "BW_RES_HEAVY_BRINE"
		ResId.SALT:
			return "BW_RES_SALT"
		ResId.BITTERN:
			return "BW_RES_BITTERN"
		ResId.SILT:
			return "BW_RES_SILT"
		ResId.SEAGLASS:
			return "BW_RES_SEAGLASS"
	return "BW_TITLE"


static func is_amphibious(kind: int) -> bool:
	return kind == MachineKind.PUMP or kind == MachineKind.DREDGER


static func is_immovable(kind: int) -> bool:
	return kind == MachineKind.DOME or kind == MachineKind.FLOODGATE


static func is_valid_elevation(kind: int, elev: int) -> bool:
	match kind:
		MachineKind.PUMP:
			return elev == TileElev.SEA
		MachineKind.DREDGER:
			return elev == TileElev.SEA or elev == TileElev.SHOAL
		MachineKind.STILL, MachineKind.EVAPORATOR, MachineKind.KILN:
			return elev == TileElev.SHOAL or elev == TileElev.HIGH
		MachineKind.DOME, MachineKind.FLOODGATE:
			return elev == TileElev.HIGH
	return false


static func get_craft_period(kind: int, salt_boost: bool) -> int:
	match kind:
		MachineKind.PUMP:
			return PUMP_PERIOD
		MachineKind.DREDGER:
			return DREDGER_PERIOD
		MachineKind.STILL, MachineKind.EVAPORATOR, MachineKind.KILN:
			return BOOSTED_CRAFT_PERIOD if salt_boost else BASE_CRAFT_PERIOD
	return 0


static func get_recipe_inputs(kind: int) -> Dictionary:
	# Schema: { int ResId -> int qty }
	match kind:
		MachineKind.STILL:
			return {ResId.BRINE: 4}
		MachineKind.EVAPORATOR:
			return {ResId.HEAVY_BRINE: 2}
		MachineKind.KILN:
			return {ResId.BITTERN: 1, ResId.SILT: 2}
	return {}


static func get_recipe_outputs(kind: int) -> Dictionary:
	# Schema: { int ResId -> int qty }
	match kind:
		MachineKind.PUMP:
			return {ResId.BRINE: 1}
		MachineKind.STILL:
			return {ResId.WATER: 2, ResId.HEAVY_BRINE: 2}
		MachineKind.EVAPORATOR:
			return {ResId.SALT: 1, ResId.BITTERN: 1}
		MachineKind.DREDGER:
			return {ResId.SILT: 1}
		MachineKind.KILN:
			return {ResId.SEAGLASS: 1}
	return {}


static func machine_accepts_res(kind: int, res_id: int) -> bool:
	match kind:
		MachineKind.STILL:
			return res_id == ResId.BRINE
		MachineKind.EVAPORATOR:
			return res_id == ResId.HEAVY_BRINE
		MachineKind.KILN:
			return res_id == ResId.BITTERN or res_id == ResId.SILT
		MachineKind.DOME:
			return res_id == ResId.WATER or res_id == ResId.SALT
		MachineKind.FLOODGATE:
			return res_id == ResId.SEAGLASS
	return false


static func get_dome_water_demand(cycle_num: int) -> int:
	return DOME_WATER_T1 if cycle_num < SPRING_TIDE_START else DOME_WATER_T2
