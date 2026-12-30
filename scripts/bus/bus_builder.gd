extends RefCounted
## Upgraded sculpted 3D Indian bus builder: rounded roof crown, sloped Volvo nose, wheel-arch flares,
## unobstructed QuadMesh livery decals, legible amber route board, live SubViewport side mirrors,
## hollow interior cabin, stairs, aisle, and exact seat metadata for real step-by-step boarding!

const BusSpecs = preload("res://scripts/bus/bus_specs.gd")
const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static func _mat_color(col: Color, rough: float = 0.40, metal: float = 0.12, emit: Color = Color.BLACK, emit_energy: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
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

static func build_bus_visuals(root: Node3D, bus_type: String, enable_live_mirrors: bool = true) -> Dictionary:
	var spec := BusSpecs.get_specs(bus_type)
	var L: float = spec["length"]
	var W: float = spec["width"]
	var H: float = spec["height"]
	var half_L := L * 0.5
	var half_W := W * 0.5
	var floor_y: float = spec["chassis_bottom_y"] + 0.14
	var body_top_y: float = spec["chassis_bottom_y"] + H - 0.62
	var window_bot_y: float = floor_y + 0.96
	var window_top_y: float = body_top_y - 0.28
	var wall_t := 0.10
	var is_volvo := (bus_type == "volvo")

	var mat_body := MeshShapes.apply_clearcoat(_mat_color(spec["body_color"], 0.22 if is_volvo else 0.28, 0.36 if is_volvo else 0.16), 0.96, 0.06)
	var mat_roof := MeshShapes.apply_clearcoat(_mat_color(spec["roof_color"], 0.28, 0.24), 0.88, 0.10)
	var mat_trim := MeshShapes.apply_clearcoat(_mat_color(spec["trim_color"], 0.24, 0.34), 0.95, 0.08)
	var mat_accent := MeshShapes.apply_clearcoat(_mat_color(spec["accent_color"], 0.22, 0.38), 0.96, 0.07)
	var mat_floor := _mat_color(Color(0.18, 0.19, 0.21), 0.78, 0.05)
	var mat_ceiling := _mat_color(Color(0.86, 0.85, 0.82), 0.65, 0.04)
	var mat_glass := _mat_color(Color(0.08, 0.18, 0.28), 0.03, 0.55, Color.BLACK, 0.0, 0.30 if not is_volvo else 0.38)
	var mat_windshield := _mat_color(Color(0.12, 0.24, 0.34), 0.03, 0.38, Color.BLACK, 0.0, 0.18)
	var mat_seat := _mat_color(spec["seat_color"], 0.72, 0.04)
	var mat_dash := _mat_color(spec["dash_color"], 0.54, 0.14)
	var mat_chrome := _mat_color(Color(0.86, 0.88, 0.92), 0.12, 0.92)
	var mat_dark := _mat_color(Color(0.09, 0.09, 0.11), 0.68, 0.18)
	var mat_rubber := _mat_color(Color(0.07, 0.07, 0.08), 0.92, 0.02)

	var body_root := Node3D.new()
	body_root.name = "BusVisuals"
	root.add_child(body_root)

	# Soft grounded Ambient Occlusion contact shadow directly underneath bus chassis & tyres!
	MeshShapes.make_contact_ao(body_root, W + 1.5, L + 1.8, 0.035, 0.68)

	# --- 0. REAL CC0 GLB COACH EXTERIOR SHELL (rotated 180 deg so front faces -Z!) ---
	# bus_intercity.glb (blue Volvo luxury coach, L/H=2.77 -> ~9.98m @ H=3.60m)
	# bus_tour.glb (cream/silver full-length Sarkari coach, L/H=2.87 -> ~10.03m @ H=3.50m; avoids stubby 4.6m bus_state.glb)
	var exterior_glb := "res://assets/models/veh/bus_intercity.glb" if is_volvo else "res://assets/models/veh/bus_tour.glb"
	var ext_target_h := 3.60 if is_volvo else 3.50
	var exterior_shell := Node3D.new()
	exterior_shell.name = "ExteriorCoachShell"
	body_root.add_child(exterior_shell)
	var model_lib = preload("res://scripts/core/model_library.gd")
	var coach_holder: Node3D = model_lib.spawn_prop(
		exterior_shell,
		exterior_glb,
		Vector3(0.0, 0.0, 0.0),
		ext_target_h,
		Vector3(0.0, 180.0, 0.0),
		0.0,
		true,
		true,
		true
	)
	var has_glb_exterior := (coach_holder != null)
	var ext_half_L := half_L
	var ext_half_W := half_W
	var ext_H := H
	if has_glb_exterior:
		model_lib.apply_clearcoat(coach_holder, 0.96 if is_volvo else 0.88, 0.28)
		var ext_aabb: AABB = model_lib.compute_local_aabb(coach_holder)
		ext_half_L = maxf(3.5, ext_aabb.size.z * 0.5)
		ext_half_W = maxf(1.05, ext_aabb.size.x * 0.5)
		ext_H = maxf(2.8, ext_aabb.size.y)
		# Crisp glowing route board & Indian number plates flush on the real GLB coach!
		MeshShapes.add_decal_quad(exterior_shell, "GlbRouteBoard", 1.72, 0.28, Vector3(0, ext_H - 0.62, -ext_half_L - 0.03), Vector3(0, 0, -1), "res://assets/textures/sign_route_board.png", Color(1.0, 0.78, 0.18), 0.78)
		MeshShapes.add_decal_quad(exterior_shell, "GlbPlateFront", 0.58, 0.15, Vector3(0, 0.62, -ext_half_L - 0.03), Vector3(0, 0, -1), "res://assets/textures/sign_plate.png")
		MeshShapes.add_decal_quad(exterior_shell, "GlbPlateRear", 0.58, 0.15, Vector3(0, 0.62, ext_half_L + 0.03), Vector3(0, 0, 1), "res://assets/textures/sign_plate.png")

	# Separate container for the hollow CABIN_360 cockpit + seats + stairs (hidden in chase view when GLB exterior is active!)
	var cabin_shell := Node3D.new()
	cabin_shell.name = "InteriorCabinShell"
	cabin_shell.visible = not has_glb_exterior
	body_root.add_child(cabin_shell)

	# --- 1. FLOOR & ROUNDED BUMPER SKIRTS (inside cabin_shell) ---
	_add_box(cabin_shell, "ChassisFloor", Vector3(W - 0.12, 0.18, L - 0.16), Vector3(0, floor_y - 0.09, 0), mat_floor)
	_add_box(cabin_shell, "UnderSkirt", Vector3(W - 0.34, 0.30, L - 1.10), Vector3(0, floor_y - 0.26, 0), mat_dark)

	# Rounded front bumper & chrome bullbar/spoiler
	var fbumper_prof := PackedVector2Array([
		Vector2(-half_L - 0.26, floor_y - 0.22),
		Vector2(-half_L + 0.16, floor_y - 0.22),
		Vector2(-half_L + 0.16, floor_y + 0.20),
		Vector2(-half_L - 0.18, floor_y + 0.20),
		Vector2(-half_L - 0.28, floor_y + 0.02),
	])
	var fb := MeshShapes.make_profile_extrusion(fbumper_prof, half_W + 0.03, mat_trim, mat_trim)
	fb.name = "SculptFrontBumper"
	cabin_shell.add_child(fb)
	_add_box(cabin_shell, "RearBumper", Vector3(W + 0.06, 0.38, 0.34), Vector3(0, floor_y - 0.02, half_L + 0.08), mat_trim)
	_add_cyl(cabin_shell, "BumperRail", 0.04, W - 0.48, Vector3(0, floor_y + 0.08, -half_L - 0.28), mat_chrome, Vector3(0, 0, PI * 0.5), 10)

	# Curved wheel-arch flares over all 4 wheels!
	for side_s in [-1.0, 1.0]:
		var wx: float = side_s * (half_W - 0.04)
		MeshShapes.add_wheel_arch(cabin_shell, Vector3(wx, float(spec["wheel_radius"]) + 0.05, float(spec["front_axle_z"])), float(spec["wheel_radius"]) + 0.14, 0.22, mat_rubber)
		MeshShapes.add_wheel_arch(cabin_shell, Vector3(wx, float(spec["wheel_radius"]) + 0.05, float(spec["rear_axle_z"])), float(spec["wheel_radius"]) + 0.14, 0.22, mat_rubber)

	# --- 2. LOWER SIDE WALLS + CRISP UNOBSTRUCTED QUAD LIVERIES ---
	var lower_h := window_bot_y - floor_y
	var lower_y := floor_y + lower_h * 0.5
	var door_z: float = spec["door_z"]
	var door_w := 1.08
	var door_rear_z := door_z + door_w * 0.5
	var door_front_z := door_z - door_w * 0.5
	var left_rear_len := half_L - door_rear_z
	var left_rear_cz := door_rear_z + left_rear_len * 0.5

	_add_box(cabin_shell, "WallRightLower", Vector3(wall_t, lower_h, L - 0.04), Vector3(half_W - wall_t * 0.5, lower_y, 0), mat_body)
	_add_box(cabin_shell, "WallLeftLowerRear", Vector3(wall_t, lower_h, left_rear_len), Vector3(-half_W + wall_t * 0.5, lower_y, left_rear_cz), mat_body)
	var left_front_len := door_front_z - (-half_L)
	if left_front_len > 0.12:
		_add_box(cabin_shell, "WallLeftLowerFront", Vector3(wall_t, lower_h, left_front_len), Vector3(-half_W + wall_t * 0.5, lower_y, -half_L + left_front_len * 0.5), mat_trim)

	# Crisp dedicated QuadMesh livery decals on BOTH sides with glossy Clear Coat!
	MeshShapes.add_decal_quad(cabin_shell, "LiveryRight", L - 0.5, lower_h + 0.16, Vector3(half_W + 0.012, lower_y - 0.02, 0.0), Vector3(1, 0, 0), spec["livery_tex"], Color.BLACK, 0.0, false, 0.92)
	MeshShapes.add_decal_quad(cabin_shell, "LiveryLeft", left_rear_len - 0.25, lower_h + 0.16, Vector3(-half_W - 0.012, lower_y - 0.02, left_rear_cz), Vector3(-1, 0, 0), spec["livery_tex"], Color.BLACK, 0.0, false, 0.92)

	# Side luggage hatch seams (Volvo/Sarkari under-floor bins)
	for hz in [-1.2, 0.6, 2.3]:
		_add_box(cabin_shell, "HatchR", Vector3(0.02, 0.03, 1.45), Vector3(half_W + 0.014, floor_y + 0.26, hz), mat_dark)
		_add_box(cabin_shell, "HatchL", Vector3(0.02, 0.03, 1.45), Vector3(-half_W - 0.014, floor_y + 0.26, hz), mat_dark)

	# --- 3. WINDOW BAND & SLEEK PILLARS ---
	var win_h := window_top_y - window_bot_y
	var win_y := window_bot_y + win_h * 0.5
	var upper_h := body_top_y - window_top_y
	var upper_y := window_top_y + upper_h * 0.5

	_add_box(cabin_shell, "HeaderRight", Vector3(wall_t, upper_h, L - 0.12), Vector3(half_W - wall_t * 0.5, upper_y, 0.04), mat_body)
	_add_box(cabin_shell, "HeaderLeft", Vector3(wall_t, upper_h, L - 0.12), Vector3(-half_W + wall_t * 0.5, upper_y, 0.04), mat_body)
	# Subtle side chrome trim beltline
	_add_box(cabin_shell, "BeltTrimR", Vector3(0.04, 0.06, L - 0.16), Vector3(half_W + 0.015, window_bot_y + 0.01, 0.0), mat_chrome)
	_add_box(cabin_shell, "BeltTrimL", Vector3(0.04, 0.06, left_rear_len), Vector3(-half_W - 0.015, window_bot_y + 0.01, left_rear_cz), mat_chrome)

	_add_box(cabin_shell, "GlassRight", Vector3(0.03, win_h, L - 0.42), Vector3(half_W - 0.04, win_y, 0.02), mat_glass)
	_add_box(cabin_shell, "GlassLeft", Vector3(0.03, win_h, left_rear_len - 0.18), Vector3(-half_W + 0.04, win_y, left_rear_cz), mat_glass)

	var num_bays := 6
	for i in range(num_bays + 1):
		var pz := lerpf(-half_L + 0.22, half_L - 0.22, float(i) / float(num_bays))
		_add_box(cabin_shell, "PillarR_%d" % i, Vector3(0.11, win_h + 0.06, 0.13), Vector3(half_W - 0.06, win_y, pz), mat_dark if is_volvo else mat_body)
		if pz > door_rear_z - 0.06 or pz < door_front_z + 0.06:
			_add_box(cabin_shell, "PillarL_%d" % i, Vector3(0.11, win_h + 0.06, 0.13), Vector3(-half_W + 0.06, win_y, pz), mat_dark if is_volvo else mat_body)

	# Doorframe & REAL visible 2-step boarding staircase inside front-left doorway!
	_add_box(cabin_shell, "DoorPostFront", Vector3(0.12, window_top_y - floor_y, 0.10), Vector3(-half_W + 0.06, (floor_y + window_top_y) * 0.5, door_front_z), mat_dark)
	_add_box(cabin_shell, "DoorPostRear", Vector3(0.12, window_top_y - floor_y, 0.10), Vector3(-half_W + 0.06, (floor_y + window_top_y) * 0.5, door_rear_z), mat_dark)
	_add_box(cabin_shell, "DoorStep1", Vector3(0.46, 0.08, door_w), Vector3(-half_W + 0.24, floor_y - 0.36, door_z), mat_dark)
	_add_box(cabin_shell, "DoorStep1Edge", Vector3(0.06, 0.08, door_w), Vector3(-half_W + 0.04, floor_y - 0.36, door_z), _mat_color(Color(0.98, 0.80, 0.16), 0.4))
	_add_box(cabin_shell, "DoorStep2", Vector3(0.42, 0.08, door_w), Vector3(-half_W + 0.52, floor_y - 0.16, door_z), mat_dark)
	_add_box(cabin_shell, "DoorStep2Edge", Vector3(0.06, 0.08, door_w), Vector3(-half_W + 0.34, floor_y - 0.16, door_z), _mat_color(Color(0.98, 0.80, 0.16), 0.4))
	# Entry grab rail
	_add_cyl(cabin_shell, "GrabRail", 0.024, 1.35, Vector3(-half_W + 0.26, floor_y + 0.58, door_rear_z - 0.12), mat_chrome, Vector3(0, 0, 0.12), 8)

	# --- 4. ANIMATED PNEUMATIC FOLDING DOOR ---
	var door_h := window_top_y - floor_y + 0.04
	var door_cy := floor_y + door_h * 0.5 - 0.04
	var leaf_w := door_w * 0.48
	var pivot_f := Node3D.new()
	pivot_f.name = "DoorPivotFront"
	pivot_f.position = Vector3(-half_W + 0.05, door_cy, door_front_z + 0.03)
	cabin_shell.add_child(pivot_f)
	_add_box(pivot_f, "DoorLeafF", Vector3(0.06, door_h, leaf_w), Vector3(0, 0, leaf_w * 0.5), mat_trim)
	_add_box(pivot_f, "DoorGlassF", Vector3(0.075, door_h * 0.52, leaf_w * 0.72), Vector3(0, door_h * 0.16, leaf_w * 0.5), mat_glass)

	var pivot_r := Node3D.new()
	pivot_r.name = "DoorPivotRear"
	pivot_r.position = Vector3(-half_W + 0.05, door_cy, door_rear_z - 0.03)
	cabin_shell.add_child(pivot_r)
	_add_box(pivot_r, "DoorLeafR", Vector3(0.06, door_h, leaf_w), Vector3(0, 0, -leaf_w * 0.5), mat_trim)
	_add_box(pivot_r, "DoorGlassR", Vector3(0.075, door_h * 0.52, leaf_w * 0.72), Vector3(0, door_h * 0.16, -leaf_w * 0.5), mat_glass)

	# --- 5. SCULPTED AERODYNAMIC FRONT & REAR + ROUNDED ROOF CROWN ---
	var roof_prof := PackedVector2Array([
		Vector2(-half_L - 0.02, body_top_y - 0.02),
		Vector2(-half_L + 0.40, body_top_y + 0.24),
		Vector2(half_L - 0.35, body_top_y + 0.24),
		Vector2(half_L + 0.04, body_top_y - 0.02),
	])
	var crown := MeshShapes.make_profile_extrusion(roof_prof, half_W + 0.01, mat_roof, mat_roof)
	crown.name = "RoundedRoofCrown"
	cabin_shell.add_child(crown)
	_add_box(cabin_shell, "InteriorCeiling", Vector3(W - 0.24, 0.05, L - 0.34), Vector3(0, body_top_y - 0.03, 0), mat_ceiling)

	# Sloped front cowl (sleeker rake on Volvo!)
	var cowl_rake := 0.16 if is_volvo else 0.06
	_add_box(cabin_shell, "FrontLower", Vector3(W, lower_h, 0.22), Vector3(0, lower_y, -half_L + 0.05), mat_body, Vector3(-cowl_rake * 0.5, 0, 0))
	_add_box(cabin_shell, "FrontGrille", Vector3(W * 0.58, 0.36, 0.08), Vector3(0, floor_y + 0.30, -half_L - 0.07), mat_dark)
	for gb in [0.22, 0.31, 0.40]:
		_add_box(cabin_shell, "GrilleChrome", Vector3(W * 0.52, 0.035, 0.09), Vector3(0, floor_y + gb, -half_L - 0.09), mat_chrome)
	# Sloped windshield + frame
	_add_box(cabin_shell, "FrontWindshield", Vector3(W - 0.22, win_h + 0.18, 0.05), Vector3(0, win_y + 0.02, -half_L + 0.05), mat_windshield, Vector3(cowl_rake, 0, 0))
	if not is_volvo:
		_add_box(cabin_shell, "WindshieldSplit", Vector3(0.07, win_h + 0.16, 0.08), Vector3(0, win_y + 0.02, -half_L + 0.04), mat_dark)
	# Wiper blades
	_add_box(cabin_shell, "WiperR", Vector3(0.66, 0.04, 0.04), Vector3(0.45, window_bot_y + 0.08, -half_L + 0.0), mat_dark, Vector3(0, 0, 0.18))
	_add_box(cabin_shell, "WiperL", Vector3(0.66, 0.04, 0.04), Vector3(-0.45, window_bot_y + 0.08, -half_L + 0.0), mat_dark, Vector3(0, 0, -0.15))

	# Curved brow header + ULTRA-CRISP SINGLE-FACE QuadMesh Route Board!
	_add_box(cabin_shell, "FrontHeader", Vector3(W, upper_h + 0.18, 0.24), Vector3(0, upper_y + 0.04, -half_L + 0.10), mat_accent)
	MeshShapes.add_decal_quad(cabin_shell, "RouteBoardDecal", 1.92, 0.34, Vector3(0, upper_y + 0.05, -half_L - 0.03), Vector3(0, 0, -1), "res://assets/textures/sign_route_board.png", Color(1.0, 0.78, 0.18), 0.70)
	# Crisp Front & Rear Number Plates (single-face quads — zero stretch!)
	MeshShapes.add_decal_quad(cabin_shell, "PlateFront", 0.62, 0.16, Vector3(0, floor_y - 0.04, -half_L - 0.275), Vector3(0, 0, -1), "res://assets/textures/sign_plate.png")
	MeshShapes.add_decal_quad(cabin_shell, "PlateRear", 0.62, 0.16, Vector3(0, floor_y - 0.02, half_L + 0.26), Vector3(0, 0, 1), "res://assets/textures/sign_plate.png")

	# Rear wall + engine vents + rear glass
	_add_box(cabin_shell, "RearLower", Vector3(W, lower_h + 0.20, 0.18), Vector3(0, lower_y + 0.06, half_L - 0.06), mat_body)
	_add_box(cabin_shell, "RearVentBox", Vector3(1.4, 0.52, 0.06), Vector3(0, floor_y + 0.44, half_L + 0.03), mat_dark)
	_add_box(cabin_shell, "RearGlass", Vector3(W - 0.48, win_h * 0.72, 0.05), Vector3(0, win_y + 0.14, half_L - 0.04), mat_glass)
	_add_box(cabin_shell, "RearHeader", Vector3(W, upper_h + 0.18, 0.18), Vector3(0, upper_y + 0.04, half_L - 0.08), mat_accent)
	# Top red marker LEDs rear & amber front clearance LEDs
	for mx in [-1.05, 1.05]:
		_add_box(cabin_shell, "ClearanceF", Vector3(0.14, 0.08, 0.06), Vector3(mx, body_top_y + 0.14, -half_L + 0.04), _mat_color(Color(1, 0.7, 0.1), 0.2, 0.0, Color(1, 0.68, 0.1), 1.8))
		_add_box(cabin_shell, "ClearanceR", Vector3(0.14, 0.08, 0.06), Vector3(mx, body_top_y + 0.14, half_L - 0.02), _mat_color(Color(1, 0.1, 0.1), 0.2, 0.0, Color(1, 0.08, 0.08), 1.8))

	# Roof AC Pod (Volvo) / Luggage Carrier + Bundles (Sarkari)
	if is_volvo:
		var pod_prof := PackedVector2Array([
			Vector2(-2.4, body_top_y + 0.22),
			Vector2(-1.8, body_top_y + 0.56),
			Vector2(1.4, body_top_y + 0.56),
			Vector2(2.0, body_top_y + 0.22),
		])
		cabin_shell.add_child(MeshShapes.make_profile_extrusion(pod_prof, 0.78, mat_body, mat_body))
		_add_box(cabin_shell, "RoofACVent", Vector3(1.18, 0.06, 2.8), Vector3(0, body_top_y + 0.57, -0.2), mat_dark)
	else:
		var rack_w := W - 0.36
		var rack_l := L - 2.6
		var ry := body_top_y + 0.42
		_add_box(cabin_shell, "RackLeft", Vector3(0.06, 0.26, rack_l), Vector3(-rack_w * 0.5, ry, 0.3), mat_chrome)
		_add_box(cabin_shell, "RackRight", Vector3(0.06, 0.26, rack_l), Vector3(rack_w * 0.5, ry, 0.3), mat_chrome)
		_add_box(cabin_shell, "RackFront", Vector3(rack_w, 0.26, 0.06), Vector3(0, ry, 0.3 - rack_l * 0.5), mat_chrome)
		_add_box(cabin_shell, "RackBack", Vector3(rack_w, 0.26, 0.06), Vector3(0, ry, 0.3 + rack_l * 0.5), mat_chrome)
		_add_box(cabin_shell, "LuggageBlue", Vector3(1.3, 0.38, 1.8), Vector3(-0.1, body_top_y + 0.44, 1.1), _mat_color(Color(0.14, 0.38, 0.68), 0.85))
		_add_box(cabin_shell, "LuggageBrown", Vector3(0.9, 0.30, 1.1), Vector3(0.35, body_top_y + 0.40, -1.0), _mat_color(Color(0.56, 0.36, 0.18), 0.88))

	# --- 6. WORKING LIVE SIDE MIRRORS (SubViewport rear-view cameras!) ---
	var mirror_viewports: Array[SubViewport] = []
	for side_s in [-1.0, 1.0]:
		var mx: float = side_s * (half_W + 0.24)
		var tag := "R" if side_s > 0.0 else "L"
		_add_box(cabin_shell, "MirrorArm_%s" % tag, Vector3(0.34, 0.05, 0.05), Vector3(side_s * (half_W + 0.10), window_bot_y + 0.72, -half_L + 0.16), mat_dark)
		_add_box(cabin_shell, "MirrorHead_%s" % tag, Vector3(0.10, 0.42, 0.24), Vector3(mx, window_bot_y + 0.56, -half_L + 0.14), mat_dark)
		var mirror_mat := StandardMaterial3D.new()
		mirror_mat.roughness = 0.06
		mirror_mat.metallic = 0.85
		if enable_live_mirrors:
			var sv := SubViewport.new()
			sv.size = Vector2i(144, 192)
			sv.render_target_update_mode = SubViewport.UPDATE_DISABLED # enabled only in CABIN_360 for max Android FPS!
			sv.msaa_3d = Viewport.MSAA_DISABLED
			var mcam := Camera3D.new()
			mcam.fov = 56.0
			mcam.far = 160.0
			# Remote transform trick: parent mirror cam to bus visual root facing REAR (+Z!)
			mcam.position = Vector3(mx + side_s * 0.08, window_bot_y + 0.56, -half_L + 0.25)
			mcam.rotation = Vector3(-0.08, PI + side_s * 0.12, 0.0)
			sv.add_child(mcam)
			# SubViewport in Godot needs a child Camera3D synced to world transform via script
			cabin_shell.add_child(sv)
			mirror_viewports.append(sv)
			mirror_mat.albedo_texture = sv.get_texture()
			mirror_mat.emission_enabled = true
			mirror_mat.emission_texture = sv.get_texture()
			mirror_mat.emission_energy_multiplier = 0.65
			mirror_mat.metallic = 0.1
			sv.set_meta("mirror_cam", mcam)
			sv.set_meta("mount_local", Vector3(mx + side_s * 0.08, window_bot_y + 0.56, -half_L + 0.30))
			sv.set_meta("side_s", side_s)
		_add_box(cabin_shell, "MirrorGlass_%s" % tag, Vector3(0.02, 0.36, 0.19), Vector3(mx, window_bot_y + 0.56, -half_L + 0.265), mirror_mat)

	# --- 7. INTERIOR CABIN: DASHBOARD, STEERING, MARIGOLD, SEATS & STAIR/AISLE METADATA ---
	var dash_z := -half_L + 0.52
	_add_box(cabin_shell, "Dashboard", Vector3(W - 0.26, 0.44, 0.62), Vector3(0, window_bot_y - 0.14, dash_z), mat_dash)
	_add_box(cabin_shell, "DashGauges", Vector3(0.46, 0.14, 0.04), Vector3(0.68, window_bot_y + 0.02, dash_z + 0.22), _mat_color(Color(0.18, 0.92, 0.68), 0.2, 0.0, Color(0.18, 0.92, 0.68), 1.4), Vector3(-0.35, 0, 0))
	var mat_marigold := _mat_color(Color(0.98, 0.58, 0.08), 0.7)
	for gi in range(-5, 6):
		_add_cyl(cabin_shell, "Garland_%d" % (gi + 5), 0.045, 0.06, Vector3(gi * 0.18, window_top_y - 0.08 - absf(gi) * 0.012, -half_L + 0.18), mat_marigold, Vector3(PI * 0.5, 0, 0), 8)
	_add_cyl(cabin_shell, "GearStick", 0.02, 0.48, Vector3(0.32, floor_y + 0.60, dash_z + 0.52), mat_chrome, Vector3(0.12, 0, 0), 8)
	_add_cyl(cabin_shell, "GearKnob", 0.045, 0.07, Vector3(0.32, floor_y + 0.85, dash_z + 0.55), mat_trim, Vector3.ZERO, 10)

	var steer_pivot := Node3D.new()
	steer_pivot.name = "SteeringWheelPivot"
	steer_pivot.position = Vector3(0.68, window_bot_y + 0.06, dash_z + 0.44)
	steer_pivot.rotation = Vector3(-0.55, 0, 0)
	cabin_shell.add_child(steer_pivot)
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

	# Driver seat (+X right hand)
	_add_box(cabin_shell, "DriverSeatBase", Vector3(0.56, 0.42, 0.54), Vector3(0.68, floor_y + 0.25, dash_z + 0.92), mat_dark)
	_add_box(cabin_shell, "DriverSeatBack", Vector3(0.54, 0.72, 0.12), Vector3(0.68, floor_y + 0.76, dash_z + 1.16), mat_seat)

	# Interior passenger seats (2+2 layout) + exact aisle/seat data!
	var seat_data: Array[Dictionary] = []
	for r in range(6):
		var sz := -half_L + 3.15 + r * 1.18
		if sz > half_L - 0.95:
			continue
		for side_x in [-0.78, 0.78]:
			_add_box(cabin_shell, "SeatCush_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.84, 0.14, 0.48), Vector3(side_x, floor_y + 0.44, sz), mat_seat)
			_add_box(cabin_shell, "SeatBack_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.84, 0.62, 0.10), Vector3(side_x, floor_y + 0.78, sz + 0.22), mat_seat)
			_add_box(cabin_shell, "SeatLeg_%d_%s" % [r, "L" if side_x < 0 else "R"], Vector3(0.10, 0.38, 0.36), Vector3(side_x, floor_y + 0.19, sz), mat_dark)
			if seat_data.size() < 12:
				seat_data.append({
					"aisle_pos": Vector3(0.0, floor_y, sz),
					"seat_pos": Vector3(side_x, floor_y + 0.50, sz),
				})

	_add_cyl(cabin_shell, "RailL", 0.025, L - 2.8, Vector3(-0.36, body_top_y - 0.38, 0.4), mat_chrome, Vector3(PI * 0.5, 0, 0), 8)
	_add_cyl(cabin_shell, "RailR", 0.025, L - 2.8, Vector3(0.36, body_top_y - 0.38, 0.4), mat_chrome, Vector3(PI * 0.5, 0, 0), 8)

	var cabin_light := OmniLight3D.new()
	cabin_light.position = Vector3(0, body_top_y - 0.22, -1.6)
	cabin_light.light_color = Color(1.0, 0.94, 0.82)
	cabin_light.light_energy = 1.4
	cabin_light.omni_range = 8.0
	cabin_shell.add_child(cabin_light)

	# --- 8. LIGHTS: HEADLIGHTS, DIPPER HIGH-BEAM, TAIL/BRAKE, INDICATORS ---
	var mat_head := _mat_color(Color(1.0, 0.96, 0.84), 0.1, 0.0, Color(1.0, 0.95, 0.80), 2.4)
	var mat_tail := _mat_color(Color(0.75, 0.06, 0.06), 0.2, 0.0, Color(1.0, 0.08, 0.06), 0.6)
	var mat_ind_l := _mat_color(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)
	var mat_ind_r := _mat_color(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)

	var l_hw := ext_half_W if has_glb_exterior else half_W
	var l_hl := ext_half_L if has_glb_exterior else half_L
	var head_l := _add_box(body_root, "HeadlightL", Vector3(0.42, 0.18, 0.06), Vector3(-l_hw + 0.36, floor_y + 0.14, -l_hl - 0.04), mat_head)
	var head_r := _add_box(body_root, "HeadlightR", Vector3(0.42, 0.18, 0.06), Vector3(l_hw - 0.36, floor_y + 0.14, -l_hl - 0.04), mat_head)
	_add_box(body_root, "TaillightL", Vector3(0.38, 0.22, 0.06), Vector3(-l_hw + 0.32, floor_y + 0.20, l_hl + 0.04), mat_tail)
	_add_box(body_root, "TaillightR", Vector3(0.38, 0.22, 0.06), Vector3(l_hw - 0.32, floor_y + 0.20, l_hl + 0.04), mat_tail)

	_add_box(body_root, "IndFL", Vector3(0.18, 0.12, 0.07), Vector3(-l_hw + 0.14, floor_y + 0.34, -l_hl - 0.03), mat_ind_l)
	_add_box(body_root, "IndRL", Vector3(0.18, 0.12, 0.07), Vector3(-l_hw + 0.14, floor_y + 0.38, l_hl + 0.04), mat_ind_l)
	_add_box(body_root, "IndFR", Vector3(0.18, 0.12, 0.07), Vector3(l_hw - 0.14, floor_y + 0.34, -l_hl - 0.03), mat_ind_r)
	_add_box(body_root, "IndRR", Vector3(0.18, 0.12, 0.07), Vector3(l_hw - 0.14, floor_y + 0.38, l_hl + 0.04), mat_ind_r)

	var beam_l := SpotLight3D.new()
	beam_l.position = Vector3(-l_hw + 0.36, floor_y + 0.14, -l_hl - 0.14)
	beam_l.light_color = Color(1.0, 0.95, 0.80)
	beam_l.light_energy = 4.2
	beam_l.spot_range = 44.0
	beam_l.spot_angle = 32.0
	body_root.add_child(beam_l)

	var beam_r := SpotLight3D.new()
	beam_r.position = Vector3(l_hw - 0.36, floor_y + 0.14, -l_hl - 0.14)
	beam_r.light_color = Color(1.0, 0.95, 0.80)
	beam_r.light_energy = 4.2
	beam_r.spot_range = 44.0
	beam_r.spot_angle = 32.0
	body_root.add_child(beam_r)

	# Stair climb local waypoints (outside -> step 1 -> step 2 -> floor -> central aisle!)
	var stair_waypoints := [
		Vector3(-half_W - 0.85, 0.0, door_z),          # Ground outside left door
		Vector3(-half_W + 0.18, floor_y - 0.32, door_z), # Step 1
		Vector3(-half_W + 0.50, floor_y - 0.12, door_z), # Step 2
		Vector3(-half_W + 0.86, floor_y, door_z),        # Inside floor threshold
		Vector3(0.0, floor_y, door_z),                   # Central aisle entry
	]

	var seats_holder := Node3D.new()
	seats_holder.name = "SeatedPassengersHolder"
	body_root.add_child(seats_holder)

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
		"mirror_viewports": mirror_viewports,
		"seat_data": seat_data,
		"stair_waypoints": stair_waypoints,
		"seats_holder": seats_holder,
		"visual_root": body_root,
		"exterior_shell": exterior_shell,
		"cabin_shell": cabin_shell,
		"has_glb_exterior": has_glb_exterior,
		"ext_half_len": l_hl,
		"ext_half_wid": l_hw,
	}

static func add_wheel_mesh(wheel: VehicleWheel3D, radius: float, width: float = 0.34) -> void:
	var mat_tyre := _mat_color(Color(0.09, 0.09, 0.10), 0.90, 0.04)
	var mat_rim := _mat_color(Color(0.80, 0.82, 0.86), 0.22, 0.84)
	var mat_hub := _mat_color(Color(0.18, 0.20, 0.24), 0.40, 0.65)
	_add_cyl(wheel, "Tyre", radius, width, Vector3.ZERO, mat_tyre, Vector3(0, 0, PI * 0.5), 22)
	_add_cyl(wheel, "Rim", radius * 0.60, width + 0.03, Vector3.ZERO, mat_rim, Vector3(0, 0, PI * 0.5), 18)
	_add_cyl(wheel, "Hub", radius * 0.24, width + 0.07, Vector3.ZERO, mat_hub, Vector3(0, 0, PI * 0.5), 12)
