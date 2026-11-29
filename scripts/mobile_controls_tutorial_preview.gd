extends Control

## Screenshot-like miniature panels for the in-game phone-controls tutorial.
## Mode 0 shows the double-tap sprint gesture; mode 1 maps the action buttons.

var mode: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var frame := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	if frame.size.x <= 0.0 or frame.size.y <= 0.0:
		return
	draw_style_box(_make_frame_style(), frame)
	var screen := frame.grow_individual(-7.0, -7.0, -7.0, -7.0)
	draw_rect(screen, Color(0.08, 0.20, 0.18, 1.0), true)
	_draw_forest(screen)
	if mode == 0:
		_draw_sprint_screenshot(screen)
	else:
		_draw_buttons_screenshot(screen)


func _make_frame_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.13, 0.98)
	style.border_color = Color(0.38, 0.70, 0.95, 0.86)
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	return style


func _draw_forest(screen: Rect2) -> void:
	var horizon := screen.position.y + screen.size.y * 0.44
	draw_rect(Rect2(screen.position, Vector2(screen.size.x, horizon - screen.position.y)), Color(0.10, 0.32, 0.42, 1.0), true)
	draw_rect(Rect2(Vector2(screen.position.x, horizon), Vector2(screen.size.x, screen.end.y - horizon)), Color(0.12, 0.34, 0.20, 1.0), true)
	for ratio_value in [0.12, 0.27, 0.76, 0.90]:
		var ratio: float = float(ratio_value)
		var x: float = screen.position.x + screen.size.x * ratio
		draw_rect(Rect2(x - 3, horizon - 23, 6, 32), Color(0.08, 0.17, 0.10, 1.0), true)
		draw_circle(Vector2(x, horizon - 28), 14, Color(0.10, 0.28, 0.15, 1.0))
	var hero := Vector2(screen.get_center().x, horizon + 13)
	draw_circle(hero, 8, Color(0.86, 0.78, 0.53, 1.0))
	draw_rect(Rect2(hero + Vector2(-6, 7), Vector2(12, 14)), Color(0.36, 0.60, 0.88, 1.0), true)


func _draw_sprint_screenshot(screen: Rect2) -> void:
	var stick := Vector2(screen.position.x + 43, screen.end.y - 37)
	draw_circle(stick, 25, Color(0.08, 0.18, 0.27, 0.94))
	draw_arc(stick, 25, 0.0, TAU, 24, Color(0.45, 0.82, 1.0, 0.9), 2.0)
	draw_circle(stick + Vector2(12, -8), 10, Color(0.42, 0.80, 1.0, 1.0))
	for offset in [Vector2(-29, -23), Vector2(-13, -31)]:
		draw_arc(stick + offset, 10, 0.0, TAU, 16, Color(1.0, 0.84, 0.30, 0.95), 2.0)
	draw_line(stick + Vector2(5, -38), stick + Vector2(42, -38), Color(1.0, 0.84, 0.30, 1.0), 3.0)
	draw_line(stick + Vector2(42, -38), stick + Vector2(35, -43), Color(1.0, 0.84, 0.30, 1.0), 3.0)
	draw_line(stick + Vector2(42, -38), stick + Vector2(35, -33), Color(1.0, 0.84, 0.30, 1.0), 3.0)
	_draw_stamina_bar(screen, Color(0.38, 0.96, 0.68, 1.0))
	_draw_text("DOUBLE TAP + HOLD", Vector2(screen.position.x + 86, screen.position.y + 25), Color(1.0, 0.88, 0.44, 1.0), 11)
	_draw_text("SPRINT", Vector2(screen.position.x + 120, screen.position.y + 43), Color(0.84, 0.94, 1.0, 1.0), 10)


func _draw_buttons_screenshot(screen: Rect2) -> void:
	var buttons := [
		["A", Vector2(screen.end.x - 42, screen.end.y - 38), Color(0.92, 0.30, 0.28, 1.0)],
		["DASH", Vector2(screen.end.x - 90, screen.end.y - 29), Color(0.44, 0.76, 1.0, 1.0)],
		["SKILL", Vector2(screen.end.x - 39, screen.position.y + 42), Color(0.64, 0.42, 1.0, 1.0)],
		["HEAL", Vector2(screen.end.x - 119, screen.position.y + 60), Color(0.40, 0.90, 0.56, 1.0)],
	]
	for entry in buttons:
		var label := String(entry[0])
		var center := entry[1] as Vector2
		var color := entry[2] as Color
		draw_circle(center, 15 if label == "A" else 12, Color(color.r * 0.30, color.g * 0.30, color.b * 0.30, 1.0))
		draw_arc(center, 15 if label == "A" else 12, 0.0, TAU, 16, color, 2.0)
		_draw_text(label, center - Vector2(10, -3), Color.WHITE, 8)
	_draw_text("ATTACK  •  DASH  •  SKILL  •  HEAL", Vector2(screen.position.x + 13, screen.position.y + 22), Color(0.84, 0.94, 1.0, 1.0), 8)
	_draw_text("FOG: lower left   MENU: top right", Vector2(screen.position.x + 13, screen.position.y + 37), Color(0.65, 0.82, 0.96, 1.0), 8)


func _draw_stamina_bar(screen: Rect2, fill: Color) -> void:
	var bar := Rect2(screen.position.x + 10, screen.position.y + 9, 66, 7)
	draw_rect(bar, Color(0.02, 0.05, 0.08, 0.92), true)
	draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(bar.size.x * 0.72, bar.size.y - 2)), fill, true)


func _draw_text(value: String, position: Vector2, color: Color, font_size: int) -> void:
	draw_string(ThemeDB.fallback_font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)
