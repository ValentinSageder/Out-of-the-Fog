extends Control

class_name QuickSelectWheel

var _category_labels: Array[String] = []
var _category_icon_textures: Array[Texture2D] = []
var _category_index: int = 0
var _item_name: String = "No item"
var _item_count: int = 0
var _item_owned: bool = false
var _previous_category_index: int = 0
var _category_slide: float = 1.0
var _slide_direction: int = 1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(196.0, 126.0)
	queue_redraw()

func _process(_delta: float) -> void:
	if _category_slide < 1.0:
		queue_redraw()

func set_selection(
	category_labels: Array[String],
	category_icon_textures: Array[Texture2D],
	category_index: int,
	item_name: String,
	item_count: int,
	item_owned: bool,
	slide_direction: int = 0
) -> void:
	_category_labels = category_labels.duplicate()
	_category_icon_textures = category_icon_textures.duplicate()
	if slide_direction != 0 and category_index != _category_index:
		_previous_category_index = _category_index
		_slide_direction = signi(slide_direction)
		_category_slide = 0.0
		var slide_tween := create_tween()
		slide_tween.tween_property(self, "_category_slide", 1.0, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		slide_tween.tween_callback(queue_redraw)
	_category_index = category_index
	_item_name = item_name
	_item_count = maxi(0, item_count)
	_item_owned = item_owned
	queue_redraw()

func _draw() -> void:
	var center := Vector2(size.x * 0.5, 34.0)
	var font := get_theme_default_font()
	if font == null:
		return

	var category_count := _category_labels.size()
	if category_count > 0:
		if _category_slide < 0.995:
			_draw_side_category_icon(center, _previous_category_index, -float(_slide_direction) * _category_slide * 74.0, false)
			_draw_side_category_icon(center, _category_index, float(_slide_direction) * (1.0 - _category_slide) * 74.0, true)
		else:
			_draw_side_category_icon(center, wrapi(_category_index - 1, 0, category_count), -62.0, false, 0.42)
			_draw_side_category_icon(center, _category_index, 0.0, true)
			_draw_side_category_icon(center, wrapi(_category_index + 1, 0, category_count), 62.0, false, 0.42)

	var current_category := _category_labels[_category_index] if _category_index >= 0 and _category_index < _category_labels.size() else "Items"
	_draw_centered_text(font, Vector2(0.0, 78.0), current_category.to_upper(), 196.0, 9, Color(0.69, 0.86, 0.64, 1.0))
	_draw_centered_text(font, Vector2(0.0, 96.0), _shorten(_item_name, 18), 196.0, 11, Color(1.0, 0.95, 0.80, 1.0) if _item_owned else Color(0.58, 0.62, 0.56, 1.0))
	var count_text := "x%d" % _item_count if _item_owned else "NOT OWNED"
	_draw_centered_text(font, Vector2(0.0, 110.0), count_text, 196.0, 8, Color(0.68, 0.90, 1.0, 1.0) if _item_owned else Color(0.82, 0.55, 0.44, 1.0))

	_draw_centered_text(font, Vector2(0.0, size.y - 4.0), "← → CATEGORY · ↑ ↓ ITEM", 196.0, 7, Color(0.82, 0.86, 0.74, 0.92))

func _draw_side_category_icon(center: Vector2, index: int, offset_x: float, selected: bool, alpha: float = 1.0) -> void:
	if _category_icon_textures.is_empty():
		return
	var icon_texture := _category_icon_textures[wrapi(index, 0, _category_icon_textures.size())]
	if icon_texture == null:
		return
	var maximum_size := Vector2(42.0, 42.0) if selected else Vector2(28.0, 28.0)
	var texture_size := icon_texture.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var scale := minf(maximum_size.x / texture_size.x, maximum_size.y / texture_size.y)
	var icon_size := texture_size * scale
	var icon_center := center + Vector2(offset_x, 0.0)
	draw_texture_rect(icon_texture, Rect2(icon_center - icon_size * 0.5, icon_size), false, Color(1.0, 1.0, 1.0, alpha))

func _draw_centered_text(font: Font, position: Vector2, text: String, width: float, font_size: int, color: Color) -> void:
	draw_string(font, position + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(0.0, 0.0, 0.0, 0.88))
	draw_string(font, position, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)

func _shorten(text: String, limit: int) -> String:
	if text.length() <= limit:
		return text
	return text.substr(0, maxi(1, limit - 1)) + "…"
