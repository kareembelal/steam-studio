class_name DeckInputMap
extends Node
## Keyboard and Steam Deck 1280x800 gamepad/D-pad navigation controller for Lantern Charter.

signal cursor_moved(delta: Vector2i)
signal confirm_pressed
signal undo_pressed
signal toggle_stage_pressed
signal pause_pressed
signal cycle_selection(direction: int)
signal select_hotkey(index: int)
signal commit_shortcut_pressed


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		_handle_key(ke)
	elif event is InputEventJoypadButton:
		var jb: InputEventJoypadButton = event as InputEventJoypadButton
		if not jb.pressed:
			return
		_handle_joy_button(jb.button_index)


func _handle_key(ke: InputEventKey) -> void:
	match ke.keycode:
		KEY_ESCAPE:
			pause_pressed.emit()
		KEY_TAB:
			toggle_stage_pressed.emit()
		KEY_Z:
			undo_pressed.emit()
		KEY_1:
			select_hotkey.emit(0)
		KEY_2:
			select_hotkey.emit(1)
		KEY_3:
			select_hotkey.emit(2)
		KEY_4:
			select_hotkey.emit(3)
		KEY_5:
			select_hotkey.emit(4)
		KEY_Q:
			cycle_selection.emit(-1)
		KEY_E:
			cycle_selection.emit(1)
		KEY_W, KEY_UP:
			cursor_moved.emit(Vector2i(0, -1))
		KEY_S, KEY_DOWN:
			cursor_moved.emit(Vector2i(0, 1))
		KEY_A, KEY_LEFT:
			cursor_moved.emit(Vector2i(-1, 0))
		KEY_D, KEY_RIGHT:
			cursor_moved.emit(Vector2i(1, 0))
		KEY_SPACE:
			confirm_pressed.emit()
		KEY_ENTER, KEY_KP_ENTER:
			if ke.shift_pressed:
				commit_shortcut_pressed.emit()
			else:
				confirm_pressed.emit()


func _handle_joy_button(button_idx: int) -> void:
	match button_idx:
		JOY_BUTTON_DPAD_UP:
			cursor_moved.emit(Vector2i(0, -1))
		JOY_BUTTON_DPAD_DOWN:
			cursor_moved.emit(Vector2i(0, 1))
		JOY_BUTTON_DPAD_LEFT:
			cursor_moved.emit(Vector2i(-1, 0))
		JOY_BUTTON_DPAD_RIGHT:
			cursor_moved.emit(Vector2i(1, 0))
		JOY_BUTTON_A:
			confirm_pressed.emit()
		JOY_BUTTON_B:
			undo_pressed.emit()
		JOY_BUTTON_Y:
			toggle_stage_pressed.emit()
		JOY_BUTTON_START:
			pause_pressed.emit()
		JOY_BUTTON_LEFT_SHOULDER:
			cycle_selection.emit(-1)
		JOY_BUTTON_RIGHT_SHOULDER:
			cycle_selection.emit(1)
