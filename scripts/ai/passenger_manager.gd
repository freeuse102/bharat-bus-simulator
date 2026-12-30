extends Node3D
## Orchestrates ALL passenger interactions:
## - Lucknow Terminal waiting queue & boarding when door opens
## - Roadside waving sawari picking up along NH-27 highway
## - Shree Ji Highway Dhaba break (ALL passengers step off -> chai tapri / charpai / stroll -> HORN recalls them!)
## - Jaipur Pink City ISBT arrival unloading & Trip Completion

const PassengerActor = preload("res://scripts/ai/passenger_actor.gd")

signal dhaba_state_changed(phase: String) # "none", "at_dhaba_ready", "unloaded", "reboarding"
signal roadside_stops_updated(stops: Array)

var player_bus
var dhaba_bay_pos: Vector3
var dhaba_hangouts: Array = []

var lucknow_waiting: Array = []
var roadside_groups: Array = [] # each: {pos, actors, picked_up}
var dhaba_actors: Array = []    # actors walking around dhaba right now
var jaipur_unloaded: Array = []
var ambient_platform_pax: Array = []

var dhaba_phase: String = "none" # "none", "unloading", "resting", "reboarding", "done"
var _boarding_active: bool = false
var _boarding_queue: Array = []
var _boarding_reason: String = "terminal" # "terminal", "roadside", "dhaba"
var _unloading_to_jaipur: bool = false
var _jaipur_done: bool = false

func setup(player, world_info: Dictionary) -> void:
	player_bus = player
	dhaba_bay_pos = world_info["dhaba"]["bay_pos"]
	dhaba_hangouts = world_info["dhaba"]["hangouts"]

	_spawn_lucknow_passengers()
	_spawn_roadside_passengers()
	_spawn_ambient_station_crowd()

	player_bus.door_state_changed.connect(_on_door_state_changed)
	player_bus.horn_blasted.connect(_on_horn_blasted)

func _spawn_lucknow_passengers() -> void:
	# 8 diverse Indian passengers waiting right on Lucknow Platform 1 (next to player left door!)
	for i in range(8):
		var a := PassengerActor.new()
		var p := Vector3(-29.2 - float(i % 2) * 1.15, 0.26, 309.5 + float(i) * 1.35)
		a.setup(i, p)
		a.rotation.y = -PI * 0.5 # facing Bay 1 bus (+X!)
		add_child(a)
		lucknow_waiting.append(a)

func _spawn_roadside_passengers() -> void:
	# 3 scenic roadside waving stops along NH-27 outbound left shoulder!
	var stops := [Vector3(-10.8, 0.0, 160.0), Vector3(-10.8, 0.0, -30.0), Vector3(-10.8, 0.0, -900.0)]
	for idx in range(stops.size()):
		var base: Vector3 = stops[idx]
		var actors: Array = []
		for j in range(2):
			var a := PassengerActor.new()
			a.setup(idx * 2 + j + 1, base + Vector3(-0.6 * j, 0.0, j * 1.4 - 0.7))
			a.rotation.y = -PI * 0.5 # facing highway (+X)
			a.set_wave()
			add_child(a)
			actors.append(a)
		roadside_groups.append({"pos": base, "actors": actors, "picked_up": false})
	roadside_stops_updated.emit(roadside_groups)

func _spawn_ambient_station_crowd() -> void:
	# Small lively crowds sitting/standing near Lucknow & Jaipur platform benches
	for i in range(4):
		var a := PassengerActor.new()
		a.setup(i + 2, Vector3(-34.2, 0.26, 286.0 + i * 2.2))
		a.rotation.y = -PI * 0.5
		a.set_idle()
		add_child(a)
		ambient_platform_pax.append(a)
	for i in range(4):
		var a := PassengerActor.new()
		a.setup(i + 1, Vector3(-34.0, 0.28, -1248.0 - i * 3.0))
		a.rotation.y = -PI * 0.5
		a.set_idle()
		add_child(a)
		ambient_platform_pax.append(a)

func _on_door_state_changed(is_open: bool) -> void:
	if not is_open or player_bus == null:
		return
	var ppos: Vector3 = player_bus.global_position
	var door_pos: Vector3 = player_bus.get_door_world_pos()

	# 1. Lucknow Bus Adda pickup
	if lucknow_waiting.size() > 0 and ppos.distance_to(Vector3(-24.5, 0.0, 315.0)) < 16.0:
		_start_boarding(lucknow_waiting.duplicate(), door_pos, "terminal")
		lucknow_waiting.clear()
		return

	# 2. Roadside waving sawari pickups
	for g in roadside_groups:
		if not bool(g["picked_up"]) and ppos.distance_to(g["pos"]) < 16.5:
			g["picked_up"] = true
			_start_boarding(g["actors"].duplicate(), door_pos, "roadside")
			roadside_stops_updated.emit(roadside_groups)
			return

	# 3. Shree Ji Highway Dhaba Break! Unload all passengers to Chai Tapri / Charpai!
	if dhaba_phase == "none" and GameState.passengers_on_board > 0 and ppos.distance_to(dhaba_bay_pos) < 15.0:
		_start_dhaba_unload(door_pos)
		return

	# 4. Jaipur Pink City ISBT Arrival!
	if not _jaipur_done and ppos.distance_to(Vector3(-24.5, 0.0, -1265.0)) < 17.5:
		_start_jaipur_arrival(door_pos)
		return

func _start_boarding(list: Array, door_pos: Vector3, reason: String) -> void:
	_boarding_active = true
	_boarding_queue = list
	_boarding_reason = reason
	for a in _boarding_queue:
		a.walk_to(door_pos, 2.75 if reason == "roadside" else 2.25)
	if reason == "terminal":
		GameState.show_toast("Sawari bus mein chadh rahi hain...", Color(0.98, 0.88, 0.36))
	elif reason == "roadside":
		GameState.show_toast("Roadside sawari chadh rahi hain! (+₹90 each)", Color(0.45, 1.0, 0.65))

func _start_dhaba_unload(door_pos: Vector3) -> void:
	dhaba_phase = "unloading"
	dhaba_state_changed.emit("unloaded")
	var count := GameState.passengers_on_board
	dhaba_actors.clear()
	for i in range(count):
		var a := PassengerActor.new()
		var spawn := door_pos + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.8, 0.8))
		a.setup(i, spawn)
		add_child(a)
		var spot: Dictionary = dhaba_hangouts[i % dhaba_hangouts.size()]
		a.set_meta("dhaba_kind", spot["kind"])
		a.set_meta("dhaba_pos", spot["pos"])
		a.walk_to(spot["pos"], randf_range(1.8, 2.4))
		dhaba_actors.append(a)
	player_bus.update_seated_visuals(0)
	if not GameState.dhaba_break_done:
		GameState.dhaba_break_done = true
		GameState.dhaba_bonus = 180
		GameState.add_money(180, "Dhaba Break! Sawari chai/charpai par gayi (+₹180 Bonus)")
	else:
		GameState.show_toast("Sawari Dhaba par utri hain. Horn bajao wapas bulane ke liye!", Color(1.0, 0.82, 0.35))
	AudioManager.play_sfx("ticket")

func recall_dhaba_passengers() -> void:
	if dhaba_phase != "unloading" and dhaba_phase != "resting":
		return
	if player_bus == null:
		return
	if not player_bus.door_open:
		player_bus.toggle_door()
	var door_pos: Vector3 = player_bus.get_door_world_pos()
	dhaba_phase = "reboarding"
	dhaba_state_changed.emit("reboarding")
	_start_boarding(dhaba_actors.duplicate(), door_pos, "dhaba")
	dhaba_actors.clear()
	GameState.show_toast("Horn baj gaya! Sawari wapas aa rahi hain...", Color(0.50, 0.95, 1.0))

func _on_horn_blasted() -> void:
	if dhaba_phase == "unloading" or dhaba_phase == "resting":
		recall_dhaba_passengers()

func _start_jaipur_arrival(door_pos: Vector3) -> void:
	_jaipur_done = true
	_unloading_to_jaipur = true
	var count := maxi(1, GameState.passengers_on_board)
	for i in range(count):
		var a := PassengerActor.new()
		a.setup(i, door_pos + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.6, 0.6)))
		add_child(a)
		a.walk_to(Vector3(-33.5 - randf_range(0.0, 3.5), 0.28, -1272.0 + i * 1.45), 2.3)
		jaipur_unloaded.append(a)
	player_bus.update_seated_visuals(0)
	GameState.passengers_on_board = 0
	GameState.show_toast("Jaipur Pink City pahunch gaye! Sawari utar rahi hain...", Color(0.45, 1.0, 0.65))
	await get_tree().create_timer(2.4).timeout
	GameState.complete_trip()

func _process(_delta: float) -> void:
	# Boarding progression
	if _boarding_active:
		var remaining: Array = []
		for a in _boarding_queue:
			if a.has_arrived:
				a.queue_free()
				if _boarding_reason != "dhaba":
					GameState.passengers_on_board += 1
					GameState.passengers_total_carried += 1
					var fare := GameState.TICKET_FARE_ROADSIDE if _boarding_reason == "roadside" else GameState.TICKET_FARE_TERMINAL
					if _boarding_reason == "roadside":
						GameState.roadside_pickups += 1
					else:
						GameState.terminal_boarded += 1
					GameState.add_money(fare)
					AudioManager.play_sfx("ticket", randf_range(0.95, 1.08))
				player_bus.update_seated_visuals(GameState.passengers_on_board)
			else:
				remaining.append(a)
		_boarding_queue = remaining
		if _boarding_queue.size() == 0:
			_boarding_active = false
			if _boarding_reason == "dhaba":
				dhaba_phase = "done"
				dhaba_state_changed.emit("done")
				player_bus.update_seated_visuals(GameState.passengers_on_board)
				GameState.show_toast("Sab sawari wapas aa gayi! Darwaza band karke chalo!", Color(0.45, 1.0, 0.62))
			else:
				GameState.show_toast("Boarded! Total Sawari: %d • Door band karke niklo!" % GameState.passengers_on_board, Color(0.45, 1.0, 0.62))

	# Dhaba hangout animation triggers once actors arrive at chai tapri / charpais!
	if dhaba_phase == "unloading":
		var all_arrived := true
		for a in dhaba_actors:
			if a.has_arrived:
				var k: String = a.get_meta("dhaba_kind", "stand")
				if k == "chai":
					a.set_chai()
				elif k == "sit":
					var sp: Vector3 = a.get_meta("dhaba_pos", a.position)
					a.set_sit(sp.y)
				else:
					a.set_idle()
			else:
				all_arrived = false
		if all_arrived and dhaba_actors.size() > 0:
			dhaba_phase = "resting"
			GameState.show_toast("Sawari chai & charpai par hain — HORN bajao wapas bulane ke liye!", Color(1.0, 0.90, 0.42))

func get_roadside_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g in roadside_groups:
		if not bool(g["picked_up"]):
			out.append(g["pos"])
	return out

func get_lucknow_waiting_count() -> int:
	return lucknow_waiting.size()
