extends RefCounted
## Upgraded sculpted Indian vehicle factory: rounded profiles, wheel arches, crisp QuadMesh decals
## (zero stretched liveries!), and blinking indicator / headlight-flash materials for intelligent traffic AI.

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static func _mat(col: Color, rough: float = 0.44, metal: float = 0.16, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func _cyl(p: Node3D, r: float, h: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)
	return mi

static func _wheel(p: Node3D, pos: Vector3, r: float, w: float) -> void:
	_cyl(p, r, w, pos, _mat(Color(0.08, 0.08, 0.09), 0.90, 0.04), Vector3(0, 0, PI * 0.5), 14)
	_cyl(p, r * 0.54, w + 0.03, pos, _mat(Color(0.78, 0.80, 0.84), 0.25, 0.78), Vector3(0, 0, PI * 0.5), 12)

static func create_vehicle_mesh(kind: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Veh_%s" % kind
	var mat_glass := _mat(Color(0.12, 0.24, 0.34), 0.08, 0.40)
	var mat_chrome := _mat(Color(0.84, 0.86, 0.90), 0.18, 0.86)
	var mat_dark := _mat(Color(0.10, 0.10, 0.12), 0.75, 0.14)
	var mat_head := _mat(Color(1.0, 0.95, 0.78), 0.15, 0.0, Color(1.0, 0.92, 0.70), 1.6)
	var mat_tail := _mat(Color(0.85, 0.08, 0.08), 0.22, 0.0, Color(1.0, 0.10, 0.06), 1.1)
	var mat_ind_l := _mat(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)
	var mat_ind_r := _mat(Color(0.95, 0.56, 0.04), 0.2, 0.0, Color(1.0, 0.62, 0.06), 0.0)

	match kind:
		"auto":
			var m_green := _mat(Color(0.06, 0.44, 0.18), 0.36, 0.16)
			var m_yellow := _mat(Color(0.96, 0.78, 0.10), 0.38, 0.10)
			# Rounded body profile
			var prof := PackedVector2Array([
				Vector2(-1.18, 0.28), Vector2(1.22, 0.28), Vector2(1.26, 0.88),
				Vector2(0.85, 0.92), Vector2(-0.52, 0.86), Vector2(-1.16, 0.68),
			])
			root.add_child(MeshShapes.make_profile_extrusion(prof, 0.64, m_green, m_green))
			# Curved iconic yellow canopy top
			var roof := PackedVector2Array([
				Vector2(-0.98, 1.44), Vector2(-0.55, 1.68), Vector2(0.75, 1.68),
				Vector2(1.24, 1.48), Vector2(1.24, 0.88), Vector2(1.14, 0.88),
				Vector2(1.12, 1.40), Vector2(-0.92, 1.40),
			])
			root.add_child(MeshShapes.make_profile_extrusion(roof, 0.65, m_yellow, m_yellow))
			_box(root, Vector3(1.18, 0.48, 0.06), Vector3(0, 1.20, -0.96), mat_glass, Vector3(0.22, 0, 0))
			for sx in [-0.58, 0.58]:
				_box(root, Vector3(0.06, 0.62, 0.06), Vector3(sx, 1.18, -0.88), m_yellow)
				_box(root, Vector3(0.06, 0.62, 0.06), Vector3(sx, 1.18, 0.20), m_yellow)
			_wheel(root, Vector3(0.0, 0.22, -1.00), 0.22, 0.16)
			_wheel(root, Vector3(-0.62, 0.22, 0.82), 0.22, 0.16)
			_wheel(root, Vector3(0.62, 0.22, 0.82), 0.22, 0.16)
			_cyl(root, 0.11, 0.08, Vector3(0, 0.64, -1.20), mat_head, Vector3(PI * 0.5, 0, 0), 10)
			_box(root, Vector3(0.16, 0.12, 0.05), Vector3(-0.46, 0.56, 1.26), mat_tail)
			_box(root, Vector3(0.16, 0.12, 0.05), Vector3(0.46, 0.56, 1.26), mat_tail)
			root.set_meta("half_len", 1.35)
			root.set_meta("half_wid", 0.72)

		"bike":
			var m_body := _mat(Color(0.76, 0.10, 0.12), 0.26, 0.42)
			var m_jacket := _mat(Color(0.16, 0.34, 0.66), 0.74)
			var m_helmet := _mat(Color(0.95, 0.96, 0.98), 0.22, 0.20)
			var tank := PackedVector2Array([
				Vector2(-0.42, 0.62), Vector2(0.48, 0.62), Vector2(0.55, 0.82),
				Vector2(-0.08, 0.94), Vector2(-0.42, 0.82),
			])
			root.add_child(MeshShapes.make_profile_extrusion(tank, 0.16, m_body, m_body))
			_cyl(root, 0.03, 0.66, Vector3(0, 0.98, -0.46), mat_chrome, Vector3(0, 0, PI * 0.5), 8)
			_cyl(root, 0.035, 0.68, Vector3(0.18, 0.46, 0.34), mat_chrome, Vector3(PI * 0.5 - 0.15, 0, 0), 8)
			_wheel(root, Vector3(0, 0.32, -0.74), 0.32, 0.12)
			_wheel(root, Vector3(0, 0.32, 0.74), 0.32, 0.12)
			_box(root, Vector3(0.38, 0.56, 0.26), Vector3(0, 1.18, 0.12), m_jacket, Vector3(0.22, 0, 0))
			var helm := MeshInstance3D.new()
			var hs := SphereMesh.new()
			hs.radius = 0.16
			hs.height = 0.30
			helm.mesh = hs
			helm.material_override = m_helmet
			helm.position = Vector3(0, 1.58, 0.02)
			root.add_child(helm)
			_box(root, Vector3(0.24, 0.09, 0.12), Vector3(0, 1.56, -0.11), mat_dark) # Helmet visor!
			_cyl(root, 0.09, 0.08, Vector3(0, 0.84, -0.68), mat_head, Vector3(PI * 0.5, 0, 0), 10)
			_box(root, Vector3(0.14, 0.08, 0.05), Vector3(0, 0.78, 0.78), mat_tail)
			root.set_meta("half_len", 1.15)
			root.set_meta("half_wid", 0.48)

		"truck":
			var m_cab := _mat(Color(0.94, 0.62, 0.10), 0.38, 0.16)
			var m_bed := _mat(Color(0.10, 0.42, 0.54), 0.64, 0.10)
			var m_tarp := _mat(Color(0.16, 0.34, 0.62), 0.88, 0.02)
			var m_bumper := _mat(Color(0.76, 0.14, 0.12), 0.42, 0.20)
			# Sculpted cab profile with angled hood & sloped windshield!
			var cab_p := PackedVector2Array([
				Vector2(-4.35, 0.66), Vector2(-1.90, 0.66), Vector2(-1.90, 2.90),
				Vector2(-3.45, 2.90), Vector2(-3.98, 2.02), Vector2(-4.35, 1.72),
			])
			root.add_child(MeshShapes.make_profile_extrusion(cab_p, 1.18, m_cab, m_cab))
			_box(root, Vector3(2.14, 0.82, 0.08), Vector3(0, 2.34, -3.72), mat_glass, Vector3(0.45, 0, 0))
			_box(root, Vector3(2.44, 0.46, 0.28), Vector3(0, 0.74, -4.32), m_bumper)
			_cyl(root, 0.04, 2.1, Vector3(0, 0.92, -4.46), mat_chrome, Vector3(0, 0, PI * 0.5), 8)
			_box(root, Vector3(1.5, 0.44, 0.08), Vector3(0, 1.24, -4.36), mat_dark)
			for gb in [1.14, 1.24, 1.34]:
				_box(root, Vector3(1.38, 0.03, 0.09), Vector3(0, gb, -4.37), mat_chrome)
			# Cargo bed with curved tarp crown
			_box(root, Vector3(2.46, 2.05, 5.85), Vector3(0, 1.82, 1.15), m_bed)
			var tarp_p := PackedVector2Array([
				Vector2(-1.76, 2.82), Vector2(4.06, 2.82), Vector2(4.06, 3.30),
				Vector2(3.60, 3.55), Vector2(-1.30, 3.55), Vector2(-1.76, 3.30),
			])
			root.add_child(MeshShapes.make_profile_extrusion(tarp_p, 1.22, m_tarp, m_tarp))
			# CRISP SINGLE-FACE "HORN OK PLEASE" REAR DECAL!
			MeshShapes.add_decal_quad(root, "TruckRearArt", 2.36, 1.98, Vector3(0, 1.84, 4.10), Vector3(0, 0, 1), "res://assets/textures/truck_horn_ok.png")
			for wz in [-3.15, 0.45, 2.75]:
				_wheel(root, Vector3(-1.12, 0.48, wz), 0.48, 0.34)
				_wheel(root, Vector3(1.12, 0.48, wz), 0.48, 0.34)
				MeshShapes.add_wheel_arch(root, Vector3(-1.16, 0.50, wz), 0.58, 0.16, mat_dark)
				MeshShapes.add_wheel_arch(root, Vector3(1.16, 0.50, wz), 0.58, 0.16, mat_dark)
			_box(root, Vector3(0.32, 0.20, 0.08), Vector3(-0.88, 1.10, -4.36), mat_head)
			_box(root, Vector3(0.32, 0.20, 0.08), Vector3(0.88, 1.10, -4.36), mat_head)
			_box(root, Vector3(0.18, 0.12, 0.08), Vector3(-1.12, 1.24, -4.35), mat_ind_l)
			_box(root, Vector3(0.18, 0.12, 0.08), Vector3(1.12, 1.24, -4.35), mat_ind_r)
			_box(root, Vector3(0.30, 0.18, 0.06), Vector3(-0.92, 0.90, 4.12), mat_tail)
			_box(root, Vector3(0.30, 0.18, 0.06), Vector3(0.92, 0.90, 4.12), mat_tail)
			root.set_meta("half_len", 4.45)
			root.set_meta("half_wid", 1.28)

		"car":
			var palette := [Color(0.93, 0.94, 0.96), Color(0.16, 0.34, 0.58), Color(0.74, 0.14, 0.18), Color(0.54, 0.57, 0.62)]
			var m_car := _mat(palette[randi() % palette.size()], 0.22, 0.48)
			# Sleek sloped sedan/hatchback silhouette (zero stacked boxes!)
			var car_p := PackedVector2Array([
				Vector2(-2.12, 0.32), Vector2(2.08, 0.32), Vector2(2.12, 0.88),
				Vector2(1.52, 1.02), Vector2(1.05, 1.54), Vector2(-0.48, 1.56),
				Vector2(-1.16, 1.00), Vector2(-2.06, 0.88),
			])
			root.add_child(MeshShapes.make_profile_extrusion(car_p, 0.86, m_car, m_car))
			_box(root, Vector3(1.58, 0.52, 0.06), Vector3(0, 1.26, -0.82), mat_glass, Vector3(0.72, 0, 0))
			_box(root, Vector3(1.56, 0.44, 0.06), Vector3(0, 1.28, 1.28), mat_glass, Vector3(-0.62, 0, 0))
			_box(root, Vector3(1.75, 0.38, 1.56), Vector3(0, 1.24, 0.24), mat_glass)
			_box(root, Vector3(0.96, 0.22, 0.08), Vector3(0, 0.60, -2.10), mat_dark)
			for wz in [-1.30, 1.32]:
				_wheel(root, Vector3(-0.84, 0.33, wz), 0.33, 0.22)
				_wheel(root, Vector3(0.84, 0.33, wz), 0.33, 0.22)
				MeshShapes.add_wheel_arch(root, Vector3(-0.84, 0.35, wz), 0.40, 0.12, mat_dark)
				MeshShapes.add_wheel_arch(root, Vector3(0.84, 0.35, wz), 0.40, 0.12, mat_dark)
			_box(root, Vector3(0.32, 0.15, 0.06), Vector3(-0.62, 0.72, -2.11), mat_head)
			_box(root, Vector3(0.32, 0.15, 0.06), Vector3(0.62, 0.72, -2.11), mat_head)
			_box(root, Vector3(0.18, 0.10, 0.06), Vector3(-0.76, 0.72, -2.10), mat_ind_l)
			_box(root, Vector3(0.18, 0.10, 0.06), Vector3(0.76, 0.72, -2.10), mat_ind_r)
			_box(root, Vector3(0.32, 0.14, 0.06), Vector3(-0.62, 0.74, 2.11), mat_tail)
			_box(root, Vector3(0.32, 0.14, 0.06), Vector3(0.62, 0.74, 2.11), mat_tail)
			root.set_meta("half_len", 2.2)
			root.set_meta("half_wid", 0.94)

		_:
			# Rounded AI Buses: bus_sarkari, bus_private, bus_volvo with crisp QuadMesh liveries!
			var tex_path := "res://assets/textures/livery_sarkari.png"
			var body_col := Color(0.95, 0.90, 0.72)
			var trim_col := Color(0.72, 0.14, 0.11)
			var bl := 11.2
			var bh := 3.20
			if kind == "bus_private":
				tex_path = "res://assets/textures/livery_private.png"
				body_col = Color(0.82, 0.16, 0.24)
				trim_col = Color(0.96, 0.74, 0.14)
			elif kind == "bus_volvo":
				tex_path = "res://assets/textures/livery_volvo.png"
				body_col = Color(0.94, 0.96, 1.0)
				trim_col = Color(0.06, 0.18, 0.42)
				bl = 12.6
				bh = 3.50
			var hbl := bl * 0.5
			var m_top := _mat(body_col, 0.34, 0.22)
			var m_trim := _mat(trim_col, 0.36, 0.18)
			# Sculpted coach body profile with rounded roof & nose!
			var prof := PackedVector2Array([
				Vector2(-hbl - 0.08, 0.56), Vector2(hbl + 0.04, 0.56),
				Vector2(hbl + 0.06, bh - 0.20), Vector2(hbl - 0.32, bh + 0.16),
				Vector2(-hbl + 0.36, bh + 0.16), Vector2(-hbl - 0.06, bh - 0.18),
			])
			root.add_child(MeshShapes.make_profile_extrusion(prof, 1.25, m_top, m_top))
			# Unobstructed crisp side livery decals!
			MeshShapes.add_decal_quad(root, "SideLiveryR", bl - 0.4, 1.15, Vector3(1.265, 1.18, 0.0), Vector3(1, 0, 0), tex_path)
			MeshShapes.add_decal_quad(root, "SideLiveryL", bl - 0.4, 1.15, Vector3(-1.265, 1.18, 0.0), Vector3(-1, 0, 0), tex_path)
			# Dark tinted panoramic glass band + window dividers
			_box(root, Vector3(2.54, 1.02, bl - 0.56), Vector3(0, bh - 0.78, 0.04), mat_glass)
			_box(root, Vector3(2.36, 1.10, 0.08), Vector3(0, bh - 0.80, -hbl - 0.09), mat_glass)
			_box(root, Vector3(2.56, 0.34, 0.24), Vector3(0, 0.72, -hbl - 0.12), m_trim)
			MeshShapes.add_decal_quad(root, "AIRoute", 1.72, 0.28, Vector3(0, bh - 0.12, -hbl - 0.09), Vector3(0, 0, -1), "res://assets/textures/sign_route_board.png", Color(1.0, 0.78, 0.18), 0.55)
			if kind == "bus_volvo":
				var pod_p := PackedVector2Array([
					Vector2(-2.2, bh + 0.14), Vector2(-1.6, bh + 0.44), Vector2(1.4, bh + 0.44), Vector2(1.9, bh + 0.14),
				])
				root.add_child(MeshShapes.make_profile_extrusion(pod_p, 0.76, m_top, m_top))
			for wz in [-bl * 0.29, bl * 0.27]:
				_wheel(root, Vector3(-1.12, 0.48, wz), 0.48, 0.34)
				_wheel(root, Vector3(1.12, 0.48, wz), 0.48, 0.34)
				MeshShapes.add_wheel_arch(root, Vector3(-1.20, 0.50, wz), 0.58, 0.18, mat_dark)
				MeshShapes.add_wheel_arch(root, Vector3(1.20, 0.50, wz), 0.58, 0.18, mat_dark)
			_box(root, Vector3(0.36, 0.18, 0.06), Vector3(-0.88, 0.96, -hbl - 0.10), mat_head)
			_box(root, Vector3(0.36, 0.18, 0.06), Vector3(0.88, 0.96, -hbl - 0.10), mat_head)
			_box(root, Vector3(0.18, 0.12, 0.07), Vector3(-1.12, 1.12, -hbl - 0.09), mat_ind_l)
			_box(root, Vector3(0.18, 0.12, 0.07), Vector3(1.12, 1.12, -hbl - 0.09), mat_ind_r)
			_box(root, Vector3(0.18, 0.12, 0.07), Vector3(-1.12, 1.12, hbl + 0.07), mat_ind_l)
			_box(root, Vector3(0.18, 0.12, 0.07), Vector3(1.12, 1.12, hbl + 0.07), mat_ind_r)
			_box(root, Vector3(0.38, 0.22, 0.06), Vector3(-0.88, 1.00, hbl + 0.07), mat_tail)
			_box(root, Vector3(0.38, 0.22, 0.06), Vector3(0.88, 1.00, hbl + 0.07), mat_tail)
			root.set_meta("half_len", hbl + 0.22)
			root.set_meta("half_wid", 1.32)

	root.set_meta("head_mat", mat_head)
	root.set_meta("ind_l_mat", mat_ind_l)
	root.set_meta("ind_r_mat", mat_ind_r)
	return root
