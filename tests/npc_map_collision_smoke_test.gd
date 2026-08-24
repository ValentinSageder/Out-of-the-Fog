extends Node2D

const WILDLIFE_SCENE := preload("res://scenes/Wildlife/wildlife_animal.tscn")
const CLIFF_TILEMAP_SCENE := preload("res://scenes/World/cliff.tscn")
const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

func _ready() -> void:
	var cliff := CLIFF_TILEMAP_SCENE.instantiate() as TileMapLayer
	cliff.clear()
	var blocking_tile := _find_blocking_tile(cliff.tile_set)
	assert(int(blocking_tile.source_id) >= 0, "cliff.tscn has no blocking map tile")
	# The visual gap is exactly one tile high. A center ray fits through it, but
	# an NPC with an 8 px body radius does not. This reproduces the old bypass.
	cliff.set_cell(Vector2i(0, -1), blocking_tile.source_id, blocking_tile.atlas_coords)
	cliff.set_cell(Vector2i(0, 1), blocking_tile.source_id, blocking_tile.atlas_coords)
	cliff.position = Vector2(30.0, 6.0) - cliff.map_to_local(Vector2i.ZERO)
	add_child(cliff)

	var animal := WILDLIFE_SCENE.instantiate() as CharacterBody2D
	animal.terrain_jump_enabled = false
	add_child(animal)
	animal.set_physics_process(false)
	animal.global_position = Vector2.ZERO
	await get_tree().physics_frame
	await get_tree().physics_frame

	var ray_hit: Dictionary = animal.call(
		"_cast_world_ray",
		animal.global_position,
		animal.global_position + Vector2.RIGHT * 48.0
	)
	assert(ray_hit.is_empty(), "Test setup invalid: the old center ray should see the narrow gap")
	var body_clear := bool(animal.call("_is_movement_direction_clear", Vector2.RIGHT, 48.0))
	assert(not body_clear, "NPC body incorrectly considers a too-small map gap passable")

	var first_path: Vector2 = animal.call("_get_world_path_direction", Vector2(100.0, 0.0))
	assert(first_path != Vector2.ZERO, "NPC found no route around a small map obstacle")
	assert(absf(first_path.y) > 0.15, "NPC still aims directly into a blocking map collider")

	var detoured := false
	var strong_reversals := 0
	var previous_direction := Vector2.ZERO
	for _step in range(150):
		var direction: Vector2 = animal.call("_get_world_path_direction", Vector2(100.0, 0.0))
		if absf(animal.global_position.y) > 12.0:
			detoured = true
		if previous_direction != Vector2.ZERO and direction != Vector2.ZERO and previous_direction.dot(direction) < -0.55:
			strong_reversals += 1
		if direction != Vector2.ZERO:
			previous_direction = direction
		animal.velocity = direction * 54.0
		animal.call("_move_npc_and_slide")
		await get_tree().physics_frame

	assert(detoured, "NPC did not move around the map obstacle")
	assert(animal.global_position.x > 62.0, "NPC remained stuck at the map collider")
	assert(strong_reversals <= 2, "NPC steering oscillates at the map collider")
	assert(animal.collision_layer == PHYSICS_LAYERS.ACTORS, "NPC collision layer changed while navigating")
	assert(animal.collision_mask == PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK, "NPC collision mask changed while navigating")
	animal.queue_free()
	cliff.queue_free()
	await get_tree().physics_frame
	await _test_two_npcs_pass_each_other()
	print("NPC_MAP_COLLISION_SMOKE_TEST_OK")
	get_tree().quit(0)

func _test_two_npcs_pass_each_other() -> void:
	var left_npc := WILDLIFE_SCENE.instantiate() as CharacterBody2D
	var right_npc := WILDLIFE_SCENE.instantiate() as CharacterBody2D
	left_npc.terrain_jump_enabled = false
	right_npc.terrain_jump_enabled = false
	add_child(left_npc)
	add_child(right_npc)
	left_npc.set_physics_process(false)
	right_npc.set_physics_process(false)
	left_npc.global_position = Vector2(-44.0, 0.0)
	right_npc.global_position = Vector2(44.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame

	var minimum_distance := INF
	for _step in range(150):
		var left_direction: Vector2 = left_npc.call("_get_world_path_direction", Vector2(70.0, 0.0))
		var right_direction: Vector2 = right_npc.call("_get_world_path_direction", Vector2(-70.0, 0.0))
		left_npc.velocity = left_direction * 54.0
		right_npc.velocity = right_direction * 54.0
		left_npc.call("_move_npc_and_slide")
		right_npc.call("_move_npc_and_slide")
		await get_tree().physics_frame
		minimum_distance = minf(minimum_distance, left_npc.global_position.distance_to(right_npc.global_position))

	assert(minimum_distance >= 15.5, "NPC bodies overlapped while passing each other")
	assert(left_npc.global_position.x > 24.0, "Left NPC got stuck on the other NPC")
	assert(right_npc.global_position.x < -24.0, "Right NPC got stuck on the other NPC")

func _find_blocking_tile(tile_set: TileSet) -> Dictionary:
	for source_index in range(tile_set.get_source_count()):
		var source_id := tile_set.get_source_id(source_index)
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		for tile_index in range(source.get_tiles_count()):
			var atlas_coords := source.get_tile_id(tile_index)
			var tile_data := source.get_tile_data(atlas_coords, 0)
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				return {"source_id": source_id, "atlas_coords": atlas_coords}
	return {"source_id": -1, "atlas_coords": Vector2i(-1, -1)}
