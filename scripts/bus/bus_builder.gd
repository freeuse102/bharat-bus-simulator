extends RefCounted
## Procedural high-detail 3D Indian bus builder (hollow interior cabin, seats, folding pneumatic door, steering wheel, lights, liveries).

const BusSpecs = preload("res://scripts/bus/bus_specs.gd")

static func _mat_color(col: Color, rough: float = 0.45, metal: float = 0.08, emit: Color = Color.BLACK, emit_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m

static func _mat_tex(path: String, rough: float = 0.42, metal: float = 0.05, emit: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.roughness = rough
	m.metallic = metal
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_energy
	return m

static func _add_box(parent: Node3D, name_s: String, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_s
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, name_s: String, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_s
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

static func build_bus_visuals(root: Node3D, bus_type: String) -> Dictionary:
	## Populates root with hollow exterior + interior cabin + lights + door + steering + seat anchors.
	var spec := BusSpecs.get_specs(bus_type)
	var L: float = spec["length"]
	var W: float = spec["width"]
	var H: float = spec["height"]
	var half_L := L * 0.5
	var half_W := W * 0.5
	var floor_y: float = spec["chassis_bottom_y"] + 0.14
	var body_top_y: float = spec["chassis_bottom_y"] + H - 0.62
	var window_bot_y: float = floor_y + 0.92
	var window_top_y: float = body_top_y - 0.28
	var wall_t := 0.10

	var mat_body := _mat_color(spec["body_color"], 0.36, 0.18 if bus_type == "volvo" else 0.08)
	var mat_roof := _mat_color(spec["roof_color"], 0.42, 0.12)
	var mat_trim := _mat_color(spec["trim_color"], 0.38, 0.14)
	var mat_accent := _mat_color(spec["accent_color"], 0.32, 0.22)
	var mat_livery := _mat_tex(spec["livery_tex"], 0.34, 0.15 if bus_type == "volvo" else 0.06)
	var mat_floor := _mat_color(Color(0.20, 0.20, 0.22), 0.78, 0.05)
	var mat_ceiling := _mat_color(Color(0.86, 0.85, 0.80), 0.65, 0.04)
	var mat_glass := _mat_color(Color(0.14, 0.28, 0.38), 0.08, 0.25, Color.BLACK, 0.0, 0.24 if bus_type == "sarkari" else 0.30)
	var mat_windshield := _mat_color(Color(0.16, 0.30, 0.40), 0.06, 0.20, Color.BLACK, 0.0, 0.16)
	var mat_seat := _mat_color(spec["seat_color"], 0.72, 0.04)
	var mat_dash := _mat_color(spec["dash_color"], 0.58, 0.12)
	var mat_chrome := _mat_color(Color(0.82, 0.84, 0.86), 0.20, 0.82)
	var mat_dark := _mat_color(Color(0.10, 0.10, 0.12), 0.70, 0.15)
	var mat_plate := _mat_tex("res://assets/textures/sign_plate.png", 0.35, 0.10)
	var mat_route := _mat_tex("res://assets/textures/sign_route_board.png", 0.30, 0.0, Color(1.0, 0.76, 0.16), 0.55)

	var body_root := Node3D.new()
	body_root.name = "BusVisuals"
	root.add_child(body_root)

	# --- 1. UNDERBODY & FLOOR ---
	_add_box(body_root, "ChassisFloor", Vector3(W - 0.16, 0.18, L - 0.12), Vector3(0, floor_y - 0.09, 0), mat_floor)
	_add_box(body_root, "UnderSkirt", Vector3(W - 0.30, 0.30, L - 0.80), Vector3(0, floor_y - 0.26, 0), mat_dark)
	# Front & Rear bumpers
	_add_box(body_root, "FrontBumper", Vector3(W + 0.06, 0.36, 0.34), Vector3(0, floor_y - 0.02, -half_L - 0.06), mat_trim)
	_add_box(body_root, "RearBumper", Vector3(W + 0.04, 0.34, 0.30), Vector3(0, floor_y - 0.02, half_L + 0.05), mat_trim)

	# --- 2. LOWER SIDE WALLS (with front-left doorway cutout on -X!) ---
	var lower_h := window_bot_y - floor_y
	var lower_y := floor_y + lower_h * 0.5
	var door_z: float = spec["door_z"]
	var door_w := 1.06
	var door_rear_z := door_z + door_w * 0.5
	var door_front_z := door_z - door_w * 0.5

	# Right side wall (+X) solid full length
	_add_box(body_root, "WallRightLower", Vector3(wall_t, lower_h, L), Vector3(half_W - wall_t * 0.5, lower_y, 0), mat_livery)
	# Left side wall (-X) split around front passenger door
	var left_rear_len := half_L - door_rear_z
	var left_rear_cz := door_rear_z + left_rear_len * 0.5
	_add_box(body_root, "WallLeftLowerRear", Vector3(wall_t, lower_h, left_rear_len), Vector3(-half_W + wall_t * 0.5, lower_y, left_rear_cz), mat_livery)
	var left_front_len := door_front_z - (-half_L)
	if left_front_len > 0.12:
		_add_box(body_root, "WallLeftLowerFront", Vector3(wall_t, lower_h, left_front_len), Vector3(-half_W + wall_t * 0.5, lower_y, -half_L + left_front_len * 0.5), mat_trim)

	# Side livery decorative lower skirt decals for Volvo/Sarkari visibility on both sides
	var skirt_h := 0.52
	_add_box(body_root, "SkirtRight", Vector3(0.03, skirt_h, L - 0.2), Vector3(half_W + 0.005, floor_y + skirt_h * 0.42, 0), mat_trim)
	_add_box(body_root, "SkirtLeftRear", Vector3(0.03, skirt_h, left_rear_len - 0.06), Vector3(-half_W - 0.005, floor_y + skirt_h * 0.42, left_rear_cz), mat_trim)

	# --- 3. WINDOW BAND & PILLARS ---
	var win_h := window_top_y - window_bot_y
	var win_y := window_bot_y + win_h * 0.5
	var upper_h := body_top_y - window_top_y
	var upper_y := window_top_y + upper_h * 0.5

	# Upper lintels above windows
	_add_box(body_root, "HeaderRight", Vector3(wall_t, upper_h, L), Vector3(half_W - wall_t * 0.5, upper_y, 0), mat_body)
	_add_box(body_root, "HeaderLeft", Vector3(wall_t, upper_h, L), Vector3(-half_W + wall_t * 0.5, upper_y, 0), mat_body)

	# Right glass strip & Left glass strip (rear of door)
	_add_box(body_root, "GlassRight", Vector3(0.03, win_h, L - 0.36), Vector3(half_W - 0.04, win_y, 0), mat_glass)
	_add_box(body_root, "GlassLeft", Vector3(0.03, win_h, left_rear_len - 0.18), Vector3(-half_W + 0.04, win_y, left_rear_cz), mat_glass)

	# Window pillars (realistic spacing)
	var num_bays := 6
	for i in range(num_bays + 1):
		var pz := lerpf(-half_L + 0.15, half_L - 0.15, float(i) / float(num_bays))
		_add_box(body_root, "PillarR_%d" % i, Vector3(0.11, win_h + 0.06, 0.14), Vector3(half_W - 0.06, win_y, pz), mat_dark if bus_type == "volvo" else mat_body)
		if pz > door_rear_z - 0.08 or pz < door_front_z + 0.08:
			_add_box(body_root, "PillarL_%d" % i, Vector3(0.11, win_h + 0.06, 0.14), Vector3(-half_W + 0.06, win_y, pz), mat_dark if bus_type == "volvo" else mat_body)

	# Door frame vertical posts
	_add_box(body_root, "DoorPostFront", Vector3(0.12, window_top_y - floor_y, 0.10), Vector3(-half_W + 0.06, (floor_y + window_top_y) * 0.5, door_front_z), mat_dark)
	_add_box(body_root, "DoorPostRear", Vector3(0.12, window_top_y - floor_y, 0.10), Vector3(-half_W + 0.06, (floor_y + window_top_y) * 0.5, door_rear_z), mat_dark)
	# Entry steps inside left door!
	_add_box(body_root, "DoorStep1", Vector3(0.55, 0.08, door_w), Vector3(-half_W + 0.28, floor_y - 0.22, door_z), mat_dark)
	_add_box(body_root, "DoorStep2", Vector3(0.45, 0.08, door_w), Vector3(-half_W + 0.52, floor_y - 0.06, door_z), mat_dark)

	# --- 4. ANIMATED PNEUMATIC FOLDING DOOR (2 hinged leaf panels) ---
	var door_h := window_top_y - floor_y + 0.04
	var door_cy := floor_y + door_h * 0.5 - 0.04
	var leaf_w := door_w * 0.48
	var pivot_f := Node3D.new()
	pivot_f.name = "DoorPivotFront"
	pivot_f.position = Vector3(-half_W + 0.05, door_cy, door_front_z + 0.03)
	body_root.add_child(pivot_f)
	_add_box(pivot_f, "DoorLeafF", Vector3(0.06, door_h, leaf_w), Vector3(0, 0, leaf_w * 0.5), mat_trim)
	_add_box(pivot_f, "DoorGlassF", Vector3(0.075, door_h * 0.52, leaf_w * 0.72), Vector3(0, door_h * 0.16, leaf_w * 0.5), mat_glass)

	var pivot_r := Node3D.new()
	pivot_r.name = "DoorPivotRear"
	pivot_r.position = Vector3(-half_W + 0.05, door_cy, door_rear_z - 0.03)
	body_root.add_child(pivot_r)
	_add_box(pivot_r, "DoorLeafR", Vector3(0.06, door_h, leaf_w), Vector3(0, 0, -leaf_w * 0.5), mat_trim)
	_add_box(pivot_r, "DoorGlassR", Vector3(0.075, door_h * 0.52, leaf_w * 0.72), Vector3(0, door_h * 0.16, -leaf_w * 0.5), mat_glass)

	# --- 5. FRONT & REAR WALLS ---
	# Front lower cowl
	_add_box(body_root, "FrontLower", Vector3(W, lower_h, 0.18), Vector3(0, lower_y, -half_L + 0.08), mat_body)
	_add_box(body_root, "FrontGrille", Vector3(W * 0.54, 0.36, 0.08), Vector3(0, floor_y + 0.24, -half_L - 0.02), mat_dark)
	# Chrome accent bars
	_add_box(body_root, "FrontGrilleBar1", Vector3(W * 0.48, 0.04, 0.09), Vector3(0, floor_y + 0.30, -half_L - 0.03), mat_chrome)
	_add_box(body_root, "FrontGrilleBar2", Vector3(W * 0.48, 0.04, 0.09), Vector3(0, floor_y + 0.20, -half_L - 0.03), mat_chrome)
	# Front windshield (clear tinted so cabin 360 sees straight out!)
	_add_box(body_root, "FrontWindshield", Vector3(W - 0.22, win_h + 0.16, 0.05), Vector3(0, win_y + 0.02, -half_L + 0.06), mat_windshield)
	# Classic split divider bar on Sarkari bus
	if bus_type == "sarkari":
		_add_box(body_root, "WindshieldSplit", Vector3(0.07, win_h + 0.16, 0.08), Vector3(0, win_y + 0.02, -half_L + 0.05), mat_dark)
	# Wiper blades
	_add_box(body_root, "WiperR", Vector3(0.62, 0.04, 0.04), Vector3(0.45, window_bot_y + 0.08, -half_L + 0.01), mat_dark, Vector3(0, 0, 0.22))
	_add_box(body_root, "WiperL", Vector3(0.62, 0.04, 0.04), Vector3(-0.45, window_bot_y + 0.08, -half_L + 0.01), mat_dark, Vector3(0, 0, -0.18))
	# Route destination board header
	_add_box(body_root, "FrontHeader", Vector3(W, upper_h + 0.16, 0.22), Vector3(0, upper_y + 0.04, -half_L + 0.10), mat_accent)
	_add_box(body_root, "RouteBoard", Vector3(1.65, 0.28, 0.06), Vector3(0, upper_y + 0.04, -half_L - 0.02), mat_route)
	# Number plates (front & rear)
	_add_box(body_root, "PlateFront", Vector3(0.56, 0.14, 0.05), Vector3(0, floor_y - 0.06, -half_L - 0.23), mat_plate)
	_add_box(body_root, "PlateRear", Vector3(0.56, 0.14, 0.05), Vector3(0, floor_y - 0.06, half_L + 0.20), mat_plate)

	# Rear wall
	_add_box(body_root, "RearLower", Vector3(W, lower_h + 0.18, 0.16), Vector3(0, lower_y + 0.06, half_L - 0.08), mat_body)
	_add_box(body_root, "RearStripe", Vector3(W + 0.02, 0.34, 0.06), Vector3(0, floor_y + 0.34, half_L + 0.01), mat_trim)
	_add_box(body_root, "RearGlass", Vector3(W - 0.45, win_h * 0.72, 0.05), Vector3(0, win_y + 0.12, half_L - 0.06), mat_glass)
	_add_box(body_root, "RearHeader", Vector3(W, upper_h + 0.14, 0.18), Vector3(0, upper_y + 0.02, half_L - 0.09), mat_accent)

	# --- 6. ROOF, CEILING, LUGGAGE RACK (Sarkari) / AC POD (Volvo) ---
	_add_box(body_root, "RoofSlab", Vector3(W + 0.04, 0.18, L + 0.06), Vector3(0, body_top_y + 0.06, 0), mat_roof)
	_add_box(body_root, "InteriorCeiling", Vector3(W - 0.22, 0.05, L - 0.32), Vector3(0, body_top_y - 0.04, 0), mat_ceiling)
	if bus_type == "volvo":
		# Sleek roof AC pod
		_add_box(body_root, "RoofACPod", Vector3(1.55, 0.34, 4.4), Vector3(0, body_top_y + 0.30, -0.4), mat_body)
		_add_box(body_root, "RoofACVent", Vector3(1.25, 0.08, 3.6), Vector3(0, body_top_y + 0.48, -0.4), mat_dark)
	else:
		# Classic Sarkari metal luggage carrier rack + tarpaulin bundles
		var rack_w := W - 0.38
		var rack_l := L - 2.6
		var ry := body_top_y + 0.32
		_add_box(body_root, "RackLeft", Vector3(0.06, 0.24, rack_l), Vector3(-rack_w * 0.5, ry, 0.3), mat_chrome)
		_add_box(body_root, "RackRight", Vector3(0.06, 0.24, rack_l), Vector3(rack_w * 0.5, ry, 0.3), mat_chrome)
		_add_box(body_root, "RackFront", Vector3(rack_w, 0.24, 0.06), Vector3(0, ry, 0.3 - rack_l * 0.5), mat_chrome)
		_add_box(body_root, "RackBack", Vector3(rack_w, 0.24, 0.06), Vector3(0, ry, 0.3 + rack_l * 0.5), mat_chrome)
		# Wrapped luggage bundles on roof
		_add_box(body_root, "LuggageBlue", Vector3(1.3, 0.38, 1.8), Vector3(-0.1, body_top_y + 0.34, 1.1), _mat_color(Color(0.14, 0.38, 0.68), 0.85))
		_add_box(body_root, "LuggageBrown", Vector3(0.9, 0.30, 1.1), Vector3(0.35, body_top_y + 0.30, -1.0), _mat_color(Color(0.56, 0.36, 0.18), 0.88))

	# --- 7. SIDE WING MIRRORS ---
	for side_s in [-1.0, 1.0]:
		var mx: float = side_s * (half_W + 0.22)
		_add_box(body_root, "MirrorArm_%s" % ("R" if side_s > 0 else "L"), Vector3(0.30, 0.05, 0.05), Vector3(side_s * (half_W + 0.10), window_bot_y + 0.68, -half_L + 0.18), mat_dark)
		_add_box(body_root, "MirrorHead_%s" % ("R" if side_s > 0 else "L"), Vector3(0.08, 0.38, 0.20), Vector3(mx, window_bot_y + 0.56, -half_L + 0.20), mat_dark)
		_add_box(body_root, "MirrorGlass_%s" % ("R" if side_s > 0 else "L"), Vector3(0.09, 0.32, 0.15), Vector3(mx, window_bot_y + 0.56, -half_L + 0.22), mat_chrome)

	# --- 8. INTERIOR CABIN: DASHBOARD, STEERING WHEEL (RIGHT HAND!), DRIVER SEAT, PASSENGER SEATS ---
	var dash_z := -half_L + 0.52
	_add_box(body_root, "Dashboard", Vector3(W - 0.26, 0.44, 0.62), Vector3(0, window_bot_y - 0.14, dash_z), mat_dash)
	# Speedometer dial glow on driver side (+X!)
	var mat_gauge := _mat_color(Color(0.18, 0.92, 0.68), 0.2, 0.0, Color(0.18, 0.92, 0.68), 1.4)
	_add_box(body_root, "DashGauges", Vector3(0.46, 0.14, 0.04), Vector3(0.68, window_bot_y + 0.02, dash_z + 0.22), mat_gauge, Vector3(-0.35, 0, 0))
	# Tiny Indian marigold garland strip along top inside windshield!
	var mat_marigold := _mat_color(Color(0.98, 0.58, 0.08), 0.7)
	for gi in range(-5, 6):
		_add_cyl(body_root, "Garland_%d" % (gi + 5), 0.045, 0.06, Vector3(gi * 0.18, window_top_y - 0.08 - absf(gi) * 0.012, -half_L + 0.18), mat_marigold, Vector3(PI * 0.5, 0, 0), 8)
	# Gear stick next to driver
	_add_cyl(body_root, "GearStick", 0.02, 0.48, Vector3(0.32, floor_y + 0.60, dash_z + 0.52), mat_chrome, Vector3(0.12, 0, 0), 8)
	_add_cyl(body_root, "GearKnob", 0.045, 0.07, Vector3(0.32, floor_y + 0.85, dash_z + 0.55), mat_trim, Vector3.ZERO, 10)

	# Steering wheel pivot (rotates around local Z when turning!)
	var steer_pivot := Node3D.new()
	steer_pivot.name = "SteeringWheelPivot"
	steer_pivot.position = Vector3(0.68, window_bot_y + 0.06, dash_z + 0.44)
	steer_pivot.rotation = Vector3(-0.55, 0, 0)
	body_root.add_child(steer_pivot)
	_add_cyl(steer_pivot, "SteerCol", 0.045, 0.40, Vector3(0, 0, -0.20), mat_dark, Vector3(PI * 0.5, 0, 0), 10)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.21
	torus.outer_radius = 0.255
	var steer_ring := MeshInstance3D.new()
	steer_ring.mesh = torus
	steer_ring.material_override = mat_dark
	steer_ring.rotation = Vector3(PI * 0.5, 0, 0)
	steer_pivot.add_child(steer_ring)
	_add_box(steer_pivot, "SteerSpokeH", Vector3(0.42, 0.045, 0.03), Vector3.ZERO, mat_chrome)
	_add_box(steer_pivot, "SteerSpokeV", Vector3(0.055, 0.22, 0.03), Vector3(0, -0.10, 0), mat_chrome)

	# Driver seat (+X right side)
	_add_box(body_root, "DriverSeatBase", Vector3(0.56, 0.42, 0.54), Vector3(0.68, floor_y + 0.25, dash_z + 0.92), mat_dark)
	_add_box(body_root, "DriverSeatBack", Vector3(0.54, 0.72, 0.12), Vector3(0.68, floor_y + 0.76, dash_z + 1.16), mat_seat)

	# Interior passenger seats (2+2 layout) + seated visual anchor positions
	var seat_anchors: Array[Vector3] = []
	var rows := 6
	for r in range(rows):
		var sz := -half_L + 3.15 + r * 1.18
		if sz > half_L - 0.95:
			continue
		for side_x in [-0.78, 0.78]:
			_add_box(body_root, "SeatCush_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.84, 0.14, 0.48), Vector3(side_x, floor_y + 0.44, sz), mat_seat)
			_add_box(body_root, "SeatBack_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.84, 0.62, 0.10), Vector3(side_x, floor_y + 0.78, sz + 0.22), mat_seat)
			_add_box(body_root, "SeatLeg_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.10, 0.38, 0.36), Vector3(side_x, floor_y + 0.19, sz), mat_dark)
			if seat_anchors.size() < 12:
				seat_anchors.append(Vector3(side_x, floor_y + 0.52, sz))

	# Overhead interior handrails
	_add_cyl(body_root, "RailL", 0.025, L - 2.8, Vector3(-0.36, body_top_y - 0.38, 0.4), mat_chrome, Vector3(PI * 0.5, 0, 0), 8)
	_add_cyl(body_root, "RailR", 0.025, L - 2.8, Vector3(0.36, body_top_y - 0.38, 0.4), mat_chrome, Vector3(PI * 0.5, 0, 0), 8)

	# Interior warm LED strip (subtle illumination inside cabin 360)
	var cabin_light := OmniLight3D.new()
	cabin_light.position = Vector3(0, body_top_y - 0.22, -1.6)
	cabin_light.light_color = Color(1.0, 0.94, 0.82)
	cabin_light.light_energy = 1.25
	cabin_light.omni_range = 7.5
	body_root.add_child(cabin_light)

	# --- 9. LIGHTS: HEADLIGHTS, TAIL/BRAKE, TURN INDICATORS ---
	var mat_head := _mat_color(Color(1.0, 0.96, 0.82), 0.1, 0.0, Color(1.0, 0.95, 0.78), 2.4)
	var mat_tail := _mat_color(Color(0.75, 0.06, 0.06), 0.2, 0.0, Color(1.0, 0.08, 0.06), 0.6)
	var mat_ind_l := _mat_color(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)
	var mat_ind_r := _mat_color(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)

	var head_l := _add_box(body_root, "HeadlightL", Vector3(0.36, 0.18, 0.06), Vector3(-half_W + 0.36, floor_y + 0.22, -half_L - 0.01), mat_head)
	var head_r := _add_box(body_root, "HeadlightR", Vector3(0.36, 0.18, 0.06), Vector3(half_W - 0.36, floor_y + 0.22, -half_L - 0.01), mat_head)
	_add_box(body_root, "TaillightL", Vector3(0.36, 0.22, 0.06), Vector3(-half_W + 0.32, floor_y + 0.26, half_L + 0.01), mat_tail)
	_add_box(body_root, "TaillightR", Vector3(0.36, 0.22, 0.06), Vector3(half_W - 0.32, floor_y + 0.26, half_L + 0.01), mat_tail)

	# Indicators (front & rear)
	_add_box(body_root, "IndFL", Vector3(0.18, 0.12, 0.07), Vector3(-half_W + 0.14, floor_y + 0.42, -half_L - 0.01), mat_ind_l)
	_add_box(body_root, "IndRL", Vector3(0.18, 0.12, 0.07), Vector3(-half_W + 0.14, floor_y + 0.48, half_L + 0.01), mat_ind_l)
	_add_box(body_root, "IndFR", Vector3(0.18, 0.12, 0.07), Vector3(half_W - 0.14, floor_y + 0.42, -half_L - 0.01), mat_ind_r)
	_add_box(body_root, "IndRR", Vector3(0.18, 0.12, 0.07), Vector3(half_W - 0.14, floor_y + 0.48, half_L + 0.01), mat_ind_r)

	var beam_l := SpotLight3D.new()
	beam_l.position = Vector3(-half_W + 0.36, floor_y + 0.24, -half_L - 0.12)
	beam_l.light_color = Color(1.0, 0.95, 0.80)
	beam_l.light_energy = 4.2
	beam_l.spot_range = 42.0
	beam_l.spot_angle = 32.0
	body_root.add_child(beam_l)

	var beam_r := SpotLight3D.new()
	beam_r.position = Vector3(half_W - 0.36, floor_y + 0.24, -half_L - 0.12)
	beam_r.light_color = Color(1.0, 0.95, 0.80)
	beam_r.light_energy = 4.2
	beam_r.spot_range = 42.0
	beam_r.spot_angle = 32.0
	body_root.add_child(beam_r)

	# --- 10. SEATED PASSENGER VISUAL PROXIES (visible inside cabin & through windows!) ---
	var seated_nodes: Array[Node3D] = []
	var cloth_cols := [
		Color(0.90, 0.38, 0.18), Color(0.16, 0.56, 0.78), Color(0.92, 0.78, 0.18),
		Color(0.68, 0.20, 0.48), Color(0.94, 0.92, 0.86), Color(0.22, 0.62, 0.36),
	]
	for si in range(seat_anchors.size()):
		var pnode := Node3D.new()
		pnode.name = "SeatedPax_%d" % si
		pnode.position = seat_anchors[si]
		pnode.visible = false
		var m_cloth := _mat_color(cloth_cols[si % cloth_cols.size()], 0.82)
		var m_skin := _mat_color(Color(0.64, 0.43, 0.30), 0.78)
		var m_hair := _mat_color(Color(0.12, 0.10, 0.09), 0.85)
		_add_box(pnode, "Torso", Vector3(0.32, 0.46, 0.24), Vector3(0, 0.26, 0.02), m_cloth)
		_add_cyl(pnode, "Head", 0.11, 0.22, Vector3(0, 0.60, 0.02), m_skin, Vector3.ZERO, 10)
		_add_cyl(pnode, "Hair", 0.115, 0.10, Vector3(0, 0.69, 0.03), m_hair, Vector3.ZERO, 10)
		body_root.add_child(pnode)
		seated_nodes.append(pnode)

	return {
		"specs": spec,
		"door_pivot_front": pivot_f,
		"door_pivot_rear": pivot_r,
		"steering_pivot": steer_pivot,
		"headlight_mats": [mat_head],
		"headlight_nodes": [beam_l, beam_r, head_l, head_r],
		"tail_mat": mat_tail,
		"ind_left_mat": mat_ind_l,
		"ind_right_mat": mat_ind_r,
		"seated_nodes": seated_nodes,
		"visual_root": body_root,
	}

static func add_wheel_mesh(wheel: VehicleWheel3D, radius: float, width: float = 0.34) -> void:
	var mat_tyre := _mat_color(Color(0.10, 0.10, 0.11), 0.88, 0.04)
	var mat_rim := _mat_color(Color(0.76, 0.78, 0.82), 0.28, 0.78)
	var mat_hub := _mat_color(Color(0.22, 0.24, 0.28), 0.45, 0.55)
	_add_cyl(wheel, "Tyre", radius, width, Vector3.ZERO, mat_tyre, Vector3(0, 0, PI * 0.5), 20)
	_add_cyl(wheel, "Rim", radius * 0.58, width + 0.03, Vector3.ZERO, mat_rim, Vector3(0, 0, PI * 0.5), 16)
	_add_cyl(wheel, "Hub", radius * 0.24, width + 0.07, Vector3.ZERO, mat_hub, Vector3(0, 0, PI * 0.5), 12)
