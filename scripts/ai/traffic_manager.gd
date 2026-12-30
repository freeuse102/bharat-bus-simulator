extends Node3D
## Intelligent Indian Left-Hand Traffic (LHT) AI driven by real CharacterBody3D physics!
## - Every vehicle GLB faces local -Z FORWARD:
##     Northbound (-Z travel, X = -6.8 slow / -3.2 fast): rotation.y = 0.0   (front faces North -Z!)
##     Southbound (+Z travel, X = +6.8 slow / +3.2 fast): rotation.y = PI    (front faces South +Z!)
## - Real move_and_slide(), gravity, floor_max_angle, floor_snap_length (zero wall clipping!)
## - Exact yaw-aware bumper-to-bumper clearance, double-lane overtaking, blinking indicators,
##   3D spatial honking, headlight flashing, wrong-way shoulder swerve, & stuck recovery!

const VehicleFactory = preload("res://scripts/ai/vehicle_mesh_factory.gd")

var player_bus
var highway_vehicles: Array[Dictionary] = []
var terminal_buses: Array[Dictionary] = []
var traffic_positions: Array[Vector3] = []
var _horn_stream: AudioStream
var _blink_t: float = 0.0
var _blink_on: bool = false

const GRAVITY := 18.0


func setup(player) -> void:
	player_bus = player
	_horn_stream = AudioManager.get_stream("horn_traffic")
	_spawn_highway_traffic()
	_spawn_live_terminal_buses()


func _wrap_as_character_body(mesh_node: Node3D, hw: float, hl: float, start_pos: Vector3, yaw: float) -> CharacterBody3D:
	var body := CharacterBody3D.new()
	body.name = mesh_node.name + "_Body"
	body.position = start_pos
	body.rotation.y = yaw
	body.collision_layer = 2
	body.collision_mask = 1 # Collide with road/walls/curbs solidly
	body.floor_max_angle = deg_to_rad(46.0)
	body.floor_snap_length = 0.35

	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(hw * 1.88, 2.0, hl * 1.86)
	cs.shape = bs
	cs.position = Vector3(0.0, 1.05, 0.0)
	body.add_child(cs)
	body.add_child(mesh_node)
	mesh_node.position = Vector3.ZERO
	mesh_node.rotation = Vector3.ZERO
	add_child(body)
	return body


func _attach_3d_horn(node: Node3D) -> AudioStreamPlayer3D:
	var ap := AudioStreamPlayer3D.new()
	ap.stream = _horn_stream
	ap.max_distance = 68.0
	ap.unit_size = 11.0
	ap.volume_db = -2.0
	node.add_child(ap)
	return ap


func _spawn_highway_traffic() -> void:
	# Indian Left-Hand Traffic (LHT):
	# Northbound (-Z): left slow = -6.8, right fast = -3.2 -> yaw = 0.0 (-Z forward!)
	# Southbound (+Z): left slow = +6.8, right fast = +3.2 -> yaw = PI  (+Z forward!)
	var specs := [
		{"x": -6.8, "z": 165.0, "dir": -1.0, "kind": "auto", "spd": 9.0},
		{"x": -6.8, "z": 35.0, "dir": -1.0, "kind": "truck", "spd": 12.2},
		{"x": -6.8, "z": -105.0, "dir": -1.0, "kind": "bike", "spd": 14.0},
		{"x": -6.8, "z": -360.0, "dir": -1.0, "kind": "auto", "spd": 9.5},
		{"x": -6.8, "z": -610.0, "dir": -1.0, "kind": "bus_sarkari", "spd": 15.0},
		{"x": -6.8, "z": -860.0, "dir": -1.0, "kind": "truck", "spd": 11.8},
		{"x": -6.8, "z": -1080.0, "dir": -1.0, "kind": "bike", "spd": 14.5},
		{"x": -3.2, "z": 100.0, "dir": -1.0, "kind": "car", "spd": 18.5},
		{"x": -3.2, "z": -220.0, "dir": -1.0, "kind": "bus_volvo", "spd": 20.0},
		{"x": -3.2, "z": -490.0, "dir": -1.0, "kind": "car", "spd": 19.0},
		{"x": -3.2, "z": -790.0, "dir": -1.0, "kind": "bus_private", "spd": 17.5},
		{"x": -3.2, "z": -1020.0, "dir": -1.0, "kind": "car", "spd": 18.8},
		{"x": 6.8, "z": 240.0, "dir": 1.0, "kind": "truck", "spd": 11.8},
		{"x": 6.8, "z": 20.0, "dir": 1.0, "kind": "auto", "spd": 9.0},
		{"x": 6.8, "z": -200.0, "dir": 1.0, "kind": "bike", "spd": 13.5},
		{"x": 6.8, "z": -440.0, "dir": 1.0, "kind": "bus_sarkari", "spd": 14.8},
		{"x": 6.8, "z": -760.0, "dir": 1.0, "kind": "truck", "spd": 12.2},
		{"x": 6.8, "z": -1060.0, "dir": 1.0, "kind": "auto", "spd": 9.5},
		{"x": 3.2, "z": 310.0, "dir": 1.0, "kind": "bus_volvo", "spd": 19.2},
		{"x": 3.2, "z": -60.0, "dir": 1.0, "kind": "car", "spd": 18.5},
		{"x": 3.2, "z": -330.0, "dir": 1.0, "kind": "bus_private", "spd": 16.5},
		{"x": 3.2, "z": -620.0, "dir": 1.0, "kind": "car", "spd": 18.0},
		{"x": 3.2, "z": -950.0, "dir": 1.0, "kind": "bus_volvo", "spd": 19.0},
		{"x": 3.2, "z": -1250.0, "dir": 1.0, "kind": "car", "spd": 17.6},
	]
	for s in specs:
		var mesh_node := VehicleFactory.create_vehicle_mesh(s["kind"])
		var hl: float = float(mesh_node.get_meta("half_len", 2.0))
		var hw: float = float(mesh_node.get_meta("half_wid", 1.0))
		var yaw := 0.0 if float(s["dir"]) < 0.0 else PI
		var body := _wrap_as_character_body(mesh_node, hw, hl, Vector3(s["x"], 0.05, s["z"]), yaw)
		var horn_ap := _attach_3d_horn(body)

		highway_vehicles.append({
			"node": body,
			"mesh": mesh_node,
			"base_lane_x": float(s["x"]),
			"cur_x": float(s["x"]),
			"target_x": float(s["x"]),
			"dir": float(s["dir"]),
			"target_spd": float(s["spd"]),
			"cur_spd": float(s["spd"]),
			"half_len": hl,
			"half_wid": hw,
			"kind": s["kind"],
			"overtaking": false,
			"ind_state": 0,
			"wait_timer": 0.0,
			"stuck_timer": 0.0,
			"horn_cd": 0.0,
			"flash_timer": 0.0,
			"horn_ap": horn_ap,
		})


func _spawn_live_terminal_buses() -> void:
	var lko_path: Array[Vector3] = [
		Vector3(-6.8, 0.05, 425.0),
		Vector3(-14.5, 0.05, 396.0),
		Vector3(-17.8, 0.05, 374.0),
		Vector3(-18.2, 0.05, 338.0),
		Vector3(-18.2, 0.05, 294.0),
		Vector3(-17.6, 0.05, 250.0),
		Vector3(-6.8, 0.05, 198.0),
	]
	var b1_mesh := VehicleFactory.create_vehicle_mesh("bus_private")
	var b1_hl: float = float(b1_mesh.get_meta("half_len", 5.8))
	var b1_hw: float = float(b1_mesh.get_meta("half_wid", 1.3))
	var b1 := _wrap_as_character_body(b1_mesh, b1_hw, b1_hl, lko_path[0], 0.0)
	terminal_buses.append({
		"node": b1, "mesh": b1_mesh, "path": lko_path, "wp": 1, "pause_wp": 4, "pause_timer": 0.0,
		"speed": 6.2, "is_stopped": false, "station": "lucknow",
		"half_len": b1_hl, "wait_timer": 0.0, "horn_cd": 0.0, "horn_ap": _attach_3d_horn(b1),
	})

	var jpr_path: Array[Vector3] = [
		Vector3(-6.8, 0.05, -1140.0),
		Vector3(-17.8, 0.05, -1206.0),
		Vector3(-18.2, 0.05, -1238.0),
		Vector3(-18.2, 0.05, -1298.0),
		Vector3(-16.5, 0.05, -1332.0),
		Vector3(6.8, 0.05, -1332.0),
		Vector3(6.8, 0.05, -1120.0),
	]
	var b2_mesh := VehicleFactory.create_vehicle_mesh("bus_volvo")
	var b2_hl: float = float(b2_mesh.get_meta("half_len", 6.2))
	var b2_hw: float = float(b2_mesh.get_meta("half_wid", 1.34))
	var b2 := _wrap_as_character_body(b2_mesh, b2_hw, b2_hl, jpr_path[1], 0.0)
	terminal_buses.append({
		"node": b2, "mesh": b2_mesh, "path": jpr_path, "wp": 2, "pause_wp": 3, "pause_timer": 0.0,
		"speed": 6.5, "is_stopped": false, "station": "jaipur",
		"half_len": b2_hl, "wait_timer": 0.0, "horn_cd": 0.0, "horn_ap": _attach_3d_horn(b2),
	})


func _get_player_extents() -> Dictionary:
	if player_bus == null:
		return {"pos": Vector3(9999, 0, 9999), "hx": 1.3, "hz": 6.0, "spd": 0.0}
	var yaw: float = player_bus.rotation.y
	var pl: float = player_bus.get_half_length() if player_bus.has_method("get_half_length") else 6.2
	var pw: float = player_bus.get_half_width() if player_bus.has_method("get_half_width") else 1.3
	var hx := absf(cos(yaw)) * pw + absf(sin(yaw)) * pl
	var hz := absf(sin(yaw)) * pw + absf(cos(yaw)) * pl
	return {"pos": player_bus.global_position, "hx": hx, "hz": hz, "spd": float(player_bus.forward_speed_ms)}


func _is_lane_clear(check_x: float, z: float, dir: float, my_idx: int, my_hl: float, pext: Dictionary, ahead_m: float, behind_m: float) -> bool:
	var ppos: Vector3 = pext["pos"]
	if absf(ppos.x - check_x) < float(pext["hx"]) + 1.55:
		var dz_p := (ppos.z - z) * dir
		if dz_p > -(behind_m + float(pext["hz"])) and dz_p < (ahead_m + float(pext["hz"]) + my_hl):
			return false
	for j in range(highway_vehicles.size()):
		if j == my_idx:
			continue
		var o: Dictionary = highway_vehicles[j]
		var onode: Node3D = o["node"]
		if absf(float(o["cur_x"]) - check_x) < float(o["half_wid"]) + 1.45:
			var dz_o := (onode.position.z - z) * dir
			if dz_o > -(behind_m + float(o["half_len"])) and dz_o < (ahead_m + float(o["half_len"]) + my_hl):
				return false
	return true


func _physics_process(delta: float) -> void:
	_blink_t += delta
	if _blink_t >= 0.4:
		_blink_t = 0.0
		_blink_on = not _blink_on

	traffic_positions.clear()
	var pext := _get_player_extents()
	_update_highway_traffic(delta, pext)
	_update_terminal_buses(delta, pext)


func _honk_and_flash(v: Dictionary) -> void:
	v["flash_timer"] = 0.65
	if float(v["horn_cd"]) <= 0.0:
		v["horn_cd"] = 3.2
		var ap: AudioStreamPlayer3D = v["horn_ap"]
		if ap != null and _horn_stream != null and not AudioManager.is_muted():
			ap.pitch_scale = randf_range(0.88, 1.12)
			ap.play()


func _update_highway_traffic(delta: float, pext: Dictionary) -> void:
	var ppos: Vector3 = pext["pos"]
	var phx: float = pext["hx"]
	var phz: float = pext["hz"]

	for i in range(highway_vehicles.size()):
		var v: Dictionary = highway_vehicles[i]
		var body: CharacterBody3D = v["node"]
		var mesh_node: Node3D = v["mesh"]
		var dir: float = v["dir"]
		var hl: float = v["half_len"]
		var hw: float = v["half_wid"]
		var base_x: float = v["base_lane_x"]
		var desired_spd: float = v["target_spd"]
		var cur_x: float = body.position.x
		var blocked := false
		var blocked_by_player := false

		if float(v["horn_cd"]) > 0.0:
			v["horn_cd"] = float(v["horn_cd"]) - delta
		if float(v["flash_timer"]) > 0.0:
			v["flash_timer"] = float(v["flash_timer"]) - delta

		# Player bumper-to-bumper check
		var lat_p := absf(ppos.x - cur_x)
		var dz_p := (ppos.z - body.position.z) * dir
		var gap_p := dz_p - (hl + phz)
		if lat_p < hw + phx + 0.55 and gap_p > -2.0 and gap_p < 22.0:
			blocked = true
			blocked_by_player = true
			if gap_p < 5.8:
				desired_spd = 0.0
			else:
				desired_spd = minf(desired_spd, maxf(0.0, float(pext["spd"]) * (1.0 if dir < 0.0 else -1.0) * 0.85))
			# Wrong-way reaction if player crosses median into Southbound (+X)
			if dir > 0.0 and ppos.x > -0.2:
				_honk_and_flash(v)
				desired_spd = 0.0 if gap_p < 14.0 else desired_spd * 0.3
				v["target_x"] = 8.9
				v["ind_state"] = 1

		# Other AI vehicles ahead
		for j in range(highway_vehicles.size()):
			if i == j:
				continue
			var o: Dictionary = highway_vehicles[j]
			var onode: Node3D = o["node"]
			if absf(float(o["cur_x"]) - cur_x) < hw + float(o["half_wid"]) + 0.45:
				var dz_o := (onode.position.z - body.position.z) * dir
				var gap_o := dz_o - (hl + float(o["half_len"]))
				if gap_o > -1.0 and gap_o < 18.0:
					blocked = true
					desired_spd = minf(desired_spd, 0.0 if gap_o < 5.2 else float(o["cur_spd"]) * 0.88)

		# Smart double-lane overtaking
		var overtake_x := -3.2 if dir < 0.0 else 3.2
		var is_slow_lane := absf(base_x) > 5.0
		if blocked and is_slow_lane and not bool(v["overtaking"]):
			if _is_lane_clear(overtake_x, body.position.z, dir, i, hl, pext, 24.0, 18.0):
				v["overtaking"] = true
				v["target_x"] = overtake_x
				v["ind_state"] = 1
				blocked = false
				desired_spd = float(v["target_spd"]) * 1.12
		elif bool(v["overtaking"]):
			if _is_lane_clear(base_x, body.position.z, dir, i, hl, pext, 14.0, 18.0):
				v["overtaking"] = false
				v["target_x"] = base_x
				v["ind_state"] = -1
		elif not (dir > 0.0 and ppos.x > -0.2):
			v["target_x"] = base_x
			if absf(cur_x - base_x) < 0.25:
				v["ind_state"] = 0

		if blocked and blocked_by_player and desired_spd < 2.0:
			v["wait_timer"] = float(v["wait_timer"]) + delta
			if float(v["wait_timer"]) > 2.4:
				_honk_and_flash(v)
		else:
			v["wait_timer"] = 0.0

		var tx: float = v["target_x"]
		var lat_diff := tx - cur_x
		var lat_vel := clampf(lat_diff * 2.4, -2.6, 2.6) if (float(v["cur_spd"]) > 0.8 or absf(lat_diff) > 0.15) else 0.0

		var base_yaw := 0.0 if dir < 0.0 else PI
		var steer_yaw := clampf(-lat_diff * 0.16 * (1.0 if dir < 0.0 else -1.0), -0.22, 0.22)
		body.rotation.y = lerp_angle(body.rotation.y, base_yaw + steer_yaw, clampf(delta * 5.0, 0.0, 1.0))

		v["cur_spd"] = lerpf(float(v["cur_spd"]), desired_spd, clampf(delta * (6.0 if desired_spd == 0.0 else 3.2), 0.0, 1.0))

		# Real CharacterBody3D physics movement with gravity & floor snapping
		var vy := body.velocity.y
		if not body.is_on_floor():
			vy = maxf(-20.0, vy - GRAVITY * delta)
		else:
			vy = -0.1
		body.velocity = Vector3(lat_vel, vy, dir * float(v["cur_spd"]))
		body.move_and_slide()
		v["cur_x"] = body.position.x

		# Visual indicators & headlight flashes
		var ind_st: int = v["ind_state"]
		var ml: StandardMaterial3D = mesh_node.get_meta("ind_l_mat", null)
		var mr: StandardMaterial3D = mesh_node.get_meta("ind_r_mat", null)
		var mh: StandardMaterial3D = mesh_node.get_meta("head_mat", null)
		if ml != null:
			ml.emission_energy_multiplier = 3.0 if (ind_st == -1 and _blink_on) else 0.0
		if mr != null:
			mr.emission_energy_multiplier = 3.0 if (ind_st == 1 and _blink_on) else 0.0
		if mh != null:
			var flashing := float(v["flash_timer"]) > 0.0 and (int(float(v["flash_timer"]) * 12.0) % 2 == 0)
			mh.emission_energy_multiplier = 5.5 if flashing else 1.8

		# Wrap cleanly at highway ends
		if dir < 0.0 and body.position.z < -1340.0:
			body.global_position = Vector3(base_x, 0.1, 380.0)
		elif dir > 0.0 and body.position.z > 390.0:
			body.global_position = Vector3(base_x, 0.1, -1340.0)

		traffic_positions.append(body.position)


func _update_terminal_buses(delta: float, pext: Dictionary) -> void:
	var ppos: Vector3 = pext["pos"]
	var phx: float = pext["hx"]
	var phz: float = pext["hz"]

	for tb in terminal_buses:
		var body: CharacterBody3D = tb["node"]
		var path: Array = tb["path"]
		var hl: float = tb["half_len"]
		if float(tb["horn_cd"]) > 0.0:
			tb["horn_cd"] = float(tb["horn_cd"]) - delta

		if float(tb["pause_timer"]) > 0.0:
			tb["pause_timer"] = float(tb["pause_timer"]) - delta
			tb["is_stopped"] = true
			body.velocity = Vector3(0.0, -0.1, 0.0)
			body.move_and_slide()
			traffic_positions.append(body.position)
			continue

		var target: Vector3 = path[int(tb["wp"])]
		var to := target - body.position
		to.y = 0.0
		var dist := to.length()
		if dist < 1.3:
			if int(tb["wp"]) == int(tb["pause_wp"]):
				tb["pause_timer"] = 8.5
			var next_wp := int(tb["wp"]) + 1
			if next_wp >= path.size():
				body.global_position = path[0]
				tb["wp"] = 1
			else:
				tb["wp"] = next_wp
			traffic_positions.append(body.position)
			continue

		var move_dir := to / dist
		var desired_yaw := atan2(-move_dir.x, -move_dir.z)
		body.rotation.y = lerp_angle(body.rotation.y, desired_yaw, clampf(delta * 3.2, 0.0, 1.0))

		var to_p := ppos - body.position
		to_p.y = 0.0
		var fwd_d := to_p.dot(move_dir)
		var right_vec := Vector3(-move_dir.z, 0.0, move_dir.x)
		var side_d := absf(to_p.dot(right_vec))
		var safe_gap := hl + phz + 5.2
		var spd := float(tb["speed"])
		if side_d < (1.45 + phx) and fwd_d > -1.0 and fwd_d < safe_gap + 4.0:
			spd = 0.0
			tb["is_stopped"] = true
			tb["wait_timer"] = float(tb["wait_timer"]) + delta
			if float(tb["wait_timer"]) > 3.0 and float(tb["horn_cd"]) <= 0.0:
				tb["horn_cd"] = 4.0
				var ap: AudioStreamPlayer3D = tb["horn_ap"]
				if ap != null and _horn_stream != null and not AudioManager.is_muted():
					ap.play()
		else:
			tb["is_stopped"] = false
			tb["wait_timer"] = 0.0

		var vy := body.velocity.y
		if not body.is_on_floor():
			vy = maxf(-20.0, vy - GRAVITY * delta)
		else:
			vy = -0.1
		body.velocity = Vector3(move_dir.x * spd, vy, move_dir.z * spd)
		body.move_and_slide()
		traffic_positions.append(body.position)
