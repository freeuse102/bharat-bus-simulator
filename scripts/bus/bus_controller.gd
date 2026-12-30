extends VehicleBody3D
## Upgraded heavy Indian bus physics: realistic air-suspension nose-dive on braking, squat on throttle,
## cornering roll, live side mirrors in Cabin 360°, musical horn, headlight dipper flash, and stair/seat helpers!

signal door_state_changed(is_open: bool)
signal horn_blasted()
signal dipper_flashed()
signal camera_changed(mode_name: String)
signal collision_occurred(intensity: float)

const BusSpecs = preload("res://scripts/bus/bus_specs.gd")
const BusBuilder = preload("res://scripts/bus/bus_builder.gd")

enum CamMode { CHASE, CABIN_360, ROOF_WIDE, BUMPER }
const CAM_NAMES := ["CHASE", "CABIN 360°", "ROOF", "BUMPER"]

var bus_type: String = "sarkari"
var specs: Dictionary = {}
var parts: Dictionary = {}

var ctrl_throttle: float = 0.0
var ctrl_brake: float = 0.0
var ctrl_steer: float = 0.0
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var gear: int = 1

var speed_kmh: float = 0.0
var forward_speed_ms: float = 0.0
var current_display_gear: int = 1
var door_open: bool = false
var door_anim: float = 0.0
var headlights_on: bool = true
var ind_left: bool = false
var ind_right: bool = false
var hazard_on: bool = false
var _dipper_timer: float = 0.0
var _blink_timer: float = 0.0
var _blink_state: bool = false
var _was_braking: bool = false
var _horn_cooldown: float = 0.0
var _prev_speed_ms: float = 0.0
var _cabin_inertia_z: float = 0.0
var _cabin_inertia_x: float = 0.0

var cam_mode: int = CamMode.CHASE
var cam: Camera3D
var look_yaw: float = 0.0
var look_pitch: float = -0.05
var _cam_current_pos: Vector3 = Vector3.ZERO
var _cam_initialized: bool = false

var _wheels: Array[VehicleWheel3D] = []
var _last_pos: Vector3 = Vector3.ZERO
var _collision_cd: float = 0.0
var _beam_cones: Array[MeshInstance3D] = []
var _tire_sprays: Array[GPUParticles3D] = []
var _exhaust_puffs: GPUParticles3D
var _is_raining_mode: bool = true

func setup(selected_type: String) -> void:
	bus_type = selected_type
	specs = BusSpecs.get_specs(bus_type)

	mass = specs["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, float(specs["com_y"]), 0.0)
	linear_damp = 0.05
	angular_damp = 0.55
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(specs["width"], specs["height"] - 0.56, specs["length"])
	col.shape = box
	col.position = Vector3(0.0, specs["chassis_bottom_y"] + (specs["height"] - 0.56) * 0.5, 0.0)
	add_child(col)

	var track_x: float = specs["wheel_track_half"]
	var front_z: float = specs["front_axle_z"]
	var rear_z: float = specs["rear_axle_z"]
	var r: float = specs["wheel_radius"]
	var wheel_defs := [
		["WheelFL", Vector3(-track_x, r + 0.14, front_z), true, false],
		["WheelFR", Vector3(track_x, r + 0.14, front_z), true, false],
		["WheelRL", Vector3(-track_x, r + 0.14, rear_z), false, true],
		["WheelRR", Vector3(track_x, r + 0.14, rear_z), false, true],
	]
	for wd in wheel_defs:
		var w := VehicleWheel3D.new()
		w.name = wd[0]
		w.position = wd[1]
		w.use_as_steering = wd[2]
		w.use_as_traction = wd[3]
		w.wheel_radius = r
		w.wheel_rest_length = 0.24
		w.suspension_travel = specs["susp_travel"]
		w.suspension_stiffness = specs["susp_stiffness"]
		w.suspension_max_force = float(specs["mass"]) * 9.81 * 1.45
		w.damping_compression = specs["damping_comp"]
		w.damping_relaxation = specs["damping_relax"]
		w.wheel_friction_slip = specs["friction_slip"]
		w.wheel_roll_influence = float(specs["roll_influence"])
		add_child(w)
		BusBuilder.add_wheel_mesh(w, r, 0.36 if wd[3] else 0.32)
		_wheels.append(w)

	parts = BusBuilder.build_bus_visuals(self, bus_type, true)
	_sync_shell_visibility()
	_build_beam_cones_and_particles()
	_apply_headlights()

	cam = Camera3D.new()
	cam.name = "BusCamera"
	cam.current = true
	cam.far = 900.0
	cam.fov = 66.0
	cam.top_level = true
	add_child(cam)

	_last_pos = global_position
	AudioManager.start_engine(bus_type)

func _build_beam_cones_and_particles() -> void:
	var half_W := float(parts.get("ext_half_wid", float(specs["width"]) * 0.5))
	var half_L := float(parts.get("ext_half_len", float(specs["length"]) * 0.5))
	var floor_y := float(specs["chassis_bottom_y"]) + 0.14

	# Volumetric-style additive glowing headlight beam cones (visible in night/rain mist!)
	var cone_mat := StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cone_mat.albedo_color = Color(1.0, 0.92, 0.72, 0.085)
	cone_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	for sx in [-half_W + 0.36, half_W - 0.36]:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 2.65
		cm.height = 17.5
		cm.radial_segments = 16
		cone.mesh = cm
		cone.material_override = cone_mat
		cone.position = Vector3(sx, floor_y + 0.06, -half_L - 8.75)
		cone.rotation.x = PI * 0.5 - 0.07
		add_child(cone)
		_beam_cones.append(cone)

	# Rear tire rain water-spray particles!
	var spray_mat := ParticleProcessMaterial.new()
	spray_mat.direction = Vector3(0.0, 0.42, 1.0)
	spray_mat.spread = 28.0
	spray_mat.initial_velocity_min = 2.5
	spray_mat.initial_velocity_max = 6.0
	spray_mat.gravity = Vector3(0.0, -9.0, 0.0)
	var sp_q := QuadMesh.new()
	sp_q.size = Vector2(0.45, 0.45)
	var sp_m := StandardMaterial3D.new()
	sp_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp_m.albedo_color = Color(0.76, 0.86, 0.96, 0.24)
	sp_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sp_q.material = sp_m

	for sx in [-float(specs["wheel_track_half"]), float(specs["wheel_track_half"])]:
		var sp := GPUParticles3D.new()
		sp.amount = 36
		sp.lifetime = 0.55
		sp.position = Vector3(sx, 0.22, minf(float(specs["rear_axle_z"]) + 0.55, half_L - 0.6))
		sp.process_material = spray_mat
		sp.draw_pass_1 = sp_q
		sp.emitting = false
		add_child(sp)
		_tire_sprays.append(sp)

	# Diesel exhaust puff behind rear-left bumper
	_exhaust_puffs = GPUParticles3D.new()
	_exhaust_puffs.amount = 18
	_exhaust_puffs.lifetime = 1.1
	_exhaust_puffs.position = Vector3(-half_W + 0.45, 0.52, half_L + 0.25)
	var ex_pm := ParticleProcessMaterial.new()
	ex_pm.direction = Vector3(0.0, 0.35, 1.0)
	ex_pm.spread = 18.0
	ex_pm.initial_velocity_min = 1.2
	ex_pm.initial_velocity_max = 2.8
	ex_pm.gravity = Vector3(0.0, 0.8, 0.0)
	_exhaust_puffs.process_material = ex_pm
	var ex_q := QuadMesh.new()
	ex_q.size = Vector2(0.52, 0.52)
	var ex_m := StandardMaterial3D.new()
	ex_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ex_m.albedo_color = Color(0.55, 0.58, 0.62, 0.16)
	ex_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ex_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ex_q.material = ex_m
	_exhaust_puffs.draw_pass_1 = ex_q
	add_child(_exhaust_puffs)

func set_rain_mode(raining: bool) -> void:
	_is_raining_mode = raining
	_apply_headlights()

func _physics_process(delta: float) -> void:
	if _horn_cooldown > 0.0:
		_horn_cooldown -= delta
	if _collision_cd > 0.0:
		_collision_cd -= delta
	if _dipper_timer > 0.0:
		_dipper_timer -= delta
		_apply_headlights()

	var fwd := -global_transform.basis.z
	forward_speed_ms = linear_velocity.dot(fwd)
	speed_kmh = absf(forward_speed_ms) * 3.6
	var accel_ms2 := (forward_speed_ms - _prev_speed_ms) / maxf(delta, 0.001)
	_prev_speed_ms = forward_speed_ms

	var kb_t := Input.get_action_strength("throttle")
	var kb_b := Input.get_action_strength("brake")
	var kb_l := Input.get_action_strength("steer_left")
	var kb_r := Input.get_action_strength("steer_right")
	var t_in := maxf(maxf(ctrl_throttle, touch_throttle), kb_t)
	var b_in := maxf(maxf(ctrl_brake, touch_brake), kb_b)
	var raw_steer := clampf(ctrl_steer + touch_steer + (kb_r - kb_l), -1.0, 1.0)
	# Smooth symmetric progressive steering curve (fixes twitchy right vs sluggish left feel!)
	var s_in := signf(raw_steer) * pow(absf(raw_steer), 1.38)

	var max_spd: float = specs["max_speed_kmh"]
	var rev_spd: float = specs["reverse_speed_kmh"]
	var ef: float = specs["engine_force"]
	var bf: float = specs["brake_force"]

	var applied_engine := 0.0
	var applied_brake := 0.0
	if door_open and speed_kmh < 6.0:
		applied_brake = bf * 0.95
	elif gear == 1:
		if b_in > 0.05:
			applied_brake = bf * b_in
		elif t_in > 0.05 and forward_speed_ms * 3.6 < max_spd:
			var ratio := clampf(1.0 - (forward_speed_ms * 3.6) / (max_spd + 10.0), 0.16, 1.0)
			applied_engine = -ef * t_in * ratio
		elif t_in <= 0.05:
			applied_brake = bf * 0.08
	elif gear == -1:
		if b_in > 0.05:
			applied_brake = bf * b_in
		elif t_in > 0.05 and -forward_speed_ms * 3.6 < rev_spd:
			applied_engine = ef * t_in * 0.65
		else:
			applied_brake = bf * 0.12
	else:
		applied_brake = bf * (0.1 + b_in * 0.9)

	if GameState.fuel_liters <= 0.05 and t_in > 0.05:
		applied_engine = 0.0

	var dive_k: float = float(specs["dive_strength"])
	if b_in > 0.12 and speed_kmh > 6.0 and gear >= 0:
		apply_torque(global_transform.basis.x * (-dive_k * b_in * clampf(speed_kmh / 45.0, 0.35, 1.2)))
	elif t_in > 0.25 and gear == 1 and speed_kmh < max_spd * 0.85:
		apply_torque(global_transform.basis.x * (dive_k * 0.42 * t_in))

	if absf(rotation.z) > 0.22:
		apply_torque(global_transform.basis.z * (-rotation.z * dive_k * 2.4))

	_cabin_inertia_z = lerpf(_cabin_inertia_z, clampf(-accel_ms2 * 0.018, -0.10, 0.08), clampf(delta * 6.5, 0.0, 1.0))
	_cabin_inertia_x = lerpf(_cabin_inertia_x, clampf(s_in * (speed_kmh / 65.0) * 0.06, -0.08, 0.08), clampf(delta * 5.0, 0.0, 1.0))

	var dist_step := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if dist_step > 0.005 and dist_step < 15.0:
		GameState.fuel_liters = maxf(0.0, GameState.fuel_liters - dist_step * float(specs["fuel_rate"]) * (0.7 + t_in * 0.5))

	# Symmetric smooth steer rate (3.6 ramp up, 6.2 self-centering return)
	var spd_factor := clampf(speed_kmh / 80.0, 0.0, 1.0)
	var max_steer := lerpf(specs["max_steer_low"], specs["max_steer_high"], spd_factor)
	var target_steer := -s_in * max_steer
	var steer_rate := 3.6 if absf(s_in) > 0.02 else 6.2
	steering = lerpf(steering, target_steer, clampf(delta * steer_rate, 0.0, 1.0))
	engine_force = applied_engine
	brake = applied_brake

	# Tire spray active only while moving in rain!
	for sp in _tire_sprays:
		sp.emitting = (_is_raining_mode and speed_kmh > 10.0)
	if _exhaust_puffs != null:
		_exhaust_puffs.emitting = (t_in > 0.1 or speed_kmh > 5.0)

	if gear == -1:
		current_display_gear = -1
	elif gear == 0:
		current_display_gear = 0
	else:
		current_display_gear = clampi(int(speed_kmh / 18.0) + 1, 1, 5)

	var braking_now := b_in > 0.35 and speed_kmh > 10.0
	if _was_braking and not braking_now and speed_kmh < 18.0:
		AudioManager.play_sfx("air_brake", randf_range(0.92, 1.08))
	_was_braking = braking_now

	var tail_mat: StandardMaterial3D = parts.get("tail_mat")
	if tail_mat != null:
		tail_mat.emission_energy_multiplier = 2.6 if (b_in > 0.1 or door_open) else 0.55

	var sp: Node3D = parts.get("steering_pivot")
	if sp != null:
		sp.rotation.z = lerpf(sp.rotation.z, -s_in * 1.45, clampf(delta * 8.0, 0.0, 1.0))

	AudioManager.update_engine_pitch(speed_kmh, t_in if gear != 0 else 0.0)

	var target_door := 1.0 if door_open else 0.0
	door_anim = lerpf(door_anim, target_door, clampf(delta * 4.5, 0.0, 1.0))
	var pf: Node3D = parts.get("door_pivot_front")
	var pr: Node3D = parts.get("door_pivot_rear")
	if pf != null:
		pf.rotation.y = door_anim * -1.32
	if pr != null:
		pr.rotation.y = door_anim * 1.32

	_update_indicators(delta)

	if not GameState.trip_finished:
		GameState.trip_time_sec += delta

func _process(delta: float) -> void:
	_update_camera(delta)
	_sync_live_mirrors()

func _sync_live_mirrors() -> void:
	var vps: Array = parts.get("mirror_viewports", [])
	var active := (cam_mode == CamMode.CABIN_360)
	for sv in vps:
		if sv is SubViewport:
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
			if active:
				var mcam: Camera3D = sv.get_meta("mirror_cam", null)
				if mcam != null:
					var mount: Vector3 = sv.get_meta("mount_local")
					var side_s: float = float(sv.get_meta("side_s"))
					mcam.global_position = global_transform * mount
					var look_rear := global_transform * (mount + Vector3(side_s * 1.2, -0.4, 16.0))
					mcam.look_at(look_rear, Vector3.UP)

func _update_indicators(delta: float) -> void:
	var active_l := ind_left or hazard_on
	var active_r := ind_right or hazard_on
	if active_l or active_r:
		_blink_timer += delta
		if _blink_timer >= 0.42:
			_blink_timer = 0.0
			_blink_state = not _blink_state
			if _blink_state:
				AudioManager.play_sfx("tick", 1.0 if active_l else 0.94)
	else:
		_blink_timer = 0.0
		_blink_state = false
	var ml: StandardMaterial3D = parts.get("ind_left_mat")
	var mr: StandardMaterial3D = parts.get("ind_right_mat")
	if ml != null:
		ml.emission_energy_multiplier = 2.8 if (active_l and _blink_state) else 0.0
	if mr != null:
		mr.emission_energy_multiplier = 2.8 if (active_r and _blink_state) else 0.0

func _update_camera(delta: float) -> void:
	if cam == null:
		return
	var basis_bus := global_transform.basis
	var target_pos := Vector3.ZERO
	var target_look := Vector3.ZERO

	if cam_mode == CamMode.CHASE:
		var orbit := Basis(Vector3.UP, look_yaw) * Basis(Vector3.RIGHT, clampf(look_pitch, -0.45, 0.25))
		var back_vec := basis_bus * (orbit * Vector3(0.0, 5.0, 14.2))
		target_pos = global_position + back_vec
		target_pos.y = maxf(target_pos.y, 1.45)
		target_look = global_position + Vector3(0.0, 2.35, 0.0) + (-basis_bus.z * 3.8)
		cam.fov = lerpf(cam.fov, 64.0 + clampf(speed_kmh / 110.0, 0.0, 1.0) * 10.0, clampf(delta * 4.0, 0.0, 1.0))
	elif cam_mode == CamMode.CABIN_360:
		var eye_local: Vector3 = specs["driver_eye"] + Vector3(_cabin_inertia_x, 0.0, _cabin_inertia_z)
		target_pos = global_transform * eye_local
		var look_dir := basis_bus * (Basis(Vector3.UP, look_yaw) * Basis(Vector3.RIGHT, clampf(look_pitch, -0.75, 0.72)) * Vector3(0, 0, -1))
		target_look = target_pos + look_dir * 12.0
		cam.fov = lerpf(cam.fov, 76.0, clampf(delta * 8.0, 0.0, 1.0))
	elif cam_mode == CamMode.ROOF_WIDE:
		target_pos = global_position + basis_bus * Vector3(0.0, 9.8, 18.0)
		target_look = global_position + (-basis_bus.z * 6.5)
		cam.fov = lerpf(cam.fov, 62.0, clampf(delta * 6.0, 0.0, 1.0))
	else:
		var bumper_hl := float(parts.get("ext_half_len", float(specs["length"]) * 0.5))
		target_pos = global_transform * Vector3(0.0, 1.25, -bumper_hl - 0.15)
		target_look = target_pos + (-basis_bus.z * 25.0)
		cam.fov = lerpf(cam.fov, 72.0 + clampf(speed_kmh / 100.0, 0.0, 1.0) * 8.0, clampf(delta * 6.0, 0.0, 1.0))

	if not _cam_initialized or cam_mode == CamMode.CABIN_360 or cam_mode == CamMode.BUMPER:
		_cam_current_pos = target_pos
		_cam_initialized = true
	else:
		_cam_current_pos = _cam_current_pos.lerp(target_pos, clampf(delta * 7.2, 0.0, 1.0))
	cam.global_position = _cam_current_pos
	cam.look_at(target_look, Vector3.UP)

func add_camera_look(dx: float, dy: float) -> void:
	look_yaw -= dx * 0.0052
	look_pitch = clampf(look_pitch - dy * 0.0042, -0.75, 0.65)

func _sync_shell_visibility() -> void:
	var has_glb: bool = bool(parts.get("has_glb_exterior", false))
	var ext_shell: Node3D = parts.get("exterior_shell")
	var cab_shell: Node3D = parts.get("cabin_shell")
	var in_cabin := (cam_mode == CamMode.CABIN_360)
	if has_glb:
		if ext_shell != null:
			ext_shell.visible = not in_cabin
		if cab_shell != null:
			cab_shell.visible = in_cabin
		for w in _wheels:
			w.visible = false
	else:
		if cab_shell != null:
			cab_shell.visible = true
	var seats_holder: Node3D = parts.get("seats_holder")
	if seats_holder != null:
		seats_holder.visible = in_cabin or door_open
	AudioManager.set_cabin_muffle(in_cabin)

func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 4
	look_yaw = 0.0
	look_pitch = -0.04 if cam_mode == CamMode.CABIN_360 else -0.06
	_sync_shell_visibility()
	camera_changed.emit(CAM_NAMES[cam_mode])

func get_camera_mode_name() -> String:
	return CAM_NAMES[cam_mode]

func toggle_door() -> bool:
	if not door_open and speed_kmh > 10.0:
		GameState.show_toast("Bus roko pehle! (Stop <10 km/h to open door)", Color(1.0, 0.72, 0.30))
		return door_open
	door_open = not door_open
	_sync_shell_visibility()
	AudioManager.play_sfx("door", 1.0 if door_open else 0.88)
	door_state_changed.emit(door_open)
	return door_open

func blast_horn() -> void:
	if _horn_cooldown > 0.0:
		return
	_horn_cooldown = 0.45
	AudioManager.play_sfx("horn", randf_range(0.96, 1.04))
	horn_blasted.emit()

func blast_musical_horn() -> void:
	if _horn_cooldown > 0.0:
		return
	_horn_cooldown = 0.85
	AudioManager.play_sfx("horn_musical", 1.0)
	horn_blasted.emit()

func trigger_dipper() -> void:
	_dipper_timer = 0.52
	AudioManager.play_sfx("tick", 1.35)
	_apply_headlights()
	dipper_flashed.emit()

func toggle_headlights() -> void:
	headlights_on = not headlights_on
	_apply_headlights()

func _apply_headlights() -> void:
	var dip_high := (_dipper_timer > 0.0 and (int(_dipper_timer * 10.0) % 2 == 0))
	var hnodes: Array = parts.get("headlight_nodes", [])
	for n in hnodes:
		if n is SpotLight3D:
			n.visible = headlights_on or dip_high
			n.light_energy = 12.0 if dip_high else (6.0 if _is_raining_mode else 4.2)
			n.spot_range = 80.0 if dip_high else 50.0
	var hmats: Array = parts.get("headlight_mats", [])
	for m in hmats:
		if m is StandardMaterial3D:
			m.emission_energy_multiplier = 6.0 if dip_high else (3.2 if headlights_on else 0.1)
	for cone in _beam_cones:
		cone.visible = (headlights_on or dip_high) and (_is_raining_mode or dip_high)
		var cm := cone.material_override as StandardMaterial3D
		if cm != null:
			cm.albedo_color = Color(1.0, 0.94, 0.76, 0.16 if dip_high else 0.085)

func toggle_left_indicator() -> void:
	ind_left = not ind_left
	if ind_left:
		ind_right = false

func toggle_right_indicator() -> void:
	ind_right = not ind_right
	if ind_right:
		ind_left = false

func toggle_hazard() -> void:
	hazard_on = not hazard_on

func cycle_gear(new_gear: int) -> void:
	gear = clampi(new_gear, -1, 1)

func get_door_world_pos() -> Vector3:
	return global_transform * Vector3(specs["door_x"] - 1.15, 0.0, specs["door_z"])

func get_half_length() -> float:
	return float(specs.get("length", 12.0)) * 0.5

func get_half_width() -> float:
	return float(specs.get("width", 2.55)) * 0.5

func get_stair_waypoints_local() -> Array:
	return parts.get("stair_waypoints", [])

func get_seat_data() -> Array:
	return parts.get("seat_data", [])

func get_seats_holder() -> Node3D:
	return parts.get("seats_holder")

func _on_body_entered(body: Node) -> void:
	if _collision_cd <= 0.0 and speed_kmh > 14.0 and not body.is_in_group("ground"):
		_collision_cd = 1.6
		GameState.collisions += 1
		var heavy := speed_kmh > 28.0
		AudioManager.play_impact(heavy)
		collision_occurred.emit(clampf(speed_kmh / 60.0, 0.35, 1.0))
		GameState.show_toast("Dhyan se chalao! Takkar (-Smooth Bonus)", Color(1.0, 0.45, 0.35))
