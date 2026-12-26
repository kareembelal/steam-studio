class_name DeckInputMap
extends RefCounted
## Steam Deck (1280x800) & Desktop keyboard/gamepad shortcut mapping for BRINEWORKS (P1-08).

const TOOL_ORDER: Array[String] = [
	"INSPECT",
	"PUMP",
	"STILL",
	"EVAPORATOR",
	"DREDGER",
	"KILN",
	"PIPE",
	"ERASE",
	"BLUEPRINT",
	"RELOCATE",
]


static func tool_for_keycode(keycode: int) -> String:
	match keycode:
		KEY_Q:
			return "INSPECT"
		KEY_1:
			return "PUMP"
		KEY_2:
			return "STILL"
		KEY_3:
			return "EVAPORATOR"
		KEY_4:
			return "DREDGER"
		KEY_5:
			return "KILN"
		KEY_6:
			return "PIPE"
		KEY_X:
			return "ERASE"
		KEY_B:
			return "BLUEPRINT"
		KEY_M:
			return "RELOCATE"
	return ""


static func cycle_tool(current_tool: String, direction: int) -> String:
	var idx: int = TOOL_ORDER.find(current_tool)
	if idx < 0:
		idx = 0
	var next_idx: int = (idx + direction + TOOL_ORDER.size()) % TOOL_ORDER.size()
	return TOOL_ORDER[next_idx]


static func action_for_joy_button(button_index: int) -> String:
	# Steam Deck ergonomic bindings: LB/RB cycle tools, Y Heatmap, B Undo, A confirm/click-box
	match button_index:
		JOY_BUTTON_LEFT_SHOULDER:
			return "TOOL_PREV"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "TOOL_NEXT"
		JOY_BUTTON_Y:
			return "TOGGLE_HEATMAP"
		JOY_BUTTON_B:
			return "UNDO"
		JOY_BUTTON_X:
			return "TOGGLE_TIDE"
		JOY_BUTTON_A:
			return "DECK_ACT"
		JOY_BUTTON_START:
			return "TOGGLE_PAUSE"
		JOY_BUTTON_BACK:
			return "TOGGLE_RECIPES"
	return ""
