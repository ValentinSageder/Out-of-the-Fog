extends Node2D

const CATALOG := preload("res://scripts/mushroom_catalog.gd")
const PICKUP_SCRIPT := preload("res://scripts/mushroom_pickup.gd")
const GRASS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/grass.png"

@export_range(1, 100, 1) var spawn_count := 24

var ground_layer: TileMapLayer
var blocking_layer: TileMapLayer
var water_layers: Array[TileMapLayer] = []
var player_ref: Node2D
var _rng := RandomNumberGenerator.new()

func configure(ground: TileMapLayer, blocking: TileMapLayer, player_node: Node2D, painted_water: Array[TileMapLayer] = []) -> void:
	ground_layer = ground
	blocking_layer = blocking
	player_ref = player_node
	water_layers = painted_water

func _ready() -> void:
	_rng.randomize()
	call_deferred("_populate")

func _populate() -> void:
	if ground_layer == null or not is_instance_valid(ground_layer) or ground_layer.tile_set == null:
		return
	var cells := ground_layer.get_used_cells()
	if cells.is_empty():
		return
	var placed: Dictionary = {}
	var attempts := mini(cells.size() * 2, spawn_count * 100)
	for _attempt in range(attempts):
		if placed.size() >= spawn_count:
			break
		var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
		if placed.has(cell) or not _is_grassy_cell(cell):
			continue
		var world_pos := ground_layer.to_global(ground_layer.map_to_local(cell))
		if player_ref != null and is_instance_valid(player_ref) and world_pos.distance_to(player_ref.global_position) < 80.0:
			continue
		placed[cell] = true
		var pickup := PICKUP_SCRIPT.new() as Area2D
		pickup.call("configure", CATALOG.pick_species(_rng))
		add_child(pickup)
		pickup.global_position = world_pos

func _is_grassy_cell(cell: Vector2i) -> bool:
	if blocking_layer != null and is_instance_valid(blocking_layer) and blocking_layer.get_cell_source_id(cell) != -1:
		return false
	for water in water_layers:
		if is_instance_valid(water) and water.get_cell_source_id(cell) != -1:
			return false
	var source_id := ground_layer.get_cell_source_id(cell)
	if source_id < 0:
		return false
	var source := ground_layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null:
		return false
	return String(source.texture.resource_path) == GRASS_TEXTURE_PATH
