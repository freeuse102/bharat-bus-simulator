extends Node3D
## Stylized articulated Indian sawari (passenger) with 5 distinct cultural outfits & procedural walk/wave/sit/chai animations.

enum State { IDLE, WALK, WAVE, SIT, CHAI }

var state: int = State.IDLE
var target_pos: Vector3 = Vector3.ZERO
var move_speed: float = 2.1
var arrive_dist: float = 0.65
var anim_phase: float = 0.0
var has_arrived: bool = false

var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _torso: Node3D
var _cup: MeshInstance3D

static func _mat(col: Color, rough: float = 0.80) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m

static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	p.add_child(mi)
	return mi

static func _cyl(p: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	p.add_child(mi)
	return mi

func setup(variant: int, start_pos: Vector3) -> void:
	position = start_pos
	anim_phase = randf() * TAU
	move_speed = randf_range(1.85, 2.55)

	# 5 distinct Indian passenger styles!
	var top_cols := [
		Color(0.95, 0.92, 0.82), # Kurta-Pajama Uncle (cream)
		Color(0.82, 0.14, 0.44), # Saree Aunty (magenta)
		Color(0.16, 0.56, 0.82), # Student (sky blue tee + backpack)
		Color(0.86, 0.46, 0.14), # Village Traveler (saffron kurta + turban)
		Color(0.24, 0.48, 0.36), # Office / Salwar (emerald)
	]
	var bot_cols := [
		Color(0.88, 0.86, 0.80), # White pajama
		Color(0.92, 0.58, 0.14), # Gold saree border
		Color(0.18, 0.24, 0.36), # Jeans
		Color(0.42, 0.28, 0.16), # Dhoti/brown
		Color(0.18, 0.18, 0.22), # Trousers
	]
	var v := variant % 5
	var m_top := _mat(top_cols[v])
	var m_bot := _mat(bot_cols[v])
	var m_skin := _mat(Color(0.60, 0.40, 0.28) if v % 2 == 0 else Color(0.68, 0.47, 0.34))
	var m_hair := _mat(Color(0.12, 0.10, 0.08))

	# Legs pivoted at hip
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.10, 0.78, 0)
	add_child(_leg_l)
	_box(_leg_l, Vector3(0.15, 0.78, 0.16), Vector3(0, -0.39, 0), m_bot)

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.10, 0.78, 0)
	add_child(_leg_r)
	_box(_leg_r, Vector3(0.15, 0.78, 0.16), Vector3(0, -0.39, 0), m_bot)

	# Torso + Head
	_torso = Node3D.new()
	_torso.position = Vector3(0, 0.78, 0)
	add_child(_torso)
	_box(_torso, Vector3(0.38, 0.58, 0.24), Vector3(0, 0.30, 0), m_top)
	# Saree skirt / long kurta drape
	if v == 1 or v == 0:
		_box(_torso, Vector3(0.40, 0.42, 0.26), Vector3(0, -0.10, 0), m_top if v == 1 else m_bot)
	# Student backpack
	if v == 2:
		_box(_torso, Vector3(0.28, 0.36, 0.14), Vector3(0, 0.30, 0.17), _mat(Color(0.76, 0.22, 0.18)))
	# Kurta Uncle jhola / bag in left hand later, Village Traveler bright pagri turban!
	_cyl(_torso, 0.13, 0.26, Vector3(0, 0.74, 0), m_skin)
	if v == 3:
		_cyl(_torso, 0.155, 0.14, Vector3(0, 0.85, 0), _mat(Color(0.96, 0.78, 0.18)))
	else:
		_cyl(_torso, 0.135, 0.10, Vector3(0, 0.84, 0.01), m_hair)

	# Arms pivoted at shoulder
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.25, 0.52, 0)
	_torso.add_child(_arm_l)
	_box(_arm_l, Vector3(0.11, 0.52, 0.11), Vector3(0, -0.24, 0), m_top)
	if v == 0 or v == 4:
		# Classic jhola / briefcase bag
		_box(_arm_l, Vector3(0.12, 0.28, 0.24), Vector3(0, -0.52, 0), _mat(Color(0.52, 0.26, 0.12)))

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.25, 0.52, 0)
	_torso.add_child(_arm_r)
	_box(_arm_r, Vector3(0.11, 0.52, 0.11), Vector3(0, -0.24, 0), m_top)

	# Tiny Kulhad Chai cup (shown only during State.CHAI at Dhaba!)
	_cup = _cyl(_arm_r, 0.045, 0.08, Vector3(0, -0.50, -0.05), _mat(Color(0.72, 0.42, 0.20)))
	_cup.visible = false

func walk_to(pos: Vector3, spd_override: float = -1.0) -> void:
	target_pos = pos
	if spd_override > 0.0:
		move_speed = spd_override
	state = State.WALK
	has_arrived = false

func set_wave() -> void:
	state = State.WAVE

func set_sit(seat_y: float) -> void:
	position.y = seat_y
	state = State.SIT

func set_chai() -> void:
	state = State.CHAI

func set_idle() -> void:
	state = State.IDLE

func _process(delta: float) -> void:
	anim_phase += delta * (7.5 if state == State.WALK else 3.2)
	_cup.visible = (state == State.CHAI)

	match state:
		State.WALK:
			var to := target_pos - position
			to.y = 0.0
			var d := to.length()
			if d <= arrive_dist:
				has_arrived = true
				state = State.IDLE
			else:
				var dir := to / d
				position += dir * move_speed * delta
				rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 8.0, 0.0, 1.0))
				var s := sin(anim_phase)
				_leg_l.rotation.x = s * 0.58
				_leg_r.rotation.x = -s * 0.58
				_arm_l.rotation.x = -s * 0.42
				_arm_r.rotation.x = s * 0.42
				_arm_r.rotation.z = 0.0
				_torso.position.y = 0.78 + absf(s) * 0.04
		State.WAVE:
			_leg_l.rotation.x = 0.0
			_leg_r.rotation.x = 0.0
			_arm_l.rotation.x = 0.0
			# Wave right hand energetically overhead to signal the bus!
			_arm_r.rotation.x = -2.65
			_arm_r.rotation.z = sin(anim_phase * 2.3) * 0.55
			_torso.position.y = 0.78 + absf(sin(anim_phase)) * 0.02
		State.SIT:
			_leg_l.rotation.x = -1.35
			_leg_r.rotation.x = -1.35
			_arm_l.rotation.x = -0.55
			_arm_r.rotation.x = -0.55
			_arm_r.rotation.z = 0.0
			_torso.position.y = 0.46
		State.CHAI:
			_leg_l.rotation.x = 0.0
			_leg_r.rotation.x = 0.0
			_arm_l.rotation.x = 0.0
			_arm_r.rotation.x = -1.05 + sin(anim_phase * 0.7) * 0.35
			_arm_r.rotation.z = 0.0
			_torso.position.y = 0.78
		_:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 0.2)
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 0.2)
			_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, 0.2)
			_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, 0.2)
			_arm_r.rotation.z = lerpf(_arm_r.rotation.z, 0.0, 0.2)
			_torso.position.y = 0.78 + sin(anim_phase * 0.6) * 0.015
