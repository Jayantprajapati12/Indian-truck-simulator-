extends Node

const SAVE_PATH := "user://indian_truck_career.cfg"
const CAREER_SAVE_VERSION := 2
var _unsupported_save_version := false
const MIN_TRIP_DURATION_SECONDS := 900.0
const MAX_TRIP_DURATION_SECONDS := 7200.0
var job_templates: Array[Dictionary] = []
const TRUCK_PROFILES := {
	"starter_truck":{"name":"Tata 4018 Haulage","visual_asset_key":"indian_haulage_truck.glb","region":"India","category":"D","axles":2,"capacity_kg":6000.0,"torque_nm":1250.0,"power_kw":210.0,"price":0,"max_speed_kmh":140.0,"default_horn_id":"indian_classic"},
	"bharat_6x2":{"name":"BharatBenz 4228T","visual_asset_key":"indian_longhaul_6x4.glb","region":"India","category":"B","axles":3,"capacity_kg":14000.0,"torque_nm":1800.0,"power_kw":280.0,"price":650000,"max_speed_kmh":150.0,"default_horn_id":"punjabi_dual"},
	"ashok_8x4":{"name":"Ashok Leyland 4825","visual_asset_key":"indian_heavy_8x4.glb","region":"India","category":"B","axles":4,"capacity_kg":25000.0,"torque_nm":2400.0,"power_kw":360.0,"price":1450000,"max_speed_kmh":160.0,"default_horn_id":"desi_air"},
	"eicher_pro":{"name":"Eicher Pro 6048","region":"India","category":"D","axles":3,"capacity_kg":18000.0,"torque_nm":2100.0,"power_kw":320.0,"price":1150000,"max_speed_kmh":155.0,"default_horn_id":"temple_bell"},
	"volvo_fh":{"name":"Volvo FH16 750","region":"Europe","category":"A","axles":3,"capacity_kg":35000.0,"torque_nm":3550.0,"power_kw":552.0,"price":4200000,"max_speed_kmh":220.0,"default_horn_id":"highway_melody"},
	"scania_s":{"name":"Scania S770","region":"Europe","category":"A","axles":3,"capacity_kg":34000.0,"torque_nm":3700.0,"power_kw":566.0,"price":4500000,"max_speed_kmh":215.0,"default_horn_id":"rajasthani"},
	"man_tgx":{"name":"MAN TGX 18.640","region":"Europe","category":"A","axles":3,"capacity_kg":30000.0,"torque_nm":3000.0,"power_kw":471.0,"price":3600000,"max_speed_kmh":205.0,"default_horn_id":"haryana"},
	"mercedes_actros":{"name":"Mercedes-Benz Actros","region":"Europe","category":"B","axles":3,"capacity_kg":32000.0,"torque_nm":3000.0,"power_kw":460.0,"price":3800000,"max_speed_kmh":200.0,"default_horn_id":"madhya_pradesh"},
	"daf_xf":{"name":"DAF XF 530","region":"Europe","category":"C","axles":3,"capacity_kg":30000.0,"torque_nm":2700.0,"power_kw":390.0,"price":3300000,"max_speed_kmh":195.0,"default_horn_id":"maharashtra"},
	"iveco_sway":{"name":"Iveco S-Way","region":"Europe","category":"C","axles":3,"capacity_kg":28000.0,"torque_nm":2500.0,"power_kw":375.0,"price":3100000,"max_speed_kmh":190.0,"default_horn_id":"gujarat"},
	"tata_signa_5530":{"name":"Tata Signa 5530.S","region":"India","category":"B","axles":4,"capacity_kg":30000.0,"torque_nm":2500.0,"power_kw":400.0,"price":1850000,"max_speed_kmh":155.0,"default_horn_id":"himachal"},
	"eicher_pro_6035":{"name":"Eicher Pro 6035","region":"India","category":"D","axles":3,"capacity_kg":20000.0,"torque_nm":1800.0,"power_kw":260.0,"price":1320000,"max_speed_kmh":145.0,"default_horn_id":"uttarakhand"},
	"tata_prima_5530":{"name":"Tata Prima 5530.S","region":"India","category":"B","axles":4,"capacity_kg":30000.0,"torque_nm":2500.0,"power_kw":400.0,"price":1950000,"max_speed_kmh":155.0,"default_horn_id":"express"},
	"tata_lpt_1918":{"name":"Tata LPT 1918","region":"India","category":"D","axles":2,"capacity_kg":12000.0,"torque_nm":850.0,"power_kw":134.0,"price":720000,"max_speed_kmh":120.0,"default_horn_id":"heavy_duty"},
	"ashok_leyland_3520":{"name":"Ashok Leyland 3520","visual_asset_key":"indian_rigid_4x2.glb","region":"India","category":"C","axles":3,"capacity_kg":20000.0,"torque_nm":1900.0,"power_kw":200.0,"price":1120000,"max_speed_kmh":125.0,"default_horn_id":"royal"},
	"ashok_leyland_5525":{"name":"Ashok Leyland 5525","region":"India","category":"B","axles":4,"capacity_kg":32000.0,"torque_nm":2500.0,"power_kw":250.0,"price":1780000,"max_speed_kmh":135.0,"default_horn_id":"festival"},
	"bharatbenz_5528tt":{"name":"BharatBenz 5528TT","region":"India","category":"A","axles":4,"capacity_kg":40000.0,"torque_nm":1100.0,"power_kw":208.0,"price":2250000,"max_speed_kmh":120.0,"default_horn_id":"long_route"},
	"mahindra_blazo_x49":{"name":"Mahindra Blazo X 49","region":"India","category":"A","axles":4,"capacity_kg":35000.0,"torque_nm":2300.0,"power_kw":206.0,"price":2050000,"max_speed_kmh":130.0,"default_horn_id":"turbo"},
	"mercedes_arocs":{"name":"Mercedes-Benz Arocs","region":"Europe","category":"B","axles":4,"capacity_kg":36000.0,"torque_nm":2600.0,"power_kw":375.0,"price":3650000,"max_speed_kmh":145.0,"default_horn_id":"legend"},
	"man_tgs":{"name":"MAN TGS TGX 6x4","region":"Europe","category":"B","axles":3,"capacity_kg":30000.0,"torque_nm":2500.0,"power_kw":375.0,"price":3450000,"max_speed_kmh":150.0,"default_horn_id":"maharaja"},
}
const ROUTES := [["Bhopal","Indore",195.0],["Bhopal","Jabalpur",320.0],["Bhopal","Ujjain",188.0],["Indore","Nagpur",460.0],["Bhopal","Gwalior",430.0],["Indore","Pune",560.0],["Jabalpur","Raipur",360.0],["Ujjain","Jaipur",510.0],["Bhopal","Sagar",175.0],["Indore","Ahmedabad",390.0],["Chhindwara","Bhopal",290.0],["Chhindwara","Jabalpur",215.0],["Chhindwara","Seoni",85.0],["Chhindwara","Betul",125.0],["Chhindwara","Nagpur",125.0],["Indore","Ujjain",55.0],["Bhopal","Sanchi",50.0],["Bhopal","Narmadapuram",75.0],["Jabalpur","Mandla",95.0],["Bhopal","Vidisha",60.0],["Indore","Dewas",40.0],["Bhopal","Pachmarhi",200.0],["Sagar","Khajuraho",180.0]]
const CARGO_TYPES := [["Bricks",14000.0],["Cement bags",12000.0],["20-foot container",22000.0],["Fruit crates",6000.0],["Furniture",4000.0],["Wheat",10000.0],["Industrial machinery",10000.0],["Rice bags",8000.0],["Sand and aggregate",16000.0],["Steel coils",18000.0],["Timber",9000.0],["Vegetable crates",5000.0]]
const TRAILER_PROFILES := {
	"box": {"catalog_id":"cargo_3axle","tare_mass_kg":6200.0,"max_payload_kg":25000.0,"axle_count":3},
	"container": {"catalog_id":"container_3axle","tare_mass_kg":6500.0,"max_payload_kg":26000.0,"axle_count":3},
	"flatbed": {"catalog_id":"flatbed_2axle","tare_mass_kg":5500.0,"max_payload_kg":18000.0,"axle_count":2},
	"lowbed": {"catalog_id":"lowbed_4axle","tare_mass_kg":9000.0,"max_payload_kg":32000.0,"axle_count":4},
	"tanker": {"catalog_id":"tanker_3axle","tare_mass_kg":7000.0,"max_payload_kg":24000.0,"axle_count":3}
}

var remote_trailer_profiles: Dictionary = {}

func apply_remote_trailer_catalog(rows: Variant) -> bool:
	if not rows is Array or rows.size() != TRAILER_PROFILES.size():
		return false
	var validated_profiles: Dictionary = {}
	for row in rows:
		if not row is Dictionary:
			return false
		var trailer_type := str(row.get("trailer_type", "")).strip_edges().to_lower()
		if not TRAILER_PROFILES.has(trailer_type) or validated_profiles.has(trailer_type):
			return false
		var expected: Dictionary = TRAILER_PROFILES[trailer_type]
		var catalog_id := str(row.get("id", "")).strip_edges()
		if catalog_id != str(expected.get("catalog_id", "")):
			return false
		var tare_value: Variant = row.get("tare_mass_kg", null)
		var payload_value: Variant = row.get("max_payload_kg", null)
		var axle_value: Variant = row.get("axle_count", null)
		if typeof(tare_value) not in [TYPE_INT, TYPE_FLOAT] or typeof(payload_value) not in [TYPE_INT, TYPE_FLOAT] or typeof(axle_value) != TYPE_INT:
			return false
		var tare_mass := float(tare_value)
		var max_payload := float(payload_value)
		var axle_count := int(axle_value)
		if not is_finite(tare_mass) or not is_finite(max_payload) or tare_mass < 100.0 or tare_mass > 100000.0 or max_payload < 1000.0 or max_payload > 100000.0 or axle_count < 2 or axle_count > 4:
			return false
		validated_profiles[trailer_type] = {
			"catalog_id":catalog_id,
			"tare_mass_kg":tare_mass,
			"max_payload_kg":max_payload,
			"axle_count":axle_count
		}
	if validated_profiles.size() != TRAILER_PROFILES.size():
		return false
	remote_trailer_profiles = validated_profiles
	return true

func ensure_active_trip_trailer_profile() -> void:
	if active_trip.is_empty():
		return
	var profile := get_trailer_profile_for_cargo(str(active_trip.get("cargo", "")))
	active_trip["trailer_type"] = str(profile.get("trailer_type", "box"))
	active_trip["trailer_catalog_id"] = str(profile.get("catalog_id", "cargo_3axle"))
	active_trip["trailer_tare_mass_kg"] = float(profile.get("tare_mass_kg", 6200.0))
	active_trip["trailer_max_payload_kg"] = float(profile.get("max_payload_kg", 25000.0))
	active_trip["trailer_axle_count"] = int(profile.get("axle_count", 3))

func get_trailer_profile_for_cargo(cargo_name: String) -> Dictionary:
	var cargo := cargo_name.strip_edges().to_lower()
	var trailer_type := "box"
	if "container" in cargo:
		trailer_type = "container"
	elif "steel" in cargo or "timber" in cargo or "machinery" in cargo or "pipe" in cargo:
		trailer_type = "flatbed"
	elif "sand" in cargo or "aggregate" in cargo:
		trailer_type = "lowbed"
	elif "fuel" in cargo or "liquid" in cargo or "chemical" in cargo:
		trailer_type = "tanker"
	var source_profile: Dictionary = remote_trailer_profiles.get(trailer_type, TRAILER_PROFILES[trailer_type])
	var profile: Dictionary = source_profile.duplicate(true)
	profile["trailer_type"] = trailer_type
	return profile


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
var owned_accessories: Array[String] = []
var selected_horn_id := "indian_classic"
var equipped_horn_ids: Array[String] = ["indian_classic", "punjabi_dual", "desi_air", "temple_bell", "highway_melody"]
var active_horn_slot := 0
var truck_horn_loadouts: Dictionary = {}
var truck_appearances: Dictionary = {}
var rented_driver: Dictionary = {}
var driver_dispatches: Array[Dictionary] = []
const CATEGORY_RATE_PER_KM := {"A":190.0,"B":155.0,"C":125.0,"D":95.0}
const DRIVER_TRIP_RENT := {"A":6500,"B":5200,"C":4000,"D":3000}
const HORN_PRICES := {
	"indian_classic":0, "punjabi_dual":0, "desi_air":0, "temple_bell":0, "highway_melody":0,
	"rajasthani":2500, "haryana":3000, "madhya_pradesh":3500, "maharashtra":4000, "gujarat":4500,
	"south_india":5000, "bengal":5500, "assam":6000, "himachal":6500, "uttarakhand":7000,
	"express":7500, "heavy_duty":8500, "royal":9500, "festival":10500, "long_route":11500,
	"turbo":13000, "premium_dual":15000, "signature":18000, "legend":22000, "maharaja":28000
}

func _ready() -> void:
	_build_job_templates()
	_load_career()

func _build_job_templates() -> void:
	job_templates.clear()
	for route_index in range(ROUTES.size()):
		var route: Array = ROUTES[route_index]
		for cargo_index in range(CARGO_TYPES.size()):
			var cargo: Array = CARGO_TYPES[cargo_index]
			var weight := float(cargo[1]) * (0.82 + float(route_index % 3) * 0.12)
			var distance := maxf(32.0, float(route[2]) * 0.12 + float((cargo_index * 7 + route_index * 11) % 13))
			var payout := int(distance * (72.0 + weight / 900.0))
			var trip_duration := calculate_trip_duration_seconds(distance, payout)
			job_templates.append({"route":"%s → %s" % [route[0],route[1]],"from":route[0],"to":route[1],"cargo":cargo[0],"distance_km":distance,"weight_kg":weight,"payout":payout,"trip_duration_seconds":trip_duration,"fuel_budget":int(distance * 20.0)})

static func calculate_trip_duration_seconds(distance_km: float, payout: int) -> float:
	if not is_finite(distance_km):
		return MIN_TRIP_DURATION_SECONDS
	var distance_component := maxf(0.0, distance_km - 32.0) * 27.0
	var payout_component := maxf(0.0, float(payout) - 6000.0) * 0.48
	return clampf(MIN_TRIP_DURATION_SECONDS + distance_component + payout_component, MIN_TRIP_DURATION_SECONDS, MAX_TRIP_DURATION_SECONDS)

func get_selected_truck_profile() -> Dictionary:
	var profile: Dictionary = TRUCK_PROFILES.get(selected_truck, TRUCK_PROFILES["starter_truck"]).duplicate(true)
	profile["appearance"] = get_truck_appearance(selected_truck)
	return profile


func get_truck_appearance(truck_id: String = "") -> Dictionary:
	var target_id := selected_truck if truck_id.is_empty() else truck_id
	var stored: Variant = truck_appearances.get(target_id, {})
	var value: Dictionary = stored if stored is Dictionary else {}
	return {
		"paint_index": clampi(int(value.get("paint_index", 0)), 0, 5),
		"design_index": clampi(int(value.get("design_index", 0)), 0, 4)
	}


func set_truck_appearance(truck_id: String, paint_index: int, design_index: int) -> bool:
	if not TRUCK_PROFILES.has(truck_id) or not owned_trucks.has(truck_id):
		return false
	truck_appearances[truck_id] = {
		"paint_index": posmod(paint_index, 6),
		"design_index": posmod(design_index, 5)
	}
	return save_career()

func get_selected_capacity_kg() -> float:
	return float(get_selected_truck_profile().get("capacity_kg", 6000.0))

func get_board_text() -> String:
	if not active_trip.is_empty():
		var remaining := maxf(0.0, float(active_trip.distance_km) - float(active_trip.progress_km))
		var driver_line := "Self-driving" if not active_trip.has("driver_name") else "%s • %.1f h estimated • ₹%d driver cost" % [str(active_trip.get("driver_name", "Driver")), float(active_trip.get("driver_estimated_hours", 0.0)), int(active_trip.get("driver_rent", 0))]
		return "ACTIVE DELIVERY\n%s\n%s → %s\nClass %s • Cargo: %s (%.1f t)\nProgress: %.2f / %.0f km\nRemaining: %.2f km\nDriver: %s" % [
			str(active_trip.job_id), str(active_trip.from), str(active_trip.to), str(active_trip.get("category", "D")),
			str(active_trip.cargo), float(active_trip.weight_kg) / 1000.0,
			float(active_trip.progress_km), float(active_trip.distance_km), remaining, driver_line
		]

	var job := _make_next_job_preview()
	if job.is_empty():
		return "NO AVAILABLE DELIVERY FOR THIS TRUCK"
	return "AVAILABLE DELIVERY\n%s\n%s\nClass %s\nCargo: %s (%.1f t)\nDistance: %.0f km • Estimated drive: %.0f min\nLoad capacity: %.1f t" % [
		str(job.job_id), str(job.route), str(job.category), str(job.cargo), float(job.weight_kg) / 1000.0,
		float(job.distance_km), float(job.trip_duration_seconds) / 60.0, get_selected_capacity_kg() / 1000.0
	]

func apply_remote_mission_catalog(rows: Variant) -> bool:
	if not rows is Array or rows.is_empty():
		return false
	var remote_templates: Array[Dictionary] = []
	for row in rows:
		if not row is Dictionary:
			continue
		var cargo: Variant = row.get("cargo_catalog", null)
		var route: Variant = row.get("routes", null)
		if cargo is Array and not cargo.is_empty():
			cargo = cargo[0]
		if route is Array and not route.is_empty():
			route = route[0]
		if not cargo is Dictionary or not route is Dictionary:
			continue
		var origin := str(route.get("origin", "")).strip_edges()
		var destination := str(route.get("destination", "")).strip_edges()
		var cargo_name := str(cargo.get("name", "")).strip_edges()
		var distance := _safe_career_number(route.get("distance_km", 0.0), 0.0, 1.0, 100000.0)
		var weight := _safe_career_number(cargo.get("mass_kg", 0), 0.0, 1.0, 1000000.0)
		var reward := int(_safe_career_number(row.get("reward", 0), 0.0, 0.0, 2000000000.0))
		if origin.is_empty() or destination.is_empty() or cargo_name.is_empty() or distance <= 0.0 or weight <= 0.0:
			continue
		var route_name := str(route.get("name", origin + " to " + destination))
		var mission_id := str(row.get("id", ""))
		remote_templates.append({
			"mission_id":mission_id,
			"route":"%s → %s" % [origin, destination],
			"from":origin,
			"to":destination,
			"cargo":cargo_name,
			"distance_km":distance,
			"weight_kg":weight,
			"base_reward":reward,
			"payout":reward,
			"trip_duration_seconds":calculate_trip_duration_seconds(distance, reward),
			"fuel_budget":int(distance * 20.0),
			"remote_route_name":route_name
		})
	if remote_templates.is_empty():
		return false
	job_templates = remote_templates
	next_job_number = clampi(next_job_number, 1, job_templates.size())
	return true

func get_available_jobs(limit: int = 8) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	if job_templates.is_empty() or limit <= 0:
		return offers
	var category := str(get_selected_truck_profile().get("category", "D"))
	var rate := float(CATEGORY_RATE_PER_KM.get(category, 95.0))
	for offset in range(job_templates.size()):
		var index := posmod(next_job_number - 1 + offset, job_templates.size())
		var template: Dictionary = job_templates[index]
		if float(template.get("weight_kg", 0.0)) > get_selected_capacity_kg():
			continue
		var job := template.duplicate(true)
		job["job_id"] = "MP-%04d" % (index + 1)
		job["category"] = category
		# Cloud missions carry an explicit reward set by the mission catalogue.
		# Keep that value instead of replacing it with the local fallback payout formula.
		if template.has("base_reward"):
			job["payout"] = int(template.get("base_reward", 0))
		else:
			job["payout"] = int(float(job.distance_km) * rate + float(job.weight_kg) * 0.8)
		job["trip_duration_seconds"] = calculate_trip_duration_seconds(float(job.distance_km), int(job.payout))
		job["driver_rent"] = int(DRIVER_TRIP_RENT.get(category, 3000))
		job["progress_km"] = 0.0
		offers.append(job)
		if offers.size() >= limit:
			break
	return offers

func _make_next_job_preview() -> Dictionary:
	var offers := get_available_jobs(1)
	return offers[0] if not offers.is_empty() else {}

func _activate_job(job: Dictionary) -> bool:
	if not active_trip.is_empty() or job.is_empty():
		return false
	active_trip = job.duplicate(true)
	var trailer_profile := get_trailer_profile_for_cargo(str(active_trip.get("cargo", "")))
	active_trip["trailer_type"] = str(trailer_profile.get("trailer_type", "box"))
	active_trip["trailer_catalog_id"] = str(trailer_profile.get("catalog_id", "cargo_3axle"))
	active_trip["trailer_tare_mass_kg"] = float(trailer_profile.get("tare_mass_kg", 6200.0))
	active_trip["trailer_max_payload_kg"] = float(trailer_profile.get("max_payload_kg", 25000.0))
	active_trip["trailer_axle_count"] = int(trailer_profile.get("axle_count", 3))
	active_trip["status"] = "active"
	active_trip["elapsed_seconds"] = 0.0
	active_trip["minimum_duration_seconds"] = maxf(MIN_TRIP_DURATION_SECONDS, float(active_trip.get("trip_duration_seconds", MIN_TRIP_DURATION_SECONDS)))
	active_trip["road_profile_seed"] = abs(hash("%s|%s|%s|%d" % [str(active_trip.get("job_id", "")), str(active_trip.get("from", "")), str(active_trip.get("to", "")), completed_trips]))
	if not rented_driver.is_empty():
		active_trip["driver_name"] = str(rented_driver.get("name", "Driver"))
		active_trip["driver_rent"] = int(rented_driver.get("rent", 0))
		active_trip["driver_estimated_hours"] = maxf(1.0, float(active_trip.distance_km) / 55.0 + 1.5)
		if typeof(rented_driver.get("owned", false)) == TYPE_BOOL and rented_driver.get("owned", false):
			for i in range(hired_drivers.size()):
				if str(hired_drivers[i].get("name", "")) == str(rented_driver.get("name", "")):
					hired_drivers[i]["status"] = "on trip"
	var selected_index := int(str(active_trip.job_id).trim_prefix("MP-"))
	next_job_number = posmod(selected_index, job_templates.size()) + 1
	save_career()
	return true

func accept_job(job_id: String) -> bool:
	if not active_trip.is_empty():
		return false
	for job in get_available_jobs(8):
		if str(job.get("job_id", "")) == job_id:
			return _activate_job(job)
	return false

func accept_next_job() -> bool:
	var job := _make_next_job_preview()
	return _activate_job(job)

func record_trip_distance(distance_km: float) -> void:
	if distance_km <= 0.0:
		return
	lifetime_distance_km += distance_km
	if active_trip.is_empty():
		return
	var old_progress := float(active_trip.get("progress_km", 0.0))
	var new_progress := minf(old_progress + distance_km, float(active_trip.distance_km))
	active_trip["progress_km"] = new_progress

func record_trip_time(delta: float) -> void:
	if active_trip.is_empty() or not is_finite(delta) or delta <= 0.0:
		return
	active_trip["elapsed_seconds"] = minf(float(active_trip.get("elapsed_seconds", 0.0)) + delta, 86400.0)

static func is_trip_duration_met(elapsed_seconds: float, minimum_seconds: float = MIN_TRIP_DURATION_SECONDS) -> bool:
	return is_finite(elapsed_seconds) and is_finite(minimum_seconds) and elapsed_seconds >= clampf(minimum_seconds, MIN_TRIP_DURATION_SECONDS, MAX_TRIP_DURATION_SECONDS)

func can_complete_trip() -> bool:
	return not active_trip.is_empty() and float(active_trip.progress_km) + 0.001 >= float(active_trip.distance_km) and is_trip_duration_met(float(active_trip.get("elapsed_seconds", 0.0)), float(active_trip.get("minimum_duration_seconds", MIN_TRIP_DURATION_SECONDS)))

static func is_delivery_stop_ready(speed_kmh: float, max_unload_speed_kmh: float = 2.0) -> bool:
	return absf(speed_kmh) <= maxf(max_unload_speed_kmh, 0.0)

static func calculate_ledger_result(current_balance: int, current_revenue: int, current_expenses: int, gross_revenue: int, expenses: int) -> Dictionary:
	const LEDGER_LIMIT := 2000000000
	var safe_balance := clampi(current_balance, -LEDGER_LIMIT, LEDGER_LIMIT)
	var safe_revenue := clampi(current_revenue, 0, LEDGER_LIMIT)
	var safe_expenses := clampi(current_expenses, 0, LEDGER_LIMIT)
	var safe_gross := clampi(gross_revenue, 0, LEDGER_LIMIT)
	var safe_costs := clampi(expenses, 0, LEDGER_LIMIT)
	var net := safe_gross - safe_costs
	return {
		"balance": clampi(safe_balance + net, -LEDGER_LIMIT, LEDGER_LIMIT),
		"total_revenue": mini(LEDGER_LIMIT, safe_revenue + safe_gross),
		"total_expenses": mini(LEDGER_LIMIT, safe_expenses + safe_costs),
		"net": net
	}

func _apply_ledger_entry(gross_revenue: int, expenses: int) -> void:
	var result := calculate_ledger_result(balance, total_revenue, total_expenses, gross_revenue, expenses)
	balance = int(result.balance)
	total_revenue = int(result.total_revenue)
	total_expenses = int(result.total_expenses)

func complete_trip() -> Dictionary:
	if active_trip.is_empty():
		return {"ok":false,"message":"No active delivery"}
	if not can_complete_trip():
		return {"ok":false,"message":"Destination or required trip time not reached"}
	var gross := int(active_trip.payout)
	var fuel_cost := int(active_trip.fuel_budget)
	var driver_cost := int(active_trip.get("driver_rent", 0)) if active_trip.has("driver_name") else 0
	var expenses := fuel_cost + driver_cost
	var net := gross - expenses
	_apply_ledger_entry(gross, expenses)
	if active_trip.has("driver_name") and typeof(rented_driver.get("owned", false)) == TYPE_BOOL and rented_driver.get("owned", false):
		for i in range(hired_drivers.size()):
			if str(hired_drivers[i].get("name", "")) == str(active_trip.get("driver_name", "")):
				hired_drivers[i]["status"] = "available"
	rented_driver.clear()
	completed_trips += 1
	last_result = {
		"ok":true,
		"job_id":str(active_trip.job_id),
		"route":str(active_trip.route),
		"gross":gross,
		"fuel_cost":fuel_cost,
		"driver_cost":driver_cost,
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
	hired_drivers.append({"name":clean_name,"salary_per_trip":1800,"status":"available","owned":true})
	save_career()
	return true

func rent_driver(driver_name: String, category: String) -> bool:
	var clean_name := driver_name.strip_edges()
	if not active_trip.is_empty() or not rented_driver.is_empty() or not CATEGORY_RATE_PER_KM.has(category):
		return false
	if clean_name.is_empty() or clean_name.length() > 48:
		return false
	var rent := int(DRIVER_TRIP_RENT.get(category, 3000))
	if balance < rent:
		return false
	rented_driver = {"name":clean_name,"category":category,"rent":rent,"status":"reserved","owned":false}
	save_career()
	return true

func assign_owned_driver(index: int) -> bool:
	if not active_trip.is_empty() or index < 0 or index >= hired_drivers.size() or not rented_driver.is_empty() or str(hired_drivers[index].get("status", "available")) != "available":
		return false
	var driver: Dictionary = hired_drivers[index]
	var category := str(get_selected_truck_profile().get("category", "D"))
	var rent := int(DRIVER_TRIP_RENT.get(category, 3000))
	rented_driver = {"name":str(driver.get("name","Driver")),"category":category,"rent":int(driver.get("salary_per_trip", 1800)),"status":"assigned","owned":true}
	save_career()
	return true

func hire_default_driver() -> bool:
	if hired_drivers.size() >= 5 or balance < 15000:
		return false
	var driver_number := 1
	var driver_name := "Company Driver %02d" % driver_number
	while true:
		var name_in_use := false
		for driver in hired_drivers:
			if str(driver.get("name", "")).to_lower() == driver_name.to_lower():
				name_in_use = true
				break
		if not name_in_use:
			break
		driver_number += 1
		driver_name = "Company Driver %02d" % driver_number
	hired_drivers.append({"name":driver_name,"salary_per_trip":1800,"status":"available","owned":true})
	balance -= 15000
	total_expenses += 15000
	save_career()
	return true

func dismiss_driver(index: int) -> bool:
	if index < 0 or index >= hired_drivers.size():
		return false
	var driver_name := str(hired_drivers[index].get("name", ""))
	if str(hired_drivers[index].get("status", "available")) == "on trip":
		return false
	if typeof(rented_driver.get("owned", false)) == TYPE_BOOL and rented_driver.get("owned", false) and str(rented_driver.get("name", "")) == driver_name:
		return false
	hired_drivers.remove_at(index)
	save_career()
	return true

func pay_maintenance(cost: int) -> bool:
	if cost < 0 or balance < cost:
		return false
	balance -= cost
	total_expenses += cost
	save_career()
	return true

func install_accessory(accessory_id: String, cost: int) -> bool:
	if accessory_id.strip_edges().is_empty() or cost < 0:
		return false
	if accessory_id in owned_accessories:
		return true
	if not pay_maintenance(cost):
		return false
	owned_accessories.append(accessory_id)
	save_career()
	return true

func is_horn_owned(horn_id: String) -> bool:
	if not HORN_PRICES.has(horn_id):
		return false
	if int(HORN_PRICES[horn_id]) == 0 or owned_accessories.has("horn_" + horn_id):
		return true
	for truck_id in owned_trucks:
		var profile: Dictionary = TRUCK_PROFILES.get(truck_id, {})
		if str(profile.get("default_horn_id", "")) == horn_id:
			return true
	return false

func get_owned_horn_ids() -> Array[String]:
	var result: Array[String] = []
	for horn_id in HORN_PRICES:
		if is_horn_owned(str(horn_id)):
			result.append(str(horn_id))
	return result

func equip_horn_to_slot(slot_index: int, horn_id: String) -> bool:
	if slot_index < 0 or slot_index >= 5 or not is_horn_owned(horn_id):
		return false
	for index in range(equipped_horn_ids.size()):
		if index != slot_index and equipped_horn_ids[index] == horn_id:
			return false
	while equipped_horn_ids.size() < 5:
		equipped_horn_ids.append("")
	equipped_horn_ids[slot_index] = horn_id
	active_horn_slot = slot_index
	selected_horn_id = horn_id
	save_career()
	return true

func set_active_horn_slot(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= 5 or slot_index >= equipped_horn_ids.size():
		return false
	var horn_id := equipped_horn_ids[slot_index]
	if horn_id.is_empty() or not is_horn_owned(horn_id):
		return false
	active_horn_slot = slot_index
	selected_horn_id = horn_id
	save_career()
	return true

func select_horn(horn_id: String) -> bool:
	if not is_horn_owned(horn_id):
		return false
	for slot_index in range(equipped_horn_ids.size()):
		if equipped_horn_ids[slot_index] == horn_id:
			return set_active_horn_slot(slot_index)
	return equip_horn_to_slot(_first_empty_horn_slot(), horn_id)

func _first_empty_horn_slot() -> int:
	for index in range(mini(5, equipped_horn_ids.size())):
		if equipped_horn_ids[index].is_empty():
			return index
	return active_horn_slot

func buy_horn(horn_id: String, cost: int) -> bool:
	if not HORN_PRICES.has(horn_id) or cost != int(HORN_PRICES[horn_id]) or cost <= 0 or is_horn_owned(horn_id):
		return false
	return install_accessory("horn_" + horn_id, cost)

func _default_horn_slots_for_truck(truck_id: String) -> Array[String]:
	var profile: Dictionary = TRUCK_PROFILES.get(truck_id, TRUCK_PROFILES["starter_truck"])
	var preferred := str(profile.get("default_horn_id", "indian_classic"))
	var free_ids: Array[String] = ["indian_classic", "punjabi_dual", "desi_air", "temple_bell", "highway_melody"]
	var result: Array[String] = []
	if is_horn_owned(preferred):
		result.append(preferred)
	for horn_id in free_ids:
		if not result.has(horn_id):
			result.append(horn_id)
		if result.size() >= 5:
			break
	return result

func _store_selected_truck_horn_loadout() -> void:
	if not selected_truck.is_empty():
		truck_horn_loadouts[selected_truck] = {"horns":equipped_horn_ids.duplicate(), "active_slot":active_horn_slot}

func _activate_truck_horn_loadout(truck_id: String) -> void:
	var saved: Variant = truck_horn_loadouts.get(truck_id, null)
	var slots: Array[String] = []
	var active := 0
	if saved is Dictionary and saved.get("horns", null) is Array:
		for item in saved.get("horns", []):
			var horn_id := str(item)
			if horn_id.is_empty() or not is_horn_owned(horn_id) or slots.has(horn_id):
				slots.append("")
			else:
				slots.append(horn_id)
			if slots.size() >= 5:
				break
		active = int(saved.get("active_slot", 0))
	else:
		slots = _default_horn_slots_for_truck(truck_id)
	while slots.size() < 5:
		slots.append("")
	active_horn_slot = clampi(active, 0, 4)
	if slots[active_horn_slot].is_empty():
		active_horn_slot = 0
		for index in range(5):
			if not slots[index].is_empty():
				active_horn_slot = index
				break
	equipped_horn_ids = slots
	selected_horn_id = equipped_horn_ids[active_horn_slot]
	if selected_horn_id.is_empty():
		selected_horn_id = "indian_classic"
		equipped_horn_ids[0] = selected_horn_id
	truck_horn_loadouts[truck_id] = {"horns":equipped_horn_ids.duplicate(), "active_slot":active_horn_slot}

func select_truck(truck_id: String) -> bool:
	if not TRUCK_PROFILES.has(truck_id) or not owned_trucks.has(truck_id):
		return false
	_store_selected_truck_horn_loadout()
	selected_truck = truck_id
	_activate_truck_horn_loadout(truck_id)
	save_career()
	return true

func buy_truck(truck_id: String, price: int) -> bool:
	if not TRUCK_PROFILES.has(truck_id) or truck_id in owned_trucks:
		return false
	var expected_price := int(TRUCK_PROFILES[truck_id].get("price", -1))
	if expected_price < 0 or price != expected_price or balance < expected_price:
		return false
	balance -= expected_price
	total_expenses += expected_price
	owned_trucks.append(truck_id)
	_store_selected_truck_horn_loadout()
	selected_truck = truck_id
	_activate_truck_horn_loadout(truck_id)
	save_career()
	return true

func sell_truck(truck_id: String) -> int:
	# Prevent selling the active vehicle or a truck currently assigned to a remote driver.
	if not TRUCK_PROFILES.has(truck_id) or not owned_trucks.has(truck_id):
		return 0
	if truck_id == selected_truck or owned_trucks.size() <= 1:
		return 0
	for dispatch in driver_dispatches:
		if str(dispatch.get("truck_id", "")) == truck_id:
			return 0
	var profile: Dictionary = TRUCK_PROFILES[truck_id]
	var listed_price := int(profile.get("price", 0))
	if listed_price <= 0:
		return 0
	var resale_value := maxi(0, int(round(float(listed_price) * 0.55)))
	owned_trucks.erase(truck_id)
	truck_horn_loadouts.erase(truck_id)
	balance = mini(2000000000, balance + resale_value)
	total_revenue = mini(2000000000, total_revenue + resale_value)
	save_career()
	return resale_value

func dispatch_driver_to_truck(driver_index: int, truck_id: String) -> bool:
	if driver_index < 0 or driver_index >= hired_drivers.size() or str(hired_drivers[driver_index].get("status", "available")) != "available":
		return false
	if not rented_driver.is_empty() and str(rented_driver.get("name", "")) == str(hired_drivers[driver_index].get("name", "")):
		return false
	if not owned_trucks.has(truck_id) or truck_id == selected_truck:
		return false
	for dispatch in driver_dispatches:
		if str(dispatch.get("truck_id", "")) == truck_id or str(dispatch.get("driver_name", "")) == str(hired_drivers[driver_index].get("name", "")):
			return false
	var profile: Dictionary = TRUCK_PROFILES.get(truck_id, {})
	if profile.is_empty():
		return false
	var chosen: Dictionary = {}
	for offset in range(job_templates.size()):
		var index := posmod(next_job_number - 1 + offset, job_templates.size())
		var template: Dictionary = job_templates[index]
		if float(template.weight_kg) <= float(profile.get("capacity_kg", 0.0)):
			chosen = template.duplicate(true)
			next_job_number = posmod(index + 1, job_templates.size()) + 1
			break
	if chosen.is_empty():
		return false
	var category := str(profile.get("category", "D"))
	var distance := float(chosen.distance_km)
	var gross := int(distance * float(CATEGORY_RATE_PER_KM.get(category, 95.0)) + float(chosen.weight_kg) * 0.8)
	var duration_hours := distance / 55.0 + 1.5
	driver_dispatches.append({
		"driver_name":str(hired_drivers[driver_index].get("name", "Driver")),
		"driver_index":driver_index,
		"truck_id":truck_id,
		"truck_name":str(profile.get("name", truck_id)),
		"category":category,
		"route":str(chosen.route),
		"distance_km":distance,
		"gross":gross,
		"fuel_cost":int(distance * 20.0),
		"driver_cost":int(hired_drivers[driver_index].get("salary_per_trip", 1800)),
		"finish_at":Time.get_unix_time_from_system() + duration_hours * 3600.0,
		"duration_hours":duration_hours
	})
	hired_drivers[driver_index]["status"] = "on trip"
	save_career()
	return true

func dispatch_rental_driver_to_truck(truck_id: String) -> bool:
	if not owned_trucks.has(truck_id) or truck_id == selected_truck:
		return false
	for dispatch in driver_dispatches:
		if str(dispatch.get("truck_id", "")) == truck_id:
			return false
	var profile: Dictionary = TRUCK_PROFILES.get(truck_id, {})
	if profile.is_empty():
		return false
	var chosen: Dictionary = {}
	for offset in range(job_templates.size()):
		var index := posmod(next_job_number - 1 + offset, job_templates.size())
		var template: Dictionary = job_templates[index]
		if float(template.weight_kg) <= float(profile.get("capacity_kg", 0.0)):
			chosen = template.duplicate(true)
			next_job_number = posmod(index + 1, job_templates.size()) + 1
			break
	if chosen.is_empty():
		return false
	var category := str(profile.get("category", "D"))
	var distance := float(chosen.distance_km)
	var gross := int(distance * float(CATEGORY_RATE_PER_KM.get(category, 95.0)) + float(chosen.weight_kg) * 0.8)
	var duration_hours := distance / 55.0 + 1.5
	var rental_number := int(Time.get_unix_time_from_system()) % 100000
	driver_dispatches.append({
		"driver_name":"Rental Driver %02d" % rental_number,
		"driver_index":-1,
		"truck_id":truck_id,
		"truck_name":str(profile.get("name", truck_id)),
		"category":category,
		"route":str(chosen.route),
		"distance_km":distance,
		"gross":gross,
		"fuel_cost":int(distance * 20.0),
		"driver_cost":int(DRIVER_TRIP_RENT.get(category, 3000)),
		"finish_at":Time.get_unix_time_from_system() + duration_hours * 3600.0,
		"duration_hours":duration_hours
	})
	save_career()
	return true

static func is_valid_dispatch_record(dispatch: Dictionary, known_truck: bool) -> bool:
	if not known_truck:
		return false
	for key in ["driver_name", "truck_id", "route"]:
		if str(dispatch.get(key, "")).strip_edges().is_empty():
			return false
	for key in ["distance_km", "gross", "fuel_cost", "driver_cost", "finish_at", "duration_hours"]:
		if not dispatch.has(key):
			return false
		var value: Variant = dispatch[key]
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return false
		if not is_finite(float(value)) or float(value) < 0.0:
			return false
	if float(dispatch.distance_km) <= 0.0 or float(dispatch.distance_km) > 5000.0:
		return false
	if float(dispatch.duration_hours) <= 0.0 or float(dispatch.duration_hours) > 168.0:
		return false
	if float(dispatch.finish_at) > Time.get_unix_time_from_system() + 604800.0:
		return false
	if int(dispatch.gross) > 100000000 or int(dispatch.fuel_cost) > 100000000 or int(dispatch.driver_cost) > 100000:
		return false
	return true

func _sanitize_driver_dispatches() -> void:
	var clean: Array[Dictionary] = []
	var used_trucks: Dictionary = {}
	var used_drivers: Dictionary = {}
	if driver_dispatches is Array:
		for value in driver_dispatches:
			if not value is Dictionary:
				continue
			var truck_id := str(value.get("truck_id", ""))
			var driver_name := str(value.get("driver_name", "")).strip_edges().to_lower()
			if not TRUCK_PROFILES.has(truck_id) or not owned_trucks.has(truck_id):
				continue
			if not is_valid_dispatch_record(value, true):
				continue
			if used_trucks.has(truck_id) or used_drivers.has(driver_name):
				continue
			used_trucks[truck_id] = true
			used_drivers[driver_name] = true
			clean.append(value.duplicate(true))
			if clean.size() >= TRUCK_PROFILES.size():
				break
	driver_dispatches = clean
	var busy_driver_names: Dictionary = {}
	for dispatch in driver_dispatches:
		busy_driver_names[str(dispatch.get("driver_name", "")).to_lower()] = true
	if not active_trip.is_empty() and active_trip.has("driver_name"):
		busy_driver_names[str(active_trip.get("driver_name", "")).to_lower()] = true
	for i in range(hired_drivers.size()):
		var driver_name := str(hired_drivers[i].get("name", "")).to_lower()
		if busy_driver_names.has(driver_name):
			hired_drivers[i]["status"] = "on trip"
		elif str(hired_drivers[i].get("status", "available")) == "on trip":
			hired_drivers[i]["status"] = "available"

func settle_driver_dispatches() -> void:
	var now := Time.get_unix_time_from_system()
	var changed := false
	for i in range(driver_dispatches.size() - 1, -1, -1):
		var dispatch: Dictionary = driver_dispatches[i]
		if not is_valid_dispatch_record(dispatch, true):
			driver_dispatches.remove_at(i)
			changed = true
			continue
		if now < float(dispatch.finish_at):
			continue
		var gross := int(dispatch.gross)
		var fuel_cost := int(dispatch.fuel_cost)
		var driver_cost := int(dispatch.driver_cost)
		_apply_ledger_entry(gross, fuel_cost + driver_cost)
		completed_trips += 1
		var driver_name := str(dispatch.get("driver_name", ""))
		for d in range(hired_drivers.size()):
			if str(hired_drivers[d].get("name", "")) == driver_name:
				hired_drivers[d]["status"] = "available"
		driver_dispatches.remove_at(i)
		changed = true
	if changed:
		save_career()

func get_driver_dispatch_text() -> String:
	if driver_dispatches.is_empty():
		return "No remote driver trips running."
	var lines: Array[String] = []
	for dispatch in driver_dispatches:
		var remaining_hours := maxf(0.0, (float(dispatch.get("finish_at", 0.0)) - Time.get_unix_time_from_system()) / 3600.0)
		lines.append("%s • %s • %s • %.1f h left" % [str(dispatch.get("driver_name", "Driver")), str(dispatch.get("truck_name", "Truck")), str(dispatch.get("route", "Route")), remaining_hours])
	return "\n".join(lines)

func save_career() -> bool:
	if _unsupported_save_version:
		return false
	_store_selected_truck_horn_loadout()
	_sanitize_career_state()
	var cfg := ConfigFile.new()
	cfg.set_value("career", "save_version", CAREER_SAVE_VERSION)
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
	cfg.set_value("career", "owned_accessories", owned_accessories)
	cfg.set_value("career", "selected_horn_id", selected_horn_id)
	cfg.set_value("career", "equipped_horn_ids", equipped_horn_ids)
	cfg.set_value("career", "active_horn_slot", active_horn_slot)
	cfg.set_value("career", "truck_horn_loadouts", truck_horn_loadouts)
	cfg.set_value("career", "truck_appearances", truck_appearances)
	cfg.set_value("career", "rented_driver", rented_driver)
	cfg.set_value("career", "driver_dispatches", driver_dispatches)
	var save_ok := cfg.save(SAVE_PATH) == OK
	if save_ok:
		# Resolve the GameSave autoload at runtime instead of a compile-time
		# singleton identifier. This keeps isolated career tests loadable while
		# preserving the paired career/game save in the full application.
		var main_loop := Engine.get_main_loop()
		var scene_tree := main_loop as SceneTree
		var game_save: Node = scene_tree.root.get_node_or_null("GameSave") if scene_tree != null else null
		if game_save != null:
			game_save.set("save_updated_at_unix", int(Time.get_unix_time_from_system()))
			save_ok = bool(game_save.call("save_game"))
	return save_ok

func get_cloud_save_data() -> Dictionary:
	return {
		"version": CAREER_SAVE_VERSION,
		"balance": balance,
		"completed_trips": completed_trips,
		"lifetime_distance_km": lifetime_distance_km,
		"active_trip": active_trip.duplicate(true),
		"hired_drivers": hired_drivers.duplicate(true),
		"owned_trucks": owned_trucks.duplicate(),
		"selected_truck": selected_truck,
		"total_revenue": total_revenue,
		"total_expenses": total_expenses,
		"next_job_number": next_job_number,
		"owned_accessories": owned_accessories.duplicate(),
		"selected_horn_id": selected_horn_id,
		"equipped_horn_ids": equipped_horn_ids.duplicate(),
		"active_horn_slot": active_horn_slot,
		"truck_horn_loadouts": truck_horn_loadouts.duplicate(true),
		"truck_appearances": truck_appearances.duplicate(true),
		"rented_driver": rented_driver.duplicate(true),
		"driver_dispatches": driver_dispatches.duplicate(true)
	}

func apply_cloud_save_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	var version: Variant = data.get("version", 0)
	if typeof(version) != TYPE_INT or not is_supported_career_save_version(int(version)):
		return false
	balance = int(_safe_career_number(data.get("balance", balance), float(balance), -2000000000.0, 2000000000.0))
	completed_trips = int(_safe_career_number(data.get("completed_trips", completed_trips), float(completed_trips), 0.0, 2000000000.0))
	lifetime_distance_km = _safe_career_number(data.get("lifetime_distance_km", lifetime_distance_km), lifetime_distance_km, 0.0, 1000000000.0)
	var loaded_active_trip: Variant = data.get("active_trip", active_trip)
	active_trip = loaded_active_trip.duplicate(true) if loaded_active_trip is Dictionary else {}
	hired_drivers = _cloud_dictionary_array(data.get("hired_drivers", hired_drivers))
	owned_trucks = _cloud_string_array(data.get("owned_trucks", owned_trucks))
	selected_truck = str(data.get("selected_truck", selected_truck))
	total_revenue = int(_safe_career_number(data.get("total_revenue", total_revenue), float(total_revenue), 0.0, 2000000000.0))
	total_expenses = int(_safe_career_number(data.get("total_expenses", total_expenses), float(total_expenses), 0.0, 2000000000.0))
	next_job_number = int(_safe_career_number(data.get("next_job_number", next_job_number), float(next_job_number), 1.0, float(maxi(1, job_templates.size()))))
	owned_accessories = _cloud_string_array(data.get("owned_accessories", owned_accessories))
	selected_horn_id = str(data.get("selected_horn_id", selected_horn_id))
	equipped_horn_ids = _cloud_string_array(data.get("equipped_horn_ids", equipped_horn_ids))
	active_horn_slot = int(_safe_career_number(data.get("active_horn_slot", active_horn_slot), float(active_horn_slot), 0.0, 4.0))
	var loaded_horn_loadouts: Variant = data.get("truck_horn_loadouts", truck_horn_loadouts)
	truck_horn_loadouts = loaded_horn_loadouts.duplicate(true) if loaded_horn_loadouts is Dictionary else {}
	var loaded_appearances: Variant = data.get("truck_appearances", truck_appearances)
	truck_appearances = loaded_appearances.duplicate(true) if loaded_appearances is Dictionary else {}
	var loaded_rented_driver: Variant = data.get("rented_driver", rented_driver)
	rented_driver = loaded_rented_driver.duplicate(true) if loaded_rented_driver is Dictionary else {}
	driver_dispatches = _cloud_dictionary_array(data.get("driver_dispatches", driver_dispatches))
	_unsupported_save_version = false
	_sanitize_career_state()
	return save_career()

func _cloud_string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item in value:
			if item is String:
				result.append(item)
	return result

func _cloud_dictionary_array(value: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if value is Array:
		for item in value:
			if item is Dictionary:
				result.append(item.duplicate(true))
	return result

func _sanitize_career_state() -> void:
	balance = clampi(balance, -2000000000, 2000000000)
	completed_trips = clampi(completed_trips, 0, 2000000000)
	total_revenue = clampi(total_revenue, 0, 2000000000)
	total_expenses = clampi(total_expenses, 0, 2000000000)
	lifetime_distance_km = _safe_career_number(lifetime_distance_km, 0.0, 0.0, 1000000000.0)
	next_job_number = clampi(next_job_number, 1, maxi(1, job_templates.size()))
	var clean_trucks: Array[String] = ["starter_truck"]
	if owned_trucks is Array:
		for item in owned_trucks:
			if item is String and TRUCK_PROFILES.has(item) and not clean_trucks.has(item):
				clean_trucks.append(item)
	owned_trucks = clean_trucks
	if not TRUCK_PROFILES.has(selected_truck) or not owned_trucks.has(selected_truck):
		selected_truck = "starter_truck"
	var clean_appearances: Dictionary = {}
	if truck_appearances is Dictionary:
		for truck_id in truck_appearances.keys():
			var key := str(truck_id)
			var value: Variant = truck_appearances[truck_id]
			if not TRUCK_PROFILES.has(key) or not (value is Dictionary):
				continue
			clean_appearances[key] = {
					"paint_index": clampi(int(value.get("paint_index", 0)), 0, 5),
					"design_index": clampi(int(value.get("design_index", 0)), 0, 4)
				}
	truck_appearances = clean_appearances
	var clean_drivers: Array[Dictionary] = []
	var seen_names: Dictionary = {}
	if hired_drivers is Array:
		for value in hired_drivers:
			if not value is Dictionary:
				continue
			var driver_name := str(value.get("name", "")).strip_edges()
			var salary: Variant = value.get("salary_per_trip", 1800)
			if driver_name.is_empty() or driver_name.length() > 48 or seen_names.has(driver_name.to_lower()):
				continue
			if (typeof(salary) != TYPE_INT and typeof(salary) != TYPE_FLOAT) or not is_finite(float(salary)) or float(salary) < 0.0 or float(salary) > 100000.0:
				continue
			seen_names[driver_name.to_lower()] = true
			clean_drivers.append({"name":driver_name, "salary_per_trip":int(salary), "status":str(value.get("status", "available")) if str(value.get("status", "available")) in ["available", "on trip"] else "available", "owned":true})
			if clean_drivers.size() >= 5:
				break
	hired_drivers = clean_drivers
	if not rented_driver is Dictionary:
		rented_driver = {}
	elif not rented_driver.is_empty():
		var rental_name := str(rented_driver.get("name", "")).strip_edges()
		var rental_cost: Variant = rented_driver.get("rent", -1)
		if rental_name.is_empty() or rental_name.length() > 48 or (typeof(rental_cost) != TYPE_INT and typeof(rental_cost) != TYPE_FLOAT) or not is_finite(float(rental_cost)) or float(rental_cost) < 0.0 or float(rental_cost) > 100000.0:
			rented_driver = {}
		else:
			var rental_owned: Variant = rented_driver.get("owned", false)
			var rental_status := str(rented_driver.get("status", "assigned" if typeof(rental_owned) == TYPE_BOOL and rental_owned else "reserved"))
			if typeof(rental_owned) != TYPE_BOOL or rental_status not in ["reserved", "assigned"]:
				rented_driver = {}
			else:
				rented_driver = {"name":rental_name, "rent":int(rental_cost), "category":str(rented_driver.get("category", "D")) if CATEGORY_RATE_PER_KM.has(str(rented_driver.get("category", "D"))) else "D", "owned":rental_owned, "status":rental_status}
	var clean_accessories: Array[String] = []
	if owned_accessories is Array:
		for item in owned_accessories:
			if item is String and not item.strip_edges().is_empty() and item.length() <= 64 and not clean_accessories.has(item):
				clean_accessories.append(item)
	owned_accessories = clean_accessories
	var clean_horn_slots: Array[String] = []
	for horn_id in equipped_horn_ids:
		var valid_id := str(horn_id)
		if clean_horn_slots.size() >= 5:
			break
		if valid_id.is_empty() or not is_horn_owned(valid_id) or clean_horn_slots.has(valid_id):
			clean_horn_slots.append("")
		else:
			clean_horn_slots.append(valid_id)
	while clean_horn_slots.size() < 5:
		clean_horn_slots.append("")
	equipped_horn_ids = clean_horn_slots
	active_horn_slot = clampi(active_horn_slot, 0, 4)
	if equipped_horn_ids[active_horn_slot].is_empty():
		active_horn_slot = 0
		for index in range(5):
			if not equipped_horn_ids[index].is_empty():
				active_horn_slot = index
				break
	selected_horn_id = equipped_horn_ids[active_horn_slot]
	if selected_horn_id.is_empty():
		selected_horn_id = "indian_classic"
		equipped_horn_ids[0] = selected_horn_id
	if not active_trip is Dictionary:
		active_trip = {}
	elif not active_trip.is_empty():
		var required_text_fields := ["job_id", "route", "from", "to", "cargo", "category"]
		var valid_text := true
		for key in required_text_fields:
			var field: Variant = active_trip.get(key, null)
			if not field is String or str(field).strip_edges().is_empty() or str(field).length() > 96:
				valid_text = false
		var distance: Variant = active_trip.get("distance_km", null)
		var progress: Variant = active_trip.get("progress_km", null)
		var weight: Variant = active_trip.get("weight_kg", null)
		var payout: Variant = active_trip.get("payout", null)
		var fuel: Variant = active_trip.get("fuel_budget", null)
		var numeric_fields := [distance, progress, weight, payout, fuel]
		var valid_numbers := true
		for field in numeric_fields:
			if (typeof(field) != TYPE_INT and typeof(field) != TYPE_FLOAT) or not is_finite(float(field)):
				valid_numbers = false
		if not valid_text or not valid_numbers or not CATEGORY_RATE_PER_KM.has(str(active_trip.get("category", ""))) or float(distance) <= 0.0 or float(distance) > 5000.0 or float(progress) < 0.0 or float(weight) <= 0.0 or float(weight) > 100000.0 or float(payout) < 0.0 or float(payout) > 100000000.0 or float(fuel) < 0.0 or float(fuel) > 100000000.0:
			active_trip = {}
		else:
			active_trip["progress_km"] = clampf(float(progress), 0.0, float(distance))
			active_trip["elapsed_seconds"] = _safe_career_number(active_trip.get("elapsed_seconds", 0.0), 0.0, 0.0, 86400.0)
			active_trip["trip_duration_seconds"] = _safe_career_number(active_trip.get("trip_duration_seconds", calculate_trip_duration_seconds(float(distance), int(payout))), MIN_TRIP_DURATION_SECONDS, MIN_TRIP_DURATION_SECONDS, MAX_TRIP_DURATION_SECONDS)
			active_trip["minimum_duration_seconds"] = active_trip["trip_duration_seconds"]
			active_trip["road_profile_seed"] = int(active_trip.get("road_profile_seed", abs(hash(str(active_trip.get("job_id", "legacy-trip"))))))
	if not driver_dispatches is Array:
		driver_dispatches = []
	_sanitize_driver_dispatches()

func _safe_career_number(value: Variant, fallback: float, minimum: float, maximum: float) -> float:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	var number := float(value)
	if not is_finite(number):
		return fallback
	return clampf(number, minimum, maximum)

static func is_supported_career_save_version(version: int) -> bool:
	return version >= 1 and version <= CAREER_SAVE_VERSION

func _load_career() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return false
	var loaded_version := int(cfg.get_value("career", "save_version", 1))
	if not is_supported_career_save_version(loaded_version):
		_unsupported_save_version = true
		return false
	# Version 1 saves predate the explicit schema marker; their legacy truck IDs
	# are migrated below. Version 2 writes the normalized schema on next save.
	balance = int(_safe_career_number(cfg.get_value("career", "balance", balance), float(balance), -2000000000.0, 2000000000.0))
	completed_trips = int(_safe_career_number(cfg.get_value("career", "completed_trips", completed_trips), float(completed_trips), 0.0, 2000000000.0))
	lifetime_distance_km = _safe_career_number(cfg.get_value("career", "lifetime_distance_km", lifetime_distance_km), lifetime_distance_km, 0.0, 1000000000.0)
	var loaded_trucks: Variant = cfg.get_value("career", "owned_trucks", owned_trucks)
	owned_trucks = ["starter_truck"]
	if loaded_trucks is Array:
		owned_trucks.clear()
		for item in loaded_trucks:
			if item is String:
				owned_trucks.append(item)
	var loaded_selected: Variant = cfg.get_value("career", "selected_truck", selected_truck)
	selected_truck = str(loaded_selected) if loaded_selected is String else "starter_truck"
	var truck_migrations := {"mid_truck":"bharat_6x2", "heavy_truck":"ashok_8x4", "super_truck":"volvo_fh"}
	for i in range(owned_trucks.size()):
		if owned_trucks[i] is String and truck_migrations.has(owned_trucks[i]):
			owned_trucks[i] = truck_migrations[owned_trucks[i]]
	if truck_migrations.has(selected_truck):
		selected_truck = truck_migrations[selected_truck]
	total_revenue = int(_safe_career_number(cfg.get_value("career", "total_revenue", total_revenue), float(total_revenue), 0.0, 2000000000.0))
	total_expenses = int(_safe_career_number(cfg.get_value("career", "total_expenses", total_expenses), float(total_expenses), 0.0, 2000000000.0))
	next_job_number = int(_safe_career_number(cfg.get_value("career", "next_job_number", next_job_number), float(next_job_number), 1.0, float(maxi(1, job_templates.size()))))
	selected_horn_id = str(cfg.get_value("career", "selected_horn_id", selected_horn_id))
	var loaded_horn_slots: Variant = cfg.get_value("career", "equipped_horn_ids", equipped_horn_ids)
	equipped_horn_ids.clear()
	if loaded_horn_slots is Array:
		for horn_id in loaded_horn_slots:
			equipped_horn_ids.append(str(horn_id))
	active_horn_slot = int(cfg.get_value("career", "active_horn_slot", active_horn_slot))
	var loaded_truck_horns: Variant = cfg.get_value("career", "truck_horn_loadouts", {})
	truck_horn_loadouts = loaded_truck_horns if loaded_truck_horns is Dictionary else {}
	var loaded_appearances: Variant = cfg.get_value("career", "truck_appearances", {})
	truck_appearances = loaded_appearances if loaded_appearances is Dictionary else {}
	var loaded_accessories: Variant = cfg.get_value("career", "owned_accessories", owned_accessories)
	owned_accessories.clear()
	if loaded_accessories is Array:
		for item in loaded_accessories:
			if item is String:
				owned_accessories.append(item)
	var loaded_drivers: Variant = cfg.get_value("career", "hired_drivers", hired_drivers)
	hired_drivers.clear()
	if loaded_drivers is Array:
		for item in loaded_drivers:
			if item is Dictionary:
				hired_drivers.append(item)
	var loaded_rental: Variant = cfg.get_value("career", "rented_driver", rented_driver)
	rented_driver = loaded_rental if loaded_rental is Dictionary else {}
	var loaded_dispatches: Variant = cfg.get_value("career", "driver_dispatches", driver_dispatches)
	driver_dispatches.clear()
	if loaded_dispatches is Array:
		for item in loaded_dispatches:
			if item is Dictionary:
				driver_dispatches.append(item)
	var loaded_active: Variant = cfg.get_value("career", "active_trip", active_trip)
	active_trip = loaded_active if loaded_active is Dictionary else {}
	_sanitize_career_state()
	ensure_active_trip_trailer_profile()
	if truck_horn_loadouts.is_empty():
		_store_selected_truck_horn_loadout()
	else:
		_activate_truck_horn_loadout(selected_truck)
	settle_driver_dispatches()
	return true
