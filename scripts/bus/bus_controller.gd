extends VehicleBody3D
## Realistic Indian heavy bus controller (VehicleBody3D suspension, D/N/R, air brakes, doors, horn, indicators, lights, 4 cameras including 360° cabin).

signal door_state_changed(is_open: bool)
signal horn_blasted()
signal camera_changed(mode_name: String)

const BusSpecs = preload("res://scripts/bus/bus_specs.gd")
const BusBuilder = preload("res://scripts/bus/bus_builder.gd")

enum CamMode { CHASE, CABIN_360, ROOF_WIDE, BUMPER }
const CAM_NAMES := ["CHASE", "CABIN 360°", "ROOF", "BUMPER"]

var bus_type: String = "sarkari"
var specs: Dictionary = {}
var parts: Dictionary = {}

# Controls fed from HUD touch buttons or direct overrides/QA
var ctrl_throttle: float = 0.0
var ctrl_brake: float = 0.0
var ctrl_steer: float = 0.0  # -1 = left, +1 = right
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_steer: float = 0.0
var gear: int = 1            # -1 = R, 0 = N, 1 = D

var speed_kmh: float = 0.0
var forward_speed_ms: float = 0.0
var current_display_gear: int = 1
var door_open: bool = false
var door_anim: float = 0.0
var headlights_on: bool = true
var ind_left: bool = false
var ind_right: bool = false
var hazard_on: bool = false
var _blink_timer: float = 0.0
var _blink_state: bool = false
var _was_braking: bool = false
var _horn_cooldown: float = 0.0

# Camera rig
var cam_mode: int = CamMode.CHASE
var cam: Camera3D
var look_yaw: float = 0.0
var look_pitch: float = -0.05
var _cam_current_pos: Vector3 = Vector3.ZERO
var _cam_initialized: bool = false

# Wheels
var _wheels: Array[VehicleWheel3D] = []
var _last_pos: Vector3 = Vector3.ZERO
var _collision_cd: float = 0.0

func setup(selected_type: String) -> void:
	bus_type = selected_type
	specs = BusSpecs.get_specs(bus_type)

	mass = specs["mass"]
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.72, 0.0)
	linear_damp = 0.06
	angular_damp = 0.85
	can_sleep = false
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)

	# Main chassis box collider (high enough above road for suspension travel)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(specs["width"], specs["height"] - 0.52, specs["length"])
	col.shape = box
	col.position = Vector3(0.0, specs["chassis_bottom_y"] + (specs["height"] - 0.52) * 0.5, 0.0)
	add_child(col)

	# Add 4 tuned VehicleWheel3D nodes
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
		w.wheel_rest_length = 0.22
		w.suspension_travel = specs["susp_travel"]
		w.suspension_stiffness = specs["susp_stiffness"]
		w.suspension_max_force = float(specs["mass"]) * 9.81 * 1.4
		w.damping_compression = specs["damping_comp"]
		w.damping_relaxation = specs["damping_relax"]
		w.wheel_friction_slip = specs["friction_slip"]
		w.wheel_roll_influence = 0.12
		add_child(w)
		BusBuilder.add_wheel_mesh(w, r, 0.36 if wd[3] else 0.32)
		_wheels.append(w)

	# Build detailed visual body + hollow cabin + door + steering + lights
	parts = BusBuilder.build_bus_visuals(self, bus_type)
	_apply_headlights()

	# Camera attached as top-level child so chase cam smoothly lags!
	cam = Camera3D.new()
	cam.name = "BusCamera"
	cam.current = true
	cam.far = 900.0
	cam.fov = 66.0
	cam.top_level = true
	add_child(cam)

	_last_pos = global_position
	AudioManager.start_engine(bus_type)

func _physics_process(delta: float) -> void:
	if _horn_cooldown > 0.0:
		_horn_cooldown -= delta
	if _collision_cd > 0.0:
		_collision_cd -= delta

	# Forward direction of our bus mesh is local -Z
	var fwd := -global_transform.basis.z
	forward_speed_ms = linear_velocity.dot(fwd)
	speed_kmh = absf(forward_speed_ms) * 3.6

	# Read keyboard fallback combined with touch HUD and direct overrides
	var kb_t := Input.get_action_strength("throttle")
	var kb_b := Input.get_action_strength("brake")
	var kb_l := Input.get_action_strength("steer_left")
	var kb_r := Input.get_action_strength("steer_right")
	var t_in := maxf(maxf(ctrl_throttle, touch_throttle), kb_t)
	var b_in := maxf(maxf(ctrl_brake, touch_brake), kb_b)
	var s_in := clampf(ctrl_steer + touch_steer + (kb_r - kb_l), -1.0, 1.0)

	# Keep bus safely stopped when door is open (real Indian safety interlock feel!)
	var max_spd: float = specs["max_speed_kmh"]
	var rev_spd: float = specs["reverse_speed_kmh"]
	var ef: float = specs["engine_force"]
	var bf: float = specs["brake_force"]

	# Compute target engine force (in Godot 4, negative engine_force drives local -Z forward!)
	var applied_engine := 0.0
	var applied_brake := 0.0
	if door_open and speed_kmh < 6.0:
		applied_brake = bf * 0.9
	elif gear == 1:
		if b_in > 0.05:
			applied_brake = bf * b_in
		elif t_in > 0.05 and forward_speed_ms * 3.6 < max_spd:
			# Torque tapering near top speed
			var ratio := clampf(1.0 - (forward_speed_ms * 3.6) / (max_spd + 10.0), 0.15, 1.0)
			applied_engine = -ef * t_in * ratio
		elif t_in <= 0.05:
			applied_brake = bf * 0.08  # subtle rolling resistance
	elif gear == -1:
		if b_in > 0.05:
			applied_brake = bf * b_in
		elif t_in > 0.05 and -forward_speed_ms * 3.6 < rev_spd:
			applied_engine = ef * t_in * 0.65
		else:
			applied_brake = bf * 0.12
	else:
		applied_brake = bf * (0.1 + b_in * 0.9)

	# Out of fuel limp protection
	if GameState.fuel_liters <= 0.05 and t_in > 0.05:
		applied_engine = 0.0

	# Fuel consumption proportional to distance moved
	var dist_step := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if dist_step > 0.005 and dist_step < 15.0:
		var burn := dist_step * float(specs["fuel_rate"]) * (0.7 + t_in * 0.5)
		GameState.fuel_liters = maxf(0.0, GameState.fuel_liters - burn)

	# Speed-sensitive steering (note: positive steering turns LEFT in Godot VehicleBody3D when moving +Z;
	# Wait — test sign carefully: when driving -Z forward, right-hand steering wheel turns RIGHT (+X) -> negative steering angle?
	# We'll verify this directly in qa_verify.gd!)
	var spd_factor := clampf(speed_kmh / 80.0, 0.0, 1.0)
	var max_steer := lerpf(specs["max_steer_low"], specs["max_steer_high"], spd_factor)
	# For bus facing -Z: s_in = +1 (right) maps to -max_steer, s_in = -1 (left) maps to +max_steer
	var target_steer := -s_in * max_steer
	steering = lerpf(steering, target_steer, clampf(delta * 5.2, 0.0, 1.0))
	engine_force = applied_engine
	brake = applied_brake

	# Simulated 5-speed automatic gear indicator
	if gear == -1:
		current_display_gear = -1
	elif gear == 0:
		current_display_gear = 0
	else:
		current_display_gear = clampi(int(speed_kmh / 18.0) + 1, 1, 5)

	# Air-brake hiss on heavy braking release / stop
	var braking_now := b_in > 0.35 and speed_kmh > 10.0
	if _was_braking and not braking_now and speed_kmh < 18.0:
		AudioManager.play_sfx("air_brake", randf_range(0.92, 1.08))
	_was_braking = braking_now

	# Brake lights brighten when braking
	var tail_mat: StandardMaterial3D = parts.get("tail_mat")
	if tail_mat != null:
		tail_mat.emission_energy_multiplier = 2.6 if (b_in > 0.1 or door_open) else 0.55

	# Rotate steering wheel mesh realistically!
	var sp: Node3D = parts.get("steering_pivot")
	if sp != null:
		sp.rotation.z = lerpf(sp.rotation.z, -s_in * 1.45, clampf(delta * 8.0, 0.0, 1.0))

	# Engine sound update
	AudioManager.update_engine_pitch(speed_kmh, t_in if gear != 0 else 0.0)

	# Pneumatic door fold animation
	var target_door := 1.0 if door_open else 0.0
	door_anim = lerpf(door_anim, target_door, clampf(delta * 4.5, 0.0, 1.0))
	var pf: Node3D = parts.get("door_pivot_front")
	var pr: Node3D = parts.get("door_pivot_rear")
	if pf != null:
		pf.rotation.y = door_anim * -1.32
	if pr != null:
		pr.rotation.y = door_anim * 1.32

	# Turn indicators & hazard blink
	_update_indicators(delta)

	# Keep trip timer ticking while playing
	if not GameState.trip_finished:
		GameState.trip_time_sec += delta

func _process(delta: float) -> void:
	_update_camera(delta)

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
		var back_vec := basis_bus * (orbit * Vector3(0.0, 4.9, 13.8))
		target_pos = global_position + back_vec
		target_pos.y = maxf(target_pos.y, 1.4)
		target_look = global_position + Vector3(0.0, 2.35, 0.0) + (-basis_bus.z * 3.5)
		cam.fov = lerpf(cam.fov, 64.0 + clampf(speed_kmh / 110.0, 0.0, 1.0) * 10.0, clampf(delta * 4.0, 0.0, 1.0))
	elif cam_mode == CamMode.CABIN_360:
		var eye_local: Vector3 = specs["driver_eye"]
		target_pos = global_transform * eye_local
		var look_dir := basis_bus * (Basis(Vector3.UP, look_yaw) * Basis(Vector3.RIGHT, clampf(look_pitch, -0.75, 0.72)) * Vector3(0, 0, -1))
		target_look = target_pos + look_dir * 12.0
		cam.fov = lerpf(cam.fov, 76.0, clampf(delta * 8.0, 0.0, 1.0))
	elif cam_mode == CamMode.ROOF_WIDE:
		target_pos = global_position + basis_bus * Vector3(0.0, 9.6, 17.5)
		target_look = global_position + (-basis_bus.z * 6.5)
		cam.fov = lerpf(cam.fov, 62.0, clampf(delta * 6.0, 0.0, 1.0))
	else: # BUMPER
		target_pos = global_transform * Vector3(0.0, 1.25, -specs["length"] * 0.5 - 0.15)
		target_look = target_pos + (-basis_bus.z * 25.0)
		cam.fov = lerpf(cam.fov, 72.0 + clampf(speed_kmh / 100.0, 0.0, 1.0) * 8.0, clampf(delta * 6.0, 0.0, 1.0))

	if not _cam_initialized or cam_mode == CamMode.CABIN_360 or cam_mode == CamMode.BUMPER:
		_cam_current_pos = target_pos
		_cam_initialized = true
	else:
		_cam_current_pos = _cam_current_pos.lerp(target_pos, clampf(delta * 6.8, 0.0, 1.0))
	cam.global_position = _cam_current_pos
	cam.look_at(target_look, Vector3.UP)

func add_camera_look(dx: float, dy: float) -> void:
	look_yaw -= dx * 0.0052
	look_pitch = clampf(look_pitch - dy * 0.0042, -0.75, 0.65)

func cycle_camera() -> void:
	cam_mode = (cam_mode + 1) % 4
	look_yaw = 0.0
	look_pitch = -0.04 if cam_mode == CamMode.CABIN_360 else -0.06
	camera_changed.emit(CAM_NAMES[cam_mode])

func get_camera_mode_name() -> String:
	return CAM_NAMES[cam_mode]

func toggle_door() -> bool:
	if not door_open and speed_kmh > 10.0:
		GameState.show_toast("Bus roko pehle! (Stop <10 km/h to open door)", Color(1.0, 0.72, 0.30))
		return door_open
	door_open = not door_open
	AudioManager.play_sfx("door", 1.0 if door_open else 0.88)
	door_state_changed.emit(door_open)
	return door_open

func blast_horn() -> void:
	if _horn_cooldown > 0.0:
		return
	_horn_cooldown = 0.45
	AudioManager.play_sfx("horn", randf_range(0.96, 1.04))
	horn_blasted.emit()

func toggle_headlights() -> void:
	headlights_on = not headlights_on
	_apply_headlights()

func _apply_headlights() -> void:
	var hnodes: Array = parts.get("headlight_nodes", [])
	for n in hnodes:
		if n is SpotLight3D:
			n.visible = headlights_on
	var hmats: Array = parts.get("headlight_mats", [])
	for m in hmats:
		if m is StandardMaterial3D:
			m.emission_energy_multiplier = 2.6 if headlights_on else 0.1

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

func update_seated_visuals(count: int) -> void:
	var nodes: Array = parts.get("seated_nodes", [])
	for i in range(nodes.size()):
		(nodes[i] as Node3D).visible = (i < count)

func get_door_world_pos() -> Vector3:
	return global_transform * Vector3(specs["door_x"] - 1.1, 0.0, specs["door_z"])

func _on_body_entered(body: Node) -> void:
	if _collision_cd <= 0.0 and speed_kmh > 14.0 and not body.is_in_group("ground"):
		_collision_cd = 1.6
		GameState.collisions += 1
		AudioManager.play_sfx("air_brake", 0.7)
		GameState.show_toast("Dhyan se chalao! Takkar (-Smooth Bonus)", Color(1.0, 0.45, 0.35))
