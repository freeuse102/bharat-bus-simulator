extends Control
## Interactive multitouch Indian bus steering wheel (leather/wood rim, chrome spokes, center horn cap).
## Smooth -360° to +360° progressive angle control with auto-spring center return!

var steer_value: float = 0.0 # -1.0 (LEFT) to +1.0 (RIGHT)
var _wheel_angle: float = 0.0
var _active_touch: int = -1
var _last_pointer_angle: float = 0.0
var _dragging_mouse: bool = false

const MAX_ANGLE_RAD := 2.85 # ~163° each direction for fast comfortable thumb steering!

func _gui_input(event: InputEvent) -> void:
	var center := size * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _active_touch == -1:
			_active_touch = event.index
			_last_pointer_angle = (event.position - center).angle()
			accept_event()
		elif not event.pressed and event.index == _active_touch:
			_active_touch = -1
			accept_event()
	elif event is InputEventScreenDrag and event.index == _active_touch:
		var ang: float = (event.position - center).angle()
		var d: float = wrapf(ang - _last_pointer_angle, -PI, PI)
		_last_pointer_angle = ang
		_wheel_angle = clampf(_wheel_angle + d * 1.15, -MAX_ANGLE_RAD, MAX_ANGLE_RAD)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging_mouse = true
			_last_pointer_angle = (event.position - center).angle()
			accept_event()
		else:
			_dragging_mouse = false
			accept_event()
	elif event is InputEventMouseMotion and _dragging_mouse:
		var ang: float = (event.position - center).angle()
		var d: float = wrapf(ang - _last_pointer_angle, -PI, PI)
		_last_pointer_angle = ang
		_wheel_angle = clampf(_wheel_angle + d * 1.15, -MAX_ANGLE_RAD, MAX_ANGLE_RAD)
		accept_event()

func _process(delta: float) -> void:
	if _active_touch == -1 and not _dragging_mouse:
		# Smooth realistic self-centering return force!
		_wheel_angle = lerpf(_wheel_angle, 0.0, clampf(delta * 6.5, 0.0, 1.0))
		if absf(_wheel_angle) < 0.01:
			_wheel_angle = 0.0
	steer_value = clampf(_wheel_angle / MAX_ANGLE_RAD, -1.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.44
	draw_circle(c, r + 6.0, Color(0.05, 0.08, 0.14, 0.52))

	# Draw rotated wheel spokes & wooden/leather Indian bus rim
	draw_set_transform(c, _wheel_angle, Vector2.ONE)
	# Outer leather rim with subtle gold stitch ring
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.16, 0.12, 0.09, 0.96), 17.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.46, 0.28, 0.14, 0.90), 8.0, true)
	# Top center alignment stripe (red/saffron classic driver tape!)
	draw_arc(Vector2.ZERO, r, -PI * 0.5 - 0.14, -PI * 0.5 + 0.14, 8, Color(1.0, 0.62, 0.14), 17.5, true)
	# 3 Brushed chrome spokes
	for a in [0.0, PI, PI * 0.5]:
		var dir := Vector2(cos(a), sin(a))
		draw_line(dir * 18.0, dir * (r - 6.0), Color(0.74, 0.78, 0.84), 11.0, true)
		draw_line(dir * 18.0, dir * (r - 6.0), Color(0.32, 0.35, 0.40), 4.0, true)
	# Center padded hub + tricolor ring
	draw_circle(Vector2.ZERO, 24.0, Color(0.12, 0.14, 0.18))
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 24, Color(0.96, 0.72, 0.20), 2.5, true)
	draw_circle(Vector2.ZERO, 10.0, Color(0.98, 0.54, 0.12))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
