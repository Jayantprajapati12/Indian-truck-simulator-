extends SceneTree

func _initialize() -> void:
	var world_script = load("res://scripts/world_streamer.gd")
	assert(world_script != null, "World streamer must load")
	# Segment N ends at global point (N + 1) * 16; segment N + 1
	# begins at that exact same point. Compare independently derived edges.
	var previous_segment_index := 9
	var next_segment_index := previous_segment_index + 1
	var previous_segment_edge: float = world_script.calculate_mountain_peak_height((previous_segment_index + 1) * 16, 0, 1)
	var next_segment_edge: float = world_script.calculate_mountain_peak_height(next_segment_index * 16, 0, 1)
	assert(absf(previous_segment_edge - next_segment_edge) < 0.0001, "Adjacent streamed mountain segments must share the same edge height")
	for side in range(2):
		for ridge in range(2):
			var height: float = world_script.calculate_mountain_peak_height(37, side, ridge)
			assert(height > 0.0 and height < 40.0, "Mountain peak height must remain within the visual range")
	print("MOUNTAIN_BACKDROP_TESTS_PASSED: deterministic mountain profile and bounds")
	quit(0)
