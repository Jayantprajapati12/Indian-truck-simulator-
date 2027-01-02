extends SceneTree

func _initialize() -> void:
	var client_script = load("res://scripts/supabase_client.gd")
	assert(client_script != null, "Supabase client script must load")
	assert(client_script._resolve_session_user_id("user-1", "user-1") == "user-1", "A matching validated session user ID must be retained")
	assert(client_script._resolve_session_user_id("", "user-2") == "user-2", "A missing cached user ID must be recoverable from a validated Supabase user response")
	assert(client_script._resolve_session_user_id("user-1", "user-2") == "", "A mismatched validated user ID must reject the cached session")
	assert(client_script._resolve_session_user_id("user-1", "") == "", "An empty validated user ID must be rejected")
	print("SUPABASE_CLIENT_TESTS_PASSED: validated session identity recovery")
	quit(0)
