extends Node

const LUMI_SCENE := preload("res://scenes/World/Lumi.tscn")

class DummyPlayer extends CharacterBody2D:
	var current_max_health: int = 1000
	var current_health: int = 1000
	var current_attack: int = 240
	var received_xp: int = 0

	func _ready() -> void:
		add_to_group("player")

	func get_team() -> StringName:
		return &"player"

	func is_alive() -> bool:
		return current_health > 0

	func heal(amount: int) -> void:
		current_health = mini(current_max_health, current_health + amount)

	func add_xp(amount: int) -> void:
		received_xp += amount


class DummyEnemy extends CharacterBody2D:
	var damage_received: int = 0
	var alive: bool = true

	func _ready() -> void:
		add_to_group("damageable_enemy")

	func get_team() -> StringName:
		return &"boss"

	func is_alive() -> bool:
		return alive

	func take_damage(payload: Dictionary) -> int:
		var amount := int(payload.get("base_damage", 0))
		damage_received += amount
		return amount


func _ready() -> void:
	var player := DummyPlayer.new()
	player.position = Vector2(40.0, 0.0)
	add_child(player)
	var enemy := DummyEnemy.new()
	enemy.position = Vector2(80.0, 0.0)
	add_child(enemy)
	var lumi := LUMI_SCENE.instantiate()
	add_child(lumi)
	await get_tree().process_frame

	var sprite := lumi.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var required_animations := [
		&"idle_front", &"walk_front", &"walk_back", &"walk_side",
		&"attack_front", &"attack_back", &"attack_side", &"cast_golden_light",
	]
	for animation_name in required_animations:
		if not sprite.sprite_frames.has_animation(animation_name):
			_fail("Missing Lumi animation: %s" % animation_name)
			return
	if not is_equal_approx(sprite.scale.x, 0.86):
		_fail("Lumi is not rendered at the player-sized scale")
		return

	lumi.call("set_player", player)
	lumi.call("set_combat_target", enemy)
	lumi.call("set_bound", true)
	if not bool(lumi.call("is_bound")):
		_fail("Lumi did not enter the bound state")
		return
	lumi.call("release_from_fog")
	if bool(lumi.call("is_bound")):
		_fail("Lumi remained bound after release")
		return

	lumi.set_physics_process(false)
	lumi.call("_cast_light_thread", enemy)
	await get_tree().create_timer(0.55).timeout
	if enemy.damage_received <= 0:
		_fail("Lichtfaden dealt no damage")
		return

	var damage_before_echo := enemy.damage_received
	lumi.call("_cast_lumis_echo", enemy)
	await get_tree().create_timer(0.75).timeout
	if enemy.damage_received <= damage_before_echo:
		_fail("Lumis Echo dealt no damage")
		return

	player.current_health = 400
	lumi.call("_cast_golden_light")
	await get_tree().create_timer(0.8).timeout
	if player.current_health <= 400:
		_fail("Goldenes Licht did not heal the player")
		return

	print("LUMI_SMOKE_TEST_PASS")
	get_tree().quit(0)


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
