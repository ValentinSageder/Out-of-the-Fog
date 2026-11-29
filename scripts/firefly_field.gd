extends Node2D

## Small animated fireflies orbit over walkable land in the main World map.
const SHEET: Texture2D = preload("res://art/ambient/lightworms.png")
const FRAME_SIZE := Vector2(16.0, 16.0)
const FRAME_COUNT := 5
const FRAME_DURATION := 0.1
const GRASS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/grass.png"
const PLAINS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/plains.png"

@export_range(1, 160, 1) var spawn_count := 64

var ground_layer: TileMapLayer
var blocking_layer: TileMapLayer
var water_layers: Array[TileMapLayer] = []
var focus: Node2D
var _fireflies: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0

func configure(ground: TileMapLayer, blocking: TileMapLayer, painted_water: Array[TileMapLayer], player: Node2D) -> void:
	ground_layer = ground
	blocking_layer = blocking
	water_layers = painted_water
	focus = player

func _ready() -> void:
	_rng.randomize()
	z_index = 4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	call_deferred("_populate")

func _populate() -> void:
	if ground_layer == null or not is_instance_valid(ground_layer) or ground_layer.tile_set == null:
		return
	_fireflies.clear()
	var nearby: Array[Vector2] = []
	var across_map: Array[Vector2] = []
	for cell in ground_layer.get_used_cells():
		if not _is_land_cell(cell):
			continue
		var anchor := ground_layer.to_global(ground_layer.map_to_local(cell))
		across_map.append(anchor)
		if focus != null and is_instance_valid(focus):
			var distance := anchor.distance_to(focus.global_position)
			if distance >= 65.0 and distance <= 300.0:
				nearby.append(anchor)
	_place_from(nearby, mini(10, spawn_count), 28.0)
	_place_from(across_map, spawn_count, 42.0)
	queue_redraw()

func _is_land_cell(cell: Vector2i) -> bool:
	if blocking_layer != null and is_instance_valid(blocking_layer) and blocking_layer.get_cell_source_id(cell) >= 0:
		return false
	for water in water_layers:
		if is_instance_valid(water) and water.get_cell_source_id(cell) >= 0:
			return false
	var source_id := ground_layer.get_cell_source_id(cell)
	if source_id < 0:
		return false
	var source := ground_layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null:
		return false
	var path := String(source.texture.resource_path)
	return path == GRASS_TEXTURE_PATH or path == PLAINS_TEXTURE_PATH

func _place_from(pool: Array[Vector2], target_count: int, min_spacing: float) -> void:
	if pool.is_empty():
		return
	var attempts := maxi(400, pool.size())
	while _fireflies.size() < target_count and attempts > 0:
		attempts -= 1
		var anchor := pool[_rng.randi_range(0, pool.size() - 1)]
		var separated := true
		for firefly in _fireflies:
			if anchor.distance_squared_to(firefly["anchor"]) < min_spacing * min_spacing:
				separated = false
				break
		if not separated:
			continue
		_fireflies.append({
			"anchor": anchor,
			"phase": _rng.randf_range(0.0, TAU),
			"radius": Vector2(_rng.randf_range(7.0, 18.0), _rng.randf_range(5.0, 12.0)),
			"speed": _rng.randf_range(0.55, 1.35) * (-1.0 if _rng.randf() < 0.5 else 1.0),
			"frame_offset": _rng.randi_range(0, FRAME_COUNT - 1),
		})

func _process(delta: float) -> void:
	_elapsed += delta
	if not _fireflies.is_empty():
		queue_redraw()

func _firefly_position(firefly: Dictionary, elapsed: float) -> Vector2:
	var phase := float(firefly["phase"])
	var angle := phase + elapsed * float(firefly["speed"])
	var radius: Vector2 = firefly["radius"]
	var anchor: Vector2 = firefly["anchor"]
	return anchor + Vector2(cos(angle) * radius.x, sin(angle) * radius.y) + Vector2(sin(elapsed * 1.7 + phase) * 2.0, cos(elapsed * 1.1 + phase * 2.0) * 2.0)

func _draw() -> void:
	for firefly in _fireflies:
		var position := to_local(_firefly_position(firefly, _elapsed))
		var phase := float(firefly["phase"])
		var shimmer := 0.7 + 0.3 * (0.5 + 0.5 * sin(_elapsed * 2.3 + phase))
		var frame := (int(_elapsed / FRAME_DURATION) + int(firefly["frame_offset"])) % FRAME_COUNT
		draw_circle(position, 5.5, Color(0.98, 0.91, 0.2, 0.08 * shimmer))
		draw_texture_rect_region(SHEET, Rect2(position - FRAME_SIZE * 0.5, FRAME_SIZE), Rect2(Vector2(float(frame) * FRAME_SIZE.x, 0.0), FRAME_SIZE), Color(1.0, 1.0, 1.0, shimmer))
