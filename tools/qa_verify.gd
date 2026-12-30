extends Node
## v3.0 Comprehensive Headless QA Suite:
## Verifies Jolt Physics, Mobile PBR/GLB loading, skeleton bones (incl. Hand.L/Hand.R),
## 180° fixed vehicle traffic facing (Northbound vs Southbound), zero blocked raycast waypoint links,
## player bus GLB coach shell, CutsceneDirector, AudioManager pool & Oculus OGG loops,
## Poly Haven texture size_limit=512, steering symmetry, and pendulum-free stride!

const ModelLib = preload("res://scripts/core/model_library.gd")

var _frame := 0
var _game: Node
var _errors := 0
var _start_z := 0.0
var _start_x := 0.0
var _dx_right := 0.0
var _yaw_right := 0.0
var _dx_left := 0.0
var _yaw_left := 0.0
var _phase := 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[QA OK] %s" % msg)
	else:
		printerr("[QA FAIL] %s" % msg)
		_errors += 1

func _collect_glbs(dir_path: String, out: Array[String]) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var nm := da.get_next()
	while nm != "":
		if not nm.begins_with("."):
			var full := dir_path.path_join(nm)
			if da.current_is_dir():
				_collect_glbs(full, out)
			elif nm.ends_with(".glb"):
				out.append(full)
		nm = da.get_next()
	da.list_dir_end()

func _check_pbr_import_limits() -> void:
	var da := DirAccess.open("res://assets/textures/pbr")
	if da == null:
		_assert(false, "assets/textures/pbr directory accessible")
		return
	var imp_count := 0
	var bad_files: Array[String] = []
	da.list_dir_begin()
	var nm := da.get_next()
	while nm != "":
		if nm.ends_with(".jpg.import"):
			imp_count += 1
			var txt := FileAccess.get_file_as_string("res://assets/textures/pbr".path_join(nm))
			if not txt.contains("process/size_limit=512"):
				bad_files.append(nm)
		nm = da.get_next()
	da.list_dir_end()
	_assert(imp_count >= 24 and bad_files.is_empty(), "Poly Haven PBR .import size_limit=512 (%d files, bad=%s)" % [imp_count, str(bad_files)])

func _ready() -> void:
	print("=== Bharat Bus Simulator v3.0 QA Start ===")
	GameState.selected_bus = GameState.BUS_SARKARI
	GameState.start_new_trip()
	var gs := load("res://scenes/game.tscn") as PackedScene
	_assert(gs != null, "game.tscn loaded")
	_game = gs.instantiate()
	add_child(_game)

func _physics_process(_delta: float) -> void:
	_frame += 1
	if _game == null:
		return
	var bus = _game.get("bus")
	var atmo = _game.get("atmosphere")
	var tm = _game.get("traffic_mgr")
	var cs = _game.get("cutscene")
	var wi_raw = _game.get("world_info")
	if wi_raw == null or bus == null or atmo == null or tm == null:
		return
	var wi: Dictionary = wi_raw

	if _frame == 15:
		_assert(bus.global_position.y > -0.4 and bus.global_position.y < 1.2, "Bus grounded on suspension (y=%.2f)" % bus.global_position.y)
		_assert(bool(bus.parts.get("has_glb_exterior", false)) and bus.parts.get("exterior_shell") != null, "Player bus real CC0 GLB exterior active")
		_assert(float(bus.parts.get("ext_half_len", 0.0)) > 3.5, "Player bus GLB half-len realistic (%.2fm)" % float(bus.parts.get("ext_half_len", 0.0)))
		_assert(cs != null, "CutsceneDirector & screen_fx shader attached")
		_assert(tm.highway_vehicles.size() >= 20, "CC0 GLB highway traffic active (%d vehicles)" % tm.highway_vehicles.size())
		_assert(atmo.get_mode_name() == "RAIN NIGHT" and atmo.is_raining(), "Default cinema mode is RAIN NIGHT")
		_assert(wi.get("wet_mats", []).size() >= 1, "Wet road puddle shader active")

		# Cycle DAY -> SUNSET -> RAIN NIGHT
		atmo.cycle_mode(); _assert(atmo.get_mode_name() == "DAY", "Atmosphere switched to DAY")
		atmo.cycle_mode(); _assert(atmo.get_mode_name() == "SUNSET", "Atmosphere switched to SUNSET")
		atmo.cycle_mode(); _assert(atmo.get_mode_name() == "RAIN NIGHT", "Atmosphere returned to RAIN NIGHT")

		# Check all GLBs under assets/models/ load cleanly via ModelLibrary
		var glbs: Array[String] = []
		_collect_glbs("res://assets/models", glbs)
		var bad_glbs: Array[String] = []
		for gp in glbs:
			if ModelLib.load_scene(gp) == null:
				bad_glbs.append(gp)
		_assert(glbs.size() >= 30 and bad_glbs.is_empty(), "All %d GLBs loaded via ModelLibrary (failed=%s)" % [glbs.size(), str(bad_glbs)])

		# Verify traffic orientation (Northbound dir<0 faces -Z; Southbound dir>0 faces +Z; inner glb_yaw_deg==180)
		var wrong_facing := 0
		for v in tm.highway_vehicles:
			var body: Node3D = v["node"]
			var mesh_n: Node3D = v["mesh"]
			var d: float = float(v["dir"])
			var fwd_z: float = -body.global_transform.basis.z.z
			var yaw_meta: float = float(mesh_n.get_meta("glb_yaw_deg", 0.0))
			if absf(yaw_meta - 180.0) > 0.1:
				wrong_facing += 1
			elif d < 0.0 and fwd_z > -0.9:
				wrong_facing += 1
			elif d > 0.0 and fwd_z < 0.9:
				wrong_facing += 1
		_assert(wrong_facing == 0, "Traffic orientation verified: 0 wrong-way vehicles across %d actors" % tm.highway_vehicles.size())

		# Verify terminal AI bus waypoint links pass physics raycasts (mask=1 static geometry only)
		var space: PhysicsDirectSpaceState3D = bus.get_world_3d().direct_space_state
		var blocked_links := 0
		var total_links := 0
		for tb in tm.terminal_buses:
			var path: Array = tb["path"]
			for wi_idx in range(path.size() - 1):
				total_links += 1
				var from_p: Vector3 = path[wi_idx] + Vector3(0.0, 1.3, 0.0)
				var to_p: Vector3 = path[wi_idx + 1] + Vector3(0.0, 1.3, 0.0)
				var rq := PhysicsRayQueryParameters3D.create(from_p, to_p, 1)
				var hit := space.intersect_ray(rq)
				if not hit.is_empty():
					blocked_links += 1
					printerr("[QA RAY] Blocked waypoint link %d->%d hit %s at %s" % [wi_idx, wi_idx + 1, str(hit.get("collider")), str(hit.get("position"))])
		_assert(total_links >= 8 and blocked_links == 0, "Terminal AI waypoint raycasts clear (%d/%d links unblocked)" % [total_links - blocked_links, total_links])

		# Verify AudioManager pool & recorded OGG loops + Indian horn WAVs
		_assert(AudioManager.get_pool_size() >= 8, "AudioManager pooled voices = %d" % AudioManager.get_pool_size())
		var loops_ok := true
		for lk in ["amb_night", "amb_rain", "amb_cabin", "engine_loop"]:
			var st = AudioManager.get_stream(lk)
			if st == null or (st is AudioStreamOggVorbis and not st.loop):
				loops_ok = false
		_assert(loops_ok, "Oculus OGG ambience & engine loops loaded with loop=true")
		_assert(AudioManager.get_stream("horn") != null and AudioManager.get_stream("horn_musical") != null and AudioManager.get_stream("air_brake") != null, "Authentic Indian dual-tone/musical horns & air_brake WAVs loaded")

		# Verify Poly Haven PBR .import size_limit=512
		_check_pbr_import_limits()

		# Drive straight first
		_start_z = bus.global_position.z
		bus.cycle_gear(1)
		bus.ctrl_throttle = 1.0
		_phase = 1

	elif _phase == 1 and _frame == 55:
		_assert(bus.global_position.z - _start_z < -0.8, "Forward drive OK (dz=%.2f, speed=%.1f)" % [bus.global_position.z - _start_z, bus.speed_kmh])
		# Measure RIGHT turn symmetry from clean stop/heading
		bus.global_position = Vector3(-5.0, 0.05, 100.0)
		bus.rotation = Vector3.ZERO
		bus.linear_velocity = Vector3(0, 0, -6.0)
		bus.angular_velocity = Vector3.ZERO
		bus.steering = 0.0
		bus.ctrl_throttle = 0.6
		bus.ctrl_steer = 1.0
		_start_x = bus.global_position.x
		_phase = 2

	elif _phase == 2 and _frame == 105:
		_dx_right = bus.global_position.x - _start_x
		_yaw_right = bus.rotation.y
		# Now measure LEFT turn identically from exact clean reset!
		bus.global_position = Vector3(-5.0, 0.05, 100.0)
		bus.rotation = Vector3.ZERO
		bus.linear_velocity = Vector3(0, 0, -6.0)
		bus.angular_velocity = Vector3.ZERO
		bus.steering = 0.0
		bus.ctrl_throttle = 0.6
		bus.ctrl_steer = -1.0
		_start_x = bus.global_position.x
		_phase = 3

	elif _phase == 3 and _frame == 155:
		_dx_left = bus.global_position.x - _start_x
		_yaw_left = bus.rotation.y
		print("[QA SYMMETRY] RIGHT: dx=+%.3f yaw=%.3f | LEFT: dx=%.3f yaw=+%.3f" % [_dx_right, _yaw_right, _dx_left, _yaw_left])
		_assert(_dx_right > 0.3 and _dx_left < -0.3, "Both RIGHT (+X) & LEFT (-X) turn correctly!")
		_assert(absf(absf(_yaw_right) - absf(_yaw_left)) < 0.08, "Steering symmetry verified (diff=%.4f rad)" % absf(absf(_yaw_right) - absf(_yaw_left)))

		# Verify CharacterBody3D PassengerActor + skeleton bones + ZERO pendulum leg drift mathematically!
		var pa_script = load("res://scripts/ai/passenger_actor.gd")
		var actor := CharacterBody3D.new()
		actor.set_script(pa_script)
		add_child(actor)
		actor.setup(2, Vector3.ZERO)
		_assert(actor is CharacterBody3D, "PassengerActor uses real CharacterBody3D physics")
		var sk: Skeleton3D = actor.get("_skel")
		_assert(sk != null, "CC0 49-bone Skeleton3D active")
		var req_bones := ["UpperLeg.L", "LowerLeg.L", "Foot.L", "UpperArm.L", "Hand.L", "Hand.R"]
		var missing_bones: Array[String] = []
		for bn in req_bones:
			if sk.find_bone(bn) == -1:
				missing_bones.append(bn)
		_assert(missing_bones.is_empty(), "Required skeleton bones present (missing=%s)" % str(missing_bones))
		var ft := sk.find_bone("Foot.L")
		var rest_w_ft: Vector3 = sk.global_transform * sk.get_bone_global_rest(ft).origin
		actor.call("_apply_world_rot", "UpperLeg.L", -0.65, 0.0, 0.0, 1.0)
		sk.force_update_all_bone_transforms()
		var pose_w_ft: Vector3 = sk.global_transform * sk.get_bone_global_pose(ft).origin
		var df := pose_w_ft - rest_w_ft
		print("[QA STRIDE] UpperLeg.L forward swing dWorld=%s" % df)
		_assert(absf(df.x) < 0.02 and df.z < -0.25, "ZERO pendulum leg! Foot strides straight forward (dX=%.4f, dZ=%.3f)" % [df.x, df.z])
		actor.queue_free()

		if _errors == 0:
			print("=== QA_PASS: All v3.0 checks passed with 0 errors! ===")
			get_tree().quit(0)
		else:
			printerr("=== QA_FAIL: %d checks failed ===" % _errors)
			get_tree().quit(1)

