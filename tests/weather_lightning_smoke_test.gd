extends Node2D

const COMBATANT_SCRIPT := preload("res://scripts/combatant.gd")
const LIGHTNING_SCRIPT := preload("res://scripts/weather_lightning_strike.gd")
const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

func _ready() -> void:
	var player_target := _create_target(Vector2.ZERO, true)
	await get_tree().physics_frame
	assert(player_target.current_max_health == 1000, "Lightning test player health setup failed")

	var player_strike := LIGHTNING_SCRIPT.new() as Node2D
	player_strike.call("configure", 38.0, 0.06, 0.22, 48.0, 0.5)
	add_child(player_strike)
	player_strike.global_position = player_target.global_position
	assert(int(player_strike.call("calculate_damage_for_target", player_target, 0.0)) == 300, "Player lightning damage is not exactly 30% max health")
	await player_strike.struck
	assert(player_target.current_health == 700, "Gameplay lightning did not remove exactly 30%% player max health; remaining=%d" % player_target.current_health)
	assert(player_target.has_meta("weather_lightning_paralyzed"), "Lightning did not paralyze the player")
	assert(not player_target.is_physics_processing(), "Paralyzed player can still process movement")
	assert(player_target.global_position.distance_to(Vector2.ZERO) > 20.0, "Lightning did not knock the player back")
	await get_tree().create_timer(0.28).timeout
	assert(player_target.is_physics_processing(), "Player paralysis did not end")
	player_target.queue_free()
	await get_tree().physics_frame

	var enemy_target := _create_target(Vector2.ZERO, false)
	await get_tree().physics_frame
	enemy_target.team_tag = &"enemy"
	var enemy_strike := LIGHTNING_SCRIPT.new() as Node2D
	enemy_strike.call("configure", 38.0, 0.06, 0.22, 48.0, 0.25)
	add_child(enemy_strike)
	enemy_strike.global_position = enemy_target.global_position
	assert(int(enemy_strike.call("calculate_damage_for_target", enemy_target, 0.74)) == 1000, "Enemy roll below 75% is not lethal")
	assert(int(enemy_strike.call("calculate_damage_for_target", enemy_target, 0.75)) == 450, "Enemy roll at 75% did not enter the survival branch")
	await enemy_strike.struck
	assert(enemy_target.current_health == 0, "Enemy did not receive the forced one-hit lightning strike")

	print("WEATHER_LIGHTNING_SMOKE_TEST_OK")
	get_tree().quit(0)

func _create_target(world_position: Vector2, is_player: bool) -> CharacterBody2D:
	var target := COMBATANT_SCRIPT.new() as CharacterBody2D
	target.base_max_health = 1000
	target.base_attack = 1
	target.base_defense = 999
	target.team_tag = &"player" if is_player else &"neutral"
	target.collision_layer = PHYSICS_LAYERS.PLAYER if is_player else PHYSICS_LAYERS.ACTORS
	target.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	collision.shape = circle
	target.add_child(collision)
	if is_player:
		target.add_to_group("player")
	else:
		target.add_to_group("damageable_enemy")
	add_child(target)
	target.global_position = world_position
	target.current_health = target.current_max_health
	target.set_physics_process(true)
	return target
