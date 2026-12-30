extends Node
## Automated headless QA test suite for Bharat Bus Simulator (Godot 4.7.2).

var _frame := 0
var _game: Node
var _errors := 0
var _start_z := 0.0
var _phase := 0

func _assert(cond: bool, msg: String) -> void:
	if cond:
		print("[QA OK] %s" % msg)
	else:
		printerr("[QA FAIL] %s" % msg)
		_errors += 1

func _ready() -> void:
	print("=== Bharat Bus Simulator QA Start ===")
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
	if wi_raw == null:
		return
	var wi: Dictionary = wi_raw

	if _frame == 15:
		_assert(bus != null, "PlayerBus spawned")
		_assert(bus.global_position.y > -0.5 and bus.global_position.y < 1.5, "Bus grounded on road (y=%.2f)" % bus.global_position.y)
		_assert(tm.highway_vehicles.size() >= 20, "Highway traffic active (%d vehicles)" % tm.highway_vehicles.size())
		_assert(tm.terminal_buses.size() == 2, "Terminal AI buses active (%d)" % tm.terminal_buses.size())
		_assert(pm.get_lucknow_waiting_count() == 8, "Lucknow waiting sawari count == 8")
		_assert(pm.get_roadside_positions().size() == 3, "Roadside waving stops == 3")
		_assert(wi.has("dhaba") and wi.has("pump") and wi.has("toll_barrier"), "Dhaba, Pump, and TollPlaza built")

		# Test 4 cameras
		var cams: Array[String] = []
		for _i in range(4):
			cams.append(bus.get_camera_mode_name())
			bus.cycle_camera()
		_assert(cams.has("CABIN 360°") and cams.has("CHASE"), "Camera cycle works: %s" % str(cams))

		# Test door open -> Lucknow boarding trigger
		var opened: bool = bus.toggle_door()
		_assert(opened, "Door opens at Lucknow Bay 1")
		_assert(pm.get_lucknow_waiting_count() == 0, "Lucknow sawari started walking to bus")
		bus.toggle_door() # Close door to drive!

		# Test forward drive acceleration
		_start_z = bus.global_position.z
		bus.cycle_gear(1)
		bus.ctrl_throttle = 1.0
		_phase = 1

	elif _phase == 1 and _frame == 65:
		var dz: float = bus.global_position.z - _start_z
		print("[QA INFO] After 50 frames throttle: pos=%s dz=%.2f speed=%.1f km/h engine_force=%.1f" % [bus.global_position, dz, bus.speed_kmh, bus.engine_force])
		_assert(dz < -1.0, "Throttle drives bus FORWARD along -Z (dz=%.2f)" % dz)
		bus.ctrl_throttle = 0.0
		bus.ctrl_steer = 1.0 # Steer RIGHT (+X)
		bus.ctrl_throttle = 0.8
		_start_x = bus.global_position.x
		_phase = 2

	elif _phase == 2 and _frame == 105:
		var dx: float = bus.global_position.x - _start_x
		print("[QA INFO] After right steer: dx=%.2f yaw=%.3f steering=%.3f" % [dx, bus.rotation.y, bus.steering])
		_assert(dx > 0.15 or bus.rotation.y < -0.02, "Steer RIGHT turns bus toward +X (dx=%.2f, yaw=%.3f)" % [dx, bus.rotation.y])

		# Quick sanity check Volvo AC builder too
		var vb_script = load("res://scripts/bus/bus_builder.gd")
		var dummy := Node3D.new()
		add_child(dummy)
		var vparts: Dictionary = vb_script.build_bus_visuals(dummy, "volvo")
		_assert(vparts.has("door_pivot_front") and vparts["seated_nodes"].size() == 12, "Volvo AC 9600 visuals & 12 seats built cleanly")
		dummy.queue_free()

		if _errors == 0:
			print("=== QA_PASS: All checks passed with 0 errors! ===")
			get_tree().quit(0)
		else:
			printerr("=== QA_FAIL: %d checks failed ===" % _errors)
			get_tree().quit(1)

var _start_x := 0.0
