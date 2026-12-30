extends RefCounted
## Upgraded WorldBuilder with real wet-road shader (puddle reflections + rain ripples),
## multi-octave vertex-displaced rocky hills, and hooks for the live 3-mode HDRI AtmosphereManager!

const TerminalBuilder = preload("res://scripts/world/terminal_builder.gd")
const StopsBuilder = preload("res://scripts/world/stops_builder.gd")
const RoadsideProps = preload("res://scripts/world/roadside_props.gd")
const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static func _make_wet_road_mat(uv_sc: Vector2, albedo_p: String, normal_p: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	if ResourceLoader.exists("res://shaders/wet_highway.gdshader"):
		sm.shader = load("res://shaders/wet_highway.gdshader")
	if ResourceLoader.exists(albedo_p):
		sm.set_shader_parameter("albedo_tex", load(albedo_p))
	if ResourceLoader.exists(normal_p):
		sm.set_shader_parameter("normal_tex", load(normal_p))
	sm.set_shader_parameter("uv_scale", uv_sc)
	sm.set_shader_parameter("wetness", 1.0)
	return sm

static func build_world(parent: Node3D) -> Dictionary:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var we := WorldEnvironment.new()
	we.name = "WorldEnv"
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-34.0, 35.0, 0.0)
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 145.0
	parent.add_child(sun)

	# Zero-seam continuous physics ground slab
	var ground_body := StaticBody3D.new()
	ground_body.name = "GroundPhysics"
	ground_body.add_to_group("ground")
	var g_col := CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(520.0, 2.0, 2200.0)
	g_col.shape = g_box
	g_col.position = Vector3(0.0, -1.0, -480.0)
	ground_body.add_child(g_col)
	parent.add_child(ground_body)

	# Poly Haven PBR Farmland grass
	var grass_mi := MeshInstance3D.new()
	grass_mi.name = "TerrainGrass"
	var g_mesh := BoxMesh.new()
	g_mesh.size = Vector3(520.0, 0.1, 2200.0)
	grass_mi.mesh = g_mesh
	grass_mi.material_override = MeshShapes.make_pbr_mat("pbr_grass", Vector3(48, 185, 1), Color(0.36, 0.44, 0.22), Color(0.76, 0.86, 0.62))
	grass_mi.position = Vector3(0.0, -0.05, -480.0)
	parent.add_child(grass_mi)

	# Wet glossy shader on 4-lane NH-27 highway carriageways!
	var wet_road_mat := _make_wet_road_mat(Vector2(1.0, 145.0), "res://assets/textures/highway_lanes.png", "res://assets/textures/pbr/pbr_asphalt_nor.jpg")
	var shoulder_mat := MeshShapes.make_pbr_mat("pbr_dirt", Vector3(1, 190, 1), Color(0.54, 0.44, 0.34), Color(0.84, 0.78, 0.70))
	var kerb_mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/kerb_yellow_black.png"):
		kerb_mat.albedo_texture = load("res://assets/textures/kerb_yellow_black.png")
	kerb_mat.uv1_scale = Vector3(1, 220, 1)
	kerb_mat.roughness = 0.68

	for info in [["HighwayNorthbound", -5.1], ["HighwaySouthbound", 5.1]]:
		var road := MeshInstance3D.new()
		road.name = info[0]
		var bm := BoxMesh.new()
		bm.size = Vector3(8.8, 0.02, 1950.0)
		road.mesh = bm
		road.material_override = wet_road_mat
		road.position = Vector3(info[1], 0.01, -480.0)
		parent.add_child(road)

	for sx in [-11.0, 11.0]:
		var sh := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(3.2, 0.018, 1950.0)
		sh.mesh = sm
		sh.material_override = shoulder_mat
		sh.position = Vector3(sx, 0.008, -480.0)
		parent.add_child(sh)

	var med := MeshInstance3D.new()
	med.name = "MedianDivider"
	var mm := BoxMesh.new()
	mm.size = Vector3(1.4, 0.22, 1950.0)
	med.mesh = mm
	med.material_override = kerb_mat
	med.position = Vector3(0.0, 0.11, -480.0)
	parent.add_child(med)

	# DISPLACEMENT-STYLE ROCKY ARAVALLI HILLS (no smooth cartoon spheres!)
	var hill_specs := [
		[Vector3(-125, 0, -1380), 92.0, 48.0, 1],
		[Vector3(-35, 0, -1480), 110.0, 62.0, 2],
		[Vector3(90, 0, -1410), 98.0, 52.0, 3],
		[Vector3(145, 0, -1080), 86.0, 38.0, 4],
		[Vector3(-135, 0, -940), 84.0, 34.0, 5],
		[Vector3(138, 0, -610), 78.0, 30.0, 6],
		[Vector3(-138, 0, -400), 72.0, 28.0, 7],
	]
	for hs in hill_specs:
		var hill := MeshShapes.make_displaced_hill(hs[1], hs[2], hs[3])
		hill.position = hs[0]
		parent.add_child(hill)

	TerminalBuilder.build_lucknow_terminal(parent)
	TerminalBuilder.build_jaipur_terminal(parent)
	var dhaba_info := StopsBuilder.build_dhaba(parent)
	var pump_info := StopsBuilder.build_petrol_pump(parent)
	RoadsideProps.build_city_buildings(parent)
	RoadsideProps.build_trees_and_lights(parent)
	RoadsideProps.build_highway_gantries_and_breakers(parent)
	var toll_barrier := RoadsideProps.build_toll_plaza(parent)

	return {
		"dhaba": dhaba_info,
		"pump": pump_info,
		"toll_barrier": toll_barrier,
		"world_env": we,
		"sun": sun,
		"wet_mats": [wet_road_mat] as Array[ShaderMaterial],
	}
