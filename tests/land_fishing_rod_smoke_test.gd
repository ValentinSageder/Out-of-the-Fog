extends Node2D

const ROD_SCRIPT := preload("res://scripts/land_fishing_rod.gd")

class MockPlayer extends CharacterBody2D:
	var current_dir := "right"
	func is_in_boat() -> bool:
		return false

class MockEnemy extends Node2D:
	var pulled := false
	func apply_external_pull(source: Node, _strength: float) -> void:
		pulled = true
		global_position += (source.global_position - global_position).normalized() * 40.0

func _ready() -> void:
	var player := MockPlayer.new()
	add_child(player)
	var rod := ROD_SCRIPT.new() as Node2D
	add_child(rod)
	rod.call("configure", player)
	var mushroom := Area2D.new()
	mushroom.add_to_group("cuttable_mushrooms")
	add_child(mushroom)
	mushroom.global_position = Vector2(50, -20)
	rod.call("cast_line")
	await get_tree().create_timer(0.35).timeout
	assert(rod.get("_bobber") is FishingBobber, "Land cast did not spawn the bobber")
	assert(rod.get("_hooked") == mushroom, "The cast did not hook the mushroom")
	var before := mushroom.global_position
	rod.call("cast_line")
	await get_tree().create_timer(0.5).timeout
	assert(mushroom.global_position.distance_to(before) > 20.0, "Reeling did not toss the mushroom")
	assert(rod.get("_bobber") == null, "The line did not retract")
	mushroom.queue_free()
	await get_tree().process_frame
	var enemy := MockEnemy.new()
	enemy.add_to_group("damageable_enemy")
	add_child(enemy)
	enemy.global_position = Vector2(50, -20)
	rod.call("cast_line")
	await get_tree().create_timer(0.35).timeout
	assert(rod.get("_hooked") == enemy, "The cast did not hook the enemy")
	rod.call("cast_line")
	await get_tree().create_timer(0.3).timeout
	assert(enemy.pulled and enemy.global_position.x < 50.0, "Reeling did not pull the enemy")
	print("LAND_FISHING_ROD_SMOKE_TEST_OK")
	get_tree().quit(0)
