extends Node3D
## Live 3-Mode Cinema Atmosphere Manager:
## 0 = DAY (bright HDRI sky, dry road)
## 1 = SUNSET (golden HDRI sky, warm grading, low amber sun)
## 2 = RAINY NIGHT ("Thandi Raat, Garam Dhaba" — cool night HDRI, mist fog, glossy wet puddles, rain & tire spray, volumetric headlight beams!)

signal mode_changed(mode_idx: int, mode_name: String)

const MODE_NAMES := ["DAY", "SUNSET", "RAIN NIGHT"]

var world_env: WorldEnvironment
var sun: DirectionalLight3D
var wet_mats: Array[ShaderMaterial] = []
var rain_particles: GPUParticles3D
var night_glow_nodes: Array[Node3D] = []
var current_mode: int = 2 # Default: Cinematic Rainy Evening ("Thandi Raat, Garam Dhaba")!

var _hdris: Array[Texture2D] = []

func setup(we: WorldEnvironment, dir_sun: DirectionalLight3D, road_shader_mats: Array[ShaderMaterial]) -> void:
	world_env = we
	sun = dir_sun
	wet_mats = road_shader_mats

	for p in [
		"res://assets/hdri/sky_day.hdr",
		"res://assets/hdri/sky_sunset.hdr",
		"res://assets/hdri/sky_night.hdr",
	]:
		if ResourceLoader.exists(p):
			_hdris.append(load(p) as Texture2D)
		else:
			_hdris.append(null)

	_build_rain_system()
	apply_mode(current_mode)

func _build_rain_system() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainStreaks"
	rain_particles.amount = 180
	rain_particles.lifetime = 0.85
	rain_particles.preprocess = 0.5
	rain_particles.visibility_aabb = AABB(Vector3(-25, -20, -30), Vector3(50, 35, 60))

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(18.0, 1.0, 24.0)
	pm.direction = Vector3(0.08, -1.0, 0.05)
	pm.spread = 4.0
	pm.initial_velocity_min = 24.0
	pm.initial_velocity_max = 32.0
	pm.gravity = Vector3(0, -14.0, 0)
	rain_particles.process_material = pm

	var qm := QuadMesh.new()
	qm.size = Vector2(0.032, 0.78)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.76, 0.88, 1.0, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	qm.material = mat
	rain_particles.draw_pass_1 = qm
	add_child(rain_particles)

func update_follow_target(target_pos: Vector3) -> void:
	if rain_particles != null:
		rain_particles.global_position = target_pos + Vector3(0.0, 13.5, 0.0)

func cycle_mode() -> void:
	apply_mode((current_mode + 1) % 3)

func get_mode_name() -> String:
	return MODE_NAMES[current_mode]

func is_raining() -> bool:
	return current_mode == 2

func is_dark() -> bool:
	return current_mode == 2 or current_mode == 1

func apply_mode(idx: int) -> void:
	current_mode = idx % 3
	if world_env == null or world_env.environment == null:
		return
	var env := world_env.environment

	# Real Poly Haven 1k HDRI Sky!
	var hdri: Texture2D = _hdris[current_mode] if current_mode < _hdris.size() else null
	if hdri != null:
		var sky := Sky.new()
		var pmat := PanoramaSkyMaterial.new()
		pmat.panorama = hdri
		sky.sky_material = pmat
		env.sky = sky
		env.background_mode = Environment.BG_SKY
	else:
		env.background_mode = Environment.BG_SKY

	# ACES Color Grading + Subtle Film Glow/Bloom!
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.glow_enabled = true
	env.glow_bloom = 0.22
	env.glow_hdr_threshold = 0.92
	env.fog_enabled = true

	var wetness := 0.0
	match current_mode:
		0: # DAY
			env.ambient_light_energy = 0.72
			env.tonemap_exposure = 0.96
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 1.12
			env.glow_intensity = 0.28
			env.fog_light_color = Color(0.82, 0.88, 0.96)
			env.fog_density = 0.0009
			if sun != null:
				sun.rotation_degrees = Vector3(-48.0, -30.0, 0.0)
				sun.light_color = Color(1.0, 0.96, 0.88)
				sun.light_energy = 1.55
			wetness = 0.0
		1: # GOLDEN SUNSET
			env.ambient_light_energy = 0.56
			env.tonemap_exposure = 1.04
			env.adjustment_contrast = 1.14
			env.adjustment_saturation = 1.24
			env.glow_intensity = 0.44
			env.fog_light_color = Color(0.96, 0.66, 0.42)
			env.fog_density = 0.0018
			if sun != null:
				sun.rotation_degrees = Vector3(-16.0, -68.0, 0.0)
				sun.light_color = Color(1.0, 0.66, 0.34)
				sun.light_energy = 1.75
			wetness = 0.22
		_: # RAINY NIGHT ("Thandi Raat, Garam Dhaba"!)
			env.ambient_light_energy = 0.36
			env.tonemap_exposure = 1.15
			env.adjustment_contrast = 1.18
			env.adjustment_saturation = 1.16
			env.glow_intensity = 0.62
			env.fog_light_color = Color(0.14, 0.22, 0.36)
			env.fog_density = 0.0038
			if sun != null:
				sun.rotation_degrees = Vector3(-32.0, 35.0, 0.0)
				sun.light_color = Color(0.56, 0.72, 1.0)
				sun.light_energy = 0.62
			wetness = 1.0

	for wm in wet_mats:
		if wm != null:
			wm.set_shader_parameter("wetness", wetness)
	if rain_particles != null:
		rain_particles.emitting = (current_mode == 2)
		rain_particles.visible = (current_mode == 2)
	AudioManager.set_rain_active(current_mode == 2)
	mode_changed.emit(current_mode, MODE_NAMES[current_mode])
