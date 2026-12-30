extends RefCounted
## Master world builder: Indian golden daylight sky, zero-seam physics ground, 4-lane NH-27 highway, terminals, Dhaba, Petrol Pump, Toll, and distant hills.

const TerminalBuilder = preload("res://scripts/world/terminal_builder.gd")
const StopsBuilder = preload("res://scripts/world/stops_builder.gd")
const RoadsideProps = preload("res://scripts/world/roadside_props.gd")

static func _mat_tex(path: String, uv_scale: Vector3 = Vector3.ONE, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(path):
		m.albedo_texture = load(path)
	m.uv1_scale = uv_scale
	m.roughness = rough
	return m

static func _mat(col: Color, rough: float = 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func build_world(parent: Node3D) -> Dictionary:
	# --- 1. WARM INDIAN AFTERNOON SKY, SUN & ATMOSPHERIC HAZE ---
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.50, 0.82)
	sky_mat.sky_horizon_color = Color(0.92, 0.80, 0.64)
	sky_mat.ground_bottom_color = Color(0.32, 0.30, 0.24)
	sky_mat.ground_horizon_color = Color(0.84, 0.72, 0.56)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.88, 0.80, 0.68)
	env.fog_density = 0.0014
	var we := WorldEnvironment.new()
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 140.0
	parent.add_child(sun)

	# --- 2. SINGLE ZERO-SEAM CONTINUOUS GROUND PHYSICS SLAB (y = 0.0 top surface!) ---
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

	# Grass/farmland terrain visual
	var grass_mi := MeshInstance3D.new()
	grass_mi.name = "TerrainGrass"
	var g_mesh := BoxMesh.new()
	g_mesh.size = Vector3(520.0, 0.1, 2200.0)
	grass_mi.mesh = g_mesh
	grass_mi.material_override = _mat_tex("res://assets/textures/grass_india.png", Vector3(42, 160, 1), 0.96)
	grass_mi.position = Vector3(0.0, -0.05, -480.0)
	parent.add_child(grass_mi)

	# --- 3. 4-LANE DIVIDED NATIONAL HIGHWAY (NH-27) ---
	var road_mat := _mat_tex("res://assets/textures/highway_lanes.png", Vector3(1, 145, 1), 0.86)
	var shoulder_mat := _mat_tex("res://assets/textures/dirt_shoulder.png", Vector3(1, 160, 1), 0.94)
	var kerb_mat := _mat_tex("res://assets/textures/kerb_yellow_black.png", Vector3(1, 220, 1), 0.72)

	# Northbound carriageway (-Z, LEFT side for India: x = -9.5 to -0.7, center -5.1)
	var road_n := MeshInstance3D.new()
	road_n.name = "HighwayNorthbound"
	var rn_bm := BoxMesh.new()
	rn_bm.size = Vector3(8.8, 0.02, 1950.0)
	road_n.mesh = rn_bm
	road_n.material_override = road_mat
	road_n.position = Vector3(-5.1, 0.01, -480.0)
	parent.add_child(road_n)

	# Southbound carriageway (+Z, oncoming traffic: x = +0.7 to +9.5, center +5.1)
	var road_s := MeshInstance3D.new()
	road_s.name = "HighwaySouthbound"
	var rs_bm := BoxMesh.new()
	rs_bm.size = Vector3(8.8, 0.02, 1950.0)
	road_s.mesh = rs_bm
	road_s.material_override = road_mat
	road_s.position = Vector3(5.1, 0.01, -480.0)
	parent.add_child(road_s)

	# Gravel shoulders on both sides
	for sx in [-11.0, 11.0]:
		var sh := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(3.2, 0.018, 1950.0)
		sh.mesh = sm
		sh.material_override = shoulder_mat
		sh.position = Vector3(sx, 0.008, -480.0)
		parent.add_child(sh)

	# Central raised median divider strip (purely visual kerb + slight width so lanes stay clearly split)
	var med := MeshInstance3D.new()
	med.name = "MedianDivider"
	var mm := BoxMesh.new()
	mm.size = Vector3(1.4, 0.22, 1950.0)
	med.mesh = mm
	med.material_override = kerb_mat
	med.position = Vector3(0.0, 0.11, -480.0)
	parent.add_child(med)

	# Highway outer boundary guide rails far along edges (leave open around Lucknow, Dhaba, Pump, Jaipur)
	var mat_hills := _mat(Color(0.68, 0.56, 0.44), 0.96)
	var hill_coords := [
		Vector3(-115, 22, -1380), Vector3(-40, 32, -1480), Vector3(85, 28, -1420),
		Vector3(145, 20, -1120), Vector3(-135, 18, -980), Vector3(135, 16, -650),
	]
	for hc in hill_coords:
		var hm := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 68.0
		sph.height = hc.y * 2.2
		sph.radial_segments = 12
		sph.rings = 6
		hm.mesh = sph
		hm.material_override = mat_hills
		hm.position = Vector3(hc.x, -8.0, hc.z)
		parent.add_child(hm)

	# --- 4. BUILD DISTINCT TERMINALS, DHABA, PETROL PUMP, TOLL & PROPS ---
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
