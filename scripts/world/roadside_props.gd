extends RefCounted
## Upgraded Indian roadside props: REAL CC0 Quaternius Neem/Palm trees, Bushes & Double Streetlights,
## steel columns on bus stop shelters, clean plastered shop buildings with crisp QuadMesh front decals (ZERO stretching!),
## gantries, speed breakers, and NHAI Toll Plaza.

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")
const TextureFactory = preload("res://scripts/core/texture_factory.gd")
const ModelLib = preload("res://scripts/core/model_library.gd")

static func _mat(col: Color, rough: float = 0.78, metal: float = 0.06, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	return TextureFactory.get_solid(col, rough, metal, emit, energy)

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
		ModelLib.add_box_collider(parent, size, pos)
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

static func build_city_buildings(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "CityBuildings"
	parent.add_child(root)

	var shops := [
		{"wall": TextureFactory.get_pbr("pbr_plaster", Vector3(3, 2, 1), 0.85, 0.0, Color(0.95, 0.82, 0.48), 1.15), "tex": "res://assets/textures/shop_yellow.png"},
		{"wall": TextureFactory.get_pbr("pbr_plaster", Vector3(3, 2, 1), 0.85, 0.0, Color(0.72, 0.86, 0.77), 1.15), "tex": "res://assets/textures/shop_mint.png"},
		{"wall": TextureFactory.get_pbr("pbr_brick", Vector3(4, 2, 1), 0.88, 0.0, Color(0.88, 0.58, 0.48), 1.25), "tex": "res://assets/textures/shop_terracotta.png"},
	]
	var mat_pink_wall := TextureFactory.get_pbr("pbr_plaster", Vector3(4, 2, 1), 0.84, 0.0, Color(0.88, 0.58, 0.50), 1.2)
	var mat_roof := TextureFactory.get_pbr("pbr_concrete", Vector3(3, 3, 1), 0.90, 0.0, Color(0.62, 0.60, 0.56), 1.15)
	var mat_cream := TextureFactory.get_pbr("pbr_sandstone", Vector3(4, 1, 1), 0.78, 0.0, Color(0.96, 0.90, 0.80), 1.0)

	# Lucknow City shops along +X side — PBR plaster/brick sides + crisp QuadMesh facade facing road (-X)
	for i in range(14):
		var z := 395.0 - i * 19.5
		var h := 7.6 + float((i * 7) % 5)
		var w := 11.5
		var d := 14.2
		var cx := 20.0 + w * 0.5
		var s: Dictionary = shops[i % shops.size()]
		_box(root, "LkoShopR_%d" % i, Vector3(w, h, d), Vector3(cx, h * 0.5, z), s["wall"], true)
		_box(root, "LkoRoofR_%d" % i, Vector3(w + 0.4, 0.42, d + 0.4), Vector3(cx, h + 0.2, z), mat_roof)
		MeshShapes.add_decal_quad(root, "LkoFacadeR_%d" % i, d - 0.8, h - 0.4, Vector3(cx - w * 0.5 - 0.04, h * 0.5, z), Vector3(-1, 0, 0), s["tex"])
		if i % 3 == 0:
			ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(17.6, 0.0, z + 5.8), 0.92, Vector3.ZERO, 0.0, false)
		if i % 4 == 1:
			ModelLib.spawn_prop(root, "res://assets/models/ph/power_box.glb", Vector3(18.0, 0.0, z - 6.0), 1.55, Vector3(0, -90, 0), 0.0, false)

	# Lucknow west side shops after terminal exit — facing road (+X)
	for i in range(4):
		var z := 222.0 - i * 18.0
		if absf(z - 160.0) < 12.0:
			continue
		var h := 7.4 + float(i % 3) * 2.0
		var w := 11.0
		var d := 13.5
		var s: Dictionary = shops[(i + 1) % 3]
		_box(root, "LkoShopL_%d" % i, Vector3(w, h, d), Vector3(-22.5, h * 0.5, z), s["wall"], true)
		_box(root, "LkoRoofL_%d" % i, Vector3(w + 0.4, 0.4, d + 0.4), Vector3(-22.5, h + 0.2, z), mat_roof)
		MeshShapes.add_decal_quad(root, "LkoFacadeL_%d" % i, d - 0.8, h - 0.4, Vector3(-22.5 + w * 0.5 + 0.04, h * 0.5, z), Vector3(1, 0, 0), s["tex"])

	# Jaipur Pink City heritage buildings along +X side
	for i in range(11):
		var z := -1155.0 - i * 19.0
		var h := 8.8 + float((i * 5) % 4)
		_box(root, "JprBldgR_%d" % i, Vector3(13.0, h, 15.0), Vector3(22.0, h * 0.5, z), mat_pink_wall, true)
		_box(root, "JprTrim_%d" % i, Vector3(13.6, 0.55, 15.5), Vector3(22.0, h + 0.25, z), mat_cream)
		MeshShapes.add_decal_quad(root, "JprFacadeR_%d" % i, 14.2, h - 0.6, Vector3(15.46, h * 0.5, z), Vector3(-1, 0, 0), "res://assets/textures/building_pink.png")
		if i % 3 == 0:
			ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(14.5, 0.0, z + 6.5), 0.92, Vector3.ZERO, 0.0, false)

static func build_trees_and_lights(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "TreesAndLights"
	parent.add_child(root)

	var neem1 := "res://assets/models/env/tree_neem_1.glb"
	var neem2 := "res://assets/models/env/tree_neem_2.glb"
	var palm1 := "res://assets/models/env/tree_palm_1.glb"
	var bush1 := "res://assets/models/env/bush_1.glb"
	var light_glb := "res://assets/models/env/streetlight_double.glb"
	var has_light_glb := ResourceLoader.exists(light_glb)

	for z_i in range(-1300, 380, 52):
		var z := float(z_i)
		if has_light_glb:
			ModelLib.spawn_prop(root, light_glb, Vector3(0.0, 0.18, z), 7.2, Vector3(0, 90, 0), 0.0, false, true, true)
		else:
			_cyl(root, 0.10, 0.14, 7.2, Vector3(0.0, 3.6, z), _mat(Color(0.38, 0.40, 0.44)), 6)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for z_i in range(-1350, 400, 24):
		var z := float(z_i)
		var is_jpr := z < -920.0
		if not (z > 140.0 and z < 400.0) and not (z < -1150.0):
			var pick_r := palm1 if (is_jpr and rng.randf() > 0.35) else (neem1 if rng.randf() > 0.5 else neem2)
			var hr := rng.randf_range(9.5, 12.2) if pick_r == palm1 else rng.randf_range(7.8, 11.2)
			ModelLib.spawn_prop(root, pick_r, Vector3(16.0 + rng.randf_range(0.0, 9.0), 0.0, z), hr, Vector3(0, rng.randf() * 360.0, 0), 0.0, false)
			if rng.randf() > 0.45:
				ModelLib.spawn_prop(root, bush1, Vector3(13.8, 0.0, z + rng.randf_range(-5.0, 5.0)), rng.randf_range(1.2, 1.8), Vector3(0, rng.randf() * 360.0, 0), 0.0, false)

		var in_lko := z > 235.0 and z < 395.0
		var in_dhaba := z > -320.0 and z < -195.0
		var in_pump := z > -565.0 and z < -450.0
		var in_toll := z > -755.0 and z < -685.0
		var in_jpr := z < -1185.0
		var near_stop := absf(z - 160.0) < 10.0 or absf(z + 30.0) < 10.0 or absf(z + 900.0) < 10.0
		if not (in_lko or in_dhaba or in_pump or in_toll or in_jpr or near_stop):
			var pick_l := palm1 if (is_jpr and rng.randf() > 0.3) else (neem2 if rng.randf() > 0.5 else neem1)
			var hl := rng.randf_range(9.5, 12.2) if pick_l == palm1 else rng.randf_range(7.8, 11.2)
			ModelLib.spawn_prop(root, pick_l, Vector3(-16.0 - rng.randf_range(0.0, 8.0), 0.0, z), hl, Vector3(0, rng.randf() * 360.0, 0), 0.0, false)
			if rng.randf() > 0.45:
				ModelLib.spawn_prop(root, bush1, Vector3(-13.8, 0.0, z + rng.randf_range(-5.0, 5.0)), rng.randf_range(1.2, 1.8), Vector3(0, rng.randf() * 360.0, 0), 0.0, false)

	# Roadside Pickup Shelters with PBR concrete/plaster/metal_rust + CC0 props
	var mat_shelter := TextureFactory.get_pbr("pbr_metal_rust", Vector3(2, 3, 1), 0.55, 0.45, Color(0.18, 0.46, 0.80), 1.1)
	var mat_steel := TextureFactory.get_pbr("pbr_metal_rust", Vector3(1, 3, 1), 0.48, 0.72, Color(0.55, 0.58, 0.62), 1.1)
	var mat_bench := TextureFactory.get_pbr("pbr_wood", Vector3(2, 1, 1), 0.72, 0.0, Color(0.92, 0.76, 0.30), 1.15)
	var mat_back := TextureFactory.get_pbr("pbr_plaster", Vector3(3, 1, 1), 0.84, 0.0, Color(0.93, 0.89, 0.79), 1.15)
	var mat_base := TextureFactory.get_pbr("pbr_concrete", Vector3(2, 3, 1), 0.88, 0.0, Color(0.72, 0.70, 0.66), 1.2)
	for sz in [160.0, -30.0, -900.0]:
		_box(root, "BusStopRoof", Vector3(3.2, 0.22, 6.4), Vector3(-13.9, 3.05, sz), mat_shelter)
		_box(root, "BusStopBack", Vector3(0.24, 2.9, 6.2), Vector3(-15.3, 1.45, sz), mat_back, true)
		_box(root, "BusStopBase", Vector3(3.2, 0.14, 6.4), Vector3(-13.9, 0.07, sz), mat_base)
		_box(root, "BusStopBench", Vector3(0.65, 0.45, 4.4), Vector3(-14.5, 0.34, sz), mat_bench)
		for pz in [sz - 2.9, sz + 2.9]:
			_cyl(root, 0.09, 0.09, 3.0, Vector3(-12.5, 1.5, pz), mat_steel, 8)
			_cyl(root, 0.09, 0.09, 3.0, Vector3(-15.2, 1.5, pz), mat_steel, 8)
		ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-13.6, 0.14, sz + 3.8), 0.90, Vector3.ZERO, 0.0, false)
		ModelLib.spawn_prop(root, "res://assets/models/env/sign_stop.glb", Vector3(-12.2, 0.0, sz + 4.8), 2.6, Vector3.ZERO, 0.0, false)
		ModelLib.spawn_prop(root, "res://assets/models/env/streetlight_single.glb", Vector3(-14.8, 0.0, sz - 4.4), 6.0, Vector3(0, 90, 0), 0.0, false)

static func build_highway_gantries_and_breakers(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "HighwaySignage"
	parent.add_child(root)

	var mat_steel := TextureFactory.get_pbr("pbr_metal_rust", Vector3(1, 4, 1), 0.46, 0.68, Color(0.66, 0.69, 0.72), 1.1)
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(4, 1, 1), 0.72)

	for gz in [90.0, -380.0, -820.0]:
		_cyl(root, 0.26, 0.32, 7.6, Vector3(-11.2, 3.8, gz), mat_steel, 10)
		_cyl(root, 0.26, 0.32, 7.6, Vector3(11.2, 3.8, gz), mat_steel, 10)
		_box(root, "GantryBeam", Vector3(23.0, 0.5, 0.5), Vector3(0, 7.2, gz), mat_steel)
		_box(root, "GantryBack", Vector3(11.0, 2.85, 0.18), Vector3(-5.0, 7.0, gz + 0.24), _mat(Color(0.06, 0.40, 0.24)))
		MeshShapes.add_decal_quad(root, "GantryBoard", 10.8, 2.7, Vector3(-5.0, 7.0, gz + 0.35), Vector3(0, 0, 1), "res://assets/textures/sign_highway_gantry.png")

	for bz in [185.0, -1120.0]:
		_box(root, "SpeedBreaker", Vector3(8.6, 0.045, 1.8), Vector3(-5.1, 0.028, bz), mat_kerb)
		ModelLib.spawn_prop(root, "res://assets/models/env/sign_noparking.glb", Vector3(-11.4, 0.0, bz), 2.5, Vector3.ZERO, 0.0, false)

static func build_toll_plaza(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "TollPlaza"
	parent.add_child(root)

	var mat_blue := TextureFactory.get_pbr("pbr_metal_rust", Vector3(2, 2, 1), 0.48, 0.35, Color(0.14, 0.36, 0.68), 1.05)
	var mat_white := TextureFactory.get_pbr("pbr_concrete", Vector3(6, 2, 1), 0.62, 0.0, Color(0.95, 0.96, 0.98), 0.9)
	var mat_orange := _mat(Color(0.98, 0.46, 0.08), 0.5)

	_box(root, "TollCanopy", Vector3(24.5, 0.95, 9.0), Vector3(0, 6.2, -720.0), mat_white)
	_box(root, "TollTrim", Vector3(24.8, 0.42, 9.3), Vector3(0, 6.75, -720.0), mat_orange)
	MeshShapes.add_decal_quad(root, "TollSignF", 12.8, 3.0, Vector3(-5.0, 7.4, -715.25), Vector3(0, 0, 1), "res://assets/textures/sign_toll.png")
	MeshShapes.add_decal_quad(root, "TollSignB", 12.8, 3.0, Vector3(5.0, 7.4, -724.75), Vector3(0, 0, -1), "res://assets/textures/sign_toll.png")

	for bx in [-10.8, -1.6, 1.6, 10.8]:
		_box(root, "TollBooth", Vector3(1.5, 3.4, 3.6), Vector3(bx, 1.7, -720.0), mat_blue, true)
		_box(root, "TollCol", Vector3(0.55, 2.8, 0.55), Vector3(bx, 4.8, -720.0), mat_white)

	# Toll plaza safety props & lights (strictly outside vehicle lanes!)
	ModelLib.spawn_prop(root, "res://assets/models/env/traffic_light.glb", Vector3(-11.4, 0.0, -714.0), 5.2, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/traffic_light.glb", Vector3(11.4, 0.0, -726.0), 5.2, Vector3(0, 180, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(-11.0, 0.0, -716.0), 0.92, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(11.0, 0.0, -724.0), 0.92, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/power_box.glb", Vector3(-13.4, 0.0, -720.0), 1.55, Vector3(0, 90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/military_crate.glb", Vector3(-13.6, 0.0, -722.4), 0.85, Vector3(0, 15, 0), 0.0, false)

	var barrier := Node3D.new()
	barrier.name = "BoomBarrierPivot"
	barrier.position = Vector3(-9.9, 1.15, -721.2)
	root.add_child(barrier)
	_box(barrier, "BarrierArm", Vector3(5.2, 0.14, 0.14), Vector3(2.6, 0.0, 0.0), _mat(Color(1.0, 0.18, 0.12), 0.35, 0.0, Color(1.0, 0.16, 0.08), 0.4))
	return barrier

