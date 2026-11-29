extends Control

# Decorative, code-drawn sigil for the dungeon menu.  Keeping it procedural
# makes the design sharp on every phone resolution without another UI texture.
var _phase := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	_phase += delta
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.455
	if radius <= 1.0:
		return
	var violet := Color(0.55, 0.29, 0.76, 0.38)
	var bright_violet := Color(0.78, 0.56, 0.95, 0.58)
	var muted_gold := Color(0.80, 0.69, 0.37, 0.32)

	draw_circle(center, radius, Color(0.025, 0.008, 0.05, 0.42))
	draw_arc(center, radius, 0.0, TAU, 128, violet, 2.0, true)
	draw_arc(center, radius * 0.89, 0.0, TAU, 128, Color(violet, 0.62), 1.0, true)
	draw_arc(center, radius * 0.56, 0.0, TAU, 96, bright_violet, 1.5, true)
	draw_arc(center, radius * 0.29, 0.0, TAU, 64, Color(muted_gold, 0.82), 1.0, true)

	var outer_points := PackedVector2Array()
	var inner_points := PackedVector2Array()
	for point_index in range(6):
		var angle := -PI * 0.5 + TAU * float(point_index) / 6.0
		outer_points.append(center + Vector2(cos(angle), sin(angle)) * radius * 0.78)
		inner_points.append(center + Vector2(cos(angle + PI / 6.0), sin(angle + PI / 6.0)) * radius * 0.42)
	for point_index in range(6):
		var next_index := (point_index + 1) % 6
		draw_line(outer_points[point_index], outer_points[next_index], Color(violet, 0.72), 1.0, true)
		draw_line(outer_points[point_index], inner_points[point_index], Color(bright_violet, 0.55), 1.0, true)
		draw_line(inner_points[point_index], inner_points[next_index], Color(muted_gold, 0.64), 1.0, true)
		draw_circle(outer_points[point_index], 3.0, Color(0.80, 0.67, 0.94, 0.62))

	for spoke_index in range(12):
		var spoke_angle := TAU * float(spoke_index) / 12.0 + _phase * 0.035
		var start := center + Vector2(cos(spoke_angle), sin(spoke_angle)) * radius * 0.60
		var end := center + Vector2(cos(spoke_angle), sin(spoke_angle)) * radius * 0.84
		draw_line(start, end, Color(0.44, 0.23, 0.67, 0.32), 1.0, true)

	var pulse := 0.45 + sin(_phase * 1.4) * 0.14
	for sparkle_index in range(8):
		var sparkle_angle := TAU * float(sparkle_index) / 8.0 - _phase * 0.08
		var sparkle_position := center + Vector2(cos(sparkle_angle), sin(sparkle_angle)) * radius * 0.96
		draw_circle(sparkle_position, 2.0, Color(0.76, 0.63, 1.0, pulse))
