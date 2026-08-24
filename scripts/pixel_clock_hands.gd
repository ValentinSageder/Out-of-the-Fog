extends Control

var hand_color := Color(1.0, 0.84, 0.48, 1.0)
var second_hand_color := Color(0.96, 0.34, 0.24, 1.0)
var shadow_color := Color(0.12, 0.07, 0.04, 0.92)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func set_clock_palette(accent: Color, shadow: Color) -> void:
	hand_color = accent
	second_hand_color = accent.lerp(Color(1.0, 0.22, 0.16, 1.0), 0.58)
	shadow_color = shadow
	queue_redraw()

func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var world_hour := float(global.get_world_clock_hour())
	var hours := fposmod(world_hour, 12.0)
	var minutes := fposmod(world_hour * 60.0, 60.0)
	var seconds := fposmod(world_hour * 3600.0, 60.0)
	var center := Vector2(round(size.x * 0.50), round(size.y * 0.57))
	var radius: float = floorf(minf(size.x, size.y) * 0.28)
	_draw_hand(center, hours / 12.0, radius * 0.52, 2.0, hand_color.darkened(0.12))
	_draw_hand(center, minutes / 60.0, radius * 0.78, 1.5, hand_color)
	_draw_hand(center, seconds / 60.0, radius * 0.92, 1.0, second_hand_color)
	draw_rect(Rect2(center - Vector2.ONE, Vector2(3.0, 3.0)), shadow_color, true)
	draw_rect(Rect2(center, Vector2.ONE), hand_color.lightened(0.18), true)

func _draw_hand(center: Vector2, turn: float, length: float, width: float, color: Color) -> void:
	var angle: float = (turn * TAU) - (PI * 0.5)
	var end: Vector2 = center + Vector2(cos(angle), sin(angle)) * length
	end = Vector2(round(end.x), round(end.y))
	draw_line(center + Vector2.ONE, end + Vector2.ONE, shadow_color, width + 1.0, false)
	draw_line(center, end, color, width, false)
