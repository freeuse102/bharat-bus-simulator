extends CanvasLayer
## Android landscape touch HUD with multi-touch drag for 360° cabin/chase camera look,
## steering buttons, gas/brake pedals, D/N/R gears, door, horn, indicators, lights, minimap, and contextual Dhaba/Fuel buttons.

signal refuel_requested(active: bool)
signal context_action_pressed(action_id: String)
signal menu_requested()

const MinimapScript = preload("res://scripts/ui/minimap.gd")
const SteeringWheelScript = preload("res://scripts/ui/steering_wheel.gd")

var bus
var atmosphere
var minimap: Control
var steering_wheel: Control
var _steer_row: Control
var _btn_steer_mode: Button
var _btn_sky: Button
var _use_wheel: bool = false

var _lbl_speed: Label
var _lbl_gear: Label
var _lbl_wallet: Label
var _lbl_pax: Label
var _lbl_fuel: Label
var _fuel_bar: ProgressBar
var _lbl_guide: Label
var _lbl_toast: Label
var _toast_timer: float = 0.0
var _btn_door: Button
var _btn_cam: Button
var _btn_lights: Button
var _btn_context: Button
var _context_id: String = ""
var _btn_g_d: Button
var _btn_g_n: Button
var _btn_g_r: Button

var _hold_left: bool = false
var _hold_right: bool = false
var _left_touch_idx: int = -1
var _right_touch_idx: int = -1
var _hold_gas: bool = false
var _hold_brake: bool = false
var _hold_refuel: bool = false

var _drag_touch_idx: int = -1
var _last_mouse_drag: bool = false

func _make_style(bg: Color, border: Color, radius: int = 12, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	return sb

func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 16) -> void:
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 12, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.12), border.lightened(0.15), 12, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(border.darkened(0.15), Color.WHITE, 12, 2))
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.focus_mode = Control.FOCUS_NONE

func setup(player_bus, traffic_mgr: Node, passenger_mgr: Node, atmo_mgr = null) -> void:
	bus = player_bus
	atmosphere = atmo_mgr
	layer = 5

	var root := Control.new()
	root.name = "HUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	root.gui_input.connect(_on_look_area_input)
	add_child(root)

	# --- TOP-LEFT: GPS MINIMAP ---
	minimap = Control.new()
	minimap.set_script(MinimapScript)
	minimap.position = Vector2(14, 14)
	minimap.size = Vector2(158, 158)
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.player_bus = player_bus
	minimap.traffic_mgr = traffic_mgr
	minimap.passenger_mgr = passenger_mgr
	root.add_child(minimap)

	# --- TOP-CENTER STATUS BAR ---
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.5
	top_bar.anchor_right = 0.5
	top_bar.offset_left = -265
	top_bar.offset_right = 265
	top_bar.offset_top = 12
	top_bar.offset_bottom = 66
	top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.10, 0.16, 0.84), Color(0.96, 0.72, 0.20, 0.9), 14, 2))
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	top_bar.add_child(hbox)

	_lbl_wallet = _make_label("₹%d" % GameState.money, 18, Color(0.45, 1.0, 0.55))
	_lbl_pax = _make_label("SAWARI: 0", 17, Color(1.0, 0.88, 0.42))
	var fuel_box := VBoxContainer.new()
	fuel_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_lbl_fuel = _make_label("DIESEL 68%", 12, Color(0.65, 0.90, 1.0))
	_fuel_bar = ProgressBar.new()
	_fuel_bar.custom_minimum_size = Vector2(106, 12)
	_fuel_bar.show_percentage = false
	_fuel_bar.max_value = 100.0
	_fuel_bar.value = 68.0
	fuel_box.add_child(_lbl_fuel)
	fuel_box.add_child(_fuel_bar)
	hbox.add_child(_lbl_wallet)
	hbox.add_child(_lbl_pax)
	hbox.add_child(fuel_box)

	# Next stop guidance pill directly under top bar
	_lbl_guide = _make_label("Lucknow Bay 1: Open DOOR to board sawari!", 14, Color(1.0, 0.96, 0.82))
	_lbl_guide.anchor_left = 0.5
	_lbl_guide.anchor_right = 0.5
	_lbl_guide.offset_left = -280
	_lbl_guide.offset_right = 280
	_lbl_guide.offset_top = 72
	_lbl_guide.offset_bottom = 96
	_lbl_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_lbl_guide)

	# Toast Banner
	_lbl_toast = _make_label("", 17, Color(1.0, 0.94, 0.45))
	_lbl_toast.anchor_left = 0.5
	_lbl_toast.anchor_right = 0.5
	_lbl_toast.offset_left = -320
	_lbl_toast.offset_right = 320
	_lbl_toast.offset_top = 112
	_lbl_toast.offset_bottom = 148
	_lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_lbl_toast)

	# --- TOP-RIGHT UTILITY BUTTONS ---
	var util_row := HBoxContainer.new()
	util_row.anchor_left = 1.0
	util_row.anchor_right = 1.0
	util_row.offset_left = -268
	util_row.offset_right = -14
	util_row.offset_top = 12
	util_row.offset_bottom = 52
	util_row.add_theme_constant_override("separation", 6)
	root.add_child(util_row)

	_btn_sky = Button.new()
	_btn_sky.text = "RAIN" if (atmosphere != null and atmosphere.is_raining()) else "SKY"
	_btn_sky.custom_minimum_size = Vector2(92, 38)
	_style_btn(_btn_sky, Color(0.10, 0.22, 0.36, 0.88), Color(0.50, 0.82, 1.0), 12)
	_btn_sky.pressed.connect(func():
		if atmosphere != null:
			atmosphere.cycle_mode()
			_btn_sky.text = atmosphere.get_mode_name()
	)
	util_row.add_child(_btn_sky)

	var btn_mute := Button.new()
	btn_mute.text = "SFX"
	btn_mute.custom_minimum_size = Vector2(58, 38)
	_style_btn(btn_mute, Color(0.10, 0.14, 0.22, 0.85), Color(0.55, 0.72, 0.90), 13)
	btn_mute.pressed.connect(func():
		AudioManager.set_muted(not AudioManager.is_muted())
		btn_mute.text = "MUTE" if AudioManager.is_muted() else "SFX"
	)
	util_row.add_child(btn_mute)

	var btn_menu := Button.new()
	btn_menu.text = "MENU"
	btn_menu.custom_minimum_size = Vector2(78, 38)
	_style_btn(btn_menu, Color(0.18, 0.12, 0.14, 0.85), Color(0.95, 0.48, 0.36), 13)
	btn_menu.pressed.connect(func(): menu_requested.emit())
	util_row.add_child(btn_menu)

	# --- RIGHT-EDGE ACTION CONTROLS: CAM, DOOR, LIGHTS/DIPPER, HORN/MUSICAL ---
	var act_col := VBoxContainer.new()
	act_col.anchor_left = 1.0
	act_col.anchor_right = 1.0
	act_col.offset_left = -132
	act_col.offset_right = -14
	act_col.offset_top = 68
	act_col.offset_bottom = 358
	act_col.add_theme_constant_override("separation", 8)
	root.add_child(act_col)

	_btn_cam = Button.new()
	_btn_cam.text = "CAM\nCHASE"
	_btn_cam.custom_minimum_size = Vector2(114, 52)
	_style_btn(_btn_cam, Color(0.08, 0.18, 0.30, 0.88), Color(0.32, 0.76, 0.98), 13)
	_btn_cam.pressed.connect(func():
		bus.cycle_camera()
		_btn_cam.text = "CAM\n%s" % bus.get_camera_mode_name()
	)
	act_col.add_child(_btn_cam)

	_btn_door = Button.new()
	_btn_door.text = "DOOR\nCLOSED"
	_btn_door.custom_minimum_size = Vector2(114, 52)
	_style_btn(_btn_door, Color(0.24, 0.16, 0.08, 0.88), Color(0.96, 0.72, 0.24), 13)
	_btn_door.pressed.connect(func(): bus.toggle_door())
	act_col.add_child(_btn_door)

	var light_row := HBoxContainer.new()
	light_row.add_theme_constant_override("separation", 6)
	act_col.add_child(light_row)

	_btn_lights = Button.new()
	_btn_lights.text = "LIGHT"
	_btn_lights.custom_minimum_size = Vector2(58, 42)
	_style_btn(_btn_lights, Color(0.14, 0.20, 0.12, 0.88), Color(0.98, 0.92, 0.44), 12)
	_btn_lights.pressed.connect(func():
		bus.toggle_headlights()
		_btn_lights.text = "LIGHT" if bus.headlights_on else "OFF"
	)
	light_row.add_child(_btn_lights)

	var btn_dip := Button.new()
	btn_dip.text = "DIP"
	btn_dip.custom_minimum_size = Vector2(50, 42)
	_style_btn(btn_dip, Color(0.12, 0.20, 0.34, 0.90), Color(0.65, 0.92, 1.0), 12)
	btn_dip.pressed.connect(func(): bus.trigger_dipper())
	light_row.add_child(btn_dip)

	var horn_row := HBoxContainer.new()
	horn_row.add_theme_constant_override("separation", 6)
	act_col.add_child(horn_row)

	var btn_horn := Button.new()
	btn_horn.text = "HORN"
	btn_horn.custom_minimum_size = Vector2(64, 52)
	_style_btn(btn_horn, Color(0.68, 0.28, 0.04, 0.92), Color(1.0, 0.80, 0.18), 14)
	btn_horn.button_down.connect(func(): bus.blast_horn())
	horn_row.add_child(btn_horn)

	var btn_horn2 := Button.new()
	btn_horn2.text = "♫"
	btn_horn2.custom_minimum_size = Vector2(44, 52)
	_style_btn(btn_horn2, Color(0.46, 0.18, 0.52, 0.92), Color(0.98, 0.72, 1.0), 20)
	btn_horn2.button_down.connect(func(): bus.blast_musical_horn())
	horn_row.add_child(btn_horn2)

	# --- BOTTOM-LEFT: INDICATORS + WHEEL/ARROWS TOGGLE + BOTH CONTROLS ---
	var ind_row := HBoxContainer.new()
	ind_row.anchor_top = 1.0
	ind_row.anchor_bottom = 1.0
	ind_row.offset_left = 18
	ind_row.offset_right = 310
	ind_row.offset_top = -238
	ind_row.offset_bottom = -194
	ind_row.add_theme_constant_override("separation", 6)
	root.add_child(ind_row)

	var btn_il := Button.new()
	btn_il.text = "◄ IND"
	btn_il.custom_minimum_size = Vector2(64, 38)
	_style_btn(btn_il, Color(0.10, 0.14, 0.20, 0.85), Color(0.98, 0.68, 0.14), 12)
	btn_il.pressed.connect(func(): bus.toggle_left_indicator())
	ind_row.add_child(btn_il)

	var btn_hz := Button.new()
	btn_hz.text = "▲"
	btn_hz.custom_minimum_size = Vector2(44, 38)
	_style_btn(btn_hz, Color(0.28, 0.10, 0.10, 0.85), Color(1.0, 0.36, 0.24), 14)
	btn_hz.pressed.connect(func(): bus.toggle_hazard())
	ind_row.add_child(btn_hz)

	var btn_ir := Button.new()
	btn_ir.text = "IND ►"
	btn_ir.custom_minimum_size = Vector2(64, 38)
	_style_btn(btn_ir, Color(0.10, 0.14, 0.20, 0.85), Color(0.98, 0.68, 0.14), 12)
	btn_ir.pressed.connect(func(): bus.toggle_right_indicator())
	ind_row.add_child(btn_ir)

	_btn_steer_mode = Button.new()
	_btn_steer_mode.text = "WHEEL"
	_btn_steer_mode.custom_minimum_size = Vector2(74, 38)
	_style_btn(_btn_steer_mode, Color(0.12, 0.24, 0.36, 0.90), Color(0.45, 0.88, 1.0), 12)
	_btn_steer_mode.pressed.connect(func():
		_use_wheel = not _use_wheel
		steering_wheel.visible = _use_wheel
		_steer_row.visible = not _use_wheel
		_btn_steer_mode.text = "ARROWS" if _use_wheel else "WHEEL"
		_hold_left = false
		_hold_right = false
	)
	ind_row.add_child(_btn_steer_mode)

	# Virtual Interactive Steering Wheel (default toggleable right here!)
	steering_wheel = Control.new()
	steering_wheel.set_script(SteeringWheelScript)
	steering_wheel.anchor_top = 1.0
	steering_wheel.anchor_bottom = 1.0
	steering_wheel.offset_left = 20
	steering_wheel.offset_right = 204
	steering_wheel.offset_top = -188
	steering_wheel.offset_bottom = -8
	steering_wheel.visible = _use_wheel
	root.add_child(steering_wheel)

	# Multitouch-safe Left / Right Arrow Buttons!
	_steer_row = HBoxContainer.new()
	_steer_row.anchor_top = 1.0
	_steer_row.anchor_bottom = 1.0
	_steer_row.offset_left = 18
	_steer_row.offset_right = 278
	_steer_row.offset_top = -132
	_steer_row.offset_bottom = -22
	_steer_row.add_theme_constant_override("separation", 16)
	root.add_child(_steer_row)

	var btn_l := Button.new()
	btn_l.text = "◀"
	btn_l.custom_minimum_size = Vector2(118, 102)
	_style_btn(btn_l, Color(0.08, 0.14, 0.22, 0.86), Color(0.96, 0.72, 0.20), 34)
	btn_l.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch:
			if ev.pressed:
				_left_touch_idx = ev.index; _hold_left = true
			elif ev.index == _left_touch_idx:
				_left_touch_idx = -1; _hold_left = false
		elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_hold_left = ev.pressed
	)
	btn_l.mouse_exited.connect(func(): if _left_touch_idx == -1: _hold_left = false)
	_steer_row.add_child(btn_l)

	var btn_r := Button.new()
	btn_r.text = "▶"
	btn_r.custom_minimum_size = Vector2(118, 102)
	_style_btn(btn_r, Color(0.08, 0.14, 0.22, 0.86), Color(0.96, 0.72, 0.20), 34)
	btn_r.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventScreenTouch:
			if ev.pressed:
				_right_touch_idx = ev.index; _hold_right = true
			elif ev.index == _right_touch_idx:
				_right_touch_idx = -1; _hold_right = false
		elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_hold_right = ev.pressed
	)
	btn_r.mouse_exited.connect(func(): if _right_touch_idx == -1: _hold_right = false)
	_steer_row.add_child(btn_r)

	# --- BOTTOM-CENTER: SPEEDOMETER + CONTEXTUAL ACTION BUTTON ---
	_btn_context = Button.new()
	_btn_context.anchor_left = 0.5
	_btn_context.anchor_right = 0.5
	_btn_context.anchor_top = 1.0
	_btn_context.anchor_bottom = 1.0
	_btn_context.offset_left = -165
	_btn_context.offset_right = 165
	_btn_context.offset_top = -182
	_btn_context.offset_bottom = -124
	_btn_context.visible = false
	_style_btn(_btn_context, Color(0.10, 0.44, 0.24, 0.94), Color(0.42, 1.0, 0.62), 16)
	_btn_context.button_down.connect(func():
		if _context_id == "refuel":
			_hold_refuel = true
			refuel_requested.emit(true)
		else:
			context_action_pressed.emit(_context_id)
	)
	_btn_context.button_up.connect(func():
		if _hold_refuel:
			_hold_refuel = false
			refuel_requested.emit(false)
	)
	root.add_child(_btn_context)

	var dash_panel := PanelContainer.new()
	dash_panel.anchor_left = 0.5
	dash_panel.anchor_right = 0.5
	dash_panel.anchor_top = 1.0
	dash_panel.anchor_bottom = 1.0
	dash_panel.offset_left = -112
	dash_panel.offset_right = 112
	dash_panel.offset_top = -102
	dash_panel.offset_bottom = -18
	dash_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.08, 0.14, 0.86), Color(0.96, 0.72, 0.20), 14, 2))
	dash_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dash_panel)

	var dv := VBoxContainer.new()
	dv.alignment = BoxContainer.ALIGNMENT_CENTER
	dash_panel.add_child(dv)
	_lbl_speed = _make_label("0 KM/H", 28, Color(0.32, 0.98, 0.76))
	_lbl_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_gear = _make_label("GEAR D1", 15, Color(1.0, 0.84, 0.36))
	_lbl_gear.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dv.add_child(_lbl_speed)
	dv.add_child(_lbl_gear)

	# --- BOTTOM-RIGHT: GEARS (D / N / R) + BRAKE + GAS PEDALS ---
	var gear_row := HBoxContainer.new()
	gear_row.anchor_left = 1.0
	gear_row.anchor_right = 1.0
	gear_row.anchor_top = 1.0
	gear_row.anchor_bottom = 1.0
	gear_row.offset_left = -250
	gear_row.offset_right = -18
	gear_row.offset_top = -238
	gear_row.offset_bottom = -194
	gear_row.add_theme_constant_override("separation", 8)
	root.add_child(gear_row)

	_btn_g_r = Button.new()
	_btn_g_r.text = "R"
	_btn_g_r.custom_minimum_size = Vector2(68, 40)
	_style_btn(_btn_g_r, Color(0.14, 0.16, 0.22, 0.88), Color(0.95, 0.42, 0.34), 16)
	_btn_g_r.pressed.connect(func(): bus.cycle_gear(-1))
	gear_row.add_child(_btn_g_r)

	_btn_g_n = Button.new()
	_btn_g_n.text = "N"
	_btn_g_n.custom_minimum_size = Vector2(68, 40)
	_style_btn(_btn_g_n, Color(0.14, 0.16, 0.22, 0.88), Color(0.98, 0.82, 0.28), 16)
	_btn_g_n.pressed.connect(func(): bus.cycle_gear(0))
	gear_row.add_child(_btn_g_n)

	_btn_g_d = Button.new()
	_btn_g_d.text = "D"
	_btn_g_d.custom_minimum_size = Vector2(68, 40)
	_style_btn(_btn_g_d, Color(0.12, 0.36, 0.20, 0.94), Color(0.40, 1.0, 0.56), 16)
	_btn_g_d.pressed.connect(func(): bus.cycle_gear(1))
	gear_row.add_child(_btn_g_d)

	var pedal_row := HBoxContainer.new()
	pedal_row.anchor_left = 1.0
	pedal_row.anchor_right = 1.0
	pedal_row.anchor_top = 1.0
	pedal_row.anchor_bottom = 1.0
	pedal_row.offset_left = -256
	pedal_row.offset_right = -18
	pedal_row.offset_top = -184
	pedal_row.offset_bottom = -20
	pedal_row.add_theme_constant_override("separation", 16)
	root.add_child(pedal_row)

	var btn_brake := Button.new()
	btn_brake.text = "BRAKE"
	btn_brake.custom_minimum_size = Vector2(106, 128)
	_style_btn(btn_brake, Color(0.42, 0.08, 0.08, 0.90), Color(1.0, 0.36, 0.28), 17)
	btn_brake.button_down.connect(func(): _hold_brake = true)
	btn_brake.button_up.connect(func(): _hold_brake = false)
	pedal_row.add_child(btn_brake)

	var btn_gas := Button.new()
	btn_gas.text = "RACE\n▲"
	btn_gas.custom_minimum_size = Vector2(114, 154)
	_style_btn(btn_gas, Color(0.08, 0.36, 0.16, 0.92), Color(0.42, 1.0, 0.58), 18)
	btn_gas.button_down.connect(func(): _hold_gas = true)
	btn_gas.button_up.connect(func(): _hold_gas = false)
	pedal_row.add_child(btn_gas)

	# Wire GameState toast & door signal
	GameState.toast_requested.connect(_on_toast)
	bus.door_state_changed.connect(_on_door_ui)
	bus.camera_changed.connect(func(nm): _btn_cam.text = "CAM\n%s" % nm)

func _make_label(txt: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _on_toast(msg: String, col: Color) -> void:
	_lbl_toast.text = msg
	_lbl_toast.add_theme_color_override("font_color", col)
	_toast_timer = 3.6

func _on_door_ui(is_open: bool) -> void:
	if is_open:
		_btn_door.text = "DOOR\nOPEN"
		_style_btn(_btn_door, Color(0.10, 0.42, 0.22, 0.94), Color(0.45, 1.0, 0.60), 13)
	else:
		_btn_door.text = "DOOR\nCLOSED"
		_style_btn(_btn_door, Color(0.24, 0.16, 0.08, 0.88), Color(0.96, 0.72, 0.24), 13)

func set_context_prompt(id: String, text_label: String, is_orange: bool = false) -> void:
	_context_id = id
	if id == "":
		_btn_context.visible = false
		if _hold_refuel:
			_hold_refuel = false
			refuel_requested.emit(false)
		return
	_btn_context.visible = true
	_btn_context.text = text_label
	if is_orange:
		_style_btn(_btn_context, Color(0.56, 0.24, 0.04, 0.94), Color(1.0, 0.78, 0.22), 15)
	else:
		_style_btn(_btn_context, Color(0.10, 0.42, 0.24, 0.94), Color(0.42, 1.0, 0.62), 15)

func set_guide_text(txt: String) -> void:
	_lbl_guide.text = txt

func _on_look_area_input(event: InputEvent) -> void:
	if bus == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _drag_touch_idx == -1:
			_drag_touch_idx = event.index
		elif not event.pressed and event.index == _drag_touch_idx:
			_drag_touch_idx = -1
	elif event is InputEventScreenDrag and event.index == _drag_touch_idx:
		bus.add_camera_look(event.relative.x, event.relative.y)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_last_mouse_drag = event.pressed
	elif event is InputEventMouseMotion and _last_mouse_drag:
		bus.add_camera_look(event.relative.x, event.relative.y)

func _process(delta: float) -> void:
	if bus == null:
		return
	if _use_wheel and steering_wheel != null:
		bus.touch_steer = steering_wheel.steer_value
	else:
		bus.touch_steer = (1.0 if _hold_right else 0.0) - (1.0 if _hold_left else 0.0)
	bus.touch_throttle = 1.0 if _hold_gas else 0.0
	bus.touch_brake = 1.0 if _hold_brake else 0.0

	_lbl_speed.text = "%d KM/H" % int(round(bus.speed_kmh))
	var gtxt := "GEAR N"
	if bus.gear == -1:
		gtxt = "REVERSE"
	elif bus.gear == 1:
		gtxt = "GEAR D%d" % bus.current_display_gear
	_lbl_gear.text = gtxt

	# Highlight active gear button
	_style_btn(_btn_g_r, Color(0.54, 0.12, 0.12, 0.95) if bus.gear == -1 else Color(0.14, 0.16, 0.22, 0.80), Color(1.0, 0.44, 0.34), 16)
	_style_btn(_btn_g_n, Color(0.46, 0.36, 0.08, 0.95) if bus.gear == 0 else Color(0.14, 0.16, 0.22, 0.80), Color(1.0, 0.84, 0.32), 16)
	_style_btn(_btn_g_d, Color(0.12, 0.42, 0.22, 0.95) if bus.gear == 1 else Color(0.14, 0.16, 0.22, 0.80), Color(0.42, 1.0, 0.58), 16)

	_lbl_wallet.text = "₹%d" % GameState.money
	_lbl_pax.text = "SAWARI: %d" % GameState.passengers_on_board
	var fuel_pct := clampf((GameState.fuel_liters / maxf(1.0, GameState.max_fuel_liters)) * 100.0, 0.0, 100.0)
	_fuel_bar.value = fuel_pct
	_lbl_fuel.text = "DIESEL %d%%" % int(round(fuel_pct))

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_lbl_toast.text = ""
