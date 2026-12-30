extends RefCounted
## CC0 Real 3D Vehicle Factory using ModelLibrary auto-normalization & AABB grounding.
## CRITICAL ORIENTATION FIX:
##   Verified via 10-slice vertex profiling on every GLB in assets/models/veh/ that ALL models
##   face local +Z forward (front hood / side mirrors / auto single wheel are at +Z).
##   We rotate every spawned GLB mesh by 180 deg (rot_deg = Vector3(0, 180, 0)) so EVERY vehicle
##   faces local -Z forward matching Godot, headlights, brake lights, and traffic_manager yaw math!

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")
const ModelLib = preload("res://scripts/core/model_library.gd")

static func _mat(col: Color, rough: float = 0.25, metal: float = 0.2, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

static func create_vehicle_mesh(kind: String) -> Node3D:
	## All returned vehicles sit flush on y = 0.0 ground, facing local -Z FORWARD, with Clear Coat & Contact AO!
	var root := Node3D.new()
	root.name = "Veh_%s" % kind

	var glb_path := ""
	var target_h := 2.0
	var half_len := 2.2
	var half_wid := 1.0
	var light_y := 0.72
	var coat := 0.88
	var is_hero := false

	match kind:
		"auto":
			glb_path = "res://assets/models/veh/auto_indian.glb"
			target_h = 1.92; half_len = 1.48; half_wid = 0.88; light_y = 0.68; coat = 0.74
		"bike":
			glb_path = "res://assets/models/veh/bike_sport.glb"
			target_h = 1.24; half_len = 1.10; half_wid = 0.45; light_y = 0.78; coat = 0.90
		"truck":
			if randf() > 0.35:
				glb_path = "res://assets/models/veh/truck_indian.glb"
				target_h = 3.55; half_len = 4.08; half_wid = 1.32; light_y = 1.05; coat = 0.68; is_hero = true
			else:
				glb_path = "res://assets/models/veh/truck_cargo.glb"
				target_h = 3.15; half_len = 4.00; half_wid = 1.28; light_y = 0.98; coat = 0.76; is_hero = true
		"car":
			var r := randi() % 3
			if r == 0:
				glb_path = "res://assets/models/veh/car_sedan.glb"
				target_h = 1.48; half_len = 2.24; half_wid = 0.96; light_y = 0.66
			elif r == 1:
				glb_path = "res://assets/models/veh/car_suv.glb"
				target_h = 1.82; half_len = 2.30; half_wid = 1.08; light_y = 0.84
			else:
				glb_path = "res://assets/models/veh/car_classic_indian.glb"
				target_h = 1.56; half_len = 2.16; half_wid = 0.96; light_y = 0.70
			coat = 0.96
		"bus_private":
			glb_path = "res://assets/models/veh/bus_tourist.glb"
			target_h = 3.35; half_len = 5.85; half_wid = 1.34; light_y = 1.02; coat = 0.92; is_hero = true
		"bus_volvo":
			glb_path = "res://assets/models/veh/bus_intercity.glb"
			target_h = 3.45; half_len = 6.20; half_wid = 1.36; light_y = 1.06; coat = 0.96; is_hero = true
		_:
			glb_path = "res://assets/models/veh/bus_state.glb"
			target_h = 3.25; half_len = 5.55; half_wid = 1.34; light_y = 1.00; coat = 0.88; is_hero = true

	# Soft Contact Ambient Occlusion shadow underneath every vehicle
	MeshShapes.make_contact_ao(root, half_wid * 2.5, half_len * 2.26, 0.035, 0.64)

	# Spawn via ModelLibrary rotated 180° on Y so +Z GLB front now points -Z forward!
	var holder := ModelLib.spawn_prop(
		root,
		glb_path,
		Vector3.ZERO,
		target_h,
		Vector3(0.0, 180.0, 0.0),
		0.0,
		is_hero,
		true,
		true
	)
	if holder != null:
		holder.name = "MeshModel"
		ModelLib.apply_clearcoat(holder, coat, 0.30)
		# Measure exact scaled dimensions for accurate bumper-to-bumper spacing
		var aabb := ModelLib.compute_local_aabb(holder)
		half_len = maxf(0.95, aabb.size.z * 0.5)
		half_wid = maxf(0.42, aabb.size.x * 0.5)
	else:
		_box(root, Vector3(half_wid * 1.8, target_h * 0.85, half_len * 1.8), Vector3(0, target_h * 0.45, 0), _mat(Color(0.6, 0.2, 0.2)))

	# Glowing headlights (at -Z front!), brake lamps (at +Z rear!), and blinking indicators!
	var mat_head := _mat(Color(1.0, 0.95, 0.78), 0.15, 0.0, Color(1.0, 0.92, 0.70), 2.4)
	var mat_tail := _mat(Color(0.90, 0.08, 0.08), 0.20, 0.0, Color(1.0, 0.10, 0.06), 1.8)
	var mat_ind_l := _mat(Color(0.96, 0.58, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)
	var mat_ind_r := _mat(Color(0.96, 0.58, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)

	var lw := maxf(0.24, half_wid * 0.66)
	_box(root, Vector3(0.24, 0.14, 0.08), Vector3(-lw, light_y, -half_len + 0.04), mat_head)
	_box(root, Vector3(0.24, 0.14, 0.08), Vector3(lw, light_y, -half_len + 0.04), mat_head)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(-lw - 0.12, light_y + 0.12, -half_len + 0.05), mat_ind_l)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(lw + 0.12, light_y + 0.12, -half_len + 0.05), mat_ind_r)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(-lw - 0.12, light_y + 0.12, half_len - 0.05), mat_ind_l)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(lw + 0.12, light_y + 0.12, half_len - 0.05), mat_ind_r)
	_box(root, Vector3(0.26, 0.14, 0.08), Vector3(-lw, light_y + 0.04, half_len - 0.04), mat_tail)
	_box(root, Vector3(0.26, 0.14, 0.08), Vector3(lw, light_y + 0.04, half_len - 0.04), mat_tail)

	root.set_meta("half_len", half_len)
	root.set_meta("half_wid", half_wid)
	root.set_meta("head_mat", mat_head)
	root.set_meta("ind_l_mat", mat_ind_l)
	root.set_meta("ind_r_mat", mat_ind_r)
	root.set_meta("glb_yaw_deg", 180.0)
	return root
