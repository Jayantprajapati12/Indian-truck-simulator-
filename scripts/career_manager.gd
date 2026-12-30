extends Node

const SAVE_PATH := "user://indian_truck_career.cfg"
const JOB_TEMPLATES: Array[Dictionary] = [
	{"route":"Bhopal → Indore","from":"Bhopal","to":"Indore","cargo":"Industrial electrical goods","distance_km":195.0,"weight_kg":4500.0,"payout":18500,"fuel_budget":3900},
	{"route":"Bhopal → Jabalpur","from":"Bhopal","to":"Jabalpur","cargo":"Packaged supplies","distance_km":320.0,"weight_kg":6500.0,"payout":26500,"fuel_budget":6100},
	{"route":"Bhopal → Ujjain","from":"Bhopal","to":"Ujjain","cargo":"Building materials","distance_km":145.0,"weight_kg":8000.0,"payout":14500,"fuel_budget":3200}
]

var balance := 250000
var completed_trips := 0
var lifetime_distance_km := 0.0
var active_trip: Dictionary = {}
var hired_drivers: Array[Dictionary] = []
var owned_trucks: Array[String] = ["starter_truck"]
var selected_truck := "starter_truck"
var total_revenue := 0
var total_expenses := 0
var next_job_number := 1
var last_result: Dictionary = {}

func _ready() -> void:
	_load_career()

func get_board_text() -> String:
	if not active_trip.is_empty():
		var remaining := maxf(0.0, float(active_trip.distance_km) - float(active_trip.progress_km))
		return "ACTIVE DELIVERY\n%s\n%s → %s\nCargo: %s (%.1f t)\nProgress: %.2f / %.0f km\nRemaining: %.2f km\nGross: ₹%d | Fuel budget: ₹%d" % [
			str(active_trip.job_id), str(active_trip.from), str(active_trip.to),
			str(active_trip.cargo), float(active_trip.weight_kg) / 1000.0,
			float(active_trip.progress_km), float(active_trip.distance_km), remaining,
			int(active_trip.payout), int(active_trip.fuel_budget)
		]
	var job := _make_next_job_preview()
	return "AVAILABLE DELIVERY\n%s\n%s\nCargo: %s (%.1f t)\nDistance: %.0f km\nGross payout: ₹%d\nEstimated fuel budget: ₹%d\nExpected balance after fuel: ₹%d" % [
		str(job.job_id), str(job.route), str(job.cargo), float(job.weight_kg) / 1000.0,
		float(job.distance_km), int(job.payout), int(job.fuel_budget),
		int(job.payout) - int(job.fuel_budget)
	]

func _make_next_job_preview() -> Dictionary:
	var template: Dictionary = JOB_TEMPLATES[(next_job_number - 1) % JOB_TEMPLATES.size()]
	var job := template.duplicate(true)
	job["job_id"] = "MP-%04d" % next_job_number
	job["progress_km"] = 0.0
	return job

func accept_next_job() -> bool:
	if not active_trip.is_empty():
		return false
	active_trip = _make_next_job_preview()
	active_trip["status"] = "active"
	next_job_number += 1
	save_career()
	return true

func record_trip_distance(distance_km: float) -> void:
	if active_trip.is_empty() or distance_km <= 0.0:
		return
	var old_progress := float(active_trip.progress_km)
	var new_progress := minf(old_progress + distance_km, float(active_trip.distance_km))
	var accepted_distance := new_progress - old_progress
	active_trip["progress_km"] = new_progress
	lifetime_distance_km += accepted_distance
	if accepted_distance > 0.0:
		save_career()

func can_complete_trip() -> bool:
	return not active_trip.is_empty() and float(active_trip.progress_km) + 0.001 >= float(active_trip.distance_km)

func complete_trip() -> Dictionary:
	if active_trip.is_empty():
		return {"ok":false,"message":"No active delivery"}
	if not can_complete_trip():
		return {"ok":false,"message":"Destination not reached"}
	var gross := int(active_trip.payout)
	var fuel_cost := int(active_trip.fuel_budget)
	var net := gross - fuel_cost
	balance += net
	total_revenue += gross
	total_expenses += fuel_cost
	completed_trips += 1
	last_result = {
		"ok":true,
		"job_id":str(active_trip.job_id),
		"route":str(active_trip.route),
		"gross":gross,
		"fuel_cost":fuel_cost,
		"net":net
	}
	active_trip.clear()
	save_career()
	return last_result.duplicate(true)

func hire_driver(driver_name: String) -> bool:
	var clean_name := driver_name.strip_edges()
	if clean_name.is_empty() or hired_drivers.size() >= 5:
		return false
	for driver in hired_drivers:
		if str(driver.get("name", "")).to_lower() == clean_name.to_lower():
			return false
	hired_drivers.append({"name":clean_name,"salary_per_trip":1800,"status":"available"})
	save_career()
	return true

func dismiss_driver(index: int) -> bool:
	if index < 0 or index >= hired_drivers.size():
		return false
	hired_drivers.remove_at(index)
	save_career()
	return true

func buy_truck(truck_id: String, price: int) -> bool:
	if truck_id.strip_edges().is_empty() or price < 0 or truck_id in owned_trucks or balance < price:
		return false
	balance -= price
	total_expenses += price
	owned_trucks.append(truck_id)
	selected_truck = truck_id
	save_career()
	return true

func save_career() -> bool:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "balance", balance)
	cfg.set_value("career", "completed_trips", completed_trips)
	cfg.set_value("career", "lifetime_distance_km", lifetime_distance_km)
	cfg.set_value("career", "active_trip", active_trip)
	cfg.set_value("career", "hired_drivers", hired_drivers)
	cfg.set_value("career", "owned_trucks", owned_trucks)
	cfg.set_value("career", "selected_truck", selected_truck)
	cfg.set_value("career", "total_revenue", total_revenue)
	cfg.set_value("career", "total_expenses", total_expenses)
	cfg.set_value("career", "next_job_number", next_job_number)
	return cfg.save(SAVE_PATH) == OK

func _load_career() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	balance = int(cfg.get_value("career", "balance", balance))
	completed_trips = maxi(0, int(cfg.get_value("career", "completed_trips", completed_trips)))
	lifetime_distance_km = maxf(0.0, float(cfg.get_value("career", "lifetime_distance_km", lifetime_distance_km)))
	active_trip = cfg.get_value("career", "active_trip", active_trip)
	hired_drivers = cfg.get_value("career", "hired_drivers", hired_drivers)
	owned_trucks = cfg.get_value("career", "owned_trucks", owned_trucks)
	selected_truck = str(cfg.get_value("career", "selected_truck", selected_truck))
	total_revenue = int(cfg.get_value("career", "total_revenue", total_revenue))
	total_expenses = int(cfg.get_value("career", "total_expenses", total_expenses))
	next_job_number = maxi(1, int(cfg.get_value("career", "next_job_number", next_job_number)))
	if not active_trip.is_empty():
		if not active_trip.has("progress_km") or not active_trip.has("distance_km"):
			active_trip.clear()
		else:
			active_trip["progress_km"] = clampf(float(active_trip.progress_km), 0.0, float(active_trip.distance_km))
	return true
