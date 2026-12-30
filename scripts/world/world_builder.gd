extends RefCounted
## Upgraded Master WorldBuilder using Poly Haven 1k scanned PBR maps (no striped asphalt or polka-dot grass!)
## and richer golden-hour Indian sky lighting.

const TerminalBuilder = preload("res://scripts/world/terminal_builder.gd")
const StopsBuilder = preload("res://scripts/world/stops_builder.gd")
const RoadsideProps = preload("res://scripts/world/roadside_props.gd")
const MeshShapes = preload("res://scripts/core/mesh_shapes.gd")

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	return m

static func _mat(col: Color, rough: float = 0.88) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func build_world(parent: Node3D) -> Dictionary:
	# --- 1. RICH INDIAN GOLDEN-AFTERNOON SKY ---
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.16, 0.44, 0.84)
	sky_mat.sky_horizon_color = Color(0.95, 0.80, 0.60)
	sky_mat.ground_bottom_color = Color(0.32, 0.28, 0.20)
	sky_mat.ground_horizon_color = Color(0.86, 0.72, 0.54)
	sky_mat.sun_angle_max = 16.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.90, 0.80, 0.66)
	env.fog_density = 0.0012
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-36.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 145.0
	parent.add_child(sun)

	# --- 2. SINGLE ZERO-SEAM CONTINUOUS GROUND PHYSICS SLAB ---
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

	# Poly Haven PBR Farmland grass (zero polka-dots!)
	var grass_mi := MeshInstance3D.new()
	grass_mi.name = "TerrainGrass"
	var g_mesh := BoxMesh.new()
	g_mesh.size = Vector3(520.0, 0.1, 2200.0)
	grass_mi.mesh = g_mesh
	grass_mi.material_override = MeshShapes.make_pbr_mat("pbr_grass", Vector3(48, 185, 1), Color(0.38, 0.48, 0.22), Color(0.84, 0.94, 0.68))
	grass_mi.position = Vector3(0.0, -0.05, -480.0)
	parent.add_child(grass_mi)

	# --- 3. 4-LANE DIVIDED NATIONAL HIGHWAY (NH-27) ---
	var road_mat := _mat_tex("res://assets/textures/highway_lanes.png", Vector3(1, 145, 1), 0.86)
	var shoulder_mat := MeshShapes.make_pbr_mat("pbr_dirt", Vector3(1, 190, 1), Color(0.58, 0.48, 0.36), Color(0.95, 0.90, 0.82))
	var kerb_mat := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(1, 220, 1), 0.72)

	var road_n := MeshInstance3D.new()
	road_n.name = "HighwayNorthbound"
	var rn_bm := BoxMesh.new()
	rn_bm.size = Vector3(8.8, 0.02, 1950.0)
	road_n.mesh = rn_bm
	road_n.material_override = road_mat
	road_n.position = Vector3(-5.1, 0.01, -480.0)
	parent.add_child(road_n)

	var road_s := MeshInstance3D.new()
	road_s.name = "HighwaySouthbound"
	var rs_bm := BoxMesh.new()
	rs_bm.size = Vector3(8.8, 0.02, 1950.0)
	road_s.mesh = rs_bm
	road_s.material_override = road_mat
	road_s.position = Vector3(5.1, 0.01, -480.0)
	parent.add_child(road_s)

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

	# Distant Aravalli-style hills near Jaipur
	var mat_hills := _mat(Color(0.68, 0.54, 0.42), 0.96)
	for hc in [
		Vector3(-115, 24, -1380), Vector3(-40, 34, -1480), Vector3(85, 30, -1420),
		Vector3(145, 22, -1120), Vector3(-135, 19, -980), Vector3(135, 17, -650),
	]:
		var hm := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 72.0
		sph.height = hc.y * 2.2
		sph.radial_segments = 14
		sph.rings = 7
		hm.mesh = sph
		hm.material_override = mat_hills
		hm.position = Vector3(hc.x, -8.0, hc.z)
		parent.add_child(hm)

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
	}
