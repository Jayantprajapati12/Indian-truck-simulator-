extends Node

const SAVE_PATH := "user://indian_truck_career.cfg"

var balance := 250000
var completed_trips := 0
var lifetime_distance_km := 0.0
var active_trip: Dictionary = {}
var available_jobs: Array[Dictionary] = []
var hired_drivers: Array[Dictionary] = []
var owned_trucks: Array[String] = ["starter_truck"]
var selected_truck := "starter_truck"
var total_revenue := 0
var total_expenses := 0

func _ready() -> void:
	_generate_jobs()
	_load_career()

func _generate_jobs() -> void:
	available_jobs = [
		{"id":"BPL-IND-01","from":"Bhopal","to":"Indore","cargo":"Industrial electrical goods","distance":195.0,"weight":4500.0,"payout":18500,"fuel_cost":3900},
		{"id":"BPL-JBP-02","from":"Bhopal","to":"Jabalpur","cargo":"Packaged supplies","distance":320.0,"weight":6500.0,"payout":26500,"fuel_cost":6100},
		{"id":"BPL-UJN-03","from":"Bhopal","to":"Ujjain","cargo":"Building materials","distance":145.0,"weight":8000.0,"payout":14500,"fuel_cost":3200}
	]

func accept_job(job_id: String) -> bool:
	if not active_trip.is_empty():
		return false
	for job in available_jobs:
		if str(job.id) == job_id:
			active_trip = job.duplicate(true)
			active_trip["progress_km"] = 0.0
			active_trip["status"] = "active"
			return true
	return false

func add_trip_distance(distance_km: float) -> void:
	if active_trip.is_empty() or distance_km <= 0.0:
		return
	active_trip["progress_km"] = minf(float(active_trip.progress_km) + distance_km, float(active_trip.distance))
	lifetime_distance_km += distance_km

func complete_trip() -> Dictionary:
	if active_trip.is_empty():
		return {"ok":false,"message":"No active delivery"}
	if float(active_trip.progress_km) + 0.01 < float(active_trip.distance):
		return {"ok":false,"message":"Destination not reached"}
	var payout := int(active_trip.payout)
	var fuel_cost := int(active_trip.fuel_cost)
	var net := payout - fuel_cost
	balance += net
	total_revenue += payout
	total_expenses += fuel_cost
	completed_trips += 1
	var result := {"ok":true,"payout":payout,"fuel_cost":fuel_cost,"net":net,"destination":active_trip.to}
	active_trip.clear()
	_generate_jobs()
	save_career()
	return result

func hire_driver(driver_name: String) -> bool:
	if driver_name.strip_edges().is_empty() or hired_drivers.size() >= 5:
		return false
	for driver in hired_drivers:
		if str(driver.name).to_lower() == driver_name.strip_edges().to_lower():
			return false
	hired_drivers.append({"name":driver_name.strip_edges(),"salary_per_trip":1800,"status":"available"})
	save_career()
	return true

func dismiss_driver(index: int) -> bool:
	if index < 0 or index >= hired_drivers.size():
		return false
	hired_drivers.remove_at(index)
	save_career()
	return true

func buy_truck(truck_id: String, price: int) -> bool:
	if truck_id in owned_trucks or balance < price:
		return false
	balance -= price
	total_expenses += price
	owned_trucks.append(truck_id)
	selected_truck = truck_id
	save_career()
	return true

func save_career() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career","balance",balance)
	cfg.set_value("career","completed_trips",completed_trips)
	cfg.set_value("career","lifetime_distance_km",lifetime_distance_km)
	cfg.set_value("career","active_trip",active_trip)
	cfg.set_value("career","hired_drivers",hired_drivers)
	cfg.set_value("career","owned_trucks",owned_trucks)
	cfg.set_value("career","selected_truck",selected_truck)
	cfg.set_value("career","total_revenue",total_revenue)
	cfg.set_value("career","total_expenses",total_expenses)
	cfg.save(SAVE_PATH)

func _load_career() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	balance = int(cfg.get_value("career","balance",balance))
	completed_trips = int(cfg.get_value("career","completed_trips",completed_trips))
	lifetime_distance_km = float(cfg.get_value("career","lifetime_distance_km",lifetime_distance_km))
	active_trip = cfg.get_value("career","active_trip",active_trip)
	hired_drivers = cfg.get_value("career","hired_drivers",hired_drivers)
	owned_trucks = cfg.get_value("career","owned_trucks",owned_trucks)
	selected_truck = str(cfg.get_value("career","selected_truck",selected_truck))
	total_revenue = int(cfg.get_value("career","total_revenue",total_revenue))
	total_expenses = int(cfg.get_value("career","total_expenses",total_expenses))
