extends Node

const PLAYER_SCRIPT := preload("res://scripts/player.gd")

func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	var reward: Dictionary = player.call("_build_mystery_loot_reward", 4)
	_require(int(reward.get("outcome", -1)) == 4, "Starter gift must use the Ultra outcome")
	var cards: Array[int] = player.call("_get_floor_reward_card_symbols", 2, 4)
	_require(cards.size() == 5, "Starter Ultra must reveal five cards")
	_require(cards[0] == 2 and cards[1] == 2 and cards[2] == 2 and cards[3] == 2 and cards[4] == -1, "Starter Ultra must show four matches and the Golden Joker wildcard")
	player.free()
	print("Starter Ultra roll smoke test passed")
	get_tree().quit()

func _require(condition: bool, message: String) -> void:
	if condition:
		return
	push_error(message)
	get_tree().quit(1)
