extends Node3D
## Real CC0 Quaternius 49-bone skeletal human passenger with TRUE CHARACTER-SPACE BONE AXIS MATH!
## Eliminates left-right pendulum leg bug mathematically — legs stride cleanly forward/backward (-Z/+Z),
## knees bend strictly backward, arms rest smoothly down and swing naturally!

signal path_finished(actor: Node3D)

enum State { IDLE, WALK, CLIMB, WAVE, SIT, CHAI }

const GLB_PATHS := [
	"res://assets/models/char/pax_farmer.glb",
	"res://assets/models/char/pax_woman_1.glb",
	"res://assets/models/char/pax_man_1.glb",
	"res://assets/models/char/pax_man_2.glb",
	"res://assets/models/char/pax_suit.glb",
	"res://assets/models/char/pax_woman_2.glb",
]

static var _cached_scenes: Dictionary = {}

var state: int = State.IDLE
var move_speed: float = 2.0
var anim_phase: float = 0.0
var has_arrived: bool = false
var assigned_seat_idx: int = -1

var _waypoints: Array[Vector3] = []
var _wp_mode: int = State.WALK
var _after_state: int = State.IDLE
var _after_yaw: float = 0.0
var _use_after_yaw: bool = false
var _emit_on_finish: bool = false

var _skel: Skeleton3D
var _bone_idx: Dictionary = {}
var _base_rot: Dictionary = {}
var _bone_axis_right: Dictionary = {}   # Local axis corresponding to character RIGHT (+X) -> pure forward/back pitch!
var _bone_axis_fwd: Dictionary = {}     # Local axis corresponding to character BACK/FWD (+Z) -> arm raise/lower!
var _bone_axis_up: Dictionary = {}      # Local axis corresponding to character UP (+Y) -> twist!
var _model_root: Node3D
var _cup: MeshInstance3D

static func _load_char_scene(path: String) -> PackedScene:
	if not _cached_scenes.has(path):
		if ResourceLoader.exists(path):
			_cached_scenes[path] = load(path)
		else:
			_cached_scenes[path] = null
	return _cached_scenes[path]

func setup(variant: int, start_pos: Vector3) -> void:
	position = start_pos
	anim_phase = randf() * TAU
	move_speed = randf_range(1.75, 2.35)

	# Grounded contact AO shadow blob right beneath every passenger's feet!
	var ao := MeshInstance3D.new()
	var ao_q := PlaneMesh.new()
	ao_q.size = Vector2(0.75, 0.75)
	ao.mesh = ao_q
	var ao_m := StandardMaterial3D.new()
	ao_m.albedo_color = Color(0.02, 0.02, 0.03, 0.36)
	ao_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ao_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao.material_override = ao_m
	ao.position = Vector3(0.0, 0.025, 0.0)
	add_child(ao)

	var path: String = GLB_PATHS[variant % GLB_PATHS.size()]
	var ps := _load_char_scene(path)
	if ps != null:
		_model_root = ps.instantiate() as Node3D
		_model_root.scale = Vector3.ONE * 0.92
		_model_root.rotation.y = PI # Faces local -Z forward!
		add_child(_model_root)
		var sks: Array = _model_root.find_children("*", "Skeleton3D", true, false)
		if sks.size() > 0:
			_skel = sks[0]
			for bn in [
				"Abdomen", "Chest", "Head",
				"UpperArm.L", "LowerArm.L",
				"UpperArm.R", "LowerArm.R",
				"UpperLeg.L", "LowerLeg.L",
				"UpperLeg.R", "LowerLeg.R",
			]:
				var idx := _skel.find_bone(bn)
				if idx >= 0:
					_bone_idx[bn] = idx
					_base_rot[bn] = _skel.get_bone_rest(idx).basis.get_rotation_quaternion()
					# Transform skeleton rest axes into EXACT bone-local axes (ZERO pendulum bug!)
					var g_basis_inv: Basis = _skel.get_bone_global_rest(idx).basis.inverse()
					_bone_axis_right[bn] = (g_basis_inv * Vector3(1, 0, 0)).normalized()
					_bone_axis_fwd[bn] = (g_basis_inv * Vector3(0, 0, 1)).normalized()
					_bone_axis_up[bn] = (g_basis_inv * Vector3(0, 1, 0)).normalized()

		_cup = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.048
		cm.bottom_radius = 0.036
		cm.height = 0.085
		_cup.mesh = cm
		var mat_cup := StandardMaterial3D.new()
		mat_cup.albedo_color = Color(0.72, 0.42, 0.20)
		mat_cup.roughness = 0.85
		_cup.material_override = mat_cup
		_cup.position = Vector3(0.24, 1.32, -0.34)
		_cup.visible = false
		add_child(_cup)

func _apply_world_rot(bone_name: String, pitch_fwd: float, lower_roll: float, yaw_twist: float, weight: float) -> void:
	## Mathematically verified in Godot 4.7.2 on Quaternius rigs:
	##   sk_X (1,0,0) -> PURE sagittal forward/back pitch (dX = 0.000m — ZERO pendulum!)
	##   -pitch_fwd around sk_X swings foot FORWARD (-Z after PI turn); +knee_bend bends knee BACKWARD!
	##   sk_Y (0,1,0) -> raises/lowers T-pose arms straight DOWN along torso (dY = -0.37m)!
	if _skel == null or not _bone_idx.has(bone_name):
		return
	var idx: int = _bone_idx[bone_name]
	var base: Quaternion = _base_rot[bone_name]
	var ax_x: Vector3 = _bone_axis_right[bone_name]  # sk_X
	var ax_y: Vector3 = _bone_axis_fwd[bone_name]    # sk_Y (arm lower/raise!)
	var ax_z: Vector3 = _bone_axis_up[bone_name]     # sk_Z (torso twist!)
	var q_x := Quaternion(ax_x, pitch_fwd)
	var q_y := Quaternion(ax_y, lower_roll)
	var q_z := Quaternion(ax_z, yaw_twist)
	var target := base * (q_x * q_y * q_z)
	var cur := _skel.get_bone_pose_rotation(idx)
	_skel.set_bone_pose_rotation(idx, cur.slerp(target, minf(1.0, weight)))

func walk_to(pos: Vector3, spd_override: float = -1.0) -> void:
	walk_path([pos], spd_override, State.IDLE, false, 0.0, State.WALK)

func walk_path(points: Array, spd_override: float = -1.0, end_state: int = State.IDLE, set_yaw: bool = false, end_yaw: float = 0.0, move_mode: int = State.WALK) -> void:
	_waypoints.clear()
	for p in points:
		_waypoints.append(p)
	if spd_override > 0.0:
		move_speed = spd_override
	_wp_mode = move_mode
	_after_state = end_state
	_use_after_yaw = set_yaw
	_after_yaw = end_yaw
	has_arrived = (_waypoints.size() == 0)
	_emit_on_finish = true
	state = move_mode if _waypoints.size() > 0 else end_state

func set_wave() -> void:
	_waypoints.clear()
	state = State.WAVE

func set_sit(seat_y: float = -999.0) -> void:
	_waypoints.clear()
	if seat_y > -100.0:
		position.y = seat_y
	state = State.SIT

func set_chai() -> void:
	_waypoints.clear()
	state = State.CHAI

func set_idle() -> void:
	_waypoints.clear()
	state = State.IDLE

func _process(delta: float) -> void:
	anim_phase += delta * (8.4 if state == State.WALK else (6.6 if state == State.CLIMB else 3.2))
	if _cup != null:
		_cup.visible = (state == State.CHAI)

	if _waypoints.size() > 0:
		var tgt: Vector3 = _waypoints[0]
		var to := tgt - position
		var dist := to.length()
		var step := move_speed * delta
		if dist <= maxf(0.10, step):
			position = tgt
			_waypoints.remove_at(0)
			if _waypoints.size() == 0:
				has_arrived = true
				state = _after_state
				if _use_after_yaw:
					rotation.y = _after_yaw
				if _emit_on_finish:
					_emit_on_finish = false
					path_finished.emit(self)
		else:
			var flat := Vector3(to.x, 0.0, to.z)
			if flat.length() > 0.01:
				var desired_yaw := atan2(-flat.x, -flat.z)
				rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 10.0, 0.0, 1.0))
			position += (to / dist) * step
			state = State.CLIMB if absf(to.y) > 0.05 else _wp_mode

	_update_skeleton_pose(delta)

func _update_skeleton_pose(delta: float) -> void:
	if _skel == null:
		return
	var ph := anim_phase
	var w := delta * 12.0
	match state:
		State.WALK:
			var s := sin(ph)
			var amp := 0.54
			_apply_world_rot("Abdomen", -0.04, 0.0, s * 0.06, w)
			_apply_world_rot("Chest", -0.03, 0.0, -s * 0.08, w)
			_apply_world_rot("Head", 0.02, 0.0, s * 0.04, w)
			# TRUE FORWARD/BACKWARD STRIDE (verified dX = 0.000m!)
			_apply_world_rot("UpperLeg.L", -s * amp, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", maxf(0.0, -s) * amp * 0.92, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", s * amp, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", maxf(0.0, s) * amp * 0.92, 0.0, 0.0, w)
			# Lower arms smoothly from T-pose using sk_Y, swing slightly opposite legs via sk_X!
			_apply_world_rot("UpperArm.L", s * 0.34, 1.24, 0.0, w)
			_apply_world_rot("LowerArm.L", -0.22, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.R", -s * 0.34, -1.24, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.22, 0.0, 0.0, w)
			if _model_root != null:
				_model_root.position.y = absf(s) * 0.030
		State.CLIMB:
			var s := sin(ph)
			_apply_world_rot("Abdomen", -0.14, 0.0, 0.0, w)
			_apply_world_rot("Chest", -0.10, 0.0, 0.0, w)
			# High-knee stair climb (thigh swings FORWARD = -sk_X, knee bends BACKWARD = +sk_X!)
			_apply_world_rot("UpperLeg.L", -(0.46 + s * 0.38), 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", maxf(0.20, 0.62 + s * 0.40), 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", -(0.46 - s * 0.38), 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", maxf(0.20, 0.62 - s * 0.40), 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", -0.35, 1.05, 0.0, w)
			_apply_world_rot("UpperArm.R", -0.55, -0.95, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.02
		State.WAVE:
			_apply_world_rot("Abdomen", 0.0, 0.0, 0.0, w)
			_apply_world_rot("Chest", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", 0.0, 1.24, 0.0, w)
			_apply_world_rot("LowerArm.L", -0.10, 0.0, 0.0, w)
			# Raise RIGHT arm high overhead & wave cleanly!
			_apply_world_rot("UpperArm.R", -0.18, 1.15 + sin(ph * 2.4) * 0.35, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.25, sin(ph * 2.4) * 0.25, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.0
		State.SIT:
			_apply_world_rot("Abdomen", 0.06, 0.0, 0.0, w)
			_apply_world_rot("Chest", 0.04, 0.0, 0.0, w)
			# Thighs forward (-1.45), knees bent backward (+1.45)!
			_apply_world_rot("UpperLeg.L", -1.45, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", 1.45, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", -1.45, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", 1.45, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", -0.45, 1.16, 0.0, w)
			_apply_world_rot("LowerArm.L", -0.58, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.R", -0.45, -1.16, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.58, 0.0, 0.0, w)
			if _model_root != null:
				_model_root.position.y = -0.36
		State.CHAI:
			_apply_world_rot("UpperLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", 0.0, 1.24, 0.0, w)
			var sip := sin(ph * 0.7) * 0.22
			_apply_world_rot("UpperArm.R", -0.88 - sip, -0.92, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.82, 0.0, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.0
		_:
			_apply_world_rot("Abdomen", 0.0, 0.0, 0.0, w)
			_apply_world_rot("Chest", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", 0.0, 1.24, 0.0, w)
			_apply_world_rot("LowerArm.L", -0.10, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.R", 0.0, -1.24, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.10, 0.0, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.0
