extends Control

signal text_fields_changed(text_fields: Array)

const MATH_TEXT_SUPERSCRIPTS := {
	"0": "⁰",
	"1": "¹",
	"2": "²",
	"3": "³",
	"4": "⁴",
	"5": "⁵",
	"6": "⁶",
	"7": "⁷",
	"8": "⁸",
	"9": "⁹",
	"+": "⁺",
	"-": "⁻",
	"(": "⁽",
	")": "⁾"
}
const MATH_TEXT_SUBSCRIPTS := {
	"0": "₀",
	"1": "₁",
	"2": "₂",
	"3": "₃",
	"4": "₄",
	"5": "₅",
	"6": "₆",
	"7": "₇",
	"8": "₈",
	"9": "₉",
	"+": "₊",
	"-": "₋",
	"(": "₍",
	")": "₎"
}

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
	text_edit.text_changed.connect(_on_text_field_text_changed.bind(text_edit))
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

func _on_text_field_text_changed(text_edit: TextEdit) -> void:
	if text_edit == null or not is_instance_valid(text_edit):
		return
	var original_text := text_edit.text
	var formatted_text := _format_math_text_for_display(original_text)
	if formatted_text != original_text:
		var caret_line := text_edit.get_caret_line()
		var caret_column := text_edit.get_caret_column()
		_suppress_text_field_signal = true
		text_edit.text = formatted_text
		var max_line_index := maxi(0, text_edit.get_line_count() - 1)
		caret_line = mini(caret_line, max_line_index)
		text_edit.set_caret_line(caret_line)
		var max_column := text_edit.get_line(caret_line).length()
		var adjusted_column := clampi(caret_column + (formatted_text.length() - original_text.length()), 0, max_column)
		text_edit.set_caret_column(adjusted_column)
		_suppress_text_field_signal = false
	_emit_text_fields_changed()

func _format_math_text_for_display(text_value: String) -> String:
	var formatted := _replace_ascii_math_arrows(text_value)
	var lines := formatted.split("\n", false)
	var rebuilt_lines: Array[String] = []
	for raw_line in lines:
		rebuilt_lines.append(_format_math_line(String(raw_line)))
	return "\n".join(rebuilt_lines)

func _format_math_line(line: String) -> String:
	if line.find("─") != -1:
		return _format_inline_math_text(line)
	var prefix := ""
	var expression := line
	var equals_index := line.find("=")
	if equals_index != -1:
		prefix = line.substr(0, equals_index + 1).rstrip(" ") + " "
		expression = line.substr(equals_index + 1).strip_edges()
	var fraction_parts := _split_top_level_fraction(expression)
	if fraction_parts.is_empty():
		return prefix + _format_inline_math_text(expression)
	var numerator := String(fraction_parts[0]).strip_edges()
	var denominator := String(fraction_parts[1]).strip_edges()
	if not _should_render_big_fraction(numerator, denominator):
		return prefix + _format_inline_math_text(expression)
	var formatted_numerator := _format_inline_math_text(_strip_balanced_outer_parentheses(numerator))
	var formatted_denominator := _format_inline_math_text(_strip_balanced_outer_parentheses(denominator))
	var bar_length := maxi(maxi(formatted_numerator.length(), formatted_denominator.length()), 3)
	var numerator_line := prefix + _center_math_text(formatted_numerator, bar_length)
	var bar_line := " ".repeat(prefix.length()) + "─".repeat(bar_length)
	var denominator_line := " ".repeat(prefix.length()) + _center_math_text(formatted_denominator, bar_length)
	return "%s\n%s\n%s" % [numerator_line, bar_line, denominator_line]

func _format_inline_math_text(text_value: String) -> String:
	var formatted := _replace_numeric_fractions(text_value)
	formatted = _replace_common_vulgar_fractions(formatted)
	formatted = _replace_variable_indices(formatted)
	formatted = _replace_caret_exponents(formatted)
	formatted = _replace_multiplication_symbols(formatted)
	formatted = formatted.replace("-", "−")
	return formatted

func _replace_ascii_math_arrows(text_value: String) -> String:
	var formatted := text_value
	formatted = formatted.replace("<->", "↔")
	formatted = formatted.replace("->", "→")
	formatted = formatted.replace("<-", "←")
	return formatted

func _replace_common_vulgar_fractions(text_value: String) -> String:
	var formatted := text_value
	var common_fractions := {
		"¹⁄₂": "½",
		"¹⁄₃": "⅓",
		"²⁄₃": "⅔",
		"¹⁄₄": "¼",
		"³⁄₄": "¾",
		"¹⁄₅": "⅕",
		"²⁄₅": "⅖",
		"³⁄₅": "⅗",
		"⁴⁄₅": "⅘",
		"¹⁄₆": "⅙",
		"⁵⁄₆": "⅚",
		"¹⁄₈": "⅛",
		"³⁄₈": "⅜",
		"⁵⁄₈": "⅝",
		"⁷⁄₈": "⅞"
	}
	for key in common_fractions.keys():
		formatted = formatted.replace(key, String(common_fractions[key]))
	return formatted

func _replace_variable_indices(text_value: String) -> String:
	var rebuilt := ""
	var index := 0
	while index < text_value.length():
		var current := text_value.substr(index, 1)
		if not _can_start_variable(current):
			rebuilt += current
			index += 1
			continue
		var variable_start := index
		index += 1
		while index < text_value.length() and _can_continue_variable(text_value.substr(index, 1)):
			index += 1
		var variable_part := text_value.substr(variable_start, index - variable_start)
		var digit_start := index
		while index < text_value.length() and _is_ascii_digit(text_value.substr(index, 1)):
			index += 1
		if digit_start == index:
			rebuilt += variable_part
			continue
		var previous := text_value.substr(variable_start - 1, 1) if variable_start > 0 else ""
		if not previous.is_empty() and (_can_continue_variable(previous) or _is_ascii_digit(previous)):
			rebuilt += variable_part + text_value.substr(digit_start, index - digit_start)
			continue
		var digits := text_value.substr(digit_start, index - digit_start)
		rebuilt += variable_part + _digits_to_subscript(digits)
	return rebuilt

func _replace_multiplication_symbols(text_value: String) -> String:
	var rebuilt := ""
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		if current != "*":
			rebuilt += current
			continue
		var previous := text_value.substr(i - 1, 1) if i > 0 else ""
		var following := text_value.substr(i + 1, 1) if i + 1 < text_value.length() else ""
		if _is_formula_operand(previous) and _is_formula_operand(following):
			rebuilt += " · "
		else:
			rebuilt += current
	return rebuilt

func _split_top_level_fraction(text_value: String) -> Array[String]:
	var depth := 0
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		match current:
			"(":
				depth += 1
			")":
				depth = maxi(0, depth - 1)
			"/":
				if depth == 0:
					return [text_value.substr(0, i), text_value.substr(i + 1)]
	return []

func _should_render_big_fraction(numerator: String, denominator: String) -> bool:
	if numerator.is_empty() or denominator.is_empty():
		return false
	var compact_numerator := numerator.strip_edges()
	var compact_denominator := denominator.strip_edges()
	if compact_numerator.is_valid_int() and compact_denominator.is_valid_int() and compact_numerator.length() == 1 and compact_denominator.length() == 1:
		return false
	for marker in ["(", ")", "*", "+", "-", "^", "=", "·", " "]:
		if compact_numerator.find(marker) != -1 or compact_denominator.find(marker) != -1:
			return true
	return compact_numerator.length() > 2 or compact_denominator.length() > 2

func _strip_balanced_outer_parentheses(text_value: String) -> String:
	var trimmed := text_value.strip_edges()
	while trimmed.begins_with("(") and trimmed.ends_with(")") and _has_balanced_outer_parentheses(trimmed):
		trimmed = trimmed.substr(1, trimmed.length() - 2).strip_edges()
	return trimmed

func _has_balanced_outer_parentheses(text_value: String) -> bool:
	var depth := 0
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		if current == "(":
			depth += 1
		elif current == ")":
			depth -= 1
			if depth == 0 and i != text_value.length() - 1:
				return false
			if depth < 0:
				return false
	return depth == 0

func _center_math_text(text_value: String, width: int) -> String:
	var safe_width := maxi(width, text_value.length())
	var left_padding := int(floor(float(safe_width - text_value.length()) * 0.5))
	var right_padding := safe_width - text_value.length() - left_padding
	return " ".repeat(left_padding) + text_value + " ".repeat(right_padding)

func _replace_numeric_fractions(text_value: String) -> String:
	var rebuilt := ""
	var index := 0
	while index < text_value.length():
		var current := text_value.substr(index, 1)
		if not _is_ascii_digit(current):
			rebuilt += current
			index += 1
			continue
		var numerator_start := index
		while index < text_value.length() and _is_ascii_digit(text_value.substr(index, 1)):
			index += 1
		var numerator := text_value.substr(numerator_start, index - numerator_start)
		if index >= text_value.length() or text_value.substr(index, 1) != "/":
			rebuilt += numerator
			continue
		var denominator_start := index + 1
		var denominator_end := denominator_start
		while denominator_end < text_value.length() and _is_ascii_digit(text_value.substr(denominator_end, 1)):
			denominator_end += 1
		if denominator_end == denominator_start:
			rebuilt += numerator
			continue
		var previous := text_value.substr(numerator_start - 1, 1) if numerator_start > 0 else ""
		var following := text_value.substr(denominator_end, 1) if denominator_end < text_value.length() else ""
		if not _is_fraction_boundary(previous) or not _is_fraction_boundary(following):
			rebuilt += text_value.substr(numerator_start, denominator_end - numerator_start)
			index = denominator_end
			continue
		var denominator := text_value.substr(denominator_start, denominator_end - denominator_start)
		rebuilt += _digits_to_superscript(numerator) + "⁄" + _digits_to_subscript(denominator)
		index = denominator_end
	return rebuilt

func _replace_caret_exponents(text_value: String) -> String:
	var rebuilt := ""
	var index := 0
	while index < text_value.length():
		var current := text_value.substr(index, 1)
		if current != "^":
			rebuilt += current
			index += 1
			continue
		var exponent_start := index + 1
		var exponent_text := ""
		if exponent_start < text_value.length() and text_value.substr(exponent_start, 1) == "(":
			var closing_index := text_value.find(")", exponent_start)
			if closing_index != -1:
				exponent_text = text_value.substr(exponent_start + 1, closing_index - exponent_start - 1)
				index = closing_index + 1
			else:
				rebuilt += current
				index += 1
				continue
		else:
			var scan_index := exponent_start
			while scan_index < text_value.length():
				var exponent_char := text_value.substr(scan_index, 1)
				if not _can_be_in_exponent(exponent_char):
					break
				exponent_text += exponent_char
				scan_index += 1
			if exponent_text.is_empty():
				rebuilt += current
				index += 1
				continue
			index = scan_index
		if not _is_supported_exponent_text(exponent_text):
			rebuilt += "^" + exponent_text
			continue
		rebuilt += _digits_to_superscript(exponent_text)
	return rebuilt

func _digits_to_superscript(text_value: String) -> String:
	var rebuilt := ""
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		rebuilt += String(MATH_TEXT_SUPERSCRIPTS.get(current, current))
	return rebuilt

func _digits_to_subscript(text_value: String) -> String:
	var rebuilt := ""
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		rebuilt += String(MATH_TEXT_SUBSCRIPTS.get(current, current))
	return rebuilt

func _is_ascii_digit(character: String) -> bool:
	return character.length() == 1 and character.unicode_at(0) >= 48 and character.unicode_at(0) <= 57

func _can_start_variable(character: String) -> bool:
	return character.length() == 1 and ((character.unicode_at(0) >= 65 and character.unicode_at(0) <= 90) or (character.unicode_at(0) >= 97 and character.unicode_at(0) <= 122))

func _can_continue_variable(character: String) -> bool:
	return _can_start_variable(character) or character == "_"

func _is_formula_operand(character: String) -> bool:
	if character.is_empty():
		return false
	return _is_ascii_digit(character) or _can_start_variable(character) or character == ")" or character == "]" or character == "₀" or character == "₁" or character == "₂" or character == "₃" or character == "₄" or character == "₅" or character == "₆" or character == "₇" or character == "₈" or character == "₉"

func _is_fraction_boundary(character: String) -> bool:
	if character.is_empty():
		return true
	return not (character.is_valid_identifier() or _is_ascii_digit(character))

func _can_be_in_exponent(character: String) -> bool:
	return _is_ascii_digit(character) or character == "+" or character == "-"

func _is_supported_exponent_text(text_value: String) -> bool:
	if text_value.is_empty():
		return false
	for i in range(text_value.length()):
		var current := text_value.substr(i, 1)
		if not _can_be_in_exponent(current):
			return false
	return true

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
