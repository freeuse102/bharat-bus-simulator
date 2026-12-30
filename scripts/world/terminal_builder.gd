extends RefCounted
## Upgraded distinct city terminals with Poly Haven PBR asphalt/concrete/sandstone (zero banding!)
## and crisp single-face QuadMesh signage (zero cropped "OW BUS" / "M CHAI" / "LU...").

const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")
const TextureFactory = preload("res://scripts/core/texture_factory.gd")
const ModelLib = preload("res://scripts/core/model_library.gd")

static func _mat(col: Color, rough: float = 0.72, metal: float = 0.06, emit: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	return TextureFactory.get_solid(col, rough, metal, emit, energy)

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.78) -> StandardMaterial3D:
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

static func _cyl(parent: Node3D, nm: String, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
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

static func _build_chhatri_dome(parent: Node3D, pos: Vector3, mat_sand: Material, mat_cream: Material, scale_f: float = 1.0) -> void:
	var grp := Node3D.new()
	grp.position = pos
	grp.scale = Vector3.ONE * scale_f
	parent.add_child(grp)
	_box(grp, "ChBase", Vector3(3.4, 0.35, 3.4), Vector3(0, 0.17, 0), mat_cream)
	for px in [-1.2, 1.2]:
		for pz in [-1.2, 1.2]:
			_cyl(grp, "ChPil", 0.18, 0.22, 2.2, Vector3(px, 1.4, pz), mat_cream, 8)
	_box(grp, "ChEave", Vector3(3.8, 0.28, 3.8), Vector3(0, 2.6, 0), mat_sand)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.45
	sm.height = 1.85
	sm.radial_segments = 16
	sm.rings = 8
	dome.mesh = sm
	dome.material_override = mat_cream
	dome.position = Vector3(0, 3.2, 0)
	grp.add_child(dome)
	_cyl(grp, "ChFinial", 0.06, 0.18, 0.65, Vector3(0, 4.35, 0), _mat(Color(0.92, 0.72, 0.22), 0.3, 0.7), 8)

static func build_lucknow_terminal(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "LucknowBusAdda"
	parent.add_child(root)

	# Real CC0 Poly Haven scanned PBR maps (anisotropic mipmaps + normal + roughness)
	var mat_concrete := TextureFactory.get_pbr("pbr_concrete", Vector3(6, 14, 1), 0.88, 0.0, Color(0.76, 0.74, 0.70), 1.2)
	var mat_tiles := TextureFactory.get_pbr("pbr_tiles", Vector3(7, 26, 1), 0.78, 0.0, Color(0.84, 0.80, 0.74), 1.1)
	var mat_asphalt := TextureFactory.get_pbr("pbr_asphalt", Vector3(9, 24, 1), 0.86, 0.0, Color(0.32, 0.33, 0.35), 1.2)
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(16, 1, 1), 0.72)
	var mat_cream := TextureFactory.get_pbr("pbr_plaster", Vector3(10, 2, 1), 0.84, 0.0, Color(0.95, 0.90, 0.79), 1.2)
	var mat_brick := TextureFactory.get_pbr("pbr_brick", Vector3(16, 2, 1), 0.88, 0.0, Color(0.78, 0.32, 0.26), 1.25)
	var mat_blue := TextureFactory.get_pbr("pbr_plaster", Vector3(10, 1, 1), 0.78, 0.04, Color(0.14, 0.30, 0.58), 1.0)
	var mat_red := TextureFactory.get_pbr("pbr_plaster", Vector3(10, 1, 1), 0.78, 0.02, Color(0.76, 0.20, 0.16), 1.0)
	var mat_steel := TextureFactory.get_pbr("pbr_metal_rust", Vector3(1, 3, 1), 0.58, 0.65, Color(0.56, 0.58, 0.62), 1.15)
	var mat_bench := TextureFactory.get_pbr("pbr_wood", Vector3(2, 1, 1), 0.76, 0.0, Color(0.66, 0.44, 0.24), 1.2)

	_box(root, "LucknowApron", Vector3(52, 0.03, 146), Vector3(-36.5, 0.015, 314), mat_asphalt)
	_box(root, "ExitLanePad", Vector3(12, 0.032, 34), Vector3(-13.5, 0.016, 255), mat_asphalt)
	_box(root, "EntryLanePad", Vector3(12, 0.032, 34), Vector3(-13.5, 0.016, 372), mat_asphalt)

	_box(root, "PlatformDeck", Vector3(14.0, 0.26, 98.0), Vector3(-35.2, 0.13, 315.0), mat_tiles, true)
	_box(root, "PlatformKerb", Vector3(0.45, 0.28, 98.0), Vector3(-28.1, 0.14, 315.0), mat_kerb)

	_box(root, "MainBuilding", Vector3(11.0, 7.2, 82.0), Vector3(-47.0, 3.6, 315.0), mat_cream, true)
	_box(root, "MainFasciaBlue", Vector3(11.4, 1.4, 82.6), Vector3(-47.0, 7.1, 315.0), mat_blue)
	_box(root, "MainStripeRed", Vector3(11.3, 0.7, 82.4), Vector3(-47.0, 3.8, 315.0), mat_red)
	_box(root, "MainSignBack", Vector3(0.28, 3.6, 18.6), Vector3(-41.2, 9.0, 315.0), mat_blue)
	MeshShapes.add_decal_quad(root, "LucknowMainSign", 18.0, 3.3, Vector3(-41.0, 9.0, 315.0), Vector3(1, 0, 0), "res://assets/textures/sign_lucknow_stand.png")

	_box(root, "CanopyRoof", Vector3(12.5, 0.45, 92.0), Vector3(-35.2, 5.2, 315.0), mat_concrete)
	_box(root, "CanopyTrimRed", Vector3(0.4, 0.85, 92.2), Vector3(-28.9, 5.3, 315.0), mat_red)
	for i in range(9):
		var pz := 273.0 + i * 10.5
		_cyl(root, "CanopyPil_%d" % i, 0.24, 0.28, 5.0, Vector3(-30.0, 2.7, pz), mat_steel, 10)
		if i % 2 == 0:
			_box(root, "Bench_%d" % i, Vector3(0.85, 0.48, 2.8), Vector3(-36.5, 0.50, pz), mat_bench)
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(-33.0, 4.7, pz)
			lamp.light_color = Color(1.0, 0.94, 0.80)
			lamp.light_energy = 1.6
			lamp.omni_range = 16.0
			root.add_child(lamp)

	# Exit Arch with crisp double-sided QuadMesh signs
	_box(root, "ExitGateL", Vector3(1.6, 8.8, 1.8), Vector3(-29.2, 4.4, 252.0), mat_blue, true)
	_box(root, "ExitGateR", Vector3(1.6, 8.8, 1.8), Vector3(-13.4, 4.4, 252.0), mat_blue, true)
	_box(root, "ExitGateBeam", Vector3(17.6, 3.0, 1.6), Vector3(-21.3, 7.6, 252.0), mat_red)
	MeshShapes.add_decal_quad(root, "ExitSignInside", 13.4, 2.6, Vector3(-21.3, 7.6, 252.86), Vector3(0, 0, 1), "res://assets/textures/sign_lucknow_stand.png")
	MeshShapes.add_decal_quad(root, "ExitSignOutside", 13.4, 2.6, Vector3(-21.3, 7.6, 251.14), Vector3(0, 0, -1), "res://assets/textures/sign_lucknow_stand.png")

	var mat_bay := _mat(Color(1.0, 0.82, 0.14), 0.5, 0.0, Color(1.0, 0.80, 0.12), 0.45)
	_box(root, "Bay1Front", Vector3(4.2, 0.03, 0.35), Vector3(-24.5, 0.04, 307.0), mat_bay)
	_box(root, "Bay1Back", Vector3(4.2, 0.03, 0.35), Vector3(-24.5, 0.04, 323.0), mat_bay)
	_box(root, "Bay1SideL", Vector3(0.35, 0.03, 16.0), Vector3(-26.6, 0.04, 315.0), mat_bay)
	_box(root, "Bay1SideR", Vector3(0.35, 0.03, 16.0), Vector3(-22.4, 0.04, 315.0), mat_bay)

	_box(root, "BackWall", Vector3(1.0, 2.6, 146.0), Vector3(-62.0, 1.3, 314.0), mat_brick, true)
	# Leave wide open east entry gate (x > -24.0) matching EntryLanePad so AI & player buses enter cleanly!
	_box(root, "SouthWall", Vector3(38.0, 2.6, 1.0), Vector3(-43.0, 1.3, 386.5), mat_cream, true)

	# Upgraded Chai kiosk with PBR wood/plaster + CC0 props!
	_box(root, "LkoChaiStall", Vector3(3.2, 2.8, 5.2), Vector3(-39.0, 1.66, 294.0), mat_bench, true)
	_box(root, "LkoChaiFrame", Vector3(0.22, 1.25, 4.4), Vector3(-37.3, 3.1, 294.0), mat_brick)
	MeshShapes.add_decal_quad(root, "LkoChaiSign", 4.2, 1.15, Vector3(-37.16, 3.1, 294.0), Vector3(1, 0, 0), "res://assets/textures/sign_chai_tapri.png")

	# Real CC0 Platform & Gate Props (strictly off bus driving lanes!)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-31.2, 0.26, 286.0), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-31.2, 0.26, 329.0), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/power_box.glb", Vector3(-40.8, 0.26, 338.0), 1.65, Vector3(0, 90, 0), 0.0, false)
	ModelLib.add_box_collider(root, Vector3(0.8, 1.65, 1.1), Vector3(-40.8, 1.08, 338.0))
	ModelLib.spawn_prop(root, "res://assets/models/ph/military_crate.glb", Vector3(-39.8, 0.26, 304.0), 0.85, Vector3(0, 12, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(-39.6, 0.26, 289.2), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/plastic_chair.glb", Vector3(-36.4, 0.26, 291.5), 0.82, Vector3(0, 75, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/plastic_chair.glb", Vector3(-36.4, 0.26, 296.4), 0.82, Vector3(0, 110, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/pot.glb", Vector3(-37.0, 1.25, 294.2), 0.42, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/lantern.glb", Vector3(-37.0, 1.55, 292.6), 0.42, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/sign_stop.glb", Vector3(-12.2, 0.02, 250.2), 2.8, Vector3(0, 180, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/sign_noparking.glb", Vector3(-30.2, 0.02, 250.2), 2.7, Vector3(0, 180, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/traffic_light.glb", Vector3(-12.4, 0.02, 241.0), 5.6, Vector3(0, -90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/streetlight_single.glb", Vector3(-31.8, 0.26, 263.0), 6.2, Vector3(0, 90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/streetlight_single.glb", Vector3(-31.8, 0.26, 365.0), 6.2, Vector3(0, 90, 0), 0.0, false)

static func build_jaipur_terminal(parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "JaipurPinkCityISBT"
	parent.add_child(root)

	var mat_plaza := TextureFactory.get_pbr("pbr_sandstone", Vector3(8, 16, 1), 0.84, 0.0, Color(0.88, 0.64, 0.52), 1.25)
	var mat_asphalt := TextureFactory.get_pbr("pbr_asphalt", Vector3(9, 22, 1), 0.86, 0.0, Color(0.32, 0.33, 0.35), 1.2)
	var mat_pink := TextureFactory.get_pbr("pbr_plaster", Vector3(12, 3, 1), 0.82, 0.0, Color(0.88, 0.52, 0.44), 1.2)
	var mat_maroon := TextureFactory.get_pbr("pbr_brick", Vector3(4, 2, 1), 0.85, 0.0, Color(0.62, 0.22, 0.20), 1.25)
	var mat_cream := TextureFactory.get_pbr("pbr_plaster", Vector3(8, 2, 1), 0.78, 0.0, Color(0.96, 0.90, 0.78), 1.0)
	var mat_kerb := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(14, 1, 1), 0.72)

	_box(root, "JaipurApron", Vector3(52, 0.03, 145), Vector3(-36.5, 0.015, -1267.5), mat_asphalt)
	_box(root, "JaipurEntryPad", Vector3(12, 0.032, 34), Vector3(-13.5, 0.016, -1210), mat_asphalt)
	_box(root, "JprPlatform", Vector3(15.0, 0.28, 96.0), Vector3(-35.6, 0.14, -1265.0), mat_plaza, true)
	_box(root, "JprKerb", Vector3(0.45, 0.30, 96.0), Vector3(-28.1, 0.15, -1265.0), mat_kerb)

	_box(root, "JprBuilding", Vector3(12.0, 8.6, 86.0), Vector3(-48.0, 4.3, -1265.0), mat_pink, true)
	_box(root, "JprTrimTop", Vector3(12.5, 0.75, 86.6), Vector3(-48.0, 8.6, -1265.0), mat_cream)
	_box(root, "JprTrimMid", Vector3(12.3, 0.45, 86.4), Vector3(-48.0, 4.4, -1265.0), mat_cream)
	for ai in range(7):
		var az := -1300.0 + ai * 11.6
		_box(root, "JprArchRecess_%d" % ai, Vector3(0.4, 3.6, 5.4), Vector3(-41.9, 2.2, az), mat_maroon)
		_box(root, "JprArchTrim_%d" % ai, Vector3(0.55, 0.35, 6.2), Vector3(-41.8, 4.0, az), mat_cream)
	_build_chhatri_dome(root, Vector3(-47.5, 8.95, -1296.0), mat_maroon, mat_cream, 1.35)
	_build_chhatri_dome(root, Vector3(-47.5, 8.95, -1265.0), mat_maroon, mat_cream, 1.65)
	_build_chhatri_dome(root, Vector3(-47.5, 8.95, -1234.0), mat_maroon, mat_cream, 1.35)
	_box(root, "JprSignBack", Vector3(0.32, 3.6, 19.6), Vector3(-41.5, 7.6, -1265.0), mat_maroon)
	MeshShapes.add_decal_quad(root, "JprMainSign", 19.0, 3.4, Vector3(-41.3, 7.6, -1265.0), Vector3(1, 0, 0), "res://assets/textures/sign_jaipur_stand.png")

	_box(root, "JprCanopy", Vector3(12.2, 0.50, 90.0), Vector3(-35.2, 5.4, -1265.0), mat_pink)
	_box(root, "JprCanopyBorder", Vector3(0.45, 0.85, 90.4), Vector3(-29.0, 5.5, -1265.0), mat_cream)
	for i in range(9):
		var pz := -1305.0 + i * 10.0
		_cyl(root, "JprPil_%d" % i, 0.28, 0.34, 5.1, Vector3(-30.0, 2.75, pz), mat_cream, 10)
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(-33.5, 4.9, pz)
		lamp.light_color = Color(1.0, 0.88, 0.68)
		lamp.light_energy = 1.9
		lamp.omni_range = 17.0
		root.add_child(lamp)

	_box(root, "JprGateL", Vector3(2.2, 9.2, 2.4), Vector3(-29.2, 4.6, -1206.0), mat_pink, true)
	_box(root, "JprGateR", Vector3(2.2, 9.2, 2.4), Vector3(-13.4, 4.6, -1206.0), mat_pink, true)
	_box(root, "JprGateBeam", Vector3(18.4, 3.0, 2.2), Vector3(-21.3, 8.2, -1206.0), mat_pink)
	_box(root, "JprGateTrim", Vector3(18.8, 0.45, 2.4), Vector3(-21.3, 9.7, -1206.0), mat_cream)
	MeshShapes.add_decal_quad(root, "JprGateSignFront", 13.8, 2.7, Vector3(-21.3, 8.1, -1204.86), Vector3(0, 0, 1), "res://assets/textures/sign_jaipur_stand.png")
	MeshShapes.add_decal_quad(root, "JprGateSignBack", 13.8, 2.7, Vector3(-21.3, 8.1, -1207.14), Vector3(0, 0, -1), "res://assets/textures/sign_jaipur_stand.png")
	_build_chhatri_dome(root, Vector3(-29.2, 9.2, -1206.0), mat_maroon, mat_cream, 0.72)
	_build_chhatri_dome(root, Vector3(-13.4, 9.2, -1206.0), mat_maroon, mat_cream, 0.72)

	var mat_arr := _mat(Color(0.18, 0.96, 0.56), 0.4, 0.0, Color(0.18, 0.96, 0.56), 0.95)
	_box(root, "ArrBayFront", Vector3(4.5, 0.04, 0.45), Vector3(-24.5, 0.045, -1273.5), mat_arr)
	_box(root, "ArrBayBack", Vector3(4.5, 0.04, 0.45), Vector3(-24.5, 0.045, -1256.5), mat_arr)
	_box(root, "ArrBayL", Vector3(0.45, 0.04, 17.0), Vector3(-26.8, 0.045, -1265.0), mat_arr)
	_box(root, "ArrBayR", Vector3(0.45, 0.04, 17.0), Vector3(-22.2, 0.045, -1265.0), mat_arr)
	_box(root, "NorthWall", Vector3(50.0, 3.0, 1.2), Vector3(-37.0, 1.5, -1340.0), mat_pink, true)

	# Real CC0 Platform & Gate Props (strictly off bus driving lanes!)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-31.4, 0.28, -1250.0), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/props/trashcan.glb", Vector3(-31.4, 0.28, -1282.0), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/power_box.glb", Vector3(-40.8, 0.28, -1246.0), 1.65, Vector3(0, 90, 0), 0.0, false)
	ModelLib.add_box_collider(root, Vector3(0.8, 1.65, 1.1), Vector3(-40.8, 1.1, -1246.0))
	ModelLib.spawn_prop(root, "res://assets/models/ph/military_crate.glb", Vector3(-40.0, 0.28, -1290.0), 0.85, Vector3(0, -18, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/barrel.glb", Vector3(-39.6, 0.28, -1292.0), 0.95, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/ph/lantern.glb", Vector3(-31.2, 0.28, -1265.0), 0.55, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/sign_noparking.glb", Vector3(-30.5, 0.02, -1202.0), 2.7, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/sign_stop.glb", Vector3(-12.0, 0.02, -1202.0), 2.8, Vector3.ZERO, 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/streetlight_single.glb", Vector3(-32.0, 0.28, -1220.0), 6.2, Vector3(0, 90, 0), 0.0, false)
	ModelLib.spawn_prop(root, "res://assets/models/env/streetlight_single.glb", Vector3(-32.0, 0.28, -1312.0), 6.2, Vector3(0, 90, 0), 0.0, false)

