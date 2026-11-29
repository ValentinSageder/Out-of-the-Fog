extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const TEST_PLAYER_SCRIPT := preload("res://tests/banana_rang_test_player.gd")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	player.set_script(TEST_PLAYER_SCRIPT)
	add_child(player)
	await get_tree().process_frame
	player.inventory_items.clear()
	player.inventory_items.append({"id": "banana_rang", "count": 3})
	player.equipped_items["weapon"] = "banana_rang"
	for count in range(1, 4):
		player._start_primary_attack(true)
		assert(player._active_banana_rangs.size() == count, "Each owned Banana Rang should allow one more throw")
		assert(not player.attack_in_progress, "Throwing a Banana Rang also started a sword swing")
		player._attack_cooldown.stop()
	player._start_primary_attack(true)
	assert(player._active_banana_rangs.size() == 3, "A fourth Rang was thrown without owning it")
	assert(player.attack_in_progress, "Attack did not fall back to sword while Rang was flying")
	var first_rang := player._active_banana_rangs[0] as BananaRang
	first_rang.returned.emit()
	first_rang.queue_free()
	player._attack_window_timer.stop()
	player._attack_cooldown.stop()
	player.attack_in_progress = false
	player._start_primary_attack(true)
	assert(player._active_banana_rangs.size() == 3, "Rang was not thrown again after returning")
	player._clear_active_banana_rangs()
	player.queue_free()
	await get_tree().process_frame
	print("BANANA_RANG_PLAYER_SMOKE_TEST_OK")
	get_tree().quit(0)
