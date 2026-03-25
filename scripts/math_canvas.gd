extends Control

signal text_fields_changed(text_fields: Array)

var stroke_color: Color = Color(0.94, 0.97, 1.0, 1.0)
var stroke_width: float = 3.0
var canvas_size: Vector2 = Vector2(2600.0, 1800.0)

var _strokes: Array[PackedVector2Array] = []
var _current_stroke_index: int = -1
var _drawing: bool = false
var _navigation_enabled: bool = false
var _zoom: float = 1.0
var _min_zoom: float = 0.45
var _max_zoom: float = 2.6
var _view_offset: Vector2 = Vector2.ZERO
var _panning: bool = false
var _last_pan_mouse_position: Vector2 = Vector2.ZERO
var _content_root: Control
var _text_overlay: VBoxContainer
var _text_fields: Array[TextEdit] = []
var _suppress_text_field_signal: bool = false
var _text_overlay_width: float = 510.0
var _text_resize_handle: ColorRect
var _text_resize_dragging: bool = false
var _text_resize_drag_offset: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_setup_content_root()
	_setup_text_overlay()
	_update_content_transform()
	queue_redraw()

func clear_canvas() -> void:
	_strokes.clear()
	_current_stroke_index = -1
	_drawing = false
	queue_redraw()

func undo_last_stroke() -> void:
	if _strokes.is_empty():
		return
	_strokes.remove_at(_strokes.size() - 1)
	_current_stroke_index = -1
	_drawing = false
	queue_redraw()

func get_strokes_data() -> Array[PackedVector2Array]:
	var copied: Array[PackedVector2Array] = []
	for stroke in _strokes:
		copied.append(stroke.duplicate())
	return copied

func set_strokes_data(strokes: Array[PackedVector2Array]) -> void:
	_strokes.clear()
	for stroke in strokes:
		_strokes.append(stroke.duplicate())
	_current_stroke_index = -1
	_drawing = false
	queue_redraw()

func set_navigation_enabled(enabled: bool) -> void:
	_navigation_enabled = enabled
	if _navigation_enabled:
		reset_view()
		return
	_zoom = 1.0
	_view_offset = Vector2.ZERO
	_panning = false
	_update_content_transform()
	queue_redraw()

func reset_view() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var fit_x := size.x / maxf(canvas_size.x, 1.0)
	var fit_y := size.y / maxf(canvas_size.y, 1.0)
	_zoom = clampf(minf(fit_x, fit_y) * 0.96, _min_zoom, 1.0)
	var scaled_canvas := canvas_size * _zoom
	_view_offset = Vector2(
		(size.x - scaled_canvas.x) * 0.5,
		(size.y - scaled_canvas.y) * 0.5
	)
	_clamp_view_offset()
	_update_content_transform()
	queue_redraw()

func add_text_field(initial_text: String = "") -> void:
	if _text_overlay == null:
		_setup_text_overlay()
	var text_edit := TextEdit.new()
	text_edit.placeholder_text = "Textfeld %d\nEnter = neue Zeile" % (_text_fields.size() + 1)
	text_edit.text = initial_text
	text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_edit.custom_minimum_size = Vector2(0, 88)
	text_edit.scroll_fit_content_height = true
	text_edit.text_changed.connect(_on_text_field_text_changed)
	_text_fields.append(text_edit)
	_text_overlay.add_child(text_edit)
	_emit_text_fields_changed()

func clear_text_fields() -> void:
	var empty_text_fields: Array[String] = []
	set_text_fields_data(empty_text_fields)

func get_text_fields_data() -> Array[String]:
	var values: Array[String] = []
	for text_field in _text_fields:
		if is_instance_valid(text_field):
			values.append(text_field.text)
	return values

func set_text_fields_data(text_fields: Array[String]) -> void:
	if _text_overlay == null:
		_setup_text_overlay()
	_suppress_text_field_signal = true
	for text_field in _text_fields:
		if is_instance_valid(text_field):
			text_field.queue_free()
	_text_fields.clear()
	for text_value in text_fields:
		add_text_field(text_value)
	_suppress_text_field_signal = false
	_emit_text_fields_changed()

func _setup_content_root() -> void:
	if _content_root != null:
		return
	_content_root = Control.new()
	_content_root.name = "CanvasContentRoot"
	_content_root.mouse_filter = Control.MOUSE_FILTER_PASS
	_content_root.custom_minimum_size = canvas_size
	add_child(_content_root)

func _setup_text_overlay() -> void:
	if _text_overlay != null:
		return
	_text_overlay = VBoxContainer.new()
	_text_overlay.anchor_left = 0.0
	_text_overlay.anchor_top = 0.0
	_text_overlay.anchor_right = 0.0
	_text_overlay.anchor_bottom = 0.0
	_text_overlay.offset_left = 10
	_text_overlay.offset_top = 10
	_text_overlay.offset_right = 520
	_text_overlay.offset_bottom = 10
	_text_overlay.mouse_filter = Control.MOUSE_FILTER_PASS
	_text_overlay.custom_minimum_size = Vector2(_text_overlay_width, 0)
	_text_overlay.add_theme_constant_override("separation", 6)
	_content_root.add_child(_text_overlay)
	_text_resize_handle = ColorRect.new()
	_text_resize_handle.color = Color(0.86, 0.90, 1.0, 0.18)
	_text_resize_handle.mouse_filter = Control.MOUSE_FILTER_PASS
	_text_resize_handle.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	_content_root.add_child(_text_resize_handle)
	_update_text_overlay_layout()

func _on_text_field_text_changed(_new_text: String) -> void:
	_emit_text_fields_changed()

func _emit_text_fields_changed() -> void:
	if _suppress_text_field_signal:
		return
	text_fields_changed.emit(get_text_fields_data())

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		var global_pointer := get_global_mouse_position()
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed and _is_point_over_text_resize_handle(global_pointer):
			_text_resize_dragging = true
			_text_resize_drag_offset = _screen_to_canvas(mouse_event.position).x - _text_overlay_width
			accept_event()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed and _text_resize_dragging:
			_text_resize_dragging = false
			accept_event()
			return
		if _navigation_enabled:
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed:
				_apply_zoom(1.12, mouse_event.position)
				accept_event()
				return
			if mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed:
				_apply_zoom(1.0 / 1.12, mouse_event.position)
				accept_event()
				return
			if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
				_panning = mouse_event.pressed
				_last_pan_mouse_position = mouse_event.position
				accept_event()
				return
			if mouse_event.button_index != MOUSE_BUTTON_LEFT:
				return
			if _is_point_over_text_field(global_pointer):
				return
		if mouse_event.pressed:
			_drawing = true
			var stroke := PackedVector2Array()
			stroke.append(_screen_to_canvas(mouse_event.position))
			_strokes.append(stroke)
			_current_stroke_index = _strokes.size() - 1
			queue_redraw()
			accept_event()
			return
		_drawing = false
		_current_stroke_index = -1
		accept_event()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _text_resize_dragging:
			var resize_canvas_position := _screen_to_canvas(motion.position)
			_set_text_overlay_width(resize_canvas_position.x - _text_resize_drag_offset)
			accept_event()
			return
		if _panning and _navigation_enabled:
			_view_offset += motion.position - _last_pan_mouse_position
			_last_pan_mouse_position = motion.position
			_clamp_view_offset()
			_update_content_transform()
			queue_redraw()
			accept_event()
			return
		if not (_drawing and _current_stroke_index >= 0 and _current_stroke_index < _strokes.size()):
			return
		var stroke := _strokes[_current_stroke_index]
		var canvas_position := _screen_to_canvas(motion.position)
		if stroke.is_empty() or stroke[stroke.size() - 1].distance_to(canvas_position) >= (1.5 / maxf(_zoom, 0.001)):
			stroke.append(canvas_position)
			_strokes[_current_stroke_index] = stroke
			queue_redraw()
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.09, 0.12, 0.16, 0.95), true)
	draw_set_transform(_view_offset, 0.0, Vector2(_zoom, _zoom))
	draw_rect(Rect2(Vector2.ZERO, canvas_size), Color(0.09, 0.12, 0.16, 0.95), true)
	var grid_color := Color(1.0, 1.0, 1.0, 0.05)
	var step := 28.0
	var x := 0.0
	while x <= canvas_size.x:
		draw_line(Vector2(x, 0.0), Vector2(x, canvas_size.y), grid_color, 1.0)
		x += step
	var y := 0.0
	while y <= canvas_size.y:
		draw_line(Vector2(0.0, y), Vector2(canvas_size.x, y), grid_color, 1.0)
		y += step
	for stroke in _strokes:
		if stroke.size() == 1:
			draw_circle(stroke[0], stroke_width * 0.55, stroke_color)
			continue
		for i in range(stroke.size() - 1):
			draw_line(stroke[i], stroke[i + 1], stroke_color, stroke_width, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _screen_to_canvas(screen_position: Vector2) -> Vector2:
	return (screen_position - _view_offset) / maxf(_zoom, 0.001)

func _apply_zoom(zoom_factor: float, focus_position: Vector2) -> void:
	var previous_zoom := _zoom
	_zoom = clampf(_zoom * zoom_factor, _min_zoom, _max_zoom)
	if is_equal_approx(previous_zoom, _zoom):
		return
	var canvas_focus := (focus_position - _view_offset) / maxf(previous_zoom, 0.001)
	_view_offset = focus_position - (canvas_focus * _zoom)
	_clamp_view_offset()
	_update_content_transform()
	queue_redraw()

func _update_content_transform() -> void:
	if _content_root == null:
		return
	_content_root.position = _view_offset
	_content_root.scale = Vector2(_zoom, _zoom)
	_content_root.size = canvas_size

func _set_text_overlay_width(new_width: float) -> void:
	_text_overlay_width = clampf(new_width, 250.0, canvas_size.x - 40.0)
	_update_text_overlay_layout()

func _update_text_overlay_layout() -> void:
	if _text_overlay != null:
		_text_overlay.offset_right = _text_overlay.offset_left + _text_overlay_width
		_text_overlay.custom_minimum_size.x = _text_overlay_width
	if _text_resize_handle != null:
		var handle_width := 20.0
		_text_resize_handle.anchor_left = 0.0
		_text_resize_handle.anchor_top = 0.0
		_text_resize_handle.anchor_right = 0.0
		_text_resize_handle.anchor_bottom = 0.0
		_text_resize_handle.offset_left = 10.0 + _text_overlay_width - (handle_width * 0.5)
		_text_resize_handle.offset_top = 10.0
		_text_resize_handle.offset_right = 10.0 + _text_overlay_width + (handle_width * 0.5)
		_text_resize_handle.offset_bottom = canvas_size.y - 10.0

func _clamp_view_offset() -> void:
	if not _navigation_enabled:
		return
	var margin := 140.0
	var scaled_canvas := canvas_size * _zoom
	if scaled_canvas.x + margin * 2.0 <= size.x:
		_view_offset.x = (size.x - scaled_canvas.x) * 0.5
	else:
		_view_offset.x = clampf(_view_offset.x, size.x - scaled_canvas.x - margin, margin)
	if scaled_canvas.y + margin * 2.0 <= size.y:
		_view_offset.y = (size.y - scaled_canvas.y) * 0.5
	else:
		_view_offset.y = clampf(_view_offset.y, size.y - scaled_canvas.y - margin, margin)

func _is_point_over_text_field(screen_position: Vector2) -> bool:
	for text_field in _text_fields:
		if not is_instance_valid(text_field) or not text_field.visible:
			continue
		if text_field.get_global_rect().has_point(screen_position):
			return true
	return false

func _is_point_over_text_resize_handle(screen_position: Vector2) -> bool:
	if not is_instance_valid(_text_resize_handle) or not _text_resize_handle.visible:
		return false
	return _text_resize_handle.get_global_rect().has_point(screen_position)

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if _navigation_enabled:
			_clamp_view_offset()
		_update_content_transform()
		queue_redraw()
