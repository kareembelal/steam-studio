class_name RedThreadOverlay
extends Control
## Full-desk crimson Bezier Red-Thread pin overlay with snap tension animation.
## Non-blocking (MOUSE_FILTER_IGNORE) so clicks pass seamlessly to desk instruments.

const COL_THREAD: Color = Color("#C9302C")
const COL_THREAD_HI: Color = Color("#F2ECE1")
const COL_SHADOW: Color = Color(0.05, 0.05, 0.06, 0.55)
const COL_PREVIEW: Color = Color(0.788, 0.188, 0.173, 0.75)

var _threads: Array[Dictionary] = []
var _preview_active: bool = false
var _preview_start: Vector2 = Vector2.ZERO
var _preview_end: Vector2 = Vector2.ZERO
var _snap_pulse: float = 0.0
var _pin_tex: Texture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/sprites/icon_pin_red.png"):
		_pin_tex = ResourceLoader.load("res://assets/sprites/icon_pin_red.png") as Texture2D


func _process(delta: float) -> void:
	var dirty: bool = false
	if _snap_pulse > 0.0:
		_snap_pulse = maxf(0.0, _snap_pulse - delta * 3.2)
		dirty = true
	if _preview_active:
		var mpos: Vector2 = get_local_mouse_position()
		if mpos.distance_squared_to(_preview_end) > 4.0:
			_preview_end = mpos
			dirty = true
	if dirty:
		queue_redraw()


func set_threads(thread_segments: Array[Dictionary], trigger_snap: bool = false) -> void:
	_threads = thread_segments.duplicate(true)
	if trigger_snap:
		_snap_pulse = 1.0
	queue_redraw()


func set_preview(active: bool, start_global: Vector2 = Vector2.ZERO) -> void:
	_preview_active = active
	if active:
		_preview_start = start_global - global_position
		_preview_end = get_local_mouse_position()
	queue_redraw()


func _draw() -> void:
	for idx: int in range(_threads.size()):
		var seg: Dictionary = _threads[idx]
		var p0: Vector2 = (seg.get("from", Vector2.ZERO) as Vector2) - global_position
		var p2: Vector2 = (seg.get("to", Vector2.ZERO) as Vector2) - global_position
		var is_fact: bool = bool(seg.get("is_fact", false))
		var sag: float = 28.0 + float((idx % 3) * 10)
		if idx == _threads.size() - 1 and _snap_pulse > 0.0:
			sag += sin(_snap_pulse * PI * 4.0) * 14.0 * _snap_pulse
		var ctrl: Vector2 = (p0 + p2) * 0.5 + Vector2(0.0, sag)
		_draw_bezier_thread(p0, ctrl, p2, COL_THREAD, 3.2 if is_fact else 2.2)
		_draw_pin_head(p0)
		_draw_pin_head(p2)

	if _preview_active:
		var p_ctrl: Vector2 = (_preview_start + _preview_end) * 0.5 + Vector2(0.0, 22.0)
		_draw_bezier_thread(_preview_start, p_ctrl, _preview_end, COL_PREVIEW, 2.4)
		_draw_pin_head(_preview_start)


func _draw_bezier_thread(p0: Vector2, p1: Vector2, p2: Vector2, col: Color, width: float) -> void:
	var steps: int = 20
	var pts: PackedVector2Array = PackedVector2Array()
	var sh_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var inv: float = 1.0 - t
		var pt: Vector2 = inv * inv * p0 + 2.0 * inv * t * p1 + t * t * p2
		pts.append(pt)
		sh_pts.append(pt + Vector2(2.0, 3.0))
	draw_polyline(sh_pts, COL_SHADOW, width + 1.2, true)
	draw_polyline(pts, col, width, true)
	draw_polyline(pts, Color(COL_THREAD_HI.r, COL_THREAD_HI.g, COL_THREAD_HI.b, 0.22), 1.0, true)


func _draw_pin_head(pos: Vector2) -> void:
	if _pin_tex != null:
		draw_texture_rect(_pin_tex, Rect2(pos - Vector2(10.0, 14.0), Vector2(20.0, 20.0)), false)
	else:
		draw_circle(pos + Vector2(1.0, 2.0), 6.0, COL_SHADOW)
		draw_circle(pos, 5.5, COL_THREAD)
		draw_circle(pos - Vector2(1.5, 1.5), 2.0, COL_THREAD_HI)
