extends SceneTree

func _initialize() -> void:
	var client_script = load("res://scripts/supabase_client.gd")
	assert(client_script != null, "Supabase client script must load")
	assert(client_script._resolve_session_user_id("user-1", "user-1") == "user-1", "A matching validated session user ID must be retained")
	assert(client_script._resolve_session_user_id("", "user-2") == "user-2", "A missing cached user ID must be recoverable from a validated Supabase user response")
	assert(client_script._resolve_session_user_id("user-1", "user-2") == "", "A mismatched validated user ID must reject the cached session")
	assert(client_script._resolve_session_user_id("user-1", "") == "", "An empty validated user ID must be rejected")

	var client = client_script.new()
	assert(not client._accept_auth_payload({}), "An empty auth response must not create a session")
	assert(client._accept_auth_payload({"user":{"id":"pending-user","email":"pending@example.invalid"}}), "Email-confirmation signup responses without a session must remain valid")
	assert(not client.is_signed_in(), "A signup response without access token must not leave an authenticated state")
	assert(not client._accept_auth_payload({"access_token":"incomplete-token","refresh_token":"incomplete-refresh"}), "An access token without a validated user record must be rejected")
	assert(not client._accept_auth_payload({"access_token":"access-only","user":{"id":"partial-user"}}), "A persistent session without a refresh token must be rejected")
	assert(not client._accept_auth_payload({"access_token":123,"refresh_token":"refresh","user":{"id":"numeric-token-user"}}), "A non-string access token must be rejected rather than coerced")
	assert(not client._accept_auth_payload({"access_token":"access","refresh_token":456,"user":{"id":"numeric-refresh-user"}}), "A non-string refresh token must be rejected rather than coerced")
	assert(not client._accept_auth_payload({"access_token":"access","refresh_token":"refresh","user":{"id":123}}), "A non-string user ID must be rejected rather than coerced")
	assert(not client.is_signed_in(), "An incomplete auth response must clear active credentials")
	var valid_auth_payload := {
		"access_token":"test-access-token",
		"refresh_token":"test-refresh-token",
		"user":{"id":"test-user-id","email":"test@example.invalid"}
	}
	assert(client._accept_auth_payload(valid_auth_payload), "A complete auth response must be accepted when its session file can be saved")
	assert(client.is_signed_in(), "A persisted valid auth response must establish a session")
	assert(FileAccess.file_exists(client.SESSION_PATH), "A valid auth response must create its local session file")
	client._clear_active_session()
	assert(not FileAccess.file_exists(client.SESSION_PATH), "Clearing an active session must remove its local session file")
	client.free()
	print("SUPABASE_CLIENT_TESTS_PASSED: session identity, response validation and persistence")
	quit(0)
