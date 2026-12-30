extends Node3D
## Intelligent Indian Highway Traffic AI:
## - Exact bumper-to-bumper & yaw-aware diagonal clearance (ZERO clipping inside player bus!)
## - Smart double-lane overtaking with blinking indicators & smooth lane merge
## - Impatience honking (3D spatial horn + headlight flash) when blocked behind player
## - Oncoming wrong-way reaction (hard brake + horn + headlight flash + swerve to shoulder!)
## - Clean non-overlapping live terminal AI buses at Lucknow & Jaipur!

const VehicleFactory = preload("res://scripts/ai/vehicle_mesh_factory.gd")

var player_bus
var highway_vehicles: Array[Dictionary] = []
var terminal_buses: Array[Dictionary] = []
var traffic_positions: Array[Vector3] = []
var _horn_stream: AudioStream
var _blink_t: float = 0.0
var _blink_on: bool = false

func setup(player) -> void:
	player_bus = player
	_horn_stream = AudioManager.get_stream("horn_traffic")
	_spawn_highway_traffic()
	_spawn_live_terminal_buses()

func _attach_kinematic_box(node: Node3D, hw: float, hl: float) -> void:
	var sb := AnimatableBody3D.new()
	sb.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(hw * 1.9, 2.0, hl * 1.88)
	cs.shape = bs
	cs.position = Vector3(0.0, 1.15, 0.0)
	sb.add_child(cs)
	node.add_child(sb)

func _attach_3d_horn(node: Node3D) -> AudioStreamPlayer3D:
	var ap := AudioStreamPlayer3D.new()
	ap.stream = _horn_stream
	ap.max_distance = 65.0
	ap.unit_size = 10.0
	ap.volume_db = -3.0
	node.add_child(ap)
	return ap

func _spawn_highway_traffic() -> void:
	# Northbound (-Z): left slow = -6.8, right fast = -3.2
	# Southbound (+Z): left slow = +6.8, right fast = +3.2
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
		var node := VehicleFactory.create_vehicle_mesh(s["kind"])
		node.position = Vector3(s["x"], 0.02, s["z"])
		node.rotation.y = 0.0 if float(s["dir"]) < 0.0 else PI
		add_child(node)
		var hl: float = float(node.get_meta("half_len", 2.0))
		var hw: float = float(node.get_meta("half_wid", 1.0))
		_attach_kinematic_box(node, hw, hl)
		var horn_ap := _attach_3d_horn(node)

		highway_vehicles.append({
			"node": node,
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
			"ind_state": 0, # -1 left, 0 off, +1 right
			"wait_timer": 0.0,
			"horn_cd": 0.0,
			"flash_timer": 0.0,
			"horn_ap": horn_ap,
		})

func _spawn_live_terminal_buses() -> void:
	# Lucknow AI Private Deluxe Bus — completely separate Bay 2 corridor (x=-18.2, plenty of side gap from player Bay 1 at -24.5!)
	var lko_path: Array[Vector3] = [
		Vector3(-6.8, 0.02, 425.0),
		Vector3(-17.8, 0.02, 374.0),
		Vector3(-18.2, 0.02, 338.0),
		Vector3(-18.2, 0.02, 294.0),
		Vector3(-17.6, 0.02, 250.0),
		Vector3(-6.8, 0.02, 198.0),
	]
	var b1 := VehicleFactory.create_vehicle_mesh("bus_private")
	b1.position = lko_path[0]
	add_child(b1)
	var b1_hl: float = float(b1.get_meta("half_len", 5.8))
	_attach_kinematic_box(b1, float(b1.get_meta("half_wid", 1.3)), b1_hl)
	terminal_buses.append({
		"node": b1, "path": lko_path, "wp": 1, "pause_wp": 3, "pause_timer": 0.0,
		"speed": 6.2, "is_stopped": false, "station": "lucknow",
		"half_len": b1_hl, "wait_timer": 0.0, "horn_cd": 0.0, "horn_ap": _attach_3d_horn(b1),
	})

	# Jaipur AI Volvo Bus — Bay 2 corridor (-18.2)
	var jpr_path: Array[Vector3] = [
		Vector3(-6.8, 0.02, -1140.0),
		Vector3(-17.8, 0.02, -1206.0),
		Vector3(-18.2, 0.02, -1238.0),
		Vector3(-18.2, 0.02, -1298.0),
		Vector3(-16.5, 0.02, -1332.0),
		Vector3(6.8, 0.02, -1332.0),
		Vector3(6.8, 0.02, -1120.0),
	]
	var b2 := VehicleFactory.create_vehicle_mesh("bus_volvo")
	b2.position = jpr_path[1]
	add_child(b2)
	var b2_hl: float = float(b2.get_meta("half_len", 6.5))
	_attach_kinematic_box(b2, float(b2.get_meta("half_wid", 1.32)), b2_hl)
	terminal_buses.append({
		"node": b2, "path": jpr_path, "wp": 2, "pause_wp": 3, "pause_timer": 0.0,
		"speed": 6.5, "is_stopped": false, "station": "jaipur",
		"half_len": b2_hl, "wait_timer": 0.0, "horn_cd": 0.0, "horn_ap": _attach_3d_horn(b2),
	})

func _get_player_extents() -> Dictionary:
	if player_bus == null:
		return {"pos": Vector3(9999, 0, 9999), "hx": 1.3, "hz": 6.0, "spd": 0.0}
	var yaw: float = player_bus.rotation.y
	var pl: float = player_bus.get_half_length() if player_bus.has_method("get_half_length") else 6.2
	var pw: float = player_bus.get_half_width() if player_bus.has_method("get_half_width") else 1.3
	# Projected axis-aligned bounding box accounting for bus diagonal yaw!
	var hx := absf(cos(yaw)) * pw + absf(sin(yaw)) * pl
	var hz := absf(sin(yaw)) * pw + absf(cos(yaw)) * pl
	return {"pos": player_bus.global_position, "hx": hx, "hz": hz, "spd": float(player_bus.forward_speed_ms)}

func _is_lane_clear(check_x: float, z: float, dir: float, my_idx: int, my_hl: float, pext: Dictionary, ahead_m: float, behind_m: float) -> bool:
	# Check player footprint
	var ppos: Vector3 = pext["pos"]
	if absf(ppos.x - check_x) < float(pext["hx"]) + 1.55:
		var dz_p := (ppos.z - z) * dir
		if dz_p > -(behind_m + float(pext["hz"])) and dz_p < (ahead_m + float(pext["hz"]) + my_hl):
			return false
	# Check all other highway vehicles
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
			ap.pitch_scale = randf_range(0.88, 1.15)
			ap.play()

func _update_highway_traffic(delta: float, pext: Dictionary) -> void:
	var ppos: Vector3 = pext["pos"]
	var phx: float = pext["hx"]
	var phz: float = pext["hz"]

	for i in range(highway_vehicles.size()):
		var v: Dictionary = highway_vehicles[i]
		var n: Node3D = v["node"]
		var dir: float = v["dir"]
		var hl: float = v["half_len"]
		var hw: float = v["half_wid"]
		var base_x: float = v["base_lane_x"]
		var desired_spd: float = v["target_spd"]
		var cur_x: float = v["cur_x"]
		var blocked := false
		var blocked_by_player := false

		if float(v["horn_cd"]) > 0.0:
			v["horn_cd"] = float(v["horn_cd"]) - delta
		if float(v["flash_timer"]) > 0.0:
			v["flash_timer"] = float(v["flash_timer"]) - delta

		# --- 1. CHECK PLAYER BUS (exact diagonal bumper-to-bumper clearance!) ---
		var lat_p := absf(ppos.x - cur_x)
		var dz_p := (ppos.z - n.position.z) * dir
		var gap_p := dz_p - (hl + phz)
		if lat_p < hw + phx + 0.55 and gap_p > -2.0 and gap_p < 22.0:
			blocked = true
			blocked_by_player = true
			if gap_p < 5.8:
				desired_spd = 0.0
			else:
				desired_spd = minf(desired_spd, maxf(0.0, float(pext["spd"]) * (1.0 if dir < 0.0 else -1.0) * 0.85))
			# WRONG-WAY ONCOMING REACTION: player crossed into Southbound lane (+X)!
			if dir > 0.0 and ppos.x > -0.2:
				_honk_and_flash(v)
				desired_spd = 0.0 if gap_p < 14.0 else desired_spd * 0.3
				v["target_x"] = 8.9 # Swerve onto shoulder away from wrong-way bus!
				v["ind_state"] = 1 # Blink hazard/right indicator

		# --- 2. CHECK OTHER AI VEHICLES AHEAD ---
		for j in range(highway_vehicles.size()):
			if i == j:
				continue
			var o: Dictionary = highway_vehicles[j]
			var onode: Node3D = o["node"]
			if absf(float(o["cur_x"]) - cur_x) < hw + float(o["half_wid"]) + 0.45:
				var dz_o := (onode.position.z - n.position.z) * dir
				var gap_o := dz_o - (hl + float(o["half_len"]))
				if gap_o > -1.0 and gap_o < 18.0:
					blocked = true
					desired_spd = minf(desired_spd, 0.0 if gap_o < 5.2 else float(o["cur_spd"]) * 0.88)

		# --- 3. SMART DOUBLE-LANE OVERTAKING (Northbound & Southbound!) ---
		var overtake_x := -3.2 if dir < 0.0 else 3.2
		var is_slow_lane := absf(base_x) > 5.0
		if blocked and is_slow_lane and not bool(v["overtaking"]):
			# Right/inner lane clear? Overtake smoothly!
			if _is_lane_clear(overtake_x, n.position.z, dir, i, hl, pext, 24.0, 18.0):
				v["overtaking"] = true
				v["target_x"] = overtake_x
				v["ind_state"] = 1 # Signal right to overtake
				blocked = false
				desired_spd = float(v["target_spd"]) * 1.12
		elif bool(v["overtaking"]):
			# Return to base left lane once clear of obstacle!
			if _is_lane_clear(base_x, n.position.z, dir, i, hl, pext, 14.0, 18.0):
				v["overtaking"] = false
				v["target_x"] = base_x
				v["ind_state"] = -1 # Signal left returning
		elif not (dir > 0.0 and ppos.x > -0.2):
			v["target_x"] = base_x
			if absf(cur_x - base_x) < 0.25:
				v["ind_state"] = 0

		# --- 4. IMPATIENCE HONKING WHEN BLOCKED BEHIND PLAYER ---
		if blocked and blocked_by_player and desired_spd < 2.0:
			v["wait_timer"] = float(v["wait_timer"]) + delta
			if float(v["wait_timer"]) > 2.4:
				_honk_and_flash(v)
		else:
			v["wait_timer"] = 0.0

		# Smooth lateral lane-change steering + gentle yaw tilt!
		var tx: float = v["target_x"]
		var lat_diff := tx - cur_x
		var lat_step := clampf(lat_diff, -2.6 * delta, 2.6 * delta)
		if float(v["cur_spd"]) > 0.8 or absf(lat_diff) > 0.15:
			cur_x += lat_step
		v["cur_x"] = cur_x
		n.position.x = cur_x

		var base_yaw := 0.0 if dir < 0.0 else PI
		var steer_yaw := clampf(-lat_diff * 0.16 * (1.0 if dir < 0.0 else -1.0), -0.24, 0.24)
		n.rotation.y = lerp_angle(n.rotation.y, base_yaw + steer_yaw, clampf(delta * 5.0, 0.0, 1.0))

		v["cur_spd"] = lerpf(float(v["cur_spd"]), desired_spd, clampf(delta * (6.0 if desired_spd == 0.0 else 3.2), 0.0, 1.0))
		n.position.z += dir * float(v["cur_spd"]) * delta

		# Visual indicator & headlight flash updates
		var ind_st: int = v["ind_state"]
		var ml: StandardMaterial3D = n.get_meta("ind_l_mat", null)
		var mr: StandardMaterial3D = n.get_meta("ind_r_mat", null)
		var mh: StandardMaterial3D = n.get_meta("head_mat", null)
		if ml != null:
			ml.emission_energy_multiplier = 3.0 if (ind_st == -1 and _blink_on) else 0.0
		if mr != null:
			mr.emission_energy_multiplier = 3.0 if (ind_st == 1 and _blink_on) else 0.0
		if mh != null:
			var flashing := float(v["flash_timer"]) > 0.0 and (int(float(v["flash_timer"]) * 12.0) % 2 == 0)
			mh.emission_energy_multiplier = 5.5 if flashing else 1.6

		if dir < 0.0 and n.position.z < -1340.0:
			n.position.z = 380.0
		elif dir > 0.0 and n.position.z > 390.0:
			n.position.z = -1340.0

		traffic_positions.append(n.position)

func _update_terminal_buses(delta: float, pext: Dictionary) -> void:
	var ppos: Vector3 = pext["pos"]
	var phx: float = pext["hx"]
	var phz: float = pext["hz"]

	for tb in terminal_buses:
		var n: Node3D = tb["node"]
		var path: Array = tb["path"]
		var hl: float = tb["half_len"]
		if float(tb["horn_cd"]) > 0.0:
			tb["horn_cd"] = float(tb["horn_cd"]) - delta

		if float(tb["pause_timer"]) > 0.0:
			tb["pause_timer"] = float(tb["pause_timer"]) - delta
			tb["is_stopped"] = true
			traffic_positions.append(n.position)
			continue

		var target: Vector3 = path[int(tb["wp"])]
		var to := target - n.position
		to.y = 0.0
		var dist := to.length()
		if dist < 1.2:
			if int(tb["wp"]) == int(tb["pause_wp"]):
				tb["pause_timer"] = 8.5
			var next_wp := int(tb["wp"]) + 1
			if next_wp >= path.size():
				n.position = path[0]
				tb["wp"] = 1
			else:
				tb["wp"] = next_wp
			traffic_positions.append(n.position)
			continue

		var move_dir := to / dist
		var desired_yaw := atan2(-move_dir.x, -move_dir.z)
		n.rotation.y = lerp_angle(n.rotation.y, desired_yaw, clampf(delta * 3.2, 0.0, 1.0))

		# EXACT bumper-to-bumper check in AI bus's forward cone! (NEVER clips player bus!)
		var to_p := ppos - n.position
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

		n.position += move_dir * spd * delta
		traffic_positions.append(n.position)
