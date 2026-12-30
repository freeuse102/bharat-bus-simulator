extends Node3D
## Manages live 4-lane Indian highway traffic AND live AI buses cycling into Lucknow & Jaipur bus stands!

const VehicleFactory = preload("res://scripts/ai/vehicle_mesh_factory.gd")

var player_bus: Node3D
var highway_vehicles: Array[Dictionary] = []
var terminal_buses: Array[Dictionary] = []
var traffic_positions: Array[Vector3] = []

const KINDS := ["auto", "bike", "truck", "car", "bus_sarkari", "bus_private", "bus_volvo"]

func setup(player: Node3D) -> void:
	player_bus = player
	_spawn_highway_traffic()
	_spawn_live_terminal_buses()

func _spawn_highway_traffic() -> void:
	# 4-lane India left-hand traffic:
	# Northbound (-Z): x = -6.8 (slow: auto/bike/truck), x = -3.2 (fast: car/volvo/bus)
	# Southbound (+Z): x = +6.8 (slow), x = +3.2 (fast)
	var specs := [
		# Northbound slow lane
		{"x": -6.8, "z": 180.0, "dir": -1.0, "kind": "auto", "spd": 9.0},
		{"x": -6.8, "z": 40.0, "dir": -1.0, "kind": "truck", "spd": 12.0},
		{"x": -6.8, "z": -110.0, "dir": -1.0, "kind": "bike", "spd": 13.5},
		{"x": -6.8, "z": -360.0, "dir": -1.0, "kind": "auto", "spd": 9.5},
		{"x": -6.8, "z": -610.0, "dir": -1.0, "kind": "bus_sarkari", "spd": 14.5},
		{"x": -6.8, "z": -860.0, "dir": -1.0, "kind": "truck", "spd": 11.5},
		{"x": -6.8, "z": -1080.0, "dir": -1.0, "kind": "bike", "spd": 14.0},
		# Northbound fast lane
		{"x": -3.2, "z": 110.0, "dir": -1.0, "kind": "car", "spd": 17.5},
		{"x": -3.2, "z": -220.0, "dir": -1.0, "kind": "bus_volvo", "spd": 19.5},
		{"x": -3.2, "z": -490.0, "dir": -1.0, "kind": "car", "spd": 18.0},
		{"x": -3.2, "z": -790.0, "dir": -1.0, "kind": "bus_private", "spd": 16.5},
		{"x": -3.2, "z": -1020.0, "dir": -1.0, "kind": "car", "spd": 18.5},
		# Southbound oncoming slow lane (+Z)
		{"x": 6.8, "z": 240.0, "dir": 1.0, "kind": "truck", "spd": 11.5},
		{"x": 6.8, "z": 20.0, "dir": 1.0, "kind": "auto", "spd": 8.8},
		{"x": 6.8, "z": -200.0, "dir": 1.0, "kind": "bike", "spd": 13.0},
		{"x": 6.8, "z": -440.0, "dir": 1.0, "kind": "bus_sarkari", "spd": 14.0},
		{"x": 6.8, "z": -760.0, "dir": 1.0, "kind": "truck", "spd": 12.0},
		{"x": 6.8, "z": -1060.0, "dir": 1.0, "kind": "auto", "spd": 9.2},
		# Southbound oncoming fast lane (+Z)
		{"x": 3.2, "z": 310.0, "dir": 1.0, "kind": "bus_volvo", "spd": 19.0},
		{"x": 3.2, "z": -60.0, "dir": 1.0, "kind": "car", "spd": 18.0},
		{"x": 3.2, "z": -330.0, "dir": 1.0, "kind": "bus_private", "spd": 16.0},
		{"x": 3.2, "z": -620.0, "dir": 1.0, "kind": "car", "spd": 17.5},
		{"x": 3.2, "z": -950.0, "dir": 1.0, "kind": "bus_volvo", "spd": 18.8},
		{"x": 3.2, "z": -1250.0, "dir": 1.0, "kind": "car", "spd": 17.0},
	]
	for s in specs:
		var node := VehicleFactory.create_vehicle_mesh(s["kind"])
		node.position = Vector3(s["x"], 0.02, s["z"])
		node.rotation.y = 0.0 if s["dir"] < 0.0 else PI
		add_child(node)
		# Attach lightweight kinematic collision box so player can feel traffic presence
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		var hl: float = float(node.get_meta("half_len", 2.0))
		bs.size = Vector3(2.2 if "bus" in s["kind"] or s["kind"] == "truck" else 1.5, 1.8, hl * 1.85)
		cs.shape = bs
		cs.position = Vector3(0, 1.1, 0)
		sb.add_child(cs)
		node.add_child(sb)

		highway_vehicles.append({
			"node": node,
			"lane_x": float(s["x"]),
			"dir": float(s["dir"]),
			"target_spd": float(s["spd"]),
			"cur_spd": float(s["spd"]),
			"half_len": hl,
			"kind": s["kind"],
		})

func _spawn_live_terminal_buses() -> void:
	# Live AI Bus 1 looping through Lucknow Bus Adda Bay 2!
	var lko_path: Array[Vector3] = [
		Vector3(-6.8, 0.02, 420.0),
		Vector3(-18.5, 0.02, 372.0),
		Vector3(-19.0, 0.02, 338.0), # Lucknow Bay 2 (glides beside Player Bay 1!)
		Vector3(-19.0, 0.02, 294.0), # Platform 2 pause point
		Vector3(-18.8, 0.02, 250.0),
		Vector3(-6.8, 0.02, 200.0),
	]
	var b1 := VehicleFactory.create_vehicle_mesh("bus_private")
	b1.position = lko_path[0]
	add_child(b1)
	terminal_buses.append({
		"node": b1,
		"path": lko_path,
		"wp": 1,
		"pause_wp": 3,
		"pause_timer": 0.0,
		"speed": 6.5,
		"is_stopped": false,
		"station": "lucknow",
	})

	# Live AI Bus 2 looping through Jaipur Pink City ISBT Bay 2!
	var jpr_path: Array[Vector3] = [
		Vector3(-6.8, 0.02, -1140.0),
		Vector3(-19.5, 0.02, -1205.0),
		Vector3(-24.4, 0.02, -1236.0), # Jaipur Bay 2
		Vector3(-24.4, 0.02, -1298.0), # Pulls ahead along platform
		Vector3(-17.5, 0.02, -1332.0),
		Vector3(6.8, 0.02, -1332.0),
		Vector3(6.8, 0.02, -1120.0),
	]
	var b2 := VehicleFactory.create_vehicle_mesh("bus_volvo")
	b2.position = jpr_path[1]
	add_child(b2)
	terminal_buses.append({
		"node": b2,
		"path": jpr_path,
		"wp": 2,
		"pause_wp": 3,
		"pause_timer": 0.0,
		"speed": 6.8,
		"is_stopped": false,
		"station": "jaipur",
	})

func _physics_process(delta: float) -> void:
	traffic_positions.clear()
	_update_highway_traffic(delta)
	_update_terminal_buses(delta)

func _update_highway_traffic(delta: float) -> void:
	var ppos := player_bus.global_position if player_bus != null else Vector3(9999, 0, 9999)
	for i in range(highway_vehicles.size()):
		var v: Dictionary = highway_vehicles[i]
		var n: Node3D = v["node"]
		var dir: float = v["dir"]
		var lx: float = v["lane_x"]
		var desired: float = v["target_spd"]
		var hl: float = v["half_len"]

		# Check distance to player bus if in same lane ahead
		if absf(ppos.x - lx) < 2.8:
			var dz_p := (ppos.z - n.position.z) * dir
			if dz_p > 0.0 and dz_p < hl + 16.0:
				desired = 0.0 if dz_p < hl + 9.0 else desired * 0.35

		# Check distance to other vehicles ahead in same lane
		for j in range(highway_vehicles.size()):
			if i == j:
				continue
			var o: Dictionary = highway_vehicles[j]
			if absf(float(o["lane_x"]) - lx) < 1.8:
				var onode: Node3D = o["node"]
				var dz := (onode.position.z - n.position.z) * dir
				if dz > 0.0 and dz < hl + float(o["half_len"]) + 10.0:
					desired = minf(desired, 0.0 if dz < hl + float(o["half_len"]) + 4.5 else float(o["cur_spd"]) * 0.85)

		v["cur_spd"] = lerpf(float(v["cur_spd"]), desired, clampf(delta * 3.5, 0.0, 1.0))
		n.position.z += dir * float(v["cur_spd"]) * delta

		# Loop cleanly across NH-27 highway span
		if dir < 0.0 and n.position.z < -1340.0:
			n.position.z = 380.0
		elif dir > 0.0 and n.position.z > 390.0:
			n.position.z = -1340.0

		traffic_positions.append(n.position)

func _update_terminal_buses(delta: float) -> void:
	for tb in terminal_buses:
		var n: Node3D = tb["node"]
		var path: Array = tb["path"]
		if float(tb["pause_timer"]) > 0.0:
			tb["pause_timer"] = float(tb["pause_timer"]) - delta
			tb["is_stopped"] = true
			traffic_positions.append(n.position)
			continue
		tb["is_stopped"] = false
		var target: Vector3 = path[int(tb["wp"])]
		var to := target - n.position
		to.y = 0.0
		var dist := to.length()
		if dist < 1.2:
			if int(tb["wp"]) == int(tb["pause_wp"]):
				tb["pause_timer"] = 8.5 # Stops at station to load/unload sawari!
			var next_wp := int(tb["wp"]) + 1
			if next_wp >= path.size():
				# Teleport back to start out of immediate view when looping
				n.position = path[0]
				tb["wp"] = 1
			else:
				tb["wp"] = next_wp
		else:
			var move_dir := to / dist
			var desired_yaw := atan2(-move_dir.x, -move_dir.z)
			n.rotation.y = lerp_angle(n.rotation.y, desired_yaw, clampf(delta * 3.2, 0.0, 1.0))
			# Slow down gracefully near player
			var spd := float(tb["speed"])
			if player_bus != null and n.position.distance_to(player_bus.global_position) < 11.5:
				spd = 0.0
				tb["is_stopped"] = true
			n.position += move_dir * spd * delta
		traffic_positions.append(n.position)

func is_ai_bus_stopped(station: String) -> bool:
	for tb in terminal_buses:
		if tb["station"] == station and bool(tb["is_stopped"]):
			return true
	return false
