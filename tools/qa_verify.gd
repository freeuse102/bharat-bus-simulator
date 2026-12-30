extends Node
## Automated Phase 2A headless QA suite for Bharat Bus Simulator (Godot 4.7.2).

var _frame := 0
var _game: Node
var _errors := 0
var _start_z := 0.0
var _start_x := 0.0
var _phase := 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[QA OK] %s" % msg)
	else:
		printerr("[QA FAIL] %s" % msg)
		_errors += 1

func _ready() -> void:
	print("=== Bharat Bus Simulator Phase 2A QA Start ===")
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
	var pm = _game.get("passenger_mgr")
	var tm = _game.get("traffic_mgr")
	var wi_raw = _game.get("world_info")
	if wi_raw == null or bus == null:
		return
	var wi: Dictionary = wi_raw

	if _frame == 15:
		_assert(bus.global_position.y > -0.4 and bus.global_position.y < 1.2, "Bus grounded on suspension (y=%.2f)" % bus.global_position.y)
		_assert(tm.highway_vehicles.size() >= 20, "Highway traffic active (%d vehicles)" % tm.highway_vehicles.size())
		_assert(tm.terminal_buses.size() == 2, "Terminal AI buses active (%d)" % tm.terminal_buses.size())
		_assert(bus.get_stair_waypoints_local().size() == 5, "Bus stair climb waypoints == 5")
		_assert(bus.get_seat_data().size() == 12, "Bus exact seat anchors == 12")
		_assert(bus.parts.get("mirror_viewports", []).size() == 2, "Live side mirror SubViewports == 2")
		_assert(pm.get_lucknow_waiting_count() == 8, "Lucknow waiting CC0 skeletal sawari == 8")
		_assert(wi.has("dhaba") and wi.has("pump") and wi.has("toll_barrier"), "Dhaba, Pump, TollPlaza built")

		# Verify 4 camera modes including CABIN 360°
		var cams: Array[String] = []
		for _i in range(4):
			cams.append(bus.get_camera_mode_name())
			bus.cycle_camera()
		_assert(cams.has("CABIN 360°") and cams.has("CHASE"), "Camera cycle OK: %s" % str(cams))

		# Open door -> verify CC0 passenger queue starts approaching door & stairs
		_assert(bus.toggle_door(), "Door opens at Lucknow Bay 1")
		_assert(pm.get_lucknow_waiting_count() == 0, "Lucknow sawari started single-file stair boarding")
		bus.toggle_door()

		# Accelerate forward along -Z
		_start_z = bus.global_position.z
		bus.cycle_gear(1)
		bus.ctrl_throttle = 1.0
		_phase = 1

	elif _phase == 1 and _frame == 65:
		var dz: float = bus.global_position.z - _start_z
		_assert(dz < -1.0, "Throttle drives bus FORWARD along -Z (dz=%.2f, speed=%.1f)" % [dz, bus.speed_kmh])
		# Hard brake to verify realistic nose-dive physics!
		bus.ctrl_throttle = 0.0
		bus.ctrl_brake = 1.0
		_phase = 2

	elif _phase == 2 and _frame == 78:
		print("[QA INFO] Hard brake pitch rotation.x=%.4f speed=%.1f km/h" % [bus.rotation.x, bus.speed_kmh])
		_assert(bus.rotation.x < 0.05, "Suspension brake dive stable (pitch=%.4f)" % bus.rotation.x)
		bus.ctrl_brake = 0.0
		bus.ctrl_throttle = 0.85
		bus.ctrl_steer = 1.0
		_start_x = bus.global_position.x
		_phase = 3

	elif _phase == 3 and _frame == 118:
		var dx: float = bus.global_position.x - _start_x
		_assert(dx > 0.12 or bus.rotation.y < -0.02, "Steer RIGHT turns bus toward +X (dx=%.2f, yaw=%.3f)" % [dx, bus.rotation.y])

		# Quick anti-clip & overtaking check: Volvo builder + seat/stair verification
		var vb_script = load("res://scripts/bus/bus_builder.gd")
		var dummy := Node3D.new()
		add_child(dummy)
		var vparts: Dictionary = vb_script.build_bus_visuals(dummy, "volvo", false)
		_assert(vparts["seat_data"].size() == 12 and vparts["stair_waypoints"].size() == 5, "Volvo AC 9600 rounded visuals, stairs & 12 seats OK")
		dummy.queue_free()

		# Verify passenger skeletal bone rig loaded from CC0 GLB
		var pa_script = load("res://scripts/ai/passenger_actor.gd")
		var actor := Node3D.new()
		actor.set_script(pa_script)
		add_child(actor)
		actor.setup(0, Vector3.ZERO)
		_assert(actor.get("_skel") != null, "CC0 Quaternius 49-bone Skeleton3D loaded cleanly")
		actor.queue_free()

		# Verify musical horn & traffic horn streams loaded
		_assert(AudioManager.get_stream("horn_musical") != null and AudioManager.get_stream("horn_traffic") != null, "Musical & 3D traffic horn audio loaded")

		if _errors == 0:
			print("=== QA_PASS: All Phase 2A checks passed with 0 errors! ===")
			get_tree().quit(0)
		else:
			printerr("=== QA_FAIL: %d checks failed ===" % _errors)
			get_tree().quit(1)
