extends CharacterBody3D
## Real CC0 Quaternius 49-bone skeletal human passenger upgraded to CharacterBody3D physics!
## - move_and_slide(), gravity, floor_max_angle, floor_snap_length on world ground
## - Per-character outfit recoloring via mesh.surface_get_material().duplicate() + set_surface_override_material()
## - BoneAttachment3D on Hand.R (clay chai cup) & Hand.L (Quaternius bag/backpack/bottle prop)
## - Mathematically verified ZERO-pendulum forward/back leg stride + idle breathing!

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

const INDIAN_OUTFIT_PALETTE := [
	Color(0.86, 0.38, 0.14), # Saffron / Marigold kurta
	Color(0.09, 0.44, 0.54), # Peacock Teal
	Color(0.58, 0.14, 0.22), # Royal Maroon
	Color(0.14, 0.24, 0.48), # Indigo Navy
	Color(0.84, 0.64, 0.16), # Mustard Yellow
	Color(0.24, 0.44, 0.22), # Olive Green
	Color(0.76, 0.22, 0.48), # Rani Pink
	Color(0.88, 0.84, 0.74), # Cotton Cream
]

const HELD_PROPS := [
	"res://assets/models/props/bag.glb",
	"res://assets/models/props/pouch.glb",
	"res://assets/models/props/water_bottle.glb",
]

const GRAVITY := 18.0
const ModelLib = preload("res://scripts/core/model_library.gd")

static var _cached_scenes: Dictionary = {}

var state: int = State.IDLE
var move_speed: float = 2.0
var anim_phase: float = 0.0
var has_arrived: bool = false
var assigned_seat_idx: int = -1
var use_physics_walk: bool = true

var _waypoints: Array[Vector3] = []
var _wp_mode: int = State.WALK
var _after_state: int = State.IDLE
var _after_yaw: float = 0.0
var _use_after_yaw: bool = false
var _emit_on_finish: bool = false
var _stuck_timer: float = 0.0
var _last_check_pos: Vector3 = Vector3.ZERO

var _skel: Skeleton3D
var _bone_idx: Dictionary = {}
var _base_rot: Dictionary = {}
var _bone_axis_right: Dictionary = {}
var _bone_axis_fwd: Dictionary = {}
var _bone_axis_up: Dictionary = {}
var _model_root: Node3D
var _cup_attach: BoneAttachment3D
var _bag_attach: BoneAttachment3D
var _col_shape: CollisionShape3D


static func _load_char_scene(path: String) -> PackedScene:
	if not _cached_scenes.has(path):
		_cached_scenes[path] = load(path) if ResourceLoader.exists(path) else null
	return _cached_scenes[path]


func setup(variant: int, start_pos: Vector3) -> void:
	position = start_pos
	_last_check_pos = start_pos
	anim_phase = randf() * TAU
	move_speed = randf_range(1.75, 2.35)

	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25

	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.65
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, 0.85, 0.0)
	add_child(_col_shape)

	# Grounded contact AO shadow blob beneath every passenger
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

		_recolor_outfit(_model_root, variant)

		var sks: Array = _model_root.find_children("*", "Skeleton3D", true, false)
		if sks.size() > 0:
			_skel = sks[0]
			for bn in [
				"Abdomen", "Chest", "Head",
				"UpperArm.L", "LowerArm.L", "Hand.L",
				"UpperArm.R", "LowerArm.R", "Hand.R",
				"UpperLeg.L", "LowerLeg.L",
				"UpperLeg.R", "LowerLeg.R",
			]:
				var idx := _skel.find_bone(bn)
				if idx >= 0:
					_bone_idx[bn] = idx
					_base_rot[bn] = _skel.get_bone_rest(idx).basis.get_rotation_quaternion()
					var g_basis_inv: Basis = _skel.get_bone_global_rest(idx).basis.inverse()
					_bone_axis_right[bn] = (g_basis_inv * Vector3(1, 0, 0)).normalized()
					_bone_axis_fwd[bn] = (g_basis_inv * Vector3(0, 0, 1)).normalized()
					_bone_axis_up[bn] = (g_basis_inv * Vector3(0, 1, 0)).normalized()

			_attach_hand_props(variant)


func _recolor_outfit(root: Node3D, variant: int) -> void:
	var shirt_col: Color = INDIAN_OUTFIT_PALETTE[variant % INDIAN_OUTFIT_PALETTE.size()]
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for si in range(mi.mesh.get_surface_count()):
			var base_mat := mi.mesh.surface_get_material(si)
			if base_mat is StandardMaterial3D:
				var mname := base_mat.resource_name.to_lower()
				var dup := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				if mname.contains("purple") or mname.contains("lightblue") or mname.contains("lightbrown") or mname.contains("limegreen") or mname == "suit":
					dup.albedo_color = shirt_col
				elif mname.contains("white") and (variant % 3 == 1):
					dup.albedo_color = shirt_col.lightened(0.28)
				mi.set_surface_override_material(si, dup)


func _attach_hand_props(variant: int) -> void:
	if _skel == null:
		return
	# Hand.R -> Clay kulhad chai cup (visible in CHAI state)
	if _bone_idx.has("Hand.R"):
		_cup_attach = BoneAttachment3D.new()
		_cup_attach.bone_name = "Hand.R"
		_skel.add_child(_cup_attach)
		var cup := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.048
		cm.bottom_radius = 0.036
		cm.height = 0.09
		cup.mesh = cm
		var mat_cup := StandardMaterial3D.new()
		mat_cup.albedo_color = Color(0.72, 0.42, 0.20)
		mat_cup.roughness = 0.85
		cup.material_override = mat_cup
		cup.position = Vector3(0.0, 0.08, 0.0)
		cup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cup_attach.add_child(cup)
		_cup_attach.visible = (state == State.CHAI)

	# Hand.L -> Real CC0 Quaternius bag/pouch/water bottle on most passengers
	if _bone_idx.has("Hand.L") and (variant % 2 == 0):
		var prop_path: String = HELD_PROPS[variant % HELD_PROPS.size()]
		if ResourceLoader.exists(prop_path):
			_bag_attach = BoneAttachment3D.new()
			_bag_attach.bone_name = "Hand.L"
			_skel.add_child(_bag_attach)
			ModelLib.spawn_prop(_bag_attach, prop_path, Vector3(0.0, -0.10, 0.0), 0.34, Vector3.ZERO, 0.0, false, false, true)


func set_physics_enabled(enabled: bool) -> void:
	use_physics_walk = enabled
	if _col_shape != null:
		_col_shape.disabled = not enabled


func _apply_world_rot(bone_name: String, pitch_fwd: float, lower_roll: float, yaw_twist: float, weight: float) -> void:
	if _skel == null or not _bone_idx.has(bone_name):
		return
	var idx: int = _bone_idx[bone_name]
	var base: Quaternion = _base_rot[bone_name]
	var ax_x: Vector3 = _bone_axis_right[bone_name]
	var ax_y: Vector3 = _bone_axis_fwd[bone_name]
	var ax_z: Vector3 = _bone_axis_up[bone_name]
	var target := base * (Quaternion(ax_x, pitch_fwd) * Quaternion(ax_y, lower_roll) * Quaternion(ax_z, yaw_twist))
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
	_stuck_timer = 0.0
	_last_check_pos = position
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


func _physics_process(delta: float) -> void:
	anim_phase += delta * (8.4 if state == State.WALK else (6.6 if state == State.CLIMB else 3.2))
	if _cup_attach != null:
		_cup_attach.visible = (state == State.CHAI)

	if _waypoints.size() > 0:
		var tgt: Vector3 = _waypoints[0]
		var to := tgt - position
		var dist := to.length()
		var step := move_speed * delta
		if dist <= maxf(0.14, step):
			if use_physics_walk:
				position.x = tgt.x
				position.z = tgt.z
			else:
				position = tgt
			_waypoints.remove_at(0)
			_stuck_timer = 0.0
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

			if use_physics_walk and absf(to.y) <= 0.15:
				var dir_f := flat.normalized()
				var vy := velocity.y
				if not is_on_floor():
					vy = maxf(-20.0, vy - GRAVITY * delta)
				else:
					vy = -0.1
				velocity = Vector3(dir_f.x * move_speed, vy, dir_f.z * move_speed)
				move_and_slide()
				# Stuck recovery: gently step laterally if blocked by curb/pillar
				_stuck_timer += delta
				if _stuck_timer > 0.8:
					if position.distance_to(_last_check_pos) < 0.15:
						var nudge := Vector3(-dir_f.z, 0.0, dir_f.x) * 0.45
						velocity = Vector3(nudge.x, vy, nudge.z)
						move_and_slide()
					_last_check_pos = position
					_stuck_timer = 0.0
				state = _wp_mode
			else:
				position += (to / dist) * step
				state = State.CLIMB if absf(to.y) > 0.05 else _wp_mode
	elif use_physics_walk and state != State.SIT:
		var vy := velocity.y
		if not is_on_floor():
			vy = maxf(-20.0, vy - GRAVITY * delta)
		else:
			vy = -0.1
		velocity = Vector3(0.0, vy, 0.0)
		move_and_slide()

	_update_skeleton_pose(delta)


func _update_skeleton_pose(delta: float) -> void:
	if _skel == null:
		return
	var ph := anim_phase
	var w := delta * 12.0
	var breath := sin(ph * 0.55) * 0.025
	match state:
		State.WALK:
			var s := sin(ph)
			var amp := 0.54
			_apply_world_rot("Abdomen", -0.04, 0.0, s * 0.06, w)
			_apply_world_rot("Chest", -0.03 + breath, 0.0, -s * 0.08, w)
			_apply_world_rot("Head", 0.02, 0.0, s * 0.04, w)
			_apply_world_rot("UpperLeg.L", -s * amp, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", maxf(0.0, -s) * amp * 0.92, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", s * amp, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", maxf(0.0, s) * amp * 0.92, 0.0, 0.0, w)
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
			_apply_world_rot("UpperLeg.L", -(0.46 + s * 0.38), 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", maxf(0.20, 0.62 + s * 0.40), 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", -(0.46 - s * 0.38), 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", maxf(0.20, 0.62 - s * 0.40), 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", -0.35, 1.05, 0.0, w)
			_apply_world_rot("UpperArm.R", -0.55, -0.95, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.02
		State.WAVE:
			_apply_world_rot("Abdomen", breath * 0.5, 0.0, 0.0, w)
			_apply_world_rot("Chest", breath, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.L", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("LowerLeg.R", 0.0, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.L", 0.0, 1.24, 0.0, w)
			_apply_world_rot("LowerArm.L", -0.10, 0.0, 0.0, w)
			_apply_world_rot("UpperArm.R", -0.18, 1.15 + sin(ph * 2.4) * 0.35, 0.0, w)
			_apply_world_rot("LowerArm.R", -0.25, sin(ph * 2.4) * 0.25, 0.0, w)
			if _model_root != null:
				_model_root.position.y = 0.0
		State.SIT:
			_apply_world_rot("Abdomen", 0.06, 0.0, 0.0, w)
			_apply_world_rot("Chest", 0.04 + breath * 0.6, 0.0, 0.0, w)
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
			_apply_world_rot("Chest", breath, 0.0, 0.0, w)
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
			_apply_world_rot("Abdomen", breath * 0.4, 0.0, 0.0, w)
			_apply_world_rot("Chest", breath, 0.0, 0.0, w)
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
