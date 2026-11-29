extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")
const PICKUP_SCRIPT := preload("res://scripts/mushroom_pickup.gd")
const ITEM_ID := "mushroom_erdpilz"
const GRASS_TEXTURE_PATH := "res://art/mystic_woods_free_2/sprites/tilesets/grass.png"

func _ready() -> void:
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var player := world.get_node("ysort/player") as CharacterBody2D
	player.set("_disable_save_for_tests", true)
	var count_before := int(player.call("_get_inventory_item_count", ITEM_ID))
	var pickup := PICKUP_SCRIPT.new() as Area2D
	pickup.call("configure", ITEM_ID)
	world.add_child(pickup)
	pickup.global_position = player.global_position + Vector2(12.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var field := world.get_node("ysort/MushroomField")
	var ground := world.get_node("ground") as TileMapLayer
	var water := world.get_node("water") as TileMapLayer
	var grass_cell := Vector2i.ZERO
	var has_grass := false
	var plains_cells := 0
	for cell in ground.get_used_cells():
		var source := ground.tile_set.get_source(ground.get_cell_source_id(cell)) as TileSetAtlasSource
		if source == null or source.texture == null:
			continue
		if String(source.texture.resource_path).ends_with("/plains.png"):
			plains_cells += 1
			assert(not bool(field.call("_is_grassy_cell", cell)), "Plains tile can grow a mushroom")
		elif String(source.texture.resource_path) == GRASS_TEXTURE_PATH and bool(field.call("_is_grassy_cell", cell)):
			grass_cell = cell
			has_grass = true
	assert(plains_cells > 0 and has_grass, "Test map needs both plains and eligible grass")
	var spawned := field.get_children()
	assert(not spawned.is_empty(), "No mushrooms spawned on grass")
	for mushroom in spawned:
		var cell := ground.local_to_map(ground.to_local(mushroom.global_position))
		assert(bool(field.call("_is_grassy_cell", cell)), "A mushroom spawned outside grass.png")
	water.set_cell(grass_cell, 0, Vector2i(2, 1))
	assert(not bool(field.call("_is_grassy_cell", grass_cell)), "Water overlay did not block mushroom growth")
	water.erase_cell(grass_cell)
	assert(int(player.call("_get_inventory_item_count", ITEM_ID)) == count_before, "Touching a mushroom collected it without cutting")
	assert(pickup.get("_touching_player") == player, "Touching the mushroom was not detected")
	assert(not bool(pickup.call("try_cut", null)), "A mushroom can be cut without a player")
	player.call("_start_primary_attack", true)
	assert(int(player.call("_get_inventory_item_count", ITEM_ID)) == count_before + 1, "A touching sword attack did not collect the mushroom")
	assert(bool(pickup.get("_collected")), "Mushroom did not enter its cut animation")
	var high_effect := get_tree().root.get_node_or_null("MushroomHighEffect") as CanvasLayer
	assert(high_effect != null, "Cutting a mushroom did not start the high effect immediately")
	var high_overlay := high_effect.get_node("MushroomHighOverlay") as ColorRect
	assert(high_overlay.size.x > 0.0 and float((high_overlay.material as ShaderMaterial).get_shader_parameter("intensity")) > 0.9, "Mushroom high effect is not visible at cut time")
	await get_tree().create_timer(0.5).timeout
	assert(not is_instance_valid(pickup), "Cut mushroom remained in the world")
	print("MUSHROOM_CUT_SMOKE_TEST_OK")
	get_tree().quit(0)
