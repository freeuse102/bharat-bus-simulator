extends RefCounted
## Procedural Indian vehicle mesh factory: Auto-Rickshaw, Motorcycle+Rider, "Horn OK Please" Truck, Car/SUV, Sarkari/Private/Volvo AI Buses.

static func _mat(col: Color, rough: float = 0.50, metal: float = 0.14, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

static func _mat_tex(path: String, rough: float = 0.45) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.roughness = rough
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
	_cyl(p, r, w, pos, _mat(Color(0.10, 0.10, 0.11), 0.90, 0.05), Vector3(0, 0, PI * 0.5), 12)
	_cyl(p, r * 0.5, w + 0.03, pos, _mat(Color(0.75, 0.77, 0.80), 0.3, 0.7), Vector3(0, 0, PI * 0.5), 10)

static func create_vehicle_mesh(kind: String) -> Node3D:
	## All meshes face local -Z forward, sitting cleanly on y = 0.0 ground plane.
	var root := Node3D.new()
	root.name = "Veh_%s" % kind
	var mat_glass := _mat(Color(0.14, 0.24, 0.34), 0.15, 0.35)
	var mat_head := _mat(Color(1.0, 0.95, 0.75), 0.2, 0.0, Color(1.0, 0.92, 0.68), 1.8)
	var mat_tail := _mat(Color(0.85, 0.08, 0.08), 0.25, 0.0, Color(1.0, 0.10, 0.06), 1.1)

	match kind:
		"auto":
			# Classic Green & Yellow Indian Auto-Rickshaw (Tuk-Tuk)
			var m_green := _mat(Color(0.08, 0.46, 0.20), 0.42)
			var m_yellow := _mat(Color(0.96, 0.78, 0.12), 0.45)
			var m_black := _mat(Color(0.14, 0.14, 0.15), 0.85)
			_box(root, Vector3(1.28, 0.58, 2.35), Vector3(0, 0.54, 0.10), m_green)
			_box(root, Vector3(1.22, 0.52, 0.55), Vector3(0, 0.84, -0.85), m_green)
			_box(root, Vector3(1.18, 0.46, 0.08), Vector3(0, 1.24, -0.96), mat_glass)
			_box(root, Vector3(1.30, 0.26, 2.15), Vector3(0, 1.56, 0.12), m_yellow)
			_box(root, Vector3(1.26, 0.64, 0.10), Vector3(0, 1.16, 1.20), m_black)
			# Roof posts
			for sx in [-0.58, 0.58]:
				_box(root, Vector3(0.07, 0.68, 0.07), Vector3(sx, 1.18, -0.92), m_yellow)
				_box(root, Vector3(0.07, 0.68, 0.07), Vector3(sx, 1.18, 0.20), m_yellow)
			_wheel(root, Vector3(0.0, 0.22, -1.02), 0.22, 0.16)
			_wheel(root, Vector3(-0.62, 0.22, 0.82), 0.22, 0.16)
			_wheel(root, Vector3(0.62, 0.22, 0.82), 0.22, 0.16)
			_box(root, Vector3(0.18, 0.18, 0.06), Vector3(0, 0.68, -1.16), mat_head)
			_box(root, Vector3(0.16, 0.12, 0.05), Vector3(-0.46, 0.62, 1.28), mat_tail)
			_box(root, Vector3(0.16, 0.12, 0.05), Vector3(0.46, 0.62, 1.28), mat_tail)
			root.set_meta("half_len", 1.35)
		"bike":
			# Indian Motorcycle + Rider with helmet
			var m_body := _mat(Color(0.76, 0.12, 0.14), 0.35, 0.3)
			var m_jacket := _mat(Color(0.18, 0.36, 0.68), 0.78)
			var m_helmet := _mat(Color(0.95, 0.96, 0.98), 0.28)
			_box(root, Vector3(0.28, 0.36, 1.28), Vector3(0, 0.66, 0.0), m_body)
			_box(root, Vector3(0.62, 0.07, 0.08), Vector3(0, 0.98, -0.52), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6))
			_wheel(root, Vector3(0, 0.31, -0.72), 0.31, 0.12)
			_wheel(root, Vector3(0, 0.31, 0.72), 0.31, 0.12)
			# Rider
			_box(root, Vector3(0.38, 0.54, 0.26), Vector3(0, 1.15, 0.12), m_jacket, Vector3(0.18, 0, 0))
			_cyl(root, 0.15, 0.26, Vector3(0, 1.56, 0.04), m_helmet, Vector3.ZERO, 10)
			_box(root, Vector3(0.16, 0.14, 0.06), Vector3(0, 0.84, -0.68), mat_head)
			_box(root, Vector3(0.14, 0.09, 0.05), Vector3(0, 0.78, 0.78), mat_tail)
			root.set_meta("half_len", 1.1)
		"truck":
			# Decorated Indian Cargo Truck ("HORN OK PLEASE" rear!)
			var m_cab := _mat(Color(0.94, 0.64, 0.12), 0.45)
			var m_bed := _mat(Color(0.12, 0.42, 0.52), 0.68)
			var m_tarp := _mat(Color(0.18, 0.36, 0.62), 0.85)
			var m_rear := _mat_tex("res://assets/textures/truck_horn_ok.png", 0.45)
			_box(root, Vector3(2.38, 2.15, 2.35), Vector3(0, 1.72, -3.10), m_cab)
			_box(root, Vector3(2.12, 0.78, 0.08), Vector3(0, 2.10, -4.28), mat_glass)
			_box(root, Vector3(2.44, 0.42, 2.6), Vector3(0, 0.78, -3.10), _mat(Color(0.68, 0.14, 0.12)))
			_box(root, Vector3(2.46, 2.15, 5.8), Vector3(0, 1.85, 1.15), m_bed)
			_box(root, Vector3(2.38, 0.65, 5.6), Vector3(0, 3.12, 1.15), m_tarp)
			_box(root, Vector3(2.42, 2.05, 0.10), Vector3(0, 1.85, 4.06), m_rear)
			for wz in [-3.15, 0.45, 2.75]:
				_wheel(root, Vector3(-1.12, 0.48, wz), 0.48, 0.34)
				_wheel(root, Vector3(1.12, 0.48, wz), 0.48, 0.34)
			_box(root, Vector3(0.32, 0.20, 0.08), Vector3(-0.88, 1.10, -4.30), mat_head)
			_box(root, Vector3(0.32, 0.20, 0.08), Vector3(0.88, 1.10, -4.30), mat_head)
			_box(root, Vector3(0.30, 0.18, 0.06), Vector3(-0.92, 0.92, 4.10), mat_tail)
			_box(root, Vector3(0.30, 0.18, 0.06), Vector3(0.92, 0.92, 4.10), mat_tail)
			root.set_meta("half_len", 4.35)
		"car":
			var palette := [Color(0.92, 0.93, 0.95), Color(0.18, 0.32, 0.56), Color(0.72, 0.16, 0.18), Color(0.56, 0.58, 0.62)]
			var m_car := _mat(palette[randi() % palette.size()], 0.28, 0.38)
			_box(root, Vector3(1.76, 0.68, 4.10), Vector3(0, 0.68, 0.0), m_car)
			_box(root, Vector3(1.56, 0.58, 2.15), Vector3(0, 1.28, 0.25), m_car)
			_box(root, Vector3(1.58, 0.44, 1.92), Vector3(0, 1.28, 0.25), mat_glass)
			for wz in [-1.32, 1.32]:
				_wheel(root, Vector3(-0.86, 0.32, wz), 0.32, 0.22)
				_wheel(root, Vector3(0.86, 0.32, wz), 0.32, 0.22)
			_box(root, Vector3(0.30, 0.16, 0.06), Vector3(-0.62, 0.72, -2.06), mat_head)
			_box(root, Vector3(0.30, 0.16, 0.06), Vector3(0.62, 0.72, -2.06), mat_head)
			_box(root, Vector3(0.30, 0.14, 0.06), Vector3(-0.62, 0.74, 2.06), mat_tail)
			_box(root, Vector3(0.30, 0.14, 0.06), Vector3(0.62, 0.74, 2.06), mat_tail)
			root.set_meta("half_len", 2.15)
		_:
			# AI Buses: bus_sarkari, bus_private, bus_volvo
			var tex_path := "res://assets/textures/livery_sarkari.png"
			var body_col := Color(0.95, 0.90, 0.72)
			var bl := 11.2
			var bh := 3.15
			if kind == "bus_private":
				tex_path = "res://assets/textures/livery_private.png"
				body_col = Color(0.78, 0.14, 0.22)
			elif kind == "bus_volvo":
				tex_path = "res://assets/textures/livery_volvo.png"
				body_col = Color(0.94, 0.96, 1.0)
				bl = 12.6
				bh = 3.45
			var m_side := _mat_tex(tex_path, 0.38)
			var m_top := _mat(body_col, 0.42)
			_box(root, Vector3(2.50, bh - 0.55, bl), Vector3(0, 0.55 + (bh - 0.55) * 0.5, 0.0), m_side)
			_box(root, Vector3(2.54, 0.95, bl - 0.6), Vector3(0, bh - 0.75, 0.0), mat_glass)
			_box(root, Vector3(2.32, 1.05, 0.08), Vector3(0, bh - 0.78, -bl * 0.5 - 0.01), mat_glass)
			_box(root, Vector3(2.52, 0.22, bl), Vector3(0, bh + 0.05, 0.0), m_top)
			if kind == "bus_volvo":
				_box(root, Vector3(1.5, 0.32, 4.0), Vector3(0, bh + 0.28, -0.3), m_top)
			for wz in [-bl * 0.29, bl * 0.27]:
				_wheel(root, Vector3(-1.12, 0.48, wz), 0.48, 0.34)
				_wheel(root, Vector3(1.12, 0.48, wz), 0.48, 0.34)
			_box(root, Vector3(0.36, 0.18, 0.06), Vector3(-0.88, 0.98, -bl * 0.5 - 0.02), mat_head)
			_box(root, Vector3(0.36, 0.18, 0.06), Vector3(0.88, 0.98, -bl * 0.5 - 0.02), mat_head)
			_box(root, Vector3(0.36, 0.20, 0.06), Vector3(-0.88, 1.02, bl * 0.5 + 0.02), mat_tail)
			_box(root, Vector3(0.36, 0.20, 0.06), Vector3(0.88, 1.02, bl * 0.5 + 0.02), mat_tail)
			root.set_meta("half_len", bl * 0.5 + 0.2)

	return root
