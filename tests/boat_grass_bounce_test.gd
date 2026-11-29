extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")

func _ready() -> void:
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var player := world.get_node("ysort/player") as CharacterBody2D
	player.set("_disable_save_for_tests", true)
	var water := world.get_node("water") as TileMapLayer
	var travel := world.get_node("BoatTravel")
	var anchor := Vector2i(14, 3)
	assert(water.get_cell_atlas_coords(anchor) == Vector2i(4, 0), "Expected the painted grass island in the World map")
	var center := water.to_global(water.map_to_local(anchor)) + Vector2(8.0, 8.0)
	player.global_position = center - Vector2(16.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(bool(player.call("is_in_boat")), "Boat did not activate on water near grass")
	var incoming := Vector2(95.0, 0.0)
	var bounced: Vector2 = travel.call("apply_water_grass_bounce", player.global_position, incoming, 1.0 / 60.0)
	assert(bounced.x < -100.0, "Grass island did not knock the boat away")
	travel.set("_last_grass_bounce_at", -1.0)
	player.velocity = incoming
	Input.action_press(&"move_right")
	player.call("_handle_boat_movement", 1.0 / 60.0)
	Input.action_release(&"move_right")
	assert(player.velocity.x < 0.0, "Player boat movement ignored the grass bounce")
	travel.set("_last_grass_bounce_at", -1.0)
	var clear_water: Vector2 = travel.call("apply_water_grass_bounce", center + Vector2(0.0, 40.0), incoming, 1.0 / 60.0)
	assert(clear_water == incoming, "Open water bounced the boat")
	var better_water := world.get_node("water_better") as TileMapLayer
	var better_anchor := Vector2i(43, 3)
	better_water.set_cell(better_anchor, 0, Vector2i(4, 0))
	better_water.set_cell(better_anchor + Vector2i.RIGHT, 0, Vector2i(5, 0))
	better_water.set_cell(better_anchor + Vector2i.DOWN, 0, Vector2i(4, 1))
	better_water.set_cell(better_anchor + Vector2i.ONE, 0, Vector2i(5, 1))
	var better_center := better_water.to_global(better_water.map_to_local(better_anchor)) + Vector2(8.0, 8.0)
	player.global_position = better_center - Vector2(16.0, 0.0)
	player.velocity = Vector2.ZERO
	travel.set("_last_grass_bounce_at", -1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(bool(player.call("is_in_boat")), "New Waterbetter tiles did not activate the boat")
	player.global_position = better_center - Vector2(16.0, 0.0)
	var better_bounce: Vector2 = travel.call("apply_water_grass_bounce", player.global_position, incoming, 1.0 / 60.0)
	assert(better_bounce.x < -100.0, "New Waterbetter grass island did not bounce")
	print("BOAT_GRASS_BOUNCE_TEST_OK")
	get_tree().quit(0)
