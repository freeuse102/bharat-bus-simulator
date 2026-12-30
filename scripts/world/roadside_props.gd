extends RefCounted
## Upgraded Indian roadside props: REAL CC0 Quaternius Neem/Palm trees, Bushes & Double Streetlights,
## steel columns on bus stop shelters, clean plastered shop buildings with crisp QuadMesh front decals (ZERO stretching!),
## gantries, speed breakers, and NHAI Toll Plaza.

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static func _mat(col: Color, rough: float = 0.78, metal: float = 0.06, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = energy
	return m

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	return m

static func _box(parent: Node3D, nm: String, size: Vector3, pos: Vector3, mat: Material, with_col: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_col:
		var sb := StaticBody3D.new()
		sb.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		parent.add_child(sb)
	return mi

static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _spawn_glb(parent: Node3D, scene_res: PackedScene, pos: Vector3, scale_f: float, yaw: float = 0.0) -> void:
	if scene_res == null:
		return
	var inst := scene_res.instantiate() as Node3D
	inst.position = pos
	inst.scale = Vector3.ONE * scale_f
	inst.rotation.y = yaw
	parent.add_child(inst)

static func build_city_buildings(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "CityBuildings"
	parent.add_child(root)

	var shops := [
		{"wall": Color(0.92, 0.78, 0.44), "tex": "res://assets/textures/shop_yellow.png"},
		{"wall": Color(0.68, 0.84, 0.74), "tex": "res://assets/textures/shop_mint.png"},
		{"wall": Color(0.84, 0.54, 0.44), "tex": "res://assets/textures/shop_terracotta.png"},
	]
	var mat_pink_wall := _mat(Color(0.86, 0.58, 0.49), 0.82)
	var mat_roof := _mat(Color(0.56, 0.54, 0.50), 0.90)
	var mat_cream := _mat(Color(0.96, 0.90, 0.80), 0.72)

	# Lucknow City shops along +X side — plain clean plaster sides + crisp QuadMesh facade facing highway (-X)!
	for i in range(14):
		var z := 395.0 - i * 19.5
		var h := 7.6 + float((i * 7) % 5)
		var w := 11.5
		var d := 14.2
		var cx := 20.0 + w * 0.5
		var s: Dictionary = shops[i % shops.size()]
		_box(root, "LkoShopR_%d" % i, Vector3(w, h, d), Vector3(cx, h * 0.5, z), _mat(s["wall"], 0.85), true)
		_box(root, "LkoRoofR_%d" % i, Vector3(w + 0.4, 0.42, d + 0.4), Vector3(cx, h + 0.2, z), mat_roof)
		# Crisp front facade quad facing the road (-X)!
		MeshShapes.add_decal_quad(root, "LkoFacadeR_%d" % i, d - 0.8, h - 0.4, Vector3(cx - w * 0.5 - 0.04, h * 0.5, z), Vector3(-1, 0, 0), s["tex"])

	# Lucknow west side shops after terminal exit — facing road (+X)!
	for i in range(4):
		var z := 222.0 - i * 18.0
		if absf(z - 160.0) < 12.0:
			continue
		var h := 7.4 + float(i % 3) * 2.0
		var w := 11.0
		var d := 13.5
		var s: Dictionary = shops[(i + 1) % 3]
		_box(root, "LkoShopL_%d" % i, Vector3(w, h, d), Vector3(-22.5, h * 0.5, z), _mat(s["wall"], 0.85), true)
		_box(root, "LkoRoofL_%d" % i, Vector3(w + 0.4, 0.4, d + 0.4), Vector3(-22.5, h + 0.2, z), mat_roof)
		MeshShapes.add_decal_quad(root, "LkoFacadeL_%d" % i, d - 0.8, h - 0.4, Vector3(-22.5 + w * 0.5 + 0.04, h * 0.5, z), Vector3(1, 0, 0), s["tex"])

	# Jaipur Pink City heritage buildings along +X side
	for i in range(11):
		var z := -1155.0 - i * 19.0
		var h := 8.8 + float((i * 5) % 4)
		_box(root, "JprBldgR_%d" % i, Vector3(13.0, h, 15.0), Vector3(22.0, h * 0.5, z), mat_pink_wall, true)
		_box(root, "JprTrim_%d" % i, Vector3(13.6, 0.55, 15.5), Vector3(22.0, h + 0.25, z), mat_cream)
		MeshShapes.add_decal_quad(root, "JprFacadeR_%d" % i, 14.2, h - 0.6, Vector3(15.46, h * 0.5, z), Vector3(-1, 0, 0), "res://assets/textures/building_pink.png")

static func build_trees_and_lights(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "TreesAndLights"
	parent.add_child(root)

	var neem1 := load("res://assets/models/env/tree_neem_1.glb") as PackedScene if ResourceLoader.exists("res://assets/models/env/tree_neem_1.glb") else null
	var neem2 := load("res://assets/models/env/tree_neem_2.glb") as PackedScene if ResourceLoader.exists("res://assets/models/env/tree_neem_2.glb") else null
	var palm1 := load("res://assets/models/env/tree_palm_1.glb") as PackedScene if ResourceLoader.exists("res://assets/models/env/tree_palm_1.glb") else null
	var bush1 := load("res://assets/models/env/bush_1.glb") as PackedScene if ResourceLoader.exists("res://assets/models/env/bush_1.glb") else null
	var light_glb := load("res://assets/models/env/streetlight_double.glb") as PackedScene if ResourceLoader.exists("res://assets/models/env/streetlight_double.glb") else null

	# Note: Quaternius trees have internal scale=100, height ~2.48m/4.47m -> scale_f=3.2..4.2 gives lush 8..12m Indian Neem/Palm!
	# Streetlight height ~1.10m -> scale_f=6.6 gives realistic ~7.2m double highway pole!
	for z_i in range(-1300, 380, 52):
		var z := float(z_i)
		if light_glb != null:
			_spawn_glb(root, light_glb, Vector3(0.0, 0.18, z), 6.8, PI * 0.5)
		else:
			_cyl(root, 0.10, 0.14, 7.2, Vector3(0.0, 3.6, z), _mat(Color(0.38, 0.40, 0.44)), 6)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for z_i in range(-1350, 400, 24):
		var z := float(z_i)
		var is_jpr := z < -920.0
		if not (z > 140.0 and z < 400.0) and not (z < -1150.0):
			var pick_r := palm1 if (is_jpr and rng.randf() > 0.35 and palm1 != null) else (neem1 if rng.randf() > 0.5 else neem2)
			var sr := rng.randf_range(2.2, 2.8) if pick_r == palm1 else rng.randf_range(3.0, 4.1)
			_spawn_glb(root, pick_r, Vector3(16.0 + rng.randf_range(0.0, 9.0), 0.0, z), sr, rng.randf() * TAU)
			if bush1 != null and rng.randf() > 0.45:
				_spawn_glb(root, bush1, Vector3(13.8, 0.0, z + rng.randf_range(-5.0, 5.0)), rng.randf_range(1.6, 2.3), rng.randf() * TAU)

		var in_lko := z > 235.0 and z < 395.0
		var in_dhaba := z > -320.0 and z < -195.0
		var in_pump := z > -565.0 and z < -450.0
		var in_toll := z > -755.0 and z < -685.0
		var in_jpr := z < -1185.0
		var near_stop := absf(z - 160.0) < 10.0 or absf(z + 30.0) < 10.0 or absf(z + 900.0) < 10.0
		if not (in_lko or in_dhaba or in_pump or in_toll or in_jpr or near_stop):
			var pick_l := palm1 if (is_jpr and rng.randf() > 0.3 and palm1 != null) else (neem2 if rng.randf() > 0.5 else neem1)
			var sl := rng.randf_range(2.2, 2.8) if pick_l == palm1 else rng.randf_range(3.0, 4.1)
			_spawn_glb(root, pick_l, Vector3(-16.0 - rng.randf_range(0.0, 8.0), 0.0, z), sl, rng.randf() * TAU)
			if bush1 != null and rng.randf() > 0.45:
				_spawn_glb(root, bush1, Vector3(-13.8, 0.0, z + rng.randf_range(-5.0, 5.0)), rng.randf_range(1.6, 2.3), rng.randf() * TAU)

	# Roadside Pickup Shelters WITH proper steel front support columns (no floating roof!)
	var mat_shelter := _mat(Color(0.12, 0.36, 0.68), 0.48, 0.25)
	var mat_steel := _mat(Color(0.32, 0.34, 0.38), 0.40, 0.72)
	var mat_bench := _mat(Color(0.88, 0.72, 0.24), 0.62)
	for sz in [160.0, -30.0, -900.0]:
		_box(root, "BusStopRoof", Vector3(3.2, 0.22, 6.4), Vector3(-13.9, 3.05, sz), mat_shelter)
		_box(root, "BusStopBack", Vector3(0.24, 2.9, 6.2), Vector3(-15.3, 1.45, sz), _mat(Color(0.92, 0.88, 0.78)), true)
		_box(root, "BusStopBase", Vector3(3.2, 0.14, 6.4), Vector3(-13.9, 0.07, sz), _mat(Color(0.62, 0.60, 0.56)))
		_box(root, "BusStopBench", Vector3(0.65, 0.45, 4.4), Vector3(-14.5, 0.34, sz), mat_bench)
		# Front & Corner Steel Support Columns!
		for pz in [sz - 2.9, sz + 2.9]:
			_cyl(root, 0.09, 0.09, 3.0, Vector3(-12.5, 1.5, pz), mat_steel, 8)
			_cyl(root, 0.09, 0.09, 3.0, Vector3(-15.2, 1.5, pz), mat_steel, 8)

static func build_highway_gantries_and_breakers(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "HighwaySignage"
	parent.add_child(root)

	var mat_steel := _mat(Color(0.55, 0.58, 0.62), 0.4, 0.65)
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(4, 1, 1), 0.72)

	for gz in [90.0, -380.0, -820.0]:
		_cyl(root, 0.26, 0.32, 7.6, Vector3(-11.2, 3.8, gz), mat_steel, 10)
		_cyl(root, 0.26, 0.32, 7.6, Vector3(11.2, 3.8, gz), mat_steel, 10)
		_box(root, "GantryBeam", Vector3(23.0, 0.5, 0.5), Vector3(0, 7.2, gz), mat_steel)
		_box(root, "GantryBack", Vector3(11.0, 2.85, 0.18), Vector3(-5.0, 7.0, gz + 0.24), _mat(Color(0.06, 0.40, 0.24)))
		MeshShapes.add_decal_quad(root, "GantryBoard", 10.8, 2.7, Vector3(-5.0, 7.0, gz + 0.35), Vector3(0, 0, 1), "res://assets/textures/sign_highway_gantry.png")

	for bz in [185.0, -1120.0]:
		_box(root, "SpeedBreaker", Vector3(8.6, 0.045, 1.8), Vector3(-5.1, 0.028, bz), mat_kerb)

static func build_toll_plaza(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TollPlaza"
	parent.add_child(root)

	var mat_blue := _mat(Color(0.08, 0.28, 0.56), 0.42, 0.25)
	var mat_white := _mat(Color(0.95, 0.96, 0.98), 0.45)
	var mat_orange := _mat(Color(0.98, 0.46, 0.08), 0.5)

	_box(root, "TollCanopy", Vector3(24.5, 0.95, 9.0), Vector3(0, 6.2, -720.0), mat_white)
	_box(root, "TollTrim", Vector3(24.8, 0.42, 9.3), Vector3(0, 6.75, -720.0), mat_orange)
	MeshShapes.add_decal_quad(root, "TollSignF", 12.8, 3.0, Vector3(-5.0, 7.4, -715.25), Vector3(0, 0, 1), "res://assets/textures/sign_toll.png")
	MeshShapes.add_decal_quad(root, "TollSignB", 12.8, 3.0, Vector3(5.0, 7.4, -724.75), Vector3(0, 0, -1), "res://assets/textures/sign_toll.png")

	for bx in [-10.8, -1.6, 1.6, 10.8]:
		_box(root, "TollBooth", Vector3(1.5, 3.4, 3.6), Vector3(bx, 1.7, -720.0), mat_blue, true)
		_box(root, "TollCol", Vector3(0.55, 2.8, 0.55), Vector3(bx, 4.8, -720.0), mat_white)

	var barrier := Node3D.new()
	barrier.name = "BoomBarrierPivot"
	barrier.position = Vector3(-9.9, 1.15, -721.2)
	root.add_child(barrier)
	_box(barrier, "BarrierArm", Vector3(5.2, 0.14, 0.14), Vector3(2.6, 0.0, 0.0), _mat(Color(1.0, 0.18, 0.12), 0.35, 0.0, Color(1.0, 0.16, 0.08), 0.4))
	return barrier
