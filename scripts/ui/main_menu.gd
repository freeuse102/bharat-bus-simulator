extends Node3D
## Live 3D showcase Main Menu for Bharat Bus Simulator (Sarkari Roadways vs Volvo AC 9600 selector).

const BusBuilder = preload("res://scripts/bus/bus_builder.gd")
const BusSpecs = preload("res://scripts/bus/bus_specs.gd")

var _turntable: Node3D
var _bus_holder: Node3D
var _btn_sarkari: Button
var _btn_volvo: Button
var _lbl_spec: Label

func _ready() -> void:
	_build_showcase_world()
	_build_menu_ui()
	_select_bus(GameState.selected_bus)

func _build_showcase_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.20, 0.44, 0.78)
	sm.sky_horizon_color = Color(0.95, 0.78, 0.56)
	sm.ground_horizon_color = Color(0.78, 0.65, 0.48)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34.0, -40.0, 0.0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)

	# Poly Haven PBR concrete showroom road apron
	var floor_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(120, 0.2, 120)
	floor_mi.mesh = bm
	var tf = preload("res://scripts/core/texture_factory.gd")
	floor_mi.material_override = tf.get_pbr("pbr_concrete", Vector3(18, 18, 1), 0.80, 0.0, Color(0.84, 0.82, 0.78), 1.2)
	floor_mi.position = Vector3(0, -0.1, 0)
	add_child(floor_mi)

	# Slight raised showcase platform
	var pad := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 8.4
	pm.bottom_radius = 8.9
	pm.height = 0.16
	pad.mesh = pm
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.18, 0.20, 0.24)
	pad_mat.roughness = 0.45
	pad.material_override = pad_mat
	pad.position = Vector3(0, 0.08, 0)
	add_child(pad)

	_turntable = Node3D.new()
	_turntable.position = Vector3(0, 0.16, 0)
	_turntable.rotation.y = 0.58
	add_child(_turntable)

	_bus_holder = Node3D.new()
	_turntable.add_child(_bus_holder)

	var cam := Camera3D.new()
	cam.position = Vector3(-12.5, 4.2, -13.0)
	cam.current = true
	cam.fov = 52.0
	add_child(cam)
	cam.look_at(Vector3(0.0, 2.0, 0.0), Vector3.UP)

func _build_menu_ui() -> void:
	var cl := CanvasLayer.new()
	add_child(cl)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	cl.add_child(root)

	# Title Banner (top-left tricolor accent)
	var title := Label.new()
	title.text = "BHARAT BUS SIMULATOR"
	title.position = Vector2(36, 28)
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 3)
	root.add_child(title)

	var sub := Label.new()
	sub.text = "Lucknow Bus Adda  →  NH-27 Dhaba & Fuel Pump  →  Jaipur Pink City ISBT"
	sub.position = Vector2(38, 82)
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	sub.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(sub)

	# Bottom Selection Dock
	var dock := PanelContainer.new()
	dock.anchor_left = 0.5
	dock.anchor_right = 0.5
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = -410
	dock.offset_right = 410
	dock.offset_top = -148
	dock.offset_bottom = -22
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color(0.06, 0.10, 0.18, 0.88)
	ds.border_color = Color(0.96, 0.72, 0.20)
	ds.set_border_width_all(2)
	ds.set_corner_radius_all(16)
	dock.add_theme_stylebox_override("panel", ds)
	root.add_child(dock)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	dock.add_child(hbox)

	_btn_sarkari = Button.new()
	_btn_sarkari.text = "SARKARI\nROADWAYS"
	_btn_sarkari.custom_minimum_size = Vector2(164, 78)
	_btn_sarkari.pressed.connect(func(): _select_bus("sarkari"))
	hbox.add_child(_btn_sarkari)

	_btn_volvo = Button.new()
	_btn_volvo.text = "BHARAT\nVOLVO AC 9600"
	_btn_volvo.custom_minimum_size = Vector2(174, 78)
	_btn_volvo.pressed.connect(func(): _select_bus("volvo"))
	hbox.add_child(_btn_volvo)

	_lbl_spec = Label.new()
	_lbl_spec.custom_minimum_size = Vector2(215, 78)
	_lbl_spec.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_spec.add_theme_font_size_override("font_size", 14)
	_lbl_spec.add_theme_color_override("font_color", Color(0.90, 0.94, 0.98))
	hbox.add_child(_lbl_spec)

	var btn_play := Button.new()
	btn_play.text = "DRIVE NOW ▶"
	btn_play.custom_minimum_size = Vector2(184, 78)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.10, 0.56, 0.26)
	ps.border_color = Color(0.55, 1.0, 0.65)
	ps.set_border_width_all(3)
	ps.set_corner_radius_all(12)
	btn_play.add_theme_stylebox_override("normal", ps)
	btn_play.add_theme_font_size_override("font_size", 21)
	btn_play.add_theme_color_override("font_color", Color.WHITE)
	btn_play.pressed.connect(func():
		AudioManager.play_sfx("horn", 1.02)
		GameState.start_new_trip()
		get_tree().change_scene_to_file("res://scenes/game.tscn")
	)
	hbox.add_child(btn_play)

func _style_selector(btn: Button, selected: bool, accent: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = accent.darkened(0.45) if selected else Color(0.12, 0.16, 0.24)
	s.border_color = accent if selected else Color(0.45, 0.50, 0.60)
	s.set_border_width_all(3 if selected else 1)
	s.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color.WHITE)

func _select_bus(bus_type: String) -> void:
	GameState.selected_bus = bus_type
	_style_selector(_btn_sarkari, bus_type == "sarkari", Color(0.96, 0.62, 0.16))
	_style_selector(_btn_volvo, bus_type == "volvo", Color(0.12, 0.78, 0.96))

	# Rebuild live preview mesh with rotating wheel dummies
	for c in _bus_holder.get_children():
		c.queue_free()
	var built := BusBuilder.build_bus_visuals(_bus_holder, bus_type, false)
	var sp := BusSpecs.get_specs(bus_type)
	if not bool(built.get("has_glb_exterior", false)):
		var r: float = sp["wheel_radius"]
		for wp in [
			Vector3(-sp["wheel_track_half"], r, sp["front_axle_z"]),
			Vector3(sp["wheel_track_half"], r, sp["front_axle_z"]),
			Vector3(-sp["wheel_track_half"], r, sp["rear_axle_z"]),
			Vector3(sp["wheel_track_half"], r, sp["rear_axle_z"]),
		]:
			var dummy := VehicleWheel3D.new()
			dummy.position = wp
			BusBuilder.add_wheel_mesh(dummy, r, 0.34)
			_bus_holder.add_child(dummy)

	_lbl_spec.text = "%s\nTop Speed: %d km/h\nWeight: %.1f Tons\nDoor: Left Pneumatic" % [
		sp["name"], int(sp["max_speed_kmh"]), float(sp["mass"]) / 1000.0
	]

func _process(delta: float) -> void:
	if _turntable != null:
		_turntable.rotation.y += delta * 0.28
