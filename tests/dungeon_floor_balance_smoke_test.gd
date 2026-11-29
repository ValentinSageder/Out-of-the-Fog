extends Node

const PATH_SCRIPT := preload("res://scripts/world_transitions.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const RICH_SLIME_SCENE := preload("res://scenes/Enemies/rich_slime.tscn")
const ELECTRO_SLIME_SCENE := preload("res://scenes/Enemies/electro_slime.tscn")
const UNHOLY_RELIC_SCENE := preload("res://scenes/Enemies/unholy_relic.tscn")

func _ready() -> void:
	var dungeon_path := PATH_SCRIPT.new()
	var floor_one_scene := dungeon_path.call("_pick_dungeon_floor_enemy_scene_for_floor", 1) as PackedScene
	var floor_two_scene := dungeon_path.call("_pick_dungeon_floor_enemy_scene_for_floor", 2) as PackedScene
	var floor_three_scene := dungeon_path.call("_pick_dungeon_floor_enemy_scene_for_floor", 3) as PackedScene
	var floor_four_scene := dungeon_path.call("_pick_dungeon_floor_enemy_scene_for_floor", 4) as PackedScene
	assert(floor_one_scene != null and floor_one_scene.resource_path == "res://scenes/enemy.tscn", "F1 must use starter slimes")
	assert(floor_two_scene != null and floor_two_scene.resource_path == "res://scenes/enemy.tscn", "F2 must keep the early-game enemy curve")
	assert(floor_three_scene != null and floor_three_scene.resource_path == "res://scenes/enemy.tscn", "F3 must remain normal slimes")
	assert(floor_four_scene != null and floor_four_scene.resource_path == ELECTRO_SLIME_SCENE.resource_path, "F4 must introduce the first Electro Slime")
	assert(int(dungeon_path.call("_get_dungeon_unholy_relic_count_for_floor", 20, 0.0)) == 0, "Unholy Relic must not appear before F21")
	assert(int(dungeon_path.call("_get_dungeon_unholy_relic_count_for_floor", 21, 0.0)) == 1, "Unholy Relic must start at F21")
	assert(int(dungeon_path.call("_get_dungeon_unholy_relic_count_for_floor", 29, 0.0)) == 1, "Only one Unholy Relic may appear before F30")
	assert(int(dungeon_path.call("_get_dungeon_unholy_relic_count_for_floor", 30, 0.0)) == 2, "F30 must sometimes spawn two Unholy Relics")
	assert(int(dungeon_path.call("_get_dungeon_unholy_relic_count_for_floor", 30, 0.9)) == 1, "F30 must not always spawn two Unholy Relics")
	assert(UNHOLY_RELIC_SCENE.can_instantiate(), "Unholy Relic scene is unavailable")
	assert(int(dungeon_path.call("_get_dungeon_floor_enemy_quota_for_floor", 20)) > 2, "F20 boss floor quota unexpectedly changed")
	assert(int(dungeon_path.call("_get_dungeon_floor_enemy_quota_for_floor", 21)) == 1, "F21 must contain only the Ancient Relic")
	assert(int(dungeon_path.call("_get_dungeon_floor_enemy_quota_for_floor", 22)) == 4, "F22 should gradually resume normal waves")
	assert(int(dungeon_path.call("_get_dungeon_floor_enemy_quota_for_floor", 50)) <= 14, "Late Relic floors should not crowd out the miniboss")
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 4)), 1.0), "Enemy stats scale before F5")
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 50)), 1.276), "F50 enemy stat scaling is not the normal-player curve")
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_xp_multiplier", 50)), 1.23), "F50 enemy XP scaling is not the reduced curve")
	assert(int(dungeon_path.call("_get_dungeon_enemy_level_bonus", 50)) == 4, "Enemy levels should only rise after each ten higher-floor steps")
	assert(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 100)) < 2.0, "F100 enemy base stats have grown too quickly")
	assert(float(dungeon_path.call("_get_dungeon_enemy_xp_multiplier", 100)) < 1.5, "F100 enemy XP has grown too quickly")
	dungeon_path.free()

	var ancient_relic := UNHOLY_RELIC_SCENE.instantiate() as CharacterBody2D
	add_child(ancient_relic)
	await get_tree().process_frame
	assert(ancient_relic.base_max_health == 25000, "Ancient Relic must have its greatly increased base health")
	assert(ancient_relic.current_max_health >= 25000, "Ancient Relic did not apply its increased health")
	ancient_relic.queue_free()

	var rich_slime := RICH_SLIME_SCENE.instantiate() as CharacterBody2D
	add_child(rich_slime)
	await get_tree().process_frame
	var rich_frames := rich_slime.get_node("AnimatedSprite2D").sprite_frames as SpriteFrames
	assert(bool(rich_slime.get_meta("rich_slime", false)), "Rich Slime is not marked as a rich slime")
	assert(rich_frames != null and rich_frames.has_animation(&"attack") and rich_frames.has_animation(&"death"), "Rich Slime is missing combat animations")
	assert(int(rich_slime.call("_get_rich_coin_reward")) >= 120, "Rich Slime does not provide a coin reward")
	rich_slime.queue_free()

	var electro_slime := ELECTRO_SLIME_SCENE.instantiate() as CharacterBody2D
	add_child(electro_slime)
	await get_tree().process_frame
	assert(bool(electro_slime.get_meta("electro_slime", false)), "Electro Slime is not marked for dungeon logic")
	assert(bool(electro_slime.get("enforce_safe_sector_hits")), "Electro Slime shell must require green-sector hits")
	assert(not bool(electro_slime.call("is_fight_ring_broken")), "Electro Slime shell must begin intact")
	electro_slime.queue_free()

	var player := PLAYER_SCRIPT.new()
	add_child(player)
	await get_tree().process_frame
	assert(player.current_attack >= 12, "Starter damage must pierce basic slime defense")
	player.dungeon_enemy_capacity_level = 0
	assert(int(player.call("get_dungeon_enemy_capacity")) == 3, "Dungeon capacity must begin at three simultaneous enemies")
	player.dungeon_enemy_capacity_level = 2
	assert(int(player.call("get_dungeon_enemy_capacity")) == 5, "Dungeon capacity upgrade does not raise the simultaneous-enemy cap")
	var first_floor_bonus_id := String(player.call("_get_dungeon_floor_reward_accessory_id", 1))
	assert(not first_floor_bonus_id.begins_with("wither_"), "A normal floor bonus must use an accessory")
	var first_floor_reward: Dictionary = player.call("_roll_dungeon_floor_clear_reward", 1)
	if int(first_floor_reward.get("amount", 0)) > 0:
		assert(String(first_floor_reward.get("subtitle", "")).contains("DUNGEON ACCESSORY"), "Normal floor reward is not marked as an accessory")
	else:
		assert(String(first_floor_reward.get("text", "")) == "NO BONUS DROP", "A missed floor reward is not marked as a no-bonus result")
	for item_index in range(player.inventory_items.size() - 1, -1, -1):
		if String(player.inventory_items[item_index].get("id", "")).begins_with("wither_"):
			player.inventory_items.remove_at(item_index)
	var obtained_unholies: Array[String] = []
	for floor_value in [20, 40, 60, 80]:
		var reward_id := String(player.call("_get_dungeon_floor_reward_accessory_id", floor_value))
		assert(reward_id.begins_with("wither_"), "Every 20th floor must grant an unclaimed Unholy item")
		assert(not obtained_unholies.has(reward_id), "An Unholy item was granted twice before the set was complete")
		obtained_unholies.append(reward_id)
		player.inventory_items.append({"id": reward_id, "count": 1})
	var post_unholy_reward: Dictionary = player.call("_roll_dungeon_floor_clear_reward", 100)
	assert(not String(post_unholy_reward.get("item_id", "")).begins_with("wither_"), "Unholy rewards must stop once all Unholy items are owned")
	player.queue_free()

	print("DUNGEON_FLOOR_BALANCE_SMOKE_TEST_OK")
	get_tree().quit(0)
