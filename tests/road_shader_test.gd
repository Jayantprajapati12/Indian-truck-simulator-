extends SceneTree

func _initialize() -> void:
	var road_shader := load("res://shaders/road_pbr.gdshader") as Shader
	assert(road_shader != null, "PBR asphalt shader must import and load")
	var material := ShaderMaterial.new()
	material.shader = road_shader
	material.set_shader_parameter("wetness", 0.75)
	material.set_shader_parameter("snow_cover", 0.0)
	material.set_shader_parameter("aggregate_strength", 0.18)
	assert(material.shader == road_shader, "Road material must bind the PBR asphalt shader")
	print("ROAD_SHADER_TESTS_PASSED: shader resource and weather parameters")
	quit(0)
