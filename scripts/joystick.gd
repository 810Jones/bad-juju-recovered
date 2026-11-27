class_name Joystick
extends Control

var glow: = false


const RADIUS: = 70.0
const FOLLOW_AT: = RADIUS * 1.15
const EDGE_MARGIN: = 12.0

var value: = Vector2.ZERO
var deadzone: = 0.12
var _origin: = Vector2.ZERO
var _knob: = Vector2.ZERO
var _active: = false
var _touch_index: = -1
var right_side: = false


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_active() -> bool:
	return _active


func origin() -> Vector2:
	return _origin


func simulate_begin(p: Vector2) -> void :
	_begin(p, -9)


func simulate_drag(p: Vector2) -> void :
	_drag(p)


func simulate_end() -> void :
	_end()


func radius() -> float:
	var max_r: = minf(size.x, size.y) * 0.5 - EDGE_MARGIN
	if max_r < 8.0:
		max_r = minf(size.x, size.y) * 0.4
	return minf(RADIUS, maxf(24.0, max_r))


func rest_pos() -> Vector2:
	var r: = radius()
	var pad: = r + EDGE_MARGIN
	var x: = size.x - pad if right_side else pad
	var y: = size.y - pad
	var lo: = r
	var hi_x: = maxf(lo, size.x - r)
	var hi_y: = maxf(lo, size.y - r)
	return Vector2(clampf(x, lo, hi_x), clampf(y, lo, hi_y))


func stick_global_rect() -> Rect2:
	var r: = radius()
	var p: Vector2 = global_position + (origin() if _active else rest_pos())
	return Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0))


func _gui_input(event: InputEvent) -> void :
	if event is InputEventScreenTouch:
		if event.pressed and not _active:
			_begin(event.position, event.index)
		elif not event.pressed and event.index == _touch_index:
			_end()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position, -2)
		elif _touch_index == -2:
			_end()
	elif event is InputEventMouseMotion and _touch_index == -2 and _active:
		_drag(event.position)


func _begin(p: Vector2, index: int) -> void :
	_active = true
	_touch_index = index
	_origin = p
	_knob = p
	value = Vector2.ZERO
	queue_redraw()


func _drag(p: Vector2) -> void :
	var r: = radius()
	var d: = p - _origin

	if d.length() > r * 1.15:
		_origin = p - d.normalized() * r
		d = p - _origin
	if d.length() > r:
		d = d.normalized() * r
	_knob = _origin + d
	var mag: = d.length() / r
	var dz: = clampf(deadzone, 0.0, 0.45)
	if mag <= dz:
		value = Vector2.ZERO
	else:
		value = d.normalized() * ((mag - dz) / (1.0 - dz))
	queue_redraw()


func _end() -> void :
	_active = false
	_touch_index = -1
	value = Vector2.ZERO
	queue_redraw()


func _draw() -> void :

	var r: = radius()
	var origin: = _origin if _active else rest_pos()
	var knob: = _knob if _active else origin
	if glow:
		var g: = Color(0.42, 1.0, 0.48)
		draw_circle(origin, r, Color(0.02, 0.06, 0.03, 0.45))
		draw_arc(origin, r + 2.0, 0, TAU, 64, Color(g, 0.25), 6.0)
		draw_arc(origin, r, 0, TAU, 64, Color(g, 0.9), 2.5)
		draw_arc(origin, r * 0.62, 0, TAU, 48, Color(g, 0.25), 1.2)
		for i in 4:
			var a: = TAU * i / 4.0
			var dir: = Vector2(cos(a), sin(a))
			var tip: = origin + dir * (r - 6.0)
			draw_colored_polygon(PackedVector2Array([tip + dir * 4.0, tip - dir * 3.0 + dir.orthogonal() * 4.0, tip - dir * 3.0 - dir.orthogonal() * 4.0]), Color(g, 0.8))
		var kr: = minf(26.0, r * 0.4)
		draw_circle(knob, kr + 3.0, Color(g, 0.2))
		draw_circle(knob, kr, Color(0.1, 0.3, 0.12, 0.85))
		draw_arc(knob, kr, 0, TAU, 32, Color(g, 0.95), 2.0)
		return
	draw_circle(origin, r, Color(0.95, 0.95, 0.9, 0.16))
	draw_arc(origin, r, 0, TAU, 48, Color(0.95, 0.95, 0.9, 0.75), 3.0)
	draw_circle(knob, minf(24.0, r * 0.4), Color(1, 1, 1, 0.55))
