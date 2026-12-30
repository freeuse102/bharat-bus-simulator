extends Node3D
## True Step-by-Step Passenger Manager (ZERO teleporting!):
## - Walk to front-left bus door -> Climb Step 1 -> Step 2 -> Floor -> Walk down central aisle -> Sit on exact seat!
## - Reverse at Shree Ji Dhaba (walk down aisle -> descend stairs -> chai tapri / charpai / stroll) & HORN recalls everyone back onto stairs & seats!
## - Pre-populated lively Dhaba locals + Lucknow/Jaipur platform crowds!

const PassengerActor = preload("res://scripts/ai/passenger_actor.gd")

signal dhaba_state_changed(phase: String)
signal roadside_stops_updated(stops: Array)

var player_bus
var dhaba_bay_pos: Vector3
var dhaba_hangouts: Array = []

var lucknow_waiting: Array = []
var roadside_groups: Array = []
var seated_actors: Array = []     # Live skeletal PassengerActor nodes sitting INSIDE player_bus.seats_holder!
var dhaba_actors: Array = []      # Walked off at dhaba
var ambient_pax: Array = []
var dhaba_phase: String = "none"  # "none", "unloading", "resting", "reboarding", "done"

var _approaching_queue: Array = [] # [{actor, reason, delay}]
var _exiting_queue: Array = []     # [{actor, dest_kind, dest_pos, delay, to_jaipur}]
var _next_seat_idx: int = 0
var _boarding_reason: String = "terminal"
var _jaipur_done: bool = false
var _dhaba_recall_pending: bool = false

func setup(player, world_info: Dictionary) -> void:
	player_bus = player
	dhaba_bay_pos = world_info["dhaba"]["bay_pos"]
	dhaba_hangouts = world_info["dhaba"]["hangouts"]

	_spawn_lucknow_passengers()
	_spawn_roadside_passengers()
	_spawn_ambient_crowds()

	player_bus.door_state_changed.connect(_on_door_state_changed)
	player_bus.horn_blasted.connect(_on_horn_blasted)

func _spawn_lucknow_passengers() -> void:
	for i in range(8):
		var a := PassengerActor.new()
		var p := Vector3(-29.2 - float(i % 2) * 1.05, 0.26, 309.5 + float(i) * 1.35)
		a.setup(i, p)
		a.rotation.y = -PI * 0.5
		add_child(a)
		lucknow_waiting.append(a)

func _spawn_roadside_passengers() -> void:
	var stops := [Vector3(-10.8, 0.0, 160.0), Vector3(-10.8, 0.0, -30.0), Vector3(-10.8, 0.0, -900.0)]
	for idx in range(stops.size()):
		var base: Vector3 = stops[idx]
		var actors: Array = []
		for j in range(2):
			var a := PassengerActor.new()
			a.setup(idx * 2 + j + 1, base + Vector3(-0.6 * j, 0.0, j * 1.4 - 0.7))
			a.rotation.y = -PI * 0.5
			a.set_wave()
			add_child(a)
			actors.append(a)
		roadside_groups.append({"pos": base, "actors": actors, "picked_up": false})
	roadside_stops_updated.emit(roadside_groups)

func _spawn_ambient_crowds() -> void:
	# Lucknow & Jaipur platform benches
	for i in range(4):
		var a := PassengerActor.new()
		a.setup(i + 2, Vector3(-34.2, 0.26, 286.0 + i * 2.2))
		a.rotation.y = -PI * 0.5
		a.set_idle()
		add_child(a)
		ambient_pax.append(a)
	for i in range(4):
		var b := PassengerActor.new()
		b.setup(i + 1, Vector3(-34.0, 0.28, -1248.0 - i * 3.0))
		b.rotation.y = -PI * 0.5
		b.set_idle()
		add_child(b)
		ambient_pax.append(b)
	# Pre-populated lively locals already drinking chai & resting at Shree Ji Highway Dhaba!
	var locals := [
		{"pos": Vector3(-30.0, 0.0, -237.2), "kind": "chai", "v": 0},
		{"pos": Vector3(-30.2, 0.0, -239.4), "kind": "chai", "v": 2},
		{"pos": Vector3(-35.4, 0.14, -260.0), "kind": "sit", "v": 3},
	]
	for lc in locals:
		var la := PassengerActor.new()
		la.setup(int(lc["v"]), lc["pos"])
		la.rotation.y = -PI * 0.5
		if lc["kind"] == "chai":
			la.set_chai()
		else:
			la.set_sit(float(lc["pos"].y) + 0.42)
		add_child(la)
		ambient_pax.append(la)

func _on_door_state_changed(is_open: bool) -> void:
	if not is_open or player_bus == null:
		return
	var ppos: Vector3 = player_bus.global_position

	# 1. Lucknow Bus Adda pickup
	if lucknow_waiting.size() > 0 and ppos.distance_to(Vector3(-24.5, 0.0, 315.0)) < 16.5:
		_queue_boarding(lucknow_waiting.duplicate(), "terminal")
		lucknow_waiting.clear()
		return

	# 2. Roadside waving sawari pickups
	for g in roadside_groups:
		if not bool(g["picked_up"]) and ppos.distance_to(g["pos"]) < 17.5:
			g["picked_up"] = true
			_queue_boarding(g["actors"].duplicate(), "roadside")
			roadside_stops_updated.emit(roadside_groups)
			return

	# 3. Shree Ji Highway Dhaba Break! Unload all passengers down the stairs!
	if dhaba_phase == "none" and seated_actors.size() > 0 and ppos.distance_to(dhaba_bay_pos) < 16.0:
		_start_dhaba_unload()
		return

	# 4. Jaipur Pink City ISBT Arrival!
	if not _jaipur_done and ppos.distance_to(Vector3(-24.5, 0.0, -1265.0)) < 18.0:
		_start_jaipur_arrival()
		return

func _queue_boarding(list: Array, reason: String) -> void:
	_boarding_reason = reason
	var door_pos: Vector3 = player_bus.get_door_world_pos()
	for i in range(list.size()):
		var a = list[i]
		_approaching_queue.append({
			"actor": a,
			"reason": reason,
			"delay": float(i) * 0.72, # Staggered realistic single-file stair climb!
			"started": false,
			"door_pos": door_pos,
		})
	if reason == "terminal":
		GameState.show_toast("Sawari sidhiyan chadh kar seat par baith rahi hain...", Color(0.98, 0.88, 0.36))
	elif reason == "roadside":
		GameState.show_toast("Roadside sawari chadh rahi hain! (+₹90 each)", Color(0.45, 1.0, 0.65))

func _begin_stair_climb_into_bus(a, reason: String) -> void:
	var seats_holder: Node3D = player_bus.get_seats_holder()
	var seat_data: Array = player_bus.get_seat_data()
	var stairs: Array = player_bus.get_stair_waypoints_local()
	if seats_holder == null or seat_data.size() == 0:
		return

	# Reparent smoothly from world space into bus interior space preserving exact position!
	a.set_physics_enabled(false)
	var world_xf: Transform3D = a.global_transform
	if a.get_parent() != null:
		a.get_parent().remove_child(a)
	seats_holder.add_child(a)
	a.global_transform = world_xf

	var seat_idx: int = a.assigned_seat_idx if a.assigned_seat_idx >= 0 else (_next_seat_idx % seat_data.size())
	if a.assigned_seat_idx < 0:
		_next_seat_idx += 1
	a.assigned_seat_idx = seat_idx
	var sd: Dictionary = seat_data[seat_idx]
	var seat_pos: Vector3 = sd["seat_pos"]
	var aisle_pos: Vector3 = sd["aisle_pos"]

	# Build full real Stair -> Floor -> Central Aisle -> Exact Seat path!
	var pts := []
	for sw in stairs:
		pts.append(sw)
	pts.append(aisle_pos)
	pts.append(seat_pos)

	# Pay fare & count right as passenger climbs onto the bus!
	if reason != "dhaba":
		GameState.passengers_on_board += 1
		GameState.passengers_total_carried += 1
		var fare := GameState.TICKET_FARE_ROADSIDE if reason == "roadside" else GameState.TICKET_FARE_TERMINAL
		if reason == "roadside":
			GameState.roadside_pickups += 1
		else:
			GameState.terminal_boarded += 1
		GameState.add_money(fare)
		AudioManager.play_sfx("ticket", randf_range(0.95, 1.08))

	seated_actors.append(a)
	a.walk_path(pts, 1.95, PassengerActor.State.SIT, true, 0.0, PassengerActor.State.WALK)

func _start_dhaba_unload() -> void:
	dhaba_phase = "unloading"
	dhaba_state_changed.emit("unloaded")
	var list := seated_actors.duplicate()
	seated_actors.clear()
	dhaba_actors.clear()
	for i in range(list.size()):
		var a = list[i]
		var spot: Dictionary = dhaba_hangouts[i % dhaba_hangouts.size()]
		_walk_out_of_bus(a, spot["pos"], spot["kind"], float(i) * 0.65, false)

	if not GameState.dhaba_break_done:
		GameState.dhaba_break_done = true
		GameState.dhaba_bonus = 180
		GameState.add_money(180, "Dhaba Break! Sawari sidhiyon se utar kar chai/charpai par gayi (+₹180)")
	else:
		GameState.show_toast("Sawari Dhaba par utar rahi hain — Horn bajao wapas bulane ke liye!", Color(1.0, 0.82, 0.35))
	AudioManager.play_sfx("ticket")

func _start_jaipur_arrival() -> void:
	_jaipur_done = true
	var list := seated_actors.duplicate()
	seated_actors.clear()
	if list.size() == 0:
		GameState.complete_trip()
		return
	for i in range(list.size()):
		var dest := Vector3(-33.5 - randf_range(0.0, 3.2), 0.28, -1272.0 + i * 1.45)
		_walk_out_of_bus(list[i], dest, "stand", float(i) * 0.62, true)
	GameState.passengers_on_board = 0
	GameState.show_toast("Jaipur Pink City ISBT! Sawari sidhiyon se utar rahi hain...", Color(0.45, 1.0, 0.65))
	await get_tree().create_timer(maxf(3.2, list.size() * 0.8)).timeout
	GameState.complete_trip()

func _walk_out_of_bus(a, world_dest: Vector3, dest_kind: String, delay_s: float, to_jaipur: bool) -> void:
	_exiting_queue.append({
		"actor": a,
		"dest": world_dest,
		"kind": dest_kind,
		"delay": delay_s,
		"started": false,
		"in_world": false,
		"to_jaipur": to_jaipur,
	})

func recall_dhaba_passengers() -> void:
	if dhaba_phase != "unloading" and dhaba_phase != "resting":
		return
	if player_bus == null:
		return
	if not player_bus.door_open:
		player_bus.toggle_door()
	dhaba_phase = "reboarding"
	dhaba_state_changed.emit("reboarding")
	_queue_boarding(dhaba_actors.duplicate(), "dhaba")
	dhaba_actors.clear()
	_exiting_queue.clear()
	GameState.show_toast("Horn baj gaya! Sawari wapas bus ki sidhiyan chadh rahi hain!", Color(0.50, 0.95, 1.0))

func _on_horn_blasted() -> void:
	if dhaba_phase == "unloading" or dhaba_phase == "resting":
		recall_dhaba_passengers()

func _process(delta: float) -> void:
	# 1. Process single-file boarding queue: ground walk -> stair climb -> aisle -> exact seat!
	var rem_app: Array = []
	for item in _approaching_queue:
		var a = item["actor"]
		item["delay"] = float(item["delay"]) - delta
		if float(item["delay"]) > 0.0:
			rem_app.append(item)
			continue
		if not bool(item["started"]):
			item["started"] = true
			a.walk_to(player_bus.get_door_world_pos(), 2.35 if item["reason"] == "roadside" else 2.05)
			rem_app.append(item)
		elif a.has_arrived:
			_begin_stair_climb_into_bus(a, str(item["reason"]))
		else:
			rem_app.append(item)
	_approaching_queue = rem_app

	if dhaba_phase == "reboarding" and _approaching_queue.size() == 0:
		dhaba_phase = "done"
		dhaba_state_changed.emit("done")
		GameState.show_toast("Sab sawari apni seat par aa gayi! Door band karke chalo!", Color(0.45, 1.0, 0.62))

	# 2. Process single-file deboarding queue: seat -> aisle -> down stairs -> world ground -> chai/charpai/platform!
	var rem_ex: Array = []
	var seats_holder: Node3D = player_bus.get_seats_holder() if player_bus != null else null
	for ex in _exiting_queue:
		var a = ex["actor"]
		ex["delay"] = float(ex["delay"]) - delta
		if float(ex["delay"]) > 0.0:
			rem_ex.append(ex)
			continue
		if not bool(ex["started"]):
			ex["started"] = true
			var sd: Array = player_bus.get_seat_data()
			var stairs: Array = player_bus.get_stair_waypoints_local()
			var rev_pts := []
			if a.assigned_seat_idx >= 0 and a.assigned_seat_idx < sd.size():
				rev_pts.append(sd[a.assigned_seat_idx]["aisle_pos"])
			for si in range(stairs.size() - 1, -1, -1):
				rev_pts.append(stairs[si])
			a.walk_path(rev_pts, 1.9, PassengerActor.State.IDLE, false, 0.0, PassengerActor.State.WALK)
			rem_ex.append(ex)
		elif not bool(ex["in_world"]):
			if a.has_arrived:
				ex["in_world"] = true
				# Reparent cleanly from bus interior back onto world ground!
				var wxf: Transform3D = a.global_transform
				if seats_holder != null and a.get_parent() == seats_holder:
					seats_holder.remove_child(a)
					add_child(a)
					a.global_transform = wxf
				a.set_physics_enabled(true)
				var k: String = str(ex["kind"])
				var end_st := PassengerActor.State.CHAI if k == "chai" else (PassengerActor.State.SIT if k == "sit" else PassengerActor.State.IDLE)
				a.walk_path([ex["dest"]], 1.95, end_st, true, -PI * 0.5, PassengerActor.State.WALK)
				if not bool(ex["to_jaipur"]):
					dhaba_actors.append(a)
			rem_ex.append(ex)
	_exiting_queue = rem_ex

	if dhaba_phase == "unloading" and _exiting_queue.size() == 0:
		dhaba_phase = "resting"

func get_roadside_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for g in roadside_groups:
		if not bool(g["picked_up"]):
			out.append(g["pos"])
	return out

func get_lucknow_waiting_count() -> int:
	return lucknow_waiting.size()
