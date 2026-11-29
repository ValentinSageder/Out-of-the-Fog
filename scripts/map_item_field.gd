extends Node2D

const TREE_SCENE := preload("res://scenes/World/map_tree.tscn")
const LOG_SCENE := preload("res://scenes/World/permanent_log.tscn")
const WOODSLIME_LOG_SCENE := preload("res://scenes/World/woodslime_log.tscn")
const STONE_SCENE := preload("res://scenes/World/stone_obstacle.tscn")
const GRASS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/grass.png"

var cliff_layer: TileMapLayer
var outskirts_grass_layer: TileMapLayer
var water_layers: Array[TileMapLayer] = []
var player_ref: Node2D
var house_ref: Node2D
var _rng := RandomNumberGenerator.new()

func configure(cliff: TileMapLayer, waters: Array[TileMapLayer], player: Node2D, outskirts_grass: TileMapLayer) -> void:
	cliff_layer = cliff
	water_layers = waters
	player_ref = player
	outskirts_grass_layer = outskirts_grass

func _ready() -> void:
	y_sort_enabled = true
	_rng.randomize()
	house_ref = get_parent().get_node_or_null("ForgottenValleyHouse") as Node2D
	call_deferred("_populate")

func _populate() -> void:
	if outskirts_grass_layer == null or not is_instance_valid(outskirts_grass_layer):
		return
	# GeneratedGrass is the outer green ring beyond the authored central map.
	# Keep this ring wooded while the buildable middle remains open.
	var candidates := outskirts_grass_layer.get_used_cells()
	if candidates.is_empty():
		return
	# Scale the forest to the available grass, with comfortable gaps between props.
	var tree_count := clampi(candidates.size() / 230, 180, 360)
	var log_count := clampi(candidates.size() / 2600, 18, 36)
	var stone_count := clampi(candidates.size() / 900, 35, 100)
	var placed: Array[Vector2] = []
	await _spawn_many(TREE_SCENE, tree_count, candidates, placed, 138.0)
	await _spawn_many(LOG_SCENE, log_count, candidates, placed, 190.0, true)
	await _spawn_many(STONE_SCENE, stone_count, candidates, placed, 32.0)

func _spawn_many(scene: PackedScene, count: int, cells: Array[Vector2i], placed: Array[Vector2], minimum_spacing: float, logs := false) -> void:
	var spawned := 0
	var attempts := mini(cells.size() * 3, count * 80)
	for attempt in range(attempts):
		if attempt > 0 and attempt % 256 == 0:
			await get_tree().process_frame
		if spawned >= count:
			break
		var cell: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
		if not _is_clear_cell(cell):
			continue
		var jitter := Vector2(_rng.randf_range(-2.5, 2.5), _rng.randf_range(-2.5, 2.5))
		var world_pos := outskirts_grass_layer.to_global(outskirts_grass_layer.map_to_local(cell) + jitter)
		if player_ref != null and is_instance_valid(player_ref) and world_pos.distance_to(player_ref.global_position) < 96.0:
			continue
		if house_ref != null and is_instance_valid(house_ref) and world_pos.distance_to(house_ref.global_position) < 180.0:
			continue
		var too_close := false
		for existing in placed:
			if world_pos.distance_to(existing) < minimum_spacing:
				too_close = true
				break
		if too_close:
			continue
		var spawn_scene := WOODSLIME_LOG_SCENE if logs and _rng.randf() < 0.35 else scene
		var item := spawn_scene.instantiate() as Node2D
		item.position = to_local(world_pos)
		if item.has_method("configure_occlusion_player"):
			item.call("configure_occlusion_player", player_ref)
		if logs and item.has_method("set"):
			item.set("walk_through", spawned == 0)
		add_child(item)
		placed.append(world_pos)
		spawned += 1
		if spawned % 10 == 0:
			await get_tree().process_frame

func _is_clear_cell(cell: Vector2i) -> bool:
	if outskirts_grass_layer == null or outskirts_grass_layer.tile_set == null:
		return false
	var source_id := outskirts_grass_layer.get_cell_source_id(cell)
	if source_id < 0:
		return false
	var source := outskirts_grass_layer.tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null or source.texture == null or String(source.texture.resource_path) != GRASS_TEXTURE_PATH:
		return false
	if cliff_layer != null and is_instance_valid(cliff_layer) and cliff_layer.get_cell_source_id(cell) >= 0:
		return false
	for water in water_layers:
		if is_instance_valid(water) and water.get_cell_source_id(cell) >= 0:
			return false
	return true
