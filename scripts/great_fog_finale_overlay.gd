extends Control
class_name GreatFogFinaleOverlay

@export_range(0.0, 1.0, 0.01) var fog_amount: float = 0.0:
	set(value):
		fog_amount = clampf(value, 0.0, 1.0)
		queue_redraw()

var _elapsed := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if fog_amount <= 0.001:
		return
	_elapsed += delta
	queue_redraw()

func _draw() -> void:
	if fog_amount <= 0.001:
		return
	var viewport_size := get_viewport_rect().size
	var cell := 16.0
	var columns := int(ceil(viewport_size.x / cell)) + 2
	var rows := int(ceil(viewport_size.y / cell)) + 2
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.36, 0.43, 0.47, fog_amount * 0.76))
	for y in range(-1, rows):
		for x in range(-1, columns):
			var wave := sin(float(x) * 0.51 + _elapsed * 0.62) + cos(float(y) * 0.73 - _elapsed * 0.38)
			var drift := sin(float(x + y) * 0.19 + _elapsed * 0.27)
			var density := clampf((wave + drift + 2.25) / 4.5, 0.0, 1.0)
			if density < (0.46 - fog_amount * 0.22):
				continue
			var px := float(x) * cell + fposmod(_elapsed * (7.0 + float(y % 3) * 2.0), cell)
			var py := float(y) * cell
			var tint := Color(0.62 + density * 0.12, 0.69 + density * 0.10, 0.73 + density * 0.09, fog_amount * (0.10 + density * 0.30))
			draw_rect(Rect2(px, py, cell + 1.0, cell + 1.0), tint)
	for band in range(5):
		var band_y := fposmod(float(band) * 137.0 + sin(_elapsed * 0.32 + float(band)) * 44.0, viewport_size.y + 120.0) - 60.0
		draw_rect(Rect2(-32.0, band_y, viewport_size.x + 64.0, 32.0), Color(0.72, 0.77, 0.79, fog_amount * 0.10))
