extends Node

const PATH_SCRIPT := preload("res://scripts/path_1.gd")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")

func _ready() -> void:
	var dungeon_path := PATH_SCRIPT.new()
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 4)), 1.0), "Enemy stats scale before F5")
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 50)), 1.46), "F50 enemy stat scaling is not the gentle linear curve")
	assert(is_equal_approx(float(dungeon_path.call("_get_dungeon_enemy_xp_multiplier", 50)), 1.23), "F50 enemy XP scaling is not the reduced curve")
	assert(int(dungeon_path.call("_get_dungeon_enemy_level_bonus", 50)) == 4, "Enemy levels should only rise after each ten higher-floor steps")
	assert(float(dungeon_path.call("_get_dungeon_enemy_stat_multiplier", 100)) < 2.0, "F100 enemy base stats have grown too quickly")
	assert(float(dungeon_path.call("_get_dungeon_enemy_xp_multiplier", 100)) < 1.5, "F100 enemy XP has grown too quickly")
	dungeon_path.free()

	var player := PLAYER_SCRIPT.new()
	var f50_previews: Array = player.call("_get_floor_reward_preview_rewards", 50)
	assert(f50_previews.size() == 3, "Unholy drops should enter the reel after F50")
	var f51_previews: Array = player.call("_get_floor_reward_preview_rewards", 51)
	var shown_unholy_ids: Array[String] = []
	for preview_variant in f51_previews:
		var preview := preview_variant as Dictionary
		var item := preview.get("item", {}) as Dictionary
		var item_id := String(item.get("id", ""))
		if item_id.begins_with("wither_"):
			shown_unholy_ids.append(item_id)
	assert(shown_unholy_ids.size() == 4, "Every unowned Unholy RNG drop must appear in every post-F50 reel")
	player.free()

	print("DUNGEON_FLOOR_BALANCE_SMOKE_TEST_OK")
	get_tree().quit(0)
