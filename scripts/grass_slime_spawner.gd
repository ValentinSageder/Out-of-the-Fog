extends Node2D

## Populates only painted grass.png cells near the player with regular slimes.
const SLIME_SCENE := preload("res://scenes/enemy.tscn")
const GRASS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/grass.png"
const SPAWN_INTERVAL := 18.0
const MAX_SLIMES := 4
const MIN_PLAYER_DISTANCE := 100.0
const MAX_PLAYER_DISTANCE := 370.0
const MIN_SLIME_SPACING := 130.0
const DESPAWN_DISTANCE := 650.0

var ground_layer: TileMapLayer
var blocking_layer: TileMapLayer
var water_layers: Array[TileMapLayer] = []
var player_ref: Node2D
var _active_slimes: Array[Node2D] = []
var _rng := RandomNumberGenerator.new()

func configure(ground: TileMapLayer, blocking: TileMapLayer, player: Node2D, water: Array[TileMapLayer]) -> void:
	ground_layer = ground
	blocking_layer = blocking
	player_ref = player
	water_layers = water

func _ready() -> void:
	_rng.randomize()
	var timer := Timer.new()
	timer.wait_time = SPAWN_INTERVAL
	timer.timeout.connect(_spawn_one)
	add_child(timer)
	timer.start()

func _spawn_one() -> void:
	if ground_layer == null or player_ref == null or not is_instance_valid(player_ref):
		return
	_prune_active_slimes()
	if _active_slimes.size() >= MAX_SLIMES:
		return
	var player_cell := ground_layer.local_to_map(ground_layer.to_local(player_ref.global_position))
	for _attempt in range(80):
		var offset := Vector2i(_rng.randi_range(-23, 23), _rng.randi_range(-23, 23))
		var cell := player_cell + offset
		if not _is_grass_cell(cell):
			continue
		var position := ground_layer.to_global(ground_layer.map_to_local(cell))
		var distance := position.distance_to(player_ref.global_position)
		if distance < MIN_PLAYER_DISTANCE or distance > MAX_PLAYER_DISTANCE:
			continue
		var too_close := false
		for slime in _active_slimes:
			if position.distance_to(slime.global_position) < MIN_SLIME_SPACING:
				too_close = true
				break
		if too_close:
			continue
		var house := get_parent().get_node_or_null("ForgottenValleyHouse") as Node2D
		if house != null and position.distance_to(house.global_position) < 90.0:
			continue
		var slime := SLIME_SCENE.instantiate() as Node2D
		if slime == null:
			return
		get_parent().add_child(slime)
		slime.global_position = position
		_active_slimes.append(slime)
		return

func _prune_active_slimes() -> void:
	var nearby: Array[Node2D] = []
	for slime in _active_slimes:
		if not is_instance_valid(slime) or not slime.is_inside_tree() or slime.is_queued_for_deletion():
			continue
		if slime.has_method("is_alive") and not slime.is_alive():
			continue
		if slime.global_position.distance_squared_to(player_ref.global_position) > DESPAWN_DISTANCE * DESPAWN_DISTANCE:
			slime.queue_free()
			continue
		nearby.append(slime)
	_active_slimes = nearby

func _is_grass_cell(cell: Vector2i) -> bool:
	if ground_layer == null or ground_layer.tile_set == null:
		return false
	if blocking_layer != null and is_instance_valid(blocking_layer) and blocking_layer.get_cell_source_id(cell) >= 0:
		return false
	for water in water_layers:
		if is_instance_valid(water) and water.get_cell_source_id(cell) >= 0:
			return false
	var source_id := ground_layer.get_cell_source_id(cell)
	if source_id < 0:
		return false
	var source := ground_layer.tile_set.get_source(source_id) as TileSetAtlasSource
	return source != null and source.texture != null and String(source.texture.resource_path) == GRASS_TEXTURE_PATH
