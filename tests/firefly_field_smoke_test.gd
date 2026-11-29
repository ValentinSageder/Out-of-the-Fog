extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")
const FIELD_SCRIPT := preload("res://scripts/firefly_field.gd")

func _ready() -> void:
	assert(FIELD_SCRIPT.SHEET.get_size() == Vector2(80, 16), "The five firefly frames were not imported")
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var player := world.get_node("ysort/player") as CharacterBody2D
	player.set("_disable_save_for_tests", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var field := world.get_node("FireflyField") as Node2D
	var fireflies: Array = field.get("_fireflies")
	assert(fireflies.size() >= 10 and fireflies.size() <= 64, "Fireflies were not spread across the map")
	var nearby := 0
	var moved := 0
	var ground := world.get_node("ground") as TileMapLayer
	var water := world.get_node("water") as TileMapLayer
	var better_water := world.get_node("water_better") as TileMapLayer
	for firefly in fireflies:
		var anchor: Vector2 = firefly["anchor"]
		var cell := ground.local_to_map(ground.to_local(anchor))
		assert(bool(field.call("_is_land_cell", cell)), "Firefly spawned off walkable land")
		assert(water.get_cell_source_id(cell) < 0 and better_water.get_cell_source_id(cell) < 0, "Firefly spawned over water")
		if anchor.distance_to(player.global_position) <= 300.0:
			nearby += 1
		if (field.call("_firefly_position", firefly, 0.0) as Vector2).distance_to(field.call("_firefly_position", firefly, 1.0)) > 0.5:
			moved += 1
	assert(nearby >= 5, "The starting area has no visible fireflies")
	assert(moved == fireflies.size(), "Some fireflies do not fly")
	print("FIREFLY_FIELD_SMOKE_TEST_OK")
	get_tree().quit(0)
