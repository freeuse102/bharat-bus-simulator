extends Control
## Crisp custom-drawn Indian Highway GPS Minimap showing terminals, Dhaba, Petrol Pump, Toll, waving roadside sawari, traffic, and player arrow.

var player_bus: Node3D
var traffic_mgr: Node
var passenger_mgr: Node

const MAP_SCALE := 0.24 # pixels per meter (shows ~600m vertically inside radar)

func _process(_delta: float) -> void:
	queue_redraw()

func _world_to_map(world_pos: Vector3, ppos: Vector3, center: Vector2, half_sz: Vector2) -> Vector2:
	var dx := (world_pos.x - ppos.x) * MAP_SCALE
	var dz := (world_pos.z - ppos.z) * MAP_SCALE
	# Clamp gently to edge for distant landmarks so player always knows direction!
	var v := Vector2(clampf(dx, -half_sz.x + 8.0, half_sz.x - 8.0), clampf(dz, -half_sz.y + 8.0, half_sz.y - 8.0))
	return center + v

func _draw() -> void:
	var w := size.x
	var h := size.y
	var center := Vector2(w * 0.5, h * 0.58)
	var half_sz := Vector2(w * 0.5, h * 0.5)

	# Dark translucent GPS background & gold border
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.10, 0.16, 0.86), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.96, 0.72, 0.20, 0.92), false, 2.5)

	var ppos := player_bus.global_position if player_bus != null else Vector3(-24.5, 0.0, 315.0)
	var pyaw := player_bus.rotation.y if player_bus != null else 0.0

	# Draw NH-27 highway ribbon relative to player
	var road_x_l := center.x + (-10.0 - ppos.x) * MAP_SCALE
	var road_x_r := center.x + (10.0 - ppos.x) * MAP_SCALE
	draw_rect(Rect2(clampf(road_x_l, 2, w - 2), 4, maxf(4.0, road_x_r - road_x_l), h - 8), Color(0.28, 0.31, 0.36, 0.95), true)
	# Center yellow divider line
	var div_x := center.x + (0.0 - ppos.x) * MAP_SCALE
	if div_x > 4 and div_x < w - 4:
		draw_line(Vector2(div_x, 4), Vector2(div_x, h - 4), Color(0.95, 0.78, 0.24, 0.8), 1.5)

	# Landmark markers
	var landmarks := [
		{"pos": Vector3(-24.5, 0, GameState.ROUTE_START_Z), "col": Color(0.75, 0.82, 0.96), "r": 5.5},
		{"pos": Vector3(-20.5, 0, GameState.ROUTE_DHABA_Z), "col": Color(1.0, 0.56, 0.12), "r": 6.0},
		{"pos": Vector3(-19.5, 0, GameState.ROUTE_PUMP_Z), "col": Color(0.18, 0.84, 1.0), "r": 6.0},
		{"pos": Vector3(-5.0, 0, GameState.ROUTE_TOLL_Z), "col": Color(1.0, 0.92, 0.25), "r": 5.0},
		{"pos": Vector3(-24.5, 0, GameState.ROUTE_END_Z), "col": Color(0.22, 0.96, 0.56), "r": 7.0},
	]
	for lm in landmarks:
		var mp := _world_to_map(lm["pos"], ppos, center, half_sz)
		draw_circle(mp, lm["r"], lm["col"])
		draw_circle(mp, lm["r"] + 1.5, Color(0, 0, 0, 0.55), false, 1.2)

	# Pulsing green dots for roadside waving sawari
	if passenger_mgr != null and passenger_mgr.has_method("get_roadside_positions"):
		var rps: Array[Vector3] = passenger_mgr.get_roadside_positions()
		var pulse := 4.5 + sin(Time.get_ticks_msec() * 0.008) * 1.4
		for rp in rps:
			var mp := _world_to_map(rp, ppos, center, half_sz)
			draw_circle(mp, pulse, Color(0.32, 1.0, 0.45, 0.92))

	# Traffic blips
	if traffic_mgr != null:
		for tp_raw in traffic_mgr.traffic_positions:
			var tp: Vector3 = tp_raw
			var dz: float = (tp.z - ppos.z) * MAP_SCALE
			var dx: float = (tp.x - ppos.x) * MAP_SCALE
			if absf(dx) < half_sz.x - 6 and absf(dz) < half_sz.y - 6:
				draw_circle(center + Vector2(dx, dz), 2.5, Color(0.95, 0.34, 0.28, 0.85))

	# Player bus arrow (nose faces -Z when yaw == 0)
	var fwd2 := Vector2(-sin(pyaw), -cos(pyaw))
	var right2 := Vector2(-fwd2.y, fwd2.x)
	var pts := PackedVector2Array([
		center + fwd2 * 9.0,
		center - fwd2 * 6.0 + right2 * 5.5,
		center - fwd2 * 3.0,
		center - fwd2 * 6.0 - right2 * 5.5,
	])
	draw_colored_polygon(pts, Color(1.0, 0.92, 0.28))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.1, 0.1, 0.1), 1.4)

	# Legend mini strip at top inside map
	draw_string(ThemeDB.fallback_font, Vector2(6, 14), "NH-27 GPS", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.84, 0.38))
	var dist_jpr := maxf(0.0, ppos.z - GameState.ROUTE_END_Z)
	var d_txt := "%.2f km" % (dist_jpr / 1000.0) if dist_jpr >= 1000.0 else "%d m" % int(dist_jpr)
	draw_string(ThemeDB.fallback_font, Vector2(w - 58, 14), d_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.45, 1.0, 0.65))
