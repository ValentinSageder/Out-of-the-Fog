extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")
const PROGRESSION := preload("res://scripts/fishing_progression.gd")

func _ready() -> void:
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var ground := world.get_node("ground") as TileMapLayer
	var player := world.get_node("ysort/player") as Node2D
	player.set("_disable_save_for_tests", true)
	player.set("fishing_level", 1)
	player.set("fishing_xp", 0)
	assert(bool(player.call("record_fishing_enemy", PROGRESSION.SEA_CREATURES[0])), "Sea creature did not grant Fishing XP")
	assert(int(player.get("fishing_xp")) == 45 and int(player.get("fishing_level")) == 1, "First sea creature awarded wrong Fishing XP")
	assert(bool(player.call("record_fishing_enemy", PROGRESSION.SEA_CREATURES[0])), "Second sea creature was not recorded")
	assert(int(player.get("fishing_level")) == 2 and int(player.get("fishing_xp")) == 30, "Fishing XP did not level up with rollover")
	var spawner := world.get_node("ysort/GrassSlimeSpawner") as Node2D
	var travel := world.get_node("BoatTravel") as Node2D
	assert(spawner != null and travel != null)

	var grass_cell := Vector2i(100000, 100000)
	for cell in ground.get_used_cells():
		if bool(spawner.call("_is_grass_cell", cell)) and bool(spawner.call("_is_grass_cell", cell + Vector2i(12, 0))):
			grass_cell = cell
			break
	assert(grass_cell.x != 100000, "World has no usable grass.png area for slime spawning")
	player.global_position = ground.to_global(ground.map_to_local(grass_cell))
	for _i in range(20):
		spawner.call("_spawn_one")
	var slimes: Array = spawner.get("_active_slimes")
	assert(not slimes.is_empty(), "Grass spawner did not create any slimes")
	assert(slimes.size() <= 4, "Grass spawner exceeded its sparse population cap")
	for slime in slimes:
		var slime_cell := ground.local_to_map(ground.to_local((slime as Node2D).global_position))
		assert(bool(spawner.call("_is_grass_cell", slime_cell)), "Slime appeared off grass.png")
	for i in range(slimes.size()):
		for j in range(i + 1, slimes.size()):
			assert((slimes[i] as Node2D).global_position.distance_to((slimes[j] as Node2D).global_position) >= 130.0, "Grass slimes spawned in a cluster")
	player.global_position += Vector2(2000.0, 0.0)
	spawner.call("_prune_active_slimes")
	assert((spawner.get("_active_slimes") as Array).is_empty(), "Distant grass slimes still occupy the population cap")
	player.global_position = ground.to_global(ground.map_to_local(grass_cell))

	travel.set("_cast_target", player.global_position + Vector2(74, 0))
	assert(bool(travel.call("_spawn_sea_creature", PROGRESSION.SEA_CREATURES[0])), "Fishing did not summon its sea creature")
	var fished_enemy: Node2D
	for enemy in get_tree().get_nodes_in_group("damageable_enemy"):
		if enemy.has_meta(&"fished_sea_creature"):
			fished_enemy = enemy as Node2D
			break
	assert(fished_enemy != null, "Fished sea creature is not an active enemy")
	fished_enemy.global_position = player.global_position + Vector2(20, 0)
	var health_before := int(fished_enemy.get("current_health"))
	assert(bool(travel.call("_try_attack_fished_enemy")), "Boat attack did not target the fished enemy")
	assert(int(fished_enemy.get("current_health")) < health_before, "Boat attack did not damage the fished enemy")
	print("FISHING_CREATURES_SMOKE_TEST_OK")
	get_tree().quit(0)
