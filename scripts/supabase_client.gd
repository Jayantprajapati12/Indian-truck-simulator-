extends Node
## Supabase client for optional cloud account and save sync.
## The publishable key is intentionally public; never put a service_role key in a client app.

signal auth_changed(signed_in: bool, user_id: String)
signal cloud_status(message: String)

const SUPABASE_URL := "https://txnktluspluxxrjunpsv.supabase.co"
const SUPABASE_PUBLISHABLE_KEY := "sb_publishable_0sDBcP_NwZvgYnUeIYhncw_nr5ta_qX"
const AUTH_PATH := "/auth/v1"
const REST_PATH := "/rest/v1"

var access_token := ""
var refresh_token := ""
var user_id := ""
var user_email := ""
var last_status := ""
const SESSION_PATH := "user://supabase_session.cfg"
var _http: HTTPRequest
var _request_in_flight := false
var _sync_in_progress := false
var _sync_requested_during_run := false
var _suppress_sync_queue := false
var _sync_timer: Timer

func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 20.0
	add_child(_http)
	_sync_timer = Timer.new()
	_sync_timer.one_shot = true
	_sync_timer.wait_time = 5.0
	_sync_timer.timeout.connect(_on_sync_timer_timeout)
	add_child(_sync_timer)
	_load_session()
	# A refresh token can recover a session even if the cached access token or
	# user ID is missing. Do not strand a valid refresh token at app startup.
	if is_signed_in() or not refresh_token.is_empty():
		call_deferred("_restore_saved_session")

func _restore_saved_session() -> void:
	var validation := await _send(AUTH_PATH + "/user", HTTPClient.METHOD_GET, {}, true)
	if not bool(validation.get("ok", false)):
		if is_signed_in():
			_emit_status("Saved cloud session could not be validated. Sign in again if sync is needed.")
		return
	var user: Variant = validation.get("data", {})
	if not user is Dictionary:
		_clear_active_session()
		_emit_status("Saved cloud session was invalid. Local save remains available.")
		return
	var returned_user_id := str(user.get("id", ""))
	var resolved_user_id := _resolve_session_user_id(user_id, returned_user_id)
	if resolved_user_id.is_empty():
		_clear_active_session()
		_emit_status("Saved cloud session was invalid. Local save remains available.")
		return
	user_id = resolved_user_id
	user_email = str(user.get("email", user_email))
	var profile_ready: bool = await _ensure_player_profile()
	if not profile_ready:
		_emit_status("Cloud session restored, but player profile check failed.")
		return
	auth_changed.emit(true, user_id)
	await fetch_mission_catalog()
	await fetch_trailer_catalog()
	await sync_save()

func is_signed_in() -> bool:
	return not access_token.is_empty() and not user_id.is_empty()

static func _resolve_session_user_id(stored_user_id: String, validated_user_id: String) -> String:
	# Only recover a missing cached ID from a user record returned by Supabase
	# after the access token has been validated. Never accept an ID mismatch.
	if validated_user_id.is_empty():
		return ""
	if not stored_user_id.is_empty() and stored_user_id != validated_user_id:
		return ""
	return validated_user_id

func fetch_mission_catalog() -> bool:
	if not is_signed_in():
		return false
	var result := await _send(
		REST_PATH + "/missions?select=id,title,reward,min_truck_class,cargo_catalog(name,mass_kg),routes(name,origin,destination,distance_km)&active=eq.true&order=id.asc",
		HTTPClient.METHOD_GET, {}, true
	)
	if not bool(result.get("ok", false)):
		_emit_status("Mission catalogue unavailable; using built-in local deliveries.")
		return false
	var rows: Variant = result.get("data", [])
	if not rows is Array or rows.is_empty():
		_emit_status("No active cloud missions found; using built-in local deliveries.")
		return false
	if not Career.apply_remote_mission_catalog(rows):
		_emit_status("Cloud mission data was invalid; using built-in local deliveries.")
		return false
	_emit_status("Cloud mission catalogue loaded (%d missions)." % rows.size())
	return true

func fetch_trailer_catalog() -> bool:
	if not is_signed_in():
		return false
	var result := await _send(
		REST_PATH + "/trailer_catalog?select=id,trailer_type,tare_mass_kg,max_payload_kg,axle_count&order=id.asc",
		HTTPClient.METHOD_GET, {}, true
	)
	if not bool(result.get("ok", false)):
		_emit_status("Trailer catalogue unavailable; using built-in validated profiles.")
		return false
	var rows: Variant = result.get("data", [])
	if not Career.apply_remote_trailer_catalog(rows):
		_emit_status("Cloud trailer catalogue failed validation; using built-in profiles.")
		return false
	_emit_status("Cloud trailer catalogue loaded (%d profiles)." % rows.size())
	return true

func sign_up(email: String, password: String) -> bool:
	var clean_email := email.strip_edges().to_lower()
	if not _valid_email(clean_email) or password.length() < 8:
		_emit_status("Enter a valid email and a password of at least 8 characters.")
		return false
	var result := await _send(AUTH_PATH + "/signup", HTTPClient.METHOD_POST, {"email":clean_email,"password":password}, false)
	if not bool(result.get("ok", false)):
		_emit_status(str(result.get("message", "Account creation failed.")))
		return false
	if not _accept_auth_payload(result.get("data", {})):
		return false
	if is_signed_in():
		var profile_created: bool = await _ensure_player_profile()
		if not profile_created:
			_clear_active_session()
			_emit_status("Account created, but player profile setup failed. Sign in again when the connection is stable.")
			return false
		await fetch_mission_catalog()
		await fetch_trailer_catalog()
		_emit_status("Cloud account created and signed in.")
		await sync_save()
	else:
		_emit_status("Account created. Confirm your email, then sign in.")
	return true

func sign_in(email: String, password: String) -> bool:
	var clean_email := email.strip_edges().to_lower()
	if not _valid_email(clean_email) or password.is_empty():
		_emit_status("Enter a valid email and password.")
		return false
	var result := await _send(AUTH_PATH + "/token?grant_type=password", HTTPClient.METHOD_POST, {"email":clean_email,"password":password}, false)
	if not bool(result.get("ok", false)):
		_emit_status(str(result.get("message", "Sign in failed.")))
		return false
	if not _accept_auth_payload(result.get("data", {})):
		return false
	if not is_signed_in():
		_emit_status("Supabase did not return an active session.")
		return false
	var profile_ready: bool = await _ensure_player_profile()
	if not profile_ready:
		_clear_active_session()
		_emit_status("Player profile setup failed. Sign-in was cancelled; local game data is unchanged. Try again when the connection is stable.")
		return false
	auth_changed.emit(true, user_id)
	await fetch_mission_catalog()
	await fetch_trailer_catalog()
	_emit_status("Signed in. Checking cloud save…")
	await sync_save()
	return true

func sign_out() -> void:
	# Flush the latest local career/game state before ending the authenticated
	# session. If the cloud write fails, keep the session active so the player
	# can retry instead of silently losing the chance to sync their balance.
	if is_signed_in():
		var saved_to_cloud: bool = await sync_save()
		if not saved_to_cloud:
			_emit_status("Sign out paused: cloud save did not finish. Your local save is safe; reconnect and retry.")
			return
	if is_instance_valid(_sync_timer):
		_sync_timer.stop()
	if is_signed_in():
		await _send(AUTH_PATH + "/logout", HTTPClient.METHOD_POST, {}, true)
	access_token = ""
	refresh_token = ""
	user_id = ""
	user_email = ""
	_clear_session()
	auth_changed.emit(false, "")
	_emit_status("Signed out. Cloud save was synced; local save remains on this device.")

func queue_cloud_sync() -> void:
	if not is_signed_in() or _suppress_sync_queue:
		return
	if _sync_in_progress:
		_sync_requested_during_run = true
		return
	_sync_timer.start(5.0)

func _on_sync_timer_timeout() -> void:
	await sync_save()

func sync_save() -> bool:
	if _sync_in_progress:
		_sync_requested_during_run = true
		_emit_status("A cloud sync is already running; another sync has been queued.")
		return false
	_sync_in_progress = true
	var result: bool = await _sync_save_internal()
	var rerun_requested := _sync_requested_during_run
	_sync_requested_during_run = false
	_sync_in_progress = false
	if is_signed_in() and is_instance_valid(_sync_timer):
		if rerun_requested:
			_sync_timer.start(5.0)
		elif not result:
			# Keep retrying a failed cloud sync in the background. Offline gameplay
			# continues from local saves; once connectivity returns, the latest
			# local game + career snapshot is uploaded automatically.
			_sync_timer.start(30.0)
	return result

func _sync_save_internal() -> bool:
	if not is_signed_in():
		_emit_status("Sign in to sync your save.")
		return false
	var has_local_game_save := FileAccess.file_exists(GameSave.SAVE_PATH)
	var has_local_career_save := FileAccess.file_exists(Career.SAVE_PATH)
	var had_local_save := has_local_game_save or has_local_career_save
	var local_saved_at := GameSave.save_updated_at_unix
	if has_local_career_save:
		local_saved_at = maxi(local_saved_at, int(FileAccess.get_modified_time(Career.SAVE_PATH)))
	var remote := await _send(REST_PATH + "/player_saves?user_id=eq." + user_id + "&select=save_data,updated_at", HTTPClient.METHOD_GET, {}, true)
	if not bool(remote.get("ok", false)):
		_emit_status("Cloud download failed: " + str(remote.get("message", "network error")))
		return false
	var rows: Variant = remote.get("data", [])
	if rows is Array and not rows.is_empty() and rows[0] is Dictionary and rows[0].has("save_data"):
		var remote_data: Variant = rows[0]["save_data"]
		var remote_saved_at := 0
		if remote_data is Dictionary:
			remote_saved_at = int(remote_data.get("saved_at_unix", 0))
		if not had_local_save or remote_saved_at > maxi(local_saved_at, GameSave.save_updated_at_unix):
			_suppress_sync_queue = true
			var cloud_applied: bool = GameSave.apply_cloud_save_data(remote_data)
			_suppress_sync_queue = false
			if not cloud_applied:
				_emit_status("Cloud save was invalid; local save was preserved.")
				return false
			if not _save_game_without_queue():
				_emit_status("Downloaded cloud save but could not write it locally.")
				return false
			_emit_status("Newer cloud save downloaded and applied.")
			return true
	if not _save_game_without_queue():
		_emit_status("Local save failed; cloud upload cancelled.")
		return false
	var payload := {"user_id":user_id,"save_data":GameSave.get_cloud_save_data()}
	var upload := await _send(REST_PATH + "/player_saves?on_conflict=user_id", HTTPClient.METHOD_POST, payload, true, ["Prefer: resolution=merge-duplicates,return=minimal"])
	if not bool(upload.get("ok", false)):
		_emit_status("Cloud upload failed: " + str(upload.get("message", "network error")))
		return false
	_emit_status("Local save uploaded to cloud.")
	return true

func _save_game_without_queue() -> bool:
	_suppress_sync_queue = true
	var result: bool = GameSave.save_game()
	_suppress_sync_queue = false
	return result

func _ensure_player_profile() -> bool:
	if user_id.is_empty():
		return false
	var display_name := user_email.get_slice("@", 0).left(40)
	var result := await _send(REST_PATH + "/players", HTTPClient.METHOD_POST, {"id":user_id,"display_name":display_name}, true, ["Prefer: resolution=ignore-duplicates,return=minimal"])
	return bool(result.get("ok", false))

func _clear_active_session() -> void:
	access_token = ""
	refresh_token = ""
	user_id = ""
	user_email = ""
	_clear_session()
	auth_changed.emit(false, "")

func _accept_auth_payload(data: Variant) -> bool:
	if not data is Dictionary:
		_clear_active_session()
		return false
	var user: Variant = data.get("user", {})
	var user_id_value: Variant = user.get("id", "") if user is Dictionary else ""
	var valid_user := user is Dictionary and typeof(user_id_value) == TYPE_STRING and not str(user_id_value).is_empty()
	if not valid_user:
		_clear_active_session()
		_emit_status("Supabase returned an incomplete authentication response.")
		return false

	var has_access_token: bool = data.has("access_token")
	var has_refresh_token: bool = data.has("refresh_token")
	var access_value: Variant = data.get("access_token", "")
	var refresh_value: Variant = data.get("refresh_token", "")
	# Email-confirmation signup may return a user without a session. It must
	# never be mistaken for a signed-in session or leave stale credentials.
	if not has_access_token and not has_refresh_token:
		_clear_active_session()
		return true
	if typeof(access_value) == TYPE_STRING and typeof(refresh_value) == TYPE_STRING and str(access_value).is_empty() and str(refresh_value).is_empty():
		_clear_active_session()
		return true
	# A persistent session needs both opaque token strings. Reject partial or
	# type-coerced token pairs rather than saving a session that cannot refresh.
	if not has_access_token or not has_refresh_token or typeof(access_value) != TYPE_STRING or typeof(refresh_value) != TYPE_STRING or str(access_value).is_empty() or str(refresh_value).is_empty():
		_clear_active_session()
		_emit_status("Supabase returned an incomplete authentication session.")
		return false
	access_token = str(access_value)
	refresh_token = str(refresh_value)
	user_id = str(user_id_value)
	user_email = str(user.get("email", ""))
	if not _save_session():
		_clear_active_session()
		_emit_status("Could not securely save the cloud session on this device. Sign-in was cancelled.")
		return false
	return true

func _load_session() -> void:
	var config := ConfigFile.new()
	if config.load(SESSION_PATH) != OK:
		return
	access_token = str(config.get_value("auth", "access_token", ""))
	refresh_token = str(config.get_value("auth", "refresh_token", ""))
	user_id = str(config.get_value("auth", "user_id", ""))
	user_email = str(config.get_value("auth", "user_email", ""))
	if not is_signed_in() and refresh_token.is_empty():
		_clear_session()

func _save_session() -> bool:
	if access_token.is_empty() or user_id.is_empty():
		return false
	var config := ConfigFile.new()
	config.set_value("auth", "access_token", access_token)
	config.set_value("auth", "refresh_token", refresh_token)
	config.set_value("auth", "user_id", user_id)
	config.set_value("auth", "user_email", user_email)
	return config.save(SESSION_PATH) == OK

func _clear_session() -> void:
	var absolute_path := ProjectSettings.globalize_path(SESSION_PATH)
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(absolute_path)

func _refresh_session() -> bool:
	var result := await _send(AUTH_PATH + "/token?grant_type=refresh_token", HTTPClient.METHOD_POST, {"refresh_token":refresh_token}, false, [], false)
	if not bool(result.get("ok", false)):
		access_token = ""
		refresh_token = ""
		user_id = ""
		user_email = ""
		_clear_session()
		auth_changed.emit(false, "")
		return false
	if not _accept_auth_payload(result.get("data", {})):
		return false
	return is_signed_in()

func _emit_status(message: String) -> void:
	last_status = message
	cloud_status.emit(message)

func _valid_email(email: String) -> bool:
	return email.contains("@") and email.find(".") > email.find("@")

func _send(path: String, method: int, payload: Dictionary, authenticated: bool, extra_headers: Array[String] = [], allow_refresh: bool = true) -> Dictionary:
	# HTTPRequest is a single-node transport. Serialize callers instead of
	# rejecting a second sign-in/refresh/sync request while the first is active.
	var wait_started := Time.get_ticks_msec()
	while _request_in_flight:
		if Time.get_ticks_msec() - wait_started > 25000:
			return {"ok":false,"message":"Timed out waiting for the previous cloud request."}
		await get_tree().process_frame
	# Build authorization headers only after acquiring the serialized transport.
	# A preceding request may have refreshed the session while this caller waited.
	var headers := PackedStringArray([
		"apikey: " + SUPABASE_PUBLISHABLE_KEY,
		"Content-Type: application/json",
		"Accept: application/json"
	])
	if authenticated and not access_token.is_empty():
		headers.append("Authorization: Bearer " + access_token)
	else:
		headers.append("Authorization: Bearer " + SUPABASE_PUBLISHABLE_KEY)
	for header in extra_headers:
		headers.append(header)
	_request_in_flight = true
	var body := "" if payload.is_empty() else JSON.stringify(payload)
	var error := _http.request(SUPABASE_URL + path, headers, method, body)
	if error != OK:
		_request_in_flight = false
		return {"ok":false,"message":"Could not start HTTP request (%s)." % error}
	var response: Array = await _http.request_completed
	_request_in_flight = false
	var code := int(response[1])
	var raw := (response[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = {}
	if not raw.is_empty():
		parsed = JSON.parse_string(raw)
	if code == 401 and authenticated:
		if allow_refresh and not refresh_token.is_empty():
			var refreshed: bool = await _refresh_session()
			if refreshed:
				return await _send(path, method, payload, authenticated, extra_headers, false)
		access_token = ""
		refresh_token = ""
		user_id = ""
		user_email = ""
		_clear_session()
		auth_changed.emit(false, "")
	var success := code >= 200 and code < 300
	var message := "HTTP %d" % code
	if parsed is Dictionary:
		message = str(parsed.get("msg", parsed.get("message", parsed.get("error_description", parsed.get("error", message)))))
	return {"ok":success,"data":parsed,"message":message,"status":code}
