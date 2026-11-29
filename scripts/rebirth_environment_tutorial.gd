extends Control

signal dismissed

var _page := 0
var _drag_start := Vector2.ZERO
var _preview: EnvironmentPreview
var _title: Label
var _body: Label
var _dots: Label
var _previous_button: Button
var _next_button: Button

class EnvironmentPreview extends Control:
	var page := 0:
		set(value):
			page = value
			queue_redraw()

	func _draw() -> void:
		var frame := Rect2(Vector2.ZERO, size)
		var is_weather := page == 0
		draw_rect(frame, Color("#1d3d55") if is_weather else Color("#071126"), true)
		var horizon := size.y * 0.58
		draw_rect(Rect2(0.0, horizon, size.x, size.y - horizon), Color("#193b2b") if is_weather else Color("#0b211f"), true)
		for tree_index in range(9):
			var x := (float(tree_index) + 0.35) * size.x / 8.2
			var tree_height := 32.0 + float((tree_index * 17) % 31)
			var tree_color := Color("#153724") if is_weather else Color("#061714")
			draw_rect(Rect2(x - 4.0, horizon - tree_height * 0.22, 8.0, tree_height * 0.70), tree_color, true)
			draw_circle(Vector2(x, horizon - tree_height * 0.60), tree_height * 0.30, tree_color)
		if is_weather:
			for rain_index in range(48):
				var x := fposmod(float(rain_index * 37), maxf(1.0, size.x))
				var y := fposmod(float(rain_index * 61), maxf(1.0, size.y))
				draw_line(Vector2(x, y), Vector2(x - 7.0, y + 18.0), Color(0.62, 0.84, 1.0, 0.76), 1.6)
			draw_polyline(PackedVector2Array([
				Vector2(size.x * 0.68, 20.0), Vector2(size.x * 0.58, size.y * 0.35),
				Vector2(size.x * 0.70, size.y * 0.35), Vector2(size.x * 0.55, size.y * 0.62)
			]), Color(0.96, 0.98, 1.0, 0.98), 4.0)
		else:
			draw_circle(Vector2(size.x * 0.78, size.y * 0.20), 22.0, Color("#f5ecc5"))
			for slime_index in range(3):
				var center := Vector2(size.x * (0.24 + float(slime_index) * 0.25), horizon + 24.0 + float(slime_index % 2) * 12.0)
				draw_circle(center, 18.0, Color("#4d8b59"))
				draw_circle(center + Vector2(-6.0, -2.0), 3.0, Color("#ff5a5a"))
				draw_circle(center + Vector2(6.0, -2.0), 3.0, Color("#ff5a5a"))

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_show_page(0)

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620.0, 480.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#091426")
	panel_style.border_color = Color("#7ac5ff")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", Color("#e6f4ff"))
	content.add_child(_title)
	_preview = EnvironmentPreview.new()
	_preview.custom_minimum_size = Vector2(560.0, 230.0)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(_preview)
	_body = Label.new()
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(0.0, 66.0)
	_body.add_theme_font_size_override("font_size", 16)
	_body.add_theme_color_override("font_color", Color("#d5e4f4"))
	content.add_child(_body)
	_dots = Label.new()
	_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dots.add_theme_font_size_override("font_size", 22)
	content.add_child(_dots)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 14)
	content.add_child(actions)
	_previous_button = Button.new()
	_previous_button.text = "←"
	_previous_button.custom_minimum_size = Vector2(76.0, 40.0)
	_previous_button.pressed.connect(_show_page.bind(0))
	actions.add_child(_previous_button)
	_next_button = Button.new()
	_next_button.custom_minimum_size = Vector2(210.0, 40.0)
	_next_button.pressed.connect(_advance)
	actions.add_child(_next_button)

func _show_page(next_page: int) -> void:
	_page = clampi(next_page, 0, 1)
	_preview.page = _page
	_previous_button.visible = _page > 0
	_dots.text = "●  ○" if _page == 0 else "○  ●"
	if _page == 0:
		_title.text = "WEATHER UNLOCKED"
		_body.text = "Rain, fog, wind and thunderstorms now change the world. During storms, lightning can strike near you — keep moving and watch the ground."
		_next_button.text = "NEXT  →"
	else:
		_title.text = "NIGHT IS DANGEROUS"
		_body.text = "After dark, slimes become much stronger. Their attacks hit harder and more can appear — prepare before the sun goes down."
		_next_button.text = "GOT IT"

func _advance() -> void:
	if _page == 0:
		_show_page(1)
		return
	dismissed.emit()
	queue_free()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_drag_start = touch.position
		else:
			_apply_swipe(touch.position)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_drag_start = mouse.position
		else:
			_apply_swipe(mouse.position)

func _apply_swipe(end_position: Vector2) -> void:
	var horizontal_drag := end_position.x - _drag_start.x
	if absf(horizontal_drag) < 48.0:
		return
	if horizontal_drag < 0.0 and _page == 0:
		_show_page(1)
	elif horizontal_drag > 0.0 and _page == 1:
		_show_page(0)
