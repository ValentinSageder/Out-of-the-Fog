extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

class DummyEnemy:
	extends Node2D
	var current_max_health := 10000
	var last_payload: Dictionary = {}

	func get_team() -> StringName:
		return &"enemy"

	func is_alive() -> bool:
		return true

	func take_damage(payload: Dictionary) -> int:
		last_payload = payload
		return int(payload.get("base_damage", 0))

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	var enemy := DummyEnemy.new()
	add_child(enemy)
	enemy.add_to_group("damageable_enemy")
	await get_tree().process_frame

	player.current_attack = 250
	var normal_hit: Dictionary = player.make_damage_payload(enemy, player.ATTACK_BONUS_DAMAGE, 0.0)
	player.call("_deal_wither_explosion_damage_in_area", enemy.global_position, Vector2(16, 16))
	assert(int(enemy.last_payload.get("base_damage", 0)) == int(normal_hit["base_damage"]), "Dash explosion damage must equal a normal player hit")
	assert(not bool(enemy.last_payload.get("allow_ferocity", true)), "One dash explosion must not add ferocity hits")
	enemy.last_payload.clear()
	player.equipped_items["wither_explosion_rune_slot"] = "wither_explosion_rune"
	player.call("_trigger_wither_dash_visuals", true)
	assert(int(enemy.last_payload.get("base_damage", 0)) == int(normal_hit["base_damage"]), "Visible normal-dash explosion must also deal one normal hit")

	enemy.last_payload.clear()
	player.call("_deal_wither_explosion_damage_in_radius", enemy.global_position, 16.0)
	var expected_attack_explosion := maxi(1, int(round(float(enemy.current_max_health) * player.WITHER_EXPLOSION_DAMAGE_RATIO * float(player.call("_get_unholy_upgrade_multiplier", "wither_explosion_rune")))))
	assert(int(enemy.last_payload.get("base_damage", 0)) == expected_attack_explosion, "Attack-triggered rune explosion damage changed")

	print("WITHER_DASH_EXPLOSION_DAMAGE_TEST_OK")
	get_tree().quit(0)
