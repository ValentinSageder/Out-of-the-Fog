extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WORLD_TRANSITIONS_SCRIPT := preload("res://scripts/world_transitions.gd")

class RewardPlayer:
	extends Node2D
	var reward_count := 0

	func grant_prime_taro_phoenix_whip() -> bool:
		reward_count += 1
		return false


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	var transitions := WORLD_TRANSITIONS_SCRIPT.new()
	var reward_player := RewardPlayer.new()
	var prime_taro := Node2D.new()
	var regular_enemy := Node2D.new()
	transitions.set("_player", reward_player)
	transitions.set("_dungeon_ember_warden", prime_taro)
	transitions.call("_grant_prime_taro_reward", regular_enemy, reward_player)
	assert(reward_player.reward_count == 0, "A regular enemy granted the Phoenix Whip")
	transitions.call("_grant_prime_taro_reward", prime_taro, reward_player)
	assert(reward_player.reward_count == 1, "Defeating Prime Taro did not grant the Phoenix Whip")
	if int(player.call("_get_inventory_item_count", "phoenix_whip")) <= 0:
		player.inventory_items.append({"id": "phoenix_whip", "count": 1})
	player.set("equipped_items", {"weapon": "phoenix_whip"})
	assert(bool(player.call("_try_fire_phoenix_whip_volley", 10.0)), "Phoenix Whip did not fire when ready")
	var missiles := player.get("_phoenix_whip_missiles") as Array
	assert(missiles.size() == 5, "Phoenix Whip must fire exactly five missiles")
	player.call("_clear_phoenix_whip_missiles")
	assert(not bool(player.call("_try_fire_phoenix_whip_volley", 14.99)), "Phoenix Whip fired before its five-second cooldown ended")
	assert((player.get("_phoenix_whip_missiles") as Array).is_empty(), "Phoenix Whip created missiles during its cooldown")
	assert(bool(player.call("_try_fire_phoenix_whip_volley", 15.0)), "Phoenix Whip was not ready after five seconds")
	assert((player.get("_phoenix_whip_missiles") as Array).size() == 5, "Phoenix Whip cooldown volley must contain five missiles")
	var turned := player.call("_get_phoenix_whip_correction", Vector2.RIGHT, Vector2.ZERO, Vector2.UP) as Vector2
	assert(is_equal_approx(absf(Vector2.RIGHT.angle_to(turned)), PI / 4.0), "Phoenix Whip correction exceeded or missed 45 degrees")
	var frames := player.call("_get_phoenix_whip_frames") as SpriteFrames
	assert(frames.get_frame_count(&"fly") == 24, "Phoenix Whip did not import all 24 Aseprite frames")
	var attack_frames := player.call("_get_phoenix_whip_attack_frames") as SpriteFrames
	assert(attack_frames.get_frame_count(&"attack") == 5, "Phoenix Whip did not import all five whip animation frames")
	player.call("_clear_phoenix_whip_missiles")
	regular_enemy.free()
	prime_taro.free()
	reward_player.free()
	transitions.free()
	player.queue_free()
	await get_tree().process_frame
	print("PHOENIX_WHIP_SMOKE_TEST_OK")
	get_tree().quit(0)
