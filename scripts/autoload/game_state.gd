extends Node
## Global game state, wallet, route milestones, and trip stats.

signal money_changed(new_amount: int)
signal toast_requested(msg: String, color: Color)
signal trip_completed(summary: Dictionary)

const BUS_SARKARI := "sarkari"
const BUS_VOLVO := "volvo"

const TICKET_FARE_TERMINAL := 120
const TICKET_FARE_ROADSIDE := 90
const FUEL_PRICE_PER_LITER := 90.5
const TOLL_FEE := 50

const ROUTE_START_Z := 315.0     # Lucknow Bus Adda Bay 1
const ROUTE_DHABA_Z := -258.0    # Shree Ji Highway Dhaba
const ROUTE_PUMP_Z := -508.0     # Indian Fuel Pump
const ROUTE_TOLL_Z := -720.0     # NHAI Toll Plaza
const ROUTE_END_Z := -1265.0     # Jaipur Pink City ISBT Arrival Bay 1

var selected_bus: String = BUS_SARKARI
var money: int = 1500
var fuel_liters: float = 95.0
var max_fuel_liters: float = 140.0

var trip_fare_earned: int = 0
var roadside_pickups: int = 0
var terminal_boarded: int = 0
var fuel_spent: int = 0
var toll_paid: bool = false
var dhaba_break_done: bool = false
var dhaba_bonus: int = 0
var trip_time_sec: float = 0.0
var collisions: int = 0
var passengers_on_board: int = 0
var passengers_total_carried: int = 0
var trip_finished: bool = false
var free_roam: bool = false

# Control preference (can toggle on HUD)
var steering_mode: String = "buttons" # "buttons" or "wheel"

func start_new_trip() -> void:
	trip_fare_earned = 0
	roadside_pickups = 0
	terminal_boarded = 0
	fuel_spent = 0
	toll_paid = false
	dhaba_break_done = false
	dhaba_bonus = 0
	trip_time_sec = 0.0
	collisions = 0
	passengers_on_board = 0
	passengers_total_carried = 0
	trip_finished = false
	free_roam = false
	if selected_bus == BUS_VOLVO:
		max_fuel_liters = 180.0
		fuel_liters = 128.0
	else:
		max_fuel_liters = 140.0
		fuel_liters = 95.0

func add_money(amount: int, reason: String = "") -> void:
	money = maxi(0, money + amount)
	money_changed.emit(money)
	if amount > 0:
		trip_fare_earned += amount
	if reason != "":
		var col := Color(0.4, 1.0, 0.55) if amount >= 0 else Color(1.0, 0.72, 0.3)
		toast_requested.emit(reason, col)

func spend_money(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true

func show_toast(msg: String, color: Color = Color(1.0, 0.96, 0.8)) -> void:
	toast_requested.emit(msg, color)

func complete_trip() -> void:
	if trip_finished:
		return
	trip_finished = true
	var on_time_bonus := 300 if trip_time_sec < 210.0 else 150
	var smooth_bonus := maxi(0, 250 - collisions * 35)
	var extra := on_time_bonus + smooth_bonus
	add_money(extra)
	var summary := {
		"bus_name": "Bharat Volvo AC 9600" if selected_bus == BUS_VOLVO else "Sarkari Roadways (UPSRTC)",
		"time_sec": trip_time_sec,
		"passengers_carried": passengers_total_carried,
		"roadside_pickups": roadside_pickups,
		"dhaba_done": dhaba_break_done,
		"dhaba_bonus": dhaba_bonus,
		"on_time_bonus": on_time_bonus,
		"smooth_bonus": smooth_bonus,
		"fuel_spent": fuel_spent,
		"total_earned": trip_fare_earned,
		"wallet": money,
		"collisions": collisions,
	}
	trip_completed.emit(summary)
