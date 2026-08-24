extends Node2D

const WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const CLIFF_TILEMAP_SCENE := preload("res://scenes/World/cliff.tscn")
const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

func _ready() -> void:
	var cliff := CLIFF_TILEMAP_SCENE.instantiate() as TileMapLayer
	cliff.clear()
	var blocking_source_id := -1
	var blocking_atlas_coords := Vector2i(-1, -1)
	for source_index in range(cliff.tile_set.get_source_count()):
		var source_id := cliff.tile_set.get_source_id(source_index)
		var source := cliff.tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		for tile_index in range(source.get_tiles_count()):
			var atlas_coords := source.get_tile_id(tile_index)
			var tile_data := source.get_tile_data(atlas_coords, 0)
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				blocking_source_id = source_id
				blocking_atlas_coords = atlas_coords
				break
		if blocking_source_id >= 0:
			break
	assert(blocking_source_id >= 0, "cliff.tscn has no blocking tile")
	cliff.set_cell(Vector2i.ZERO, blocking_source_id, blocking_atlas_coords)
	cliff.position = Vector2(22.0, 6.0) - cliff.map_to_local(Vector2i.ZERO)
	add_child(cliff)
	await get_tree().physics_frame

	var player_body := CharacterBody2D.new()
	player_body.collision_layer = PHYSICS_LAYERS.PLAYER
	player_body.collision_mask = PHYSICS_LAYERS.PLAYER_MOVEMENT_MASK
	var player_shape := CollisionShape2D.new()
	var player_circle := CircleShape2D.new()
	player_circle.radius = 8.0
	player_shape.position = Vector2(0.0, 6.0)
	player_shape.shape = player_circle
	player_body.add_child(player_shape)
	add_child(player_body)
	await get_tree().physics_frame
	var player_collision := player_body.move_and_collide(Vector2(46.0, 0.0))
	assert(player_collision != null, "Player-style body walked through the cliff")
	assert(player_body.global_position.x < 14.0, "Player-style body moved onto the cliff")
	player_body.free()
	await get_tree().physics_frame

	var animal := WILDLIFE_SCENE.instantiate() as CharacterBody2D
	add_child(animal)
	animal.set_physics_process(false)
	animal.global_position = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame

	var started := bool(animal.call("_try_start_terrain_jump", Vector2(100.0, 0.0), Time.get_ticks_msec() / 1000.0))
	assert(started, "Wildlife did not start a jump over a jumpable cliff")
	assert(animal.collision_layer == 0 and animal.collision_mask == 0, "Airborne wildlife still collides")
	for _step in range(12):
		animal.call("_update_terrain_jump", 0.05, Time.get_ticks_msec() / 1000.0)
	assert(animal.global_position.x > 35.0, "Wildlife did not land beyond the cliff")
	assert(animal.collision_layer == PHYSICS_LAYERS.ACTORS, "Wildlife layer was not restored after landing")
	assert(animal.collision_mask == PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK, "Wildlife mask was not restored after landing")
	print("TERRAIN_JUMP_SMOKE_TEST_OK")
	get_tree().quit(0)
