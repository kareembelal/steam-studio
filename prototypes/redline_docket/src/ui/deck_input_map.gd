class_name DeckInputMap
extends RefCounted
## P2-07: Keyboard + Steam Deck Gamepad/D-pad action decoder for REDLINE DOCKET.
## Guarantees full 1-tap / D-pad / keyboard parity with zero mandatory mouse drag.


static func decode_input_action(event: InputEvent) -> String:
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return ""
		return _decode_key(kev)
	if event is InputEventJoypadButton:
		var jev: InputEventJoypadButton = event as InputEventJoypadButton
		if not jev.pressed:
			return ""
		return _decode_joy(jev.button_index)
	return ""


static func _decode_key(kev: InputEventKey) -> String:
	match kev.keycode:
		KEY_ESCAPE:
			return "TOGGLE_PAUSE"
		KEY_LEFT:
			return "SCRUB_PREV"
		KEY_RIGHT:
			return "SCRUB_NEXT"
		KEY_SPACE:
			return "TOGGLE_PLAY"
		KEY_R:
			return "TOGGLE_PIN_MODE"
		KEY_Z:
			return "UNDO"
		KEY_1:
			return "TAB_0"
		KEY_2:
			return "TAB_1"
		KEY_3:
			return "TAB_2"
		KEY_4:
			return "TAB_3"
		_:
			return ""


static func _decode_joy(btn: JoyButton) -> String:
	match btn:
		JOY_BUTTON_START:
			return "TOGGLE_PAUSE"
		JOY_BUTTON_DPAD_LEFT:
			return "SCRUB_PREV"
		JOY_BUTTON_DPAD_RIGHT:
			return "SCRUB_NEXT"
		JOY_BUTTON_LEFT_SHOULDER:
			return "TAB_PREV"
		JOY_BUTTON_RIGHT_SHOULDER:
			return "TAB_NEXT"
		JOY_BUTTON_Y:
			return "TOGGLE_PIN_MODE"
		JOY_BUTTON_B:
			return "UNDO"
		JOY_BUTTON_X:
			return "TOGGLE_PLAY"
		_:
			return ""
