class_name CutsceneDirector
extends Node3D

## Lightweight cinematic director for Bharat Bus Simulator:
## - Cinema letterbox bars
## - Smooth screen_fx shader cross-fade / blackout transitions
## - Smoothstep camera rail lerps showcasing real GLB buses & animated passengers
## - Skippable anytime via Tap / Skip button!

signal cutscene_finished(tag: String)

var _cam: Camera3D
var _canvas: CanvasLayer
var _fx_rect: ColorRect
var _fx_mat: ShaderMaterial
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _caption: Label
var _skip_btn: Button
var _active: bool = false
var _skip_requested: bool = false
var _tag: String = ""
var _pulse_val: float = 0.0
var _pulse_col: Color = Color(0.95, 0.22, 0.14)


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 900.0
	add_child(_cam)

	_canvas = CanvasLayer.new()
	_canvas.layer = 50
	add_child(_canvas)

	_fx_rect = ColorRect.new()
	_fx_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_rect.color = Color.WHITE
	if ResourceLoader.exists("res://shaders/screen_fx.gdshader"):
		_fx_mat = ShaderMaterial.new()
		_fx_mat.shader = load("res://shaders/screen_fx.gdshader")
		_fx_rect.material = _fx_mat
	else:
		_fx_rect.color = Color(0, 0, 0, 0)
	_canvas.add_child(_fx_rect)

	_bar_top = ColorRect.new()
	_bar_top.color = Color(0.01, 0.01, 0.02, 1.0)
	_bar_top.anchor_left = 0.0; _bar_top.anchor_right = 1.0
	_bar_top.anchor_top = 0.0; _bar_top.anchor_bottom = 0.0
	_bar_top.offset_bottom = 0.0
	_bar_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_bar_top)

	_bar_bot = ColorRect.new()
	_bar_bot.color = Color(0.01, 0.01, 0.02, 1.0)
	_bar_bot.anchor_left = 0.0; _bar_bot.anchor_right = 1.0
	_bar_bot.anchor_top = 1.0; _bar_bot.anchor_bottom = 1.0
	_bar_bot.offset_top = 0.0
	_bar_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_bar_bot)

	_caption = Label.new()
	_caption.anchor_left = 0.1; _caption.anchor_right = 0.9
	_caption.anchor_top = 1.0; _caption.anchor_bottom = 1.0
	_caption.offset_top = -62.0; _caption.offset_bottom = -12.0
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 18)
	_caption.add_theme_color_override("font_color", Color(1.0, 0.93, 0.68))
	_caption.visible = false
	_canvas.add_child(_caption)

	_skip_btn = Button.new()
	_skip_btn.text = "SKIP ▸"
	_skip_btn.anchor_left = 1.0; _skip_btn.anchor_right = 1.0
	_skip_btn.anchor_top = 0.0; _skip_btn.anchor_bottom = 0.0
	_skip_btn.offset_left = -124.0; _skip_btn.offset_right = -20.0
	_skip_btn.offset_top = 14.0; _skip_btn.offset_bottom = 52.0
	_skip_btn.visible = false
	_skip_btn.pressed.connect(skip)
	_canvas.add_child(_skip_btn)


func _process(delta: float) -> void:
	if _pulse_val > 0.005:
		_pulse_val = maxf(0.0, _pulse_val - delta * 2.2)
		if _fx_mat != null:
			_fx_mat.set_shader_parameter("edge_pulse", _pulse_val)
			_fx_mat.set_shader_parameter("pulse_color", _pulse_col)


func trigger_edge_pulse(strength: float, col: Color = Color(0.95, 0.22, 0.14)) -> void:
	_pulse_val = maxf(_pulse_val, clampf(strength, 0.0, 1.0))
	_pulse_col = col
	if _fx_mat != null:
		_fx_mat.set_shader_parameter("edge_pulse", _pulse_val)
		_fx_mat.set_shader_parameter("pulse_color", _pulse_col)


func set_speed_vignette(speed_ratio: float) -> void:
	if _fx_mat != null:
		var vig := lerpf(0.24, 0.50, clampf(speed_ratio, 0.0, 1.0))
		_fx_mat.set_shader_parameter("vignette_strength", vig)


func set_fade(alpha: float) -> void:
	if _fx_mat != null:
		_fx_mat.set_shader_parameter("fade_alpha", clampf(alpha, 0.0, 1.0))


func set_letterbox(show_bars: bool) -> void:
	_bar_top.offset_bottom = 66.0 if show_bars else 0.0
	_bar_bot.offset_top = -72.0 if show_bars else 0.0
	_caption.visible = show_bars
	_skip_btn.visible = show_bars


func skip() -> void:
	if _active:
		_skip_requested = true


func play_intro_departure(bus: Node3D) -> void:
	if bus == null or _active:
		return
	_tag = "intro"
	_active = true
	_skip_requested = false
	var prev_cam := get_viewport().get_camera_3d()
	_cam.current = true
	set_letterbox(true)
	set_fade(1.0)

	var bp := bus.global_position
	var shots: Array[Dictionary] = [
		{
			"from": bp + Vector3(11.0, 5.2, -16.0),
			"to": bp + Vector3(7.5, 3.0, -10.5),
			"look": bp + Vector3(0.0, 2.0, 0.0),
			"text": "Lucknow Bus Adda • NH-27 Express Service",
			"dur": 2.4,
			"fov": 52.0,
		},
		{
			"from": bp + Vector3(-8.5, 2.5, -10.0),
			"to": bp + Vector3(0.0, 4.4, 13.5),
			"look": bp + Vector3(0.0, 2.1, -3.0),
			"text": "Destination: Jaipur Pink City ISBT • Open DOOR to board sawari",
			"dur": 2.2,
			"fov": 60.0,
		},
	]
	await _run_shots(shots)
	set_letterbox(false)
	set_fade(0.0)
	_cam.current = false
	if prev_cam != null:
		prev_cam.current = true
	_active = false
	cutscene_finished.emit(_tag)


func play_arrival_celebration(bus: Node3D) -> void:
	if bus == null or _active:
		return
	_tag = "arrival"
	_active = true
	_skip_requested = false
	var prev_cam := get_viewport().get_camera_3d()
	_cam.current = true
	set_letterbox(true)
	AudioManager.play_sfx("trip_victory", -4.0, 1.0)

	var bp := bus.global_position
	var shots: Array[Dictionary] = [
		{
			"from": bp + Vector3(9.5, 3.8, -12.0),
			"to": bp + Vector3(-11.0, 5.8, -14.0),
			"look": bp + Vector3(-1.5, 2.0, 0.0),
			"text": "Jaipur Pink City ISBT • Safely Arrived!",
			"dur": 2.8,
			"fov": 54.0,
		},
	]
	await _run_shots(shots)
	set_letterbox(false)
	set_fade(0.0)
	_cam.current = false
	if prev_cam != null:
		prev_cam.current = true
	_active = false
	cutscene_finished.emit(_tag)


func _run_shots(shots: Array[Dictionary]) -> void:
	for s in shots:
		if _skip_requested:
			break
		var dur := float(s.get("dur", 2.4))
		var from_p: Vector3 = s["from"]
		var to_p: Vector3 = s["to"]
		var look_p: Vector3 = s["look"]
		_cam.fov = float(s.get("fov", 56.0))
		_caption.text = str(s.get("text", ""))
		var elapsed := 0.0
		while elapsed < dur and not _skip_requested:
			var t := clampf(elapsed / maxf(0.01, dur), 0.0, 1.0)
			var smooth_t := t * t * (3.0 - 2.0 * t)
			_cam.global_position = from_p.lerp(to_p, smooth_t)
			_cam.look_at(look_p, Vector3.UP)
			var fade := 0.0
			if elapsed < 0.35:
				fade = 1.0 - (elapsed / 0.35)
			elif dur - elapsed < 0.30:
				fade = 1.0 - ((dur - elapsed) / 0.30)
			set_fade(fade)
			await get_tree().process_frame
			elapsed += get_process_delta_time()
	set_fade(0.0)
