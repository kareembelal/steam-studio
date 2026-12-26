class_name IsoCamera
extends Camera2D
## Smooth bounds-clamped isometric camera with mouse, keyboard, and Steam Deck stick support.

const MIN_ZOOM: float = 0.65
const MAX_ZOOM: float = 1.65
const ZOOM_STEP: float = 0.12
const PAN_SPEED: float = 520.0

var target_zoom: float = 0.92
var min_bounds: Vector2 = Vector2(-960.0, -80.0)
var max_bounds: Vector2 = Vector2(960.0, 1080.0)
var _dragging_pan: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	zoom = Vector2(target_zoom, target_zoom)
	position = Vector2(0.0, 480.0)


func center_on_grid(grid_size: Vector2i) -> void:
	var mid_x: float = float(grid_size.x - 1) * 0.5
	var mid_y: float = float(grid_size.y - 1) * 0.5
	position = Vector2((mid_x - mid_y) * 64.0, (mid_x + mid_y) * 32.0)
	var span_x: float = float(grid_size.x + grid_size.y) * 44.0
	var span_y: float = float(grid_size.x + grid_size.y) * 34.0
	min_bounds = Vector2(-span_x, -120.0)
	max_bounds = Vector2(span_x, span_y + 160.0)


func _process(delta: float) -> void:
	var move_vec: Vector2 = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_vec.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_vec.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_vec.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_vec.x += 1.0

	var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	var joy_y: float = Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	if absf(joy_x) > 0.2:
		move_vec.x += joy_x
	if absf(joy_y) > 0.2:
		move_vec.y += joy_y

	if move_vec.length_squared() > 0.001:
		var inv_zoom: float = 1.0 / maxf(zoom.x, 0.25)
		position += move_vec.normalized() * PAN_SPEED * inv_zoom * delta
		_clamp_position()

	var cur_z: float = lerpf(zoom.x, target_zoom, clampf(delta * 14.0, 0.0, 1.0))
	zoom = Vector2(cur_z, cur_z)


func handle_pan_zoom_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			adjust_zoom(ZOOM_STEP)
			return true
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			adjust_zoom(-ZOOM_STEP)
			return true
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging_pan = mb.pressed
			_last_mouse_pos = mb.position
			return true
	elif event is InputEventMouseMotion and _dragging_pan:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var delta_px: Vector2 = mm.position - _last_mouse_pos
		_last_mouse_pos = mm.position
		position -= delta_px / maxf(zoom.x, 0.25)
		_clamp_position()
		return true
	return false


func adjust_zoom(step_delta: float) -> void:
	target_zoom = clampf(target_zoom + step_delta, MIN_ZOOM, MAX_ZOOM)


func _clamp_position() -> void:
	position.x = clampf(position.x, min_bounds.x, max_bounds.x)
	position.y = clampf(position.y, min_bounds.y, max_bounds.y)
