extends StaticBody2D

@export var walk_through := false
const COLLISION_MASK := preload("res://art/MapItems/log_collision.png")
const MASK_SIZE := Vector2i(64, 64)
const SPRITE_OFFSET := Vector2(0.0, -22.0)

func _ready() -> void:
	collision_layer = 0 if walk_through else 1
	collision_mask = 0
	if not walk_through:
		_add_pixel_mask_collisions()

func _add_pixel_mask_collisions() -> void:
	var image := COLLISION_MASK.get_image()
	if image == null:
		return
	var active_runs: Dictionary = {}
	for y in range(MASK_SIZE.y):
		var row_runs: Dictionary = {}
		var x := 0
		while x < MASK_SIZE.x:
			while x < MASK_SIZE.x and image.get_pixel(x, y).a <= 0.0:
				x += 1
			if x >= MASK_SIZE.x:
				break
			var start_x := x
			while x < MASK_SIZE.x and image.get_pixel(x, y).a > 0.0:
				x += 1
			row_runs[Vector2i(start_x, x - start_x)] = true
		for key_variant in active_runs.keys():
			var span := key_variant as Vector2i
			if not row_runs.has(span):
				_add_collision_rect(span, int(active_runs[span]), y - int(active_runs[span]))
				active_runs.erase(span)
		for key_variant in row_runs.keys():
			var span := key_variant as Vector2i
			if not active_runs.has(span):
				active_runs[span] = y
	for key_variant in active_runs.keys():
		var span := key_variant as Vector2i
		var start_y := int(active_runs[span])
		_add_collision_rect(span, start_y, MASK_SIZE.y - start_y)

func _add_collision_rect(span: Vector2i, start_y: int, height: int) -> void:
	if height <= 0:
		return
	var shape := RectangleShape2D.new()
	shape.size = Vector2(span.y, height)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(
		float(span.x) + float(span.y) * 0.5 - float(MASK_SIZE.x) * 0.5,
		float(start_y) + float(height) * 0.5 - float(MASK_SIZE.y) * 0.5 + SPRITE_OFFSET.y
	)
	add_child(collision)
