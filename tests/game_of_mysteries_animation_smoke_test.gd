extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	# Fresh project copies may open their first-run tutorial before this test.
	get_tree().paused = false
	var started_at := Time.get_ticks_msec()
	player.call("_play_floor_reward_roll", {
		"floor": 1,
		"item_id": "bronze_charm",
		"amount": 3,
		"text": "Bronze Charm",
		"subtitle": "ULTRA RARE  •  FIFTH CARD  •  TRIPLE DROP",
		"color": Color.WHITE,
		"outcome": 4,
	})
	var continue_button := player.get("_floor_reward_continue_button") as Button
	assert(continue_button != null, "Reward screen needs a Continue button")
	while not continue_button.visible and Time.get_ticks_msec() - started_at < 16000:
		await get_tree().create_timer(0.10, true).timeout
	assert(continue_button.visible, "Golden Joker did not lead to an item screen")
	assert(Time.get_ticks_msec() - started_at >= 5500, "Golden Joker finale ended too quickly")
	var description := player.get("_floor_reward_description") as Label
	assert(description != null and description.text.contains("Equip to gain"), "Won item description is missing")
	var fanfare := player.get("_floor_reward_fanfare_player") as AudioStreamPlayer
	assert(fanfare != null and fanfare.playing, "Item screen fanfare did not start")
	var health_before := int(player.get("current_health"))
	assert(int(player.call("take_damage", {"base_damage": 9999, "bypass_invulnerability": true})) == 0, "Reward screen must block all damage")
	assert(int(player.get("current_health")) == health_before, "Reward screen changed player health")
	await get_tree().create_timer(1.5, true).timeout
	assert(continue_button.visible and get_tree().paused, "Item screen must remain open until acknowledged")
	_click_button(continue_button)
	await get_tree().create_timer(0.45, true).timeout
	assert(not bool(player.get("_floor_reward_roll_active")), "Game of Mysteries animation did not complete")
	assert(not get_tree().paused, "Game of Mysteries left the game paused")
	var safety_timer := player.get("_floor_reward_safety_timer") as Timer
	assert(safety_timer == null or safety_timer.is_stopped(), "Game of Mysteries safety timer did not stop")
	player.call("_play_floor_reward_roll", {
		"floor": 1,
		"item_id": "bronze_charm",
		"amount": 1,
		"text": "Bronze Charm",
		"subtitle": "THREE OF A KIND",
		"color": Color.WHITE,
		"outcome": 2,
	})
	var normal_started_at := Time.get_ticks_msec()
	while not continue_button.visible and Time.get_ticks_msec() - normal_started_at < 12000:
		await get_tree().create_timer(0.10, true).timeout
	assert(continue_button.visible, "Normal winning hand did not open an item screen")
	_click_button(continue_button)
	await get_tree().create_timer(0.45, true).timeout
	assert(not bool(player.get("_floor_reward_roll_active")) and not get_tree().paused, "Normal winning hand did not close cleanly")
	player.queue_free()
	print("GAME_OF_MYSTERIES_ANIMATION_SMOKE_TEST_OK")
	get_tree().quit()

func _click_button(button: Button) -> void:
	var click_position := button.get_global_rect().get_center()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = click_position
	press.pressed = true
	get_viewport().push_input(press, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = click_position
	release.pressed = false
	get_viewport().push_input(release, true)
