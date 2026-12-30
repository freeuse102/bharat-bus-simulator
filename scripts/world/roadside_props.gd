extends RefCounted
## Roadside Indian props: shops, Pink City buildings, neem/palm trees, streetlights, electric poles, gantries, speed breakers, NHAI Toll Plaza.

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

static func build_tree(parent: Node3D, pos: Vector3, is_palm: bool, scale_f: float, mat_trunk: Material, mat_leaf: Material) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.scale = Vector3.ONE * scale_f
	parent.add_child(grp)
	if is_palm:
		_cyl(grp, 0.22, 0.34, 7.6, Vector3(0, 3.8, 0), mat_trunk, 8)
		for a in range(6):
			var ang := a * TAU / 6.0
			var frond := _box(grp, "Frond", Vector3(3.4, 0.16, 0.72), Vector3(cos(ang) * 1.4, 7.5, sin(ang) * 1.4), mat_leaf)
			frond.rotation = Vector3(0, -ang, -0.32)
	else:
		_cyl(grp, 0.24, 0.38, 3.4, Vector3(0, 1.7, 0), mat_trunk, 8)
		var sm := SphereMesh.new()
		sm.radius = 2.4
		sm.height = 3.6
		sm.radial_segments = 10
		sm.rings = 6
		var canopy := MeshInstance3D.new()
		canopy.mesh = sm
		canopy.material_override = mat_leaf
		canopy.position = Vector3(0, 4.6, 0)
		grp.add_child(canopy)

static func build_city_buildings(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "CityBuildings"
	parent.add_child(root)

	var mats_shop := [
		_mat_tex("res://assets/textures/shop_yellow.png", Vector3.ONE, 0.75),
		_mat_tex("res://assets/textures/shop_mint.png", Vector3.ONE, 0.75),
		_mat_tex("res://assets/textures/shop_terracotta.png", Vector3.ONE, 0.75),
	]
	var mat_pink := _mat_tex("res://assets/textures/building_pink.png", Vector3.ONE, 0.78)
	var mat_roof := _mat(Color(0.58, 0.56, 0.52), 0.90)

	# Lucknow City buildings along +X side & outskirts (-X near z=150..235)
	for i in range(14):
		var z := 395.0 - i * 19.5
		var h := 7.5 + float((i * 7) % 6)
		var w := 11.0 + float((i * 3) % 5)
		var m: Material = mats_shop[i % mats_shop.size()]
		_box(root, "LkoShopR_%d" % i, Vector3(w, h, 14.5), Vector3(19.5 + w * 0.5, h * 0.5, z), m, true)
		_box(root, "LkoRoofR_%d" % i, Vector3(w + 0.4, 0.4, 14.9), Vector3(19.5 + w * 0.5, h + 0.2, z), mat_roof)

	# Lucknow west side shops after exiting terminal
	for i in range(4):
		var z := 222.0 - i * 18.0
		if absf(z - 160.0) < 12.0:
			continue
		var h := 7.0 + float(i % 3) * 2.2
		_box(root, "LkoShopL_%d" % i, Vector3(11.0, h, 13.5), Vector3(-22.5, h * 0.5, z), mats_shop[(i + 1) % 3], true)

	# Jaipur Pink City heritage buildings along +X side (-1150 to -1355)
	for i in range(11):
		var z := -1155.0 - i * 19.0
		var h := 8.5 + float((i * 5) % 5)
		_box(root, "JprBldgR_%d" % i, Vector3(13.0, h, 15.0), Vector3(22.0, h * 0.5, z), mat_pink, true)
		_box(root, "JprTrim_%d" % i, Vector3(13.6, 0.55, 15.5), Vector3(22.0, h + 0.25, z), _mat(Color(0.96, 0.90, 0.80)))

static func build_trees_and_lights(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "TreesAndLights"
	parent.add_child(root)

	var mat_trunk := _mat(Color(0.36, 0.24, 0.14), 0.92)
	var mat_neem := _mat(Color(0.20, 0.40, 0.14), 0.88)
	var mat_palm := _mat(Color(0.28, 0.48, 0.18), 0.86)
	var mat_pole := _mat(Color(0.38, 0.40, 0.44), 0.55, 0.5)
	var mat_lamp := _mat(Color(1.0, 0.94, 0.72), 0.2, 0.0, Color(1.0, 0.92, 0.65), 2.0)

	# Highway central median street lights every 48 m
	for z_i in range(-1300, 380, 48):
		var z := float(z_i)
		_cyl(root, 0.10, 0.14, 7.2, Vector3(0.0, 3.6, z), mat_pole, 6)
		_box(root, "Arm", Vector3(3.2, 0.14, 0.14), Vector3(0.0, 7.1, z), mat_pole)
		_box(root, "BulbL", Vector3(0.55, 0.12, 0.28), Vector3(-1.45, 7.0, z), mat_lamp)
		_box(root, "BulbR", Vector3(0.55, 0.12, 0.28), Vector3(1.45, 7.0, z), mat_lamp)

	# Trees along both sides (carefully skipping terminal/dhaba/pump/toll yards!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for z_i in range(-1350, 400, 22):
		var z := float(z_i)
		var is_jpr := z < -920.0
		# Right side (+X)
		if not (z > 140.0 and z < 400.0) and not (z < -1150.0):
			build_tree(root, Vector3(15.5 + rng.randf_range(0.0, 8.0), 0.0, z), is_jpr and rng.randf() > 0.35, rng.randf_range(0.85, 1.25), mat_trunk, mat_palm if is_jpr else mat_neem)
		# Left side (-X) — skip yards
		var in_lko := z > 235.0 and z < 395.0
		var in_dhaba := z > -320.0 and z < -195.0
		var in_pump := z > -565.0 and z < -450.0
		var in_toll := z > -755.0 and z < -685.0
		var in_jpr := z < -1185.0
		var near_stop := absf(z - 160.0) < 10.0 or absf(z + 30.0) < 10.0 or absf(z + 900.0) < 10.0
		if not (in_lko or in_dhaba or in_pump or in_toll or in_jpr or near_stop):
			build_tree(root, Vector3(-15.5 - rng.randf_range(0.0, 7.0), 0.0, z), is_jpr and rng.randf() > 0.3, rng.randf_range(0.85, 1.25), mat_trunk, mat_palm if is_jpr else mat_neem)

	# Roadside Pickup Shelters (at z=+160, -30, -900)
	var mat_shelter := _mat(Color(0.14, 0.38, 0.68), 0.6)
	var mat_bench := _mat(Color(0.88, 0.72, 0.24), 0.6)
	for sz in [160.0, -30.0, -900.0]:
		_box(root, "BusStopRoof", Vector3(3.0, 0.22, 6.0), Vector3(-13.8, 3.0, sz), mat_shelter)
		_box(root, "BusStopBack", Vector3(0.24, 2.8, 6.0), Vector3(-15.2, 1.5, sz), _mat(Color(0.92, 0.88, 0.78)), true)
		_box(root, "BusStopBench", Vector3(0.65, 0.45, 4.4), Vector3(-14.4, 0.26, sz), mat_bench)

static func build_highway_gantries_and_breakers(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "HighwaySignage"
	parent.add_child(root)

	var mat_steel := _mat(Color(0.55, 0.58, 0.62), 0.4, 0.65)
	var mat_gantry := _mat_tex("res://assets/textures/sign_highway_gantry.png", Vector3.ONE, 0.4)
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(4, 1, 1), 0.72)

	# Overhead Highway Gantry Signs
	for gz in [90.0, -380.0, -820.0]:
		_cyl(root, 0.26, 0.32, 7.6, Vector3(-11.2, 3.8, gz), mat_steel, 10)
		_cyl(root, 0.26, 0.32, 7.6, Vector3(11.2, 3.8, gz), mat_steel, 10)
		_box(root, "GantryBeam", Vector3(23.0, 0.5, 0.5), Vector3(0, 7.2, gz), mat_steel)
		_box(root, "GantryBoard", Vector3(10.8, 2.7, 0.22), Vector3(-5.0, 7.0, gz + 0.28), mat_gantry)

	# Yellow-black visual speed breaker stripes (low gentle bump so physics doesn't snag!)
	for bz in [185.0, -1120.0]:
		_box(root, "SpeedBreaker", Vector3(8.6, 0.045, 1.8), Vector3(-5.1, 0.028, bz), mat_kerb)

static func build_toll_plaza(parent: Node3D) -> Node3D:
	## NHAI Highway Toll Plaza at z = -720 with raising boom barrier on outbound bus lane!
	var root := Node3D.new()
	root.name = "TollPlaza"
	parent.add_child(root)

	var mat_blue := _mat(Color(0.08, 0.28, 0.56), 0.42, 0.25)
	var mat_white := _mat(Color(0.95, 0.96, 0.98), 0.45)
	var mat_orange := _mat(Color(0.98, 0.46, 0.08), 0.5)
	var mat_sign := _mat_tex("res://assets/textures/sign_toll.png", Vector3.ONE, 0.4)

	# Overhead canopy spanning entire 4-lane highway
	_box(root, "TollCanopy", Vector3(24.5, 0.95, 9.0), Vector3(0, 6.2, -720.0), mat_white)
	_box(root, "TollTrim", Vector3(24.8, 0.42, 9.3), Vector3(0, 6.75, -720.0), mat_orange)
	_box(root, "TollSignF", Vector3(12.8, 3.0, 0.25), Vector3(-5.0, 7.4, -715.3), mat_sign)
	_box(root, "TollSignB", Vector3(12.8, 3.0, 0.25), Vector3(5.0, 7.4, -724.7), mat_sign)

	# Toll booths (leaving wide 4.8m clear bus lane centered at x = -6.8!)
	for bx in [-10.8, -1.6, 1.6, 10.8]:
		_box(root, "TollBooth", Vector3(1.5, 3.4, 3.6), Vector3(bx, 1.7, -720.0), mat_blue, true)
		_box(root, "TollCol", Vector3(0.55, 2.8, 0.55), Vector3(bx, 4.8, -720.0), mat_white)

	# Animated Boom Barrier Pivot (outbound bus lane x = -6.8)
	var barrier := Node3D.new()
	barrier.name = "BoomBarrierPivot"
	barrier.position = Vector3(-9.9, 1.15, -721.2)
	root.add_child(barrier)
	_box(barrier, "BarrierArm", Vector3(5.2, 0.14, 0.14), Vector3(2.6, 0.0, 0.0), _mat(Color(1.0, 0.18, 0.12), 0.35, 0.0, Color(1.0, 0.16, 0.08), 0.4))
	return barrier
