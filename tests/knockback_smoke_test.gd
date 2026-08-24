extends Node2D

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CLIFF_TILEMAP_SCENE := preload("res://scenes/World/cliff.tscn")

func _ready() -> void:
	var cliff := CLIFF_TILEMAP_SCENE.instantiate() as TileMapLayer
	cliff.clear()
	var source_id := -1
	var atlas_coords := Vector2i(-1, -1)
	for source_index in range(cliff.tile_set.get_source_count()):
		var candidate_source_id := cliff.tile_set.get_source_id(source_index)
		var atlas_source := cliff.tile_set.get_source(candidate_source_id) as TileSetAtlasSource
		if atlas_source == null:
			continue
		for tile_index in range(atlas_source.get_tiles_count()):
			var candidate_coords := atlas_source.get_tile_id(tile_index)
			var tile_data := atlas_source.get_tile_data(candidate_coords, 0)
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				source_id = candidate_source_id
				atlas_coords = candidate_coords
				break
		if source_id >= 0:
			break
	assert(source_id >= 0, "No blocking cliff tile was found")
	cliff.set_cell(Vector2i.ZERO, source_id, atlas_coords)
	cliff.position = Vector2(22.0, 6.0) - cliff.map_to_local(Vector2i.ZERO)
	add_child(cliff)
	await get_tree().physics_frame

	var slime := ENEMY_SCENE.instantiate() as CharacterBody2D
	slime.global_position = Vector2.ZERO
	add_child(slime)
	var source := Node2D.new()
	source.global_position = Vector2(-20.0, 0.0)
	add_child(source)
	await get_tree().physics_frame

	slime.call("take_damage", {
		"source": source,
		"base_damage": 1,
		"crit_bonus": 1.0,
		"is_crit": false,
		"knockback": 120.0,
		"team_tag": &"player",
	})
	assert(slime.global_position.x < 14.0, "Knockback moved a slime through the cliff")
	print("KNOCKBACK_SMOKE_TEST_OK")
	get_tree().quit(0)
