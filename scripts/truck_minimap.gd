extends Control
class_name TruckMiniMap

var player: Node3D
var traffic_group := "traffic"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(148.0, 148.0)
	size = custom_minimum_size

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_rect(bounds, Color(0.025, 0.045, 0.055, 0.86), true)
	draw_rect(bounds, Color(0.58, 0.72, 0.76, 0.9), false, 2.0)
	var centre := size * 0.5
	draw_line(Vector2(centre.x - 19.0, 4.0), Vector2(centre.x - 19.0, size.y - 4.0), Color(0.32, 0.34, 0.34), 5.0)
	draw_line(Vector2(centre.x + 19.0, 4.0), Vector2(centre.x + 19.0, size.y - 4.0), Color(0.32, 0.34, 0.34), 5.0)
	for y in range(12, int(size.y), 24):
		draw_line(Vector2(centre.x, float(y)), Vector2(centre.x, float(y + 10)), Color(0.88, 0.82, 0.58), 1.4)
	if not is_instance_valid(player):
		return
	var segment_index := int(floor(-player.global_position.z / 120.0))
	var village_cycle := posmod(segment_index, 18)
	if village_cycle >= 4 and village_cycle <= 6:
		for side in [-1.0, 1.0]:
			var p0 := centre + Vector2(side * 19.0, 48.0)
			var p1 := centre + Vector2(side * 28.0, 31.0)
			var p2 := centre + Vector2(side * 42.0, 18.0)
			var p3 := centre + Vector2(side * 45.0, -12.0)
			var p4 := centre + Vector2(side * 34.0, -37.0)
			var p5 := centre + Vector2(side * 18.0, -47.0)
			var loop_points := PackedVector2Array([p0, p1, p2, p3, p4, p5])
			for point_index in range(loop_points.size() - 1):
				draw_line(loop_points[point_index], loop_points[point_index + 1], Color(0.42, 0.45, 0.42), 3.2)
			draw_line(centre + Vector2(side * 28.0, 30.0), centre + Vector2(side * 18.0, 2.0), Color(0.48, 0.42, 0.32), 2.0)
			draw_line(centre + Vector2(side * 42.0, 18.0), centre + Vector2(side * 22.0, -12.0), Color(0.48, 0.42, 0.32), 2.0)
			draw_line(centre + Vector2(side * 45.0, -12.0), centre + Vector2(side * 18.0, -36.0), Color(0.48, 0.42, 0.32), 2.0)
	if posmod(segment_index, 10) == 7:
		var branch_side := -1.0 if segment_index % 2 == 0 else 1.0
		var branch_start := centre + Vector2(branch_side * 19.0, -12.0)
		var branch_end := centre + Vector2(branch_side * 55.0, -28.0)
		draw_line(branch_start, branch_end, Color(0.42, 0.45, 0.42), 5.0)
		draw_line(branch_start, branch_end, Color(0.86, 0.75, 0.49), 1.0)
	for node in get_tree().get_nodes_in_group(traffic_group):
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var relative: Vector3 = (node as Node3D).global_position - player.global_position
		if absf(relative.z) > 260.0 or absf(relative.x) > 32.0:
			continue
		var dot := centre + Vector2(relative.x * 1.1, relative.z * 0.34)
		dot.x = clampf(dot.x, 8.0, size.x - 8.0)
		dot.y = clampf(dot.y, 8.0, size.y - 8.0)
		draw_circle(dot, 3.0, Color(1.0, 0.62, 0.16))
	var heading := Vector2.UP.rotated(player.global_rotation.y)
	var tip := centre + heading * 13.0
	var left := centre + heading.rotated(2.45) * 8.0
	var right := centre + heading.rotated(-2.45) * 8.0
	draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(0.25, 0.95, 0.72))
	draw_string(ThemeDB.fallback_font, Vector2(7.0, size.y - 7.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.9, 0.95, 0.95))
