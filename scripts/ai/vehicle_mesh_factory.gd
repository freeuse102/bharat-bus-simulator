extends RefCounted
## CC0 REAL 3D Vehicle Factory! Loads real textured GLBs (Indian Auto-Rickshaw, Indian Decorated Truck,
## Indian State Transport Bus, Indian Tourist Bus, Intercity Coach, Classic Indian Sedan, Silver Sedan,
## Red SUV, Cargo Truck, Sport Bike!) with Clear Coat glossy paint, grounded Contact AO shadows, and blinking lights!

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static var _scene_cache: Dictionary = {}

static func _load_glb(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _scene_cache[path]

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
	p.add_child(mi)
	return mi

static func create_vehicle_mesh(kind: String) -> Node3D:
	## All returned vehicles sit cleanly on y = 0.0 ground, facing local -Z forward, with Contact AO & Clear Coat!
	var root := Node3D.new()
	root.name = "Veh_%s" % kind

	var glb_path := ""
	var scale_f := 1.0
	var off_y := 0.0
	var half_len := 2.2
	var half_wid := 1.0
	var light_y := 0.72
	var coat := 0.88

	match kind:
		"auto":
			glb_path = "res://assets/models/veh/auto_indian.glb"
			scale_f = 1.54; off_y = 1.36; half_len = 1.48; half_wid = 0.88; light_y = 0.72; coat = 0.72
		"bike":
			glb_path = "res://assets/models/veh/bike_sport.glb"
			scale_f = 1.15; off_y = 0.74; half_len = 1.12; half_wid = 0.48; light_y = 0.82; coat = 0.90
		"truck":
			if randf() > 0.35:
				glb_path = "res://assets/models/veh/truck_indian.glb"
				scale_f = 4.25; off_y = 3.52; half_len = 4.10; half_wid = 1.35; light_y = 1.05; coat = 0.65
			else:
				glb_path = "res://assets/models/veh/truck_cargo.glb"
				scale_f = 4.20; off_y = 2.09; half_len = 4.02; half_wid = 1.30; light_y = 1.02; coat = 0.75
		"car":
			var r := randi() % 3
			if r == 0:
				glb_path = "res://assets/models/veh/car_sedan.glb"
				scale_f = 2.34; off_y = 0.73; half_len = 2.25; half_wid = 0.98; light_y = 0.68
			elif r == 1:
				glb_path = "res://assets/models/veh/car_suv.glb"
				scale_f = 2.42; off_y = 1.10; half_len = 2.32; half_wid = 1.16; light_y = 0.86
			else:
				glb_path = "res://assets/models/veh/car_classic_indian.glb"
				scale_f = 2.26; off_y = 0.96; half_len = 2.18; half_wid = 0.98; light_y = 0.72
			coat = 0.96
		"bus_private":
			glb_path = "res://assets/models/veh/bus_tourist.glb"
			scale_f = 6.20; off_y = 2.55; half_len = 5.90; half_wid = 1.38; light_y = 1.05; coat = 0.92
		"bus_volvo":
			glb_path = "res://assets/models/veh/bus_intercity.glb"
			scale_f = 6.62; off_y = 2.40; half_len = 6.25; half_wid = 1.40; light_y = 1.08; coat = 0.96
		_:
			glb_path = "res://assets/models/veh/bus_state.glb"
			scale_f = 5.95; off_y = 3.99; half_len = 5.60; half_wid = 1.38; light_y = 1.04; coat = 0.86

	# Real Contact Ambient Occlusion shadow underneath every single vehicle!
	MeshShapes.make_contact_ao(root, half_wid * 2.55, half_len * 2.28, 0.035, 0.64)

	var ps := _load_glb(glb_path)
	if ps != null:
		var inst := ps.instantiate() as Node3D
		inst.scale = Vector3.ONE * scale_f
		inst.position.y = off_y
		MeshShapes.boost_glb_clearcoat(inst, coat, 0.30)
		root.add_child(inst)
	else:
		# Fallback clean painted box if GLB ever missing
		_box(root, Vector3(half_wid * 1.8, 1.8, half_len * 1.8), Vector3(0, 1.0, 0), _mat(Color(0.6, 0.2, 0.2)))

	# Attach lightweight glowing headlights, brake lamps, and blinking overtaking indicators!
	var mat_head := _mat(Color(1.0, 0.95, 0.78), 0.15, 0.0, Color(1.0, 0.92, 0.70), 2.2)
	var mat_tail := _mat(Color(0.90, 0.08, 0.08), 0.20, 0.0, Color(1.0, 0.10, 0.06), 1.6)
	var mat_ind_l := _mat(Color(0.96, 0.58, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)
	var mat_ind_r := _mat(Color(0.96, 0.58, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)

	var lw := maxf(0.28, half_wid * 0.68)
	_box(root, Vector3(0.24, 0.14, 0.08), Vector3(-lw, light_y, -half_len + 0.05), mat_head)
	_box(root, Vector3(0.24, 0.14, 0.08), Vector3(lw, light_y, -half_len + 0.05), mat_head)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(-lw - 0.14, light_y + 0.12, -half_len + 0.06), mat_ind_l)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(lw + 0.14, light_y + 0.12, -half_len + 0.06), mat_ind_r)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(-lw - 0.14, light_y + 0.12, half_len - 0.06), mat_ind_l)
	_box(root, Vector3(0.16, 0.11, 0.08), Vector3(lw + 0.14, light_y + 0.12, half_len - 0.06), mat_ind_r)
	_box(root, Vector3(0.26, 0.14, 0.08), Vector3(-lw, light_y + 0.04, half_len - 0.05), mat_tail)
	_box(root, Vector3(0.26, 0.14, 0.08), Vector3(lw, light_y + 0.04, half_len - 0.05), mat_tail)

	root.set_meta("half_len", half_len)
	root.set_meta("half_wid", half_wid)
	root.set_meta("head_mat", mat_head)
	root.set_meta("ind_l_mat", mat_ind_l)
	root.set_meta("ind_r_mat", mat_ind_r)
	return root
