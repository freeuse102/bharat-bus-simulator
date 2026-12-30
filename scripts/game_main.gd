extends Node3D
## Master gameplay scene controller uniting World, Bus Physics, Traffic, AI Buses, Passengers, Petrol Pump, Dhaba, Toll Plaza, and HUD.

const WorldBuilder = preload("res://scripts/world/world_builder.gd")
const BusController = preload("res://scripts/bus/bus_controller.gd")
const TrafficManager = preload("res://scripts/ai/traffic_manager.gd")
const PassengerManager = preload("res://scripts/ai/passenger_manager.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const TripSummaryScript = preload("res://scripts/ui/trip_summary.gd")
const AtmosphereScript = preload("res://scripts/core/atmosphere_manager.gd")
const CutsceneScript = preload("res://scripts/cutscenes/cutscene_director.gd")

var bus
var traffic_mgr: Node3D
var passenger_mgr: Node3D
var hud: CanvasLayer
var world_info: Dictionary = {}
var toll_barrier: Node3D
var atmosphere
var cutscene: CutsceneDirector

var _refueling: bool = false
var _fuel_accum_cost: float = 0.0
var _barrier_angle: float = 0.0
var _guide_timer: float = 0.0
var _summary_shown: bool = false

func _ready() -> void:
	if GameState.passengers_total_carried == 0 and GameState.trip_time_sec == 0.0:
		GameState.start_new_trip()

	world_info = WorldBuilder.build_world(self)
	toll_barrier = world_info.get("toll_barrier")

	# Spawn player bus cleanly at Lucknow Bus Adda Bay 1
	bus = BusController.new()
	bus.name = "PlayerBus"
	bus.position = Vector3(-24.5, 0.25, GameState.ROUTE_START_Z)
	add_child(bus)
	bus.setup(GameState.selected_bus)

	# 3-Mode HDRI Atmosphere (defaults to Cinematic Rainy Night: "Thandi Raat, Garam Dhaba"!)
	atmosphere = AtmosphereScript.new()
	atmosphere.name = "AtmosphereManager"
	add_child(atmosphere)
	atmosphere.setup(world_info.get("world_env"), world_info.get("sun"), world_info.get("wet_mats", []))
	atmosphere.mode_changed.connect(func(_idx: int, _nm: String):
		if bus != null:
			bus.set_rain_mode(atmosphere.is_raining() or atmosphere.is_dark())
	)
	bus.set_rain_mode(atmosphere.is_raining() or atmosphere.is_dark())

	traffic_mgr = TrafficManager.new()
	traffic_mgr.name = "TrafficManager"
	add_child(traffic_mgr)
	traffic_mgr.setup(bus)

	passenger_mgr = PassengerManager.new()
	passenger_mgr.name = "PassengerManager"
	add_child(passenger_mgr)
	passenger_mgr.setup(bus, world_info)

	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.setup(bus, traffic_mgr, passenger_mgr, atmosphere)
	hud.refuel_requested.connect(func(active: bool): _refueling = active)
	hud.context_action_pressed.connect(_on_context_action)
	hud.menu_requested.connect(_go_menu)

	# Mobile-friendly screen_fx shader + cinema letterbox cutscene director
	cutscene = CutsceneScript.new()
	cutscene.name = "CutsceneDirector"
	add_child(cutscene)
	bus.collision_occurred.connect(func(intensity: float):
		if cutscene != null:
			cutscene.trigger_edge_pulse(intensity)
	)
	if DisplayServer.get_name() != "headless":
		call_deferred("_start_intro_cutscene")

	GameState.trip_completed.connect(_on_trip_completed)
	GameState.show_toast("Swagat hai! DOOR kholo sawari chadhane ke liye.", Color(1.0, 0.90, 0.36))

func _start_intro_cutscene() -> void:
	if cutscene != null and bus != null and hud != null:
		hud.visible = false
		await cutscene.play_intro_departure(bus)
		if is_instance_valid(hud):
			hud.visible = true

func _physics_process(delta: float) -> void:
	if bus == null:
		return
	var ppos: Vector3 = bus.global_position
	if atmosphere != null:
		atmosphere.update_follow_target(ppos)
	if cutscene != null:
		cutscene.set_speed_vignette(clampf((float(bus.speed_kmh) - 65.0) / 50.0, 0.0, 1.0))

	if toll_barrier != null:
		var near_toll: bool = absf(ppos.z - GameState.ROUTE_TOLL_Z) < 22.0 and ppos.x < 2.0 and ppos.x > -15.0
		if near_toll and not GameState.toll_paid and ppos.z > GameState.ROUTE_TOLL_Z - 10.0:
			GameState.toll_paid = true
			GameState.spend_money(GameState.TOLL_FEE)
			AudioManager.play_sfx("ticket", 1.15)
			GameState.show_toast("FASTag OK! Toll ₹%d deducted — Gate Open!" % GameState.TOLL_FEE, Color(0.55, 0.92, 1.0))
		var target_ang: float = 1.42 if near_toll else 0.0
		_barrier_angle = lerpf(_barrier_angle, target_ang, clampf(delta * 4.2, 0.0, 1.0))
		toll_barrier.rotation.z = _barrier_angle

	var pump_pos: Vector3 = world_info["pump"]["bay_pos"]
	var at_pump: bool = ppos.distance_to(pump_pos) < 12.0 and float(bus.speed_kmh) < 10.0
	if _refueling and at_pump and GameState.fuel_liters < GameState.max_fuel_liters - 0.1:
		var add_l := 16.0 * delta
		var cost := add_l * GameState.FUEL_PRICE_PER_LITER
		if GameState.money >= int(ceil(_fuel_accum_cost + cost)):
			GameState.fuel_liters = minf(GameState.max_fuel_liters, GameState.fuel_liters + add_l)
			_fuel_accum_cost += cost
			if _fuel_accum_cost >= 10.0:
				var pay := int(floor(_fuel_accum_cost))
				_fuel_accum_cost -= pay
				GameState.spend_money(pay)
				GameState.fuel_spent += pay
		else:
			_refueling = false
			GameState.show_toast("Paise kam hain Diesel ke liye!", Color(1.0, 0.50, 0.35))
	elif _fuel_accum_cost >= 1.0 and not _refueling:
		var pay := int(round(_fuel_accum_cost))
		_fuel_accum_cost = 0.0
		if GameState.spend_money(pay):
			GameState.fuel_spent += pay

	_guide_timer += delta
	if _guide_timer >= 0.15:
		_guide_timer = 0.0
		_update_context_and_guide(ppos, at_pump)

func _update_context_and_guide(ppos: Vector3, at_pump: bool) -> void:
	var dhaba_pos: Vector3 = world_info["dhaba"]["bay_pos"]
	if at_pump:
		if GameState.fuel_liters >= GameState.max_fuel_liters - 0.5:
			hud.set_context_prompt("", "")
		else:
			hud.set_context_prompt("refuel", "HOLD: REFUEL DIESEL (₹90.5/L)", true)
	elif passenger_mgr.dhaba_phase == "unloading" or passenger_mgr.dhaba_phase == "resting":
		hud.set_context_prompt("recall", "📯 CALL SAWARI (BLOW HORN)", true)
	elif passenger_mgr.dhaba_phase == "none" and GameState.passengers_on_board > 0 and ppos.distance_to(dhaba_pos) < 15.0 and bus.speed_kmh < 10.0:
		hud.set_context_prompt("door", "☕ OPEN DOOR — DHABA BREAK!", true)
	elif passenger_mgr.get_lucknow_waiting_count() > 0 and ppos.distance_to(Vector3(-24.5, 0.0, 315.0)) < 16.0 and bus.speed_kmh < 10.0 and not bus.door_open:
		hud.set_context_prompt("door", "🚪 OPEN DOOR (BOARD 8 SAWARI)", false)
	elif ppos.distance_to(Vector3(-24.5, 0.0, -1265.0)) < 17.5 and bus.speed_kmh < 10.0 and not bus.door_open:
		hud.set_context_prompt("door", "🏁 OPEN DOOR (JAIPUR ARRIVAL)", false)
	else:
		var near_wave := false
		for rp in passenger_mgr.get_roadside_positions():
			if ppos.distance_to(rp) < 18.0:
				near_wave = true
				break
		if near_wave and not bus.door_open:
			hud.set_context_prompt("door", "✋ STOP & OPEN DOOR (SAWARI!)", false)
		else:
			hud.set_context_prompt("", "")

	if passenger_mgr.get_lucknow_waiting_count() > 0 and ppos.z > 280.0:
		hud.set_guide_text("Lucknow Bus Adda: DOOR kholo sawari chadhane ke liye (Phir exit se NH-27!)")
	elif ppos.z > -190.0:
		hud.set_guide_text("NH-27 Left Lane: Waving sawari pick karo • Dhaba: %dm" % maxi(0, int(ppos.z - GameState.ROUTE_DHABA_Z)))
	elif ppos.z > -325.0:
		hud.set_guide_text("LEFT SIDE: Shree Ji Highway Dhaba (Chai, Charpai & +₹180 Bonus!)")
	elif ppos.z > -565.0:
		hud.set_guide_text("LEFT SIDE: Bharat Indian Fuel Pump (Diesel Refuel • ₹90.5/L)")
	elif ppos.z > -760.0:
		hud.set_guide_text("NHAI FASTag Toll Plaza Ahead — Slow down on left bus lane")
	elif ppos.z > -1185.0:
		hud.set_guide_text("Jaipur Pink City ISBT: %dm Ahead — Check Roadside Sawari!" % maxi(0, int(ppos.z - GameState.ROUTE_END_Z)))
	else:
		hud.set_guide_text("Jaipur Pink City ISBT! Green Arrival Bay 1 mein park karke DOOR kholo!")

func _on_context_action(action_id: String) -> void:
	if action_id == "door":
		bus.toggle_door()
	elif action_id == "recall":
		bus.blast_horn()

func _on_trip_completed(summary: Dictionary) -> void:
	if _summary_shown:
		return
	_summary_shown = true
	if cutscene != null and bus != null and DisplayServer.get_name() != "headless":
		if hud != null:
			hud.visible = false
		await cutscene.play_arrival_celebration(bus)
		if is_instance_valid(hud):
			hud.visible = true
	var sum_ui := TripSummaryScript.new()
	add_child(sum_ui)
	sum_ui.show_summary(summary)
	sum_ui.restart_requested.connect(func():
		GameState.start_new_trip()
		get_tree().reload_current_scene()
	)
	sum_ui.free_roam_requested.connect(func():
		GameState.free_roam = true
		GameState.show_toast("Free Roam ON! Pure NH-27 par ghoomo!", Color(0.55, 0.95, 1.0))
	)
	sum_ui.menu_requested.connect(_go_menu)

func _go_menu() -> void:
	AudioManager.stop_engine()
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
