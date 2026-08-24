extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _ready() -> void:
	var original_mode := global.player_design_mode
	var original_class := global.class_id
	global.player_design_mode = global.PLAYER_DESIGN_LORE
	global.class_id = "tank"

	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	player.call("_refresh_skill_derived_stats")
	var base_attack := int(player.get("current_attack"))
	var base_health := int(player.get("current_max_health"))
	var awakened := bool(player.call("activate_lore_awakening", "Smoke Boss", 2))
	assert(awakened, "Lore awakening did not activate in Lore design mode")
	assert(bool(player.call("is_lore_awakening_active")), "Lore awakening state was not retained")
	assert(int(player.get("current_attack")) >= int(round(float(base_attack) * 2.6)), "Lore awakening attack bonus is too small")
	assert(int(player.get("current_max_health")) >= int(round(float(base_health) * 1.8)), "Lore awakening health bonus is too small")
	assert(int(player.get("current_health")) == int(player.get("current_max_health")), "Lore awakening should fully heal the player")

	global.player_design_mode = global.PLAYER_DESIGN_CLASSIC
	player.call("clear_lore_awakening")
	assert(not bool(player.call("is_lore_awakening_active")), "Classic design must not retain a Lore awakening")
	global.player_design_mode = original_mode
	global.class_id = original_class
	player.queue_free()
	print("lore_awakening_smoke_test: PASS")
	get_tree().quit()
