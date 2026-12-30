extends Node3D
## Real CC0 Quaternius 49-bone skeletal human passenger (eyes, face, hair, hands, shoes!)
## driven by smooth procedural Skeleton3D poses: WALK, CLIMB (stairs!), WAVE, SIT, CHAI, IDLE.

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

	var path: String = GLB_PATHS[variant % GLB_PATHS.size()]
	var ps := _load_char_scene(path)
	if ps != null:
		_model_root = ps.instantiate() as Node3D
		# Quaternius GLBs have internal 100x scale -> ~1.87m -> scale 0.92 gives realistic ~1.72m!
		_model_root.scale = Vector3.ONE * 0.92
		_model_root.rotation.y = PI # Face local -Z forward!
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

		# Subtle Indian kulhad cup prop shown during State.CHAI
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
	else:
		# Fallback tiny capsule if GLB ever missing
		var mi := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.24
		cap.height = 1.65
		mi.mesh = cap
		mi.position = Vector3(0, 0.85, 0)
		add_child(mi)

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

func _apply_bone(bone_name: String, euler_rad: Vector3, weight: float) -> void:
	if _skel == null or not _bone_idx.has(bone_name):
		return
	var idx: int = _bone_idx[bone_name]
	var base: Quaternion = _base_rot[bone_name]
	var target := base * Quaternion.from_euler(euler_rad)
	var cur := _skel.get_bone_pose_rotation(idx)
	_skel.set_bone_pose_rotation(idx, cur.slerp(target, minf(1.0, weight)))

func _process(delta: float) -> void:
	anim_phase += delta * (8.2 if state == State.WALK else (6.5 if state == State.CLIMB else 3.2))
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
			# Automatically lift knees high while stepping vertically up/down bus stairs!
			state = State.CLIMB if absf(to.y) > 0.05 else _wp_mode

	_update_skeleton_pose(delta)

func _update_skeleton_pose(delta: float) -> void:
	if _skel == null:
		return
	var ph := anim_phase
	var w := delta * 11.0
	match state:
		State.WALK:
			var amp := 0.52
			_apply_bone("Abdomen", Vector3(0.05, 0, sin(ph) * 0.03), w)
			_apply_bone("Chest", Vector3(0.04, sin(ph) * 0.06, 0), w)
			_apply_bone("Head", Vector3(-0.04, sin(ph * 0.5) * 0.06, 0), w)
			_apply_bone("UpperLeg.L", Vector3(sin(ph) * amp, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(maxf(0.0, -sin(ph)) * amp * 0.9, 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(-sin(ph) * amp, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(maxf(0.0, sin(ph)) * amp * 0.9, 0, 0), w)
			# Natural relaxed arms hanging down slightly forward while swinging
			_apply_bone("UpperArm.L", Vector3(-sin(ph) * 0.34, 0, -1.18), w)
			_apply_bone("LowerArm.L", Vector3(-0.22, 0, 0), w)
			_apply_bone("UpperArm.R", Vector3(sin(ph) * 0.34, 0, 1.18), w)
			_apply_bone("LowerArm.R", Vector3(-0.22, 0, 0), w)
			if _model_root != null:
				_model_root.position.y = absf(sin(ph)) * 0.035
		State.CLIMB:
			# High-knee bus stair climbing animation!
			var amp_c := 0.85
			_apply_bone("Abdomen", Vector3(0.16, 0, 0), w)
			_apply_bone("Chest", Vector3(0.12, 0, 0), w)
			_apply_bone("UpperLeg.L", Vector3(0.35 + sin(ph) * amp_c * 0.65, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(maxf(0.0, 0.45 - sin(ph) * 0.75), 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(0.35 - sin(ph) * amp_c * 0.65, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(maxf(0.0, 0.45 + sin(ph) * 0.75), 0, 0), w)
			_apply_bone("UpperArm.L", Vector3(-0.45, 0, -0.95), w)
			_apply_bone("UpperArm.R", Vector3(-0.55, 0, 0.95), w) # Reaching gently for grab rail!
			if _model_root != null:
				_model_root.position.y = 0.02
		State.WAVE:
			_apply_bone("Abdomen", Vector3(0, 0, 0), w)
			_apply_bone("Chest", Vector3(-0.04, 0, 0), w)
			_apply_bone("UpperLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("UpperArm.L", Vector3(0, 0, -1.24), w)
			_apply_bone("LowerArm.L", Vector3(-0.12, 0, 0), w)
			# Energetic overhead waving right hand!
			_apply_bone("UpperArm.R", Vector3(-0.25, 0, -0.75 + sin(ph * 2.5) * 0.36), w)
			_apply_bone("LowerArm.R", Vector3(-0.35, 0, sin(ph * 2.5) * 0.28), w)
			if _model_root != null:
				_model_root.position.y = 0.0
		State.SIT:
			# Natural seated pose (hips lowered to seat cushion, knees bent 90°!)
			_apply_bone("Abdomen", Vector3(-0.05, 0, 0), w)
			_apply_bone("Chest", Vector3(-0.04, 0, 0), w)
			_apply_bone("UpperLeg.L", Vector3(-1.42, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(1.42, 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(-1.42, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(1.42, 0, 0), w)
			_apply_bone("UpperArm.L", Vector3(-0.35, 0, -1.12), w)
			_apply_bone("LowerArm.L", Vector3(-0.65, 0, 0), w)
			_apply_bone("UpperArm.R", Vector3(-0.35, 0, 1.12), w)
			_apply_bone("LowerArm.R", Vector3(-0.65, 0, 0), w)
			if _model_root != null:
				_model_root.position.y = -0.36
		State.CHAI:
			_apply_bone("UpperLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("UpperArm.L", Vector3(0, 0, -1.24), w)
			# Right arm lifts kulhad chai cup toward mouth periodically!
			var sip := sin(ph * 0.7) * 0.25
			_apply_bone("UpperArm.R", Vector3(-0.95 + sip, 0, 0.92), w)
			_apply_bone("LowerArm.R", Vector3(-0.85, 0, 0), w)
			if _model_root != null:
				_model_root.position.y = 0.0
		_:
			_apply_bone("Abdomen", Vector3(0, 0, 0), w)
			_apply_bone("Chest", Vector3(0, sin(ph * 0.5) * 0.02, 0), w)
			_apply_bone("UpperLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.L", Vector3(0, 0, 0), w)
			_apply_bone("UpperLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("LowerLeg.R", Vector3(0, 0, 0), w)
			_apply_bone("UpperArm.L", Vector3(0, 0, -1.24), w)
			_apply_bone("LowerArm.L", Vector3(-0.12, 0, 0), w)
			_apply_bone("UpperArm.R", Vector3(0, 0, 1.24), w)
			_apply_bone("LowerArm.R", Vector3(-0.12, 0, 0), w)
			if _model_root != null:
				_model_root.position.y = 0.0
