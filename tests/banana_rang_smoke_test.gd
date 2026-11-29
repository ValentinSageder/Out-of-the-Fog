extends SceneTree

const BANANA_RANG_SCRIPT := preload("res://scripts/banana_rang.gd")
const BANANA_RANG_SCENE := preload("res://scenes/banana_rang.tscn")

class PlayerSource extends Node2D:
	func get_team() -> StringName:
		return &"player"

class HitTarget extends CharacterBody2D:
	var hits: Array[int] = []

	func get_team() -> StringName:
		return &"enemy"

	func take_damage(payload: Dictionary) -> int:
		var amount := int(payload.get("base_damage", 0))
		hits.append(amount)
		return amount

var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var rang := BANANA_RANG_SCRIPT.new()
	root.add_child(rang)
	await process_frame
	var sprite := rang.get_node("BananaRangSprite") as AnimatedSprite2D
	_check(sprite.sprite_frames.get_frame_count(&"spin") == 4, "Banana Rang must use all four supplied frames")
	_check(rang.get_return_damage() == rang.outbound_damage * 2, "Return damage must be exactly double")
	_check(rang.get_spin_speed_radians_per_second() >= TAU * 6.0, "Banana Rang must spin quickly")
	rang.outbound_speed = 1000.0
	rang.return_speed = 100.0
	rang.outbound_distance = 20.0
	rang.endpoint_hold_duration = 0.30
	rang.endpoint_damage_interval = 0.05
	rang.launch(null, Vector2.RIGHT, 17)
	_check(rang.get_current_damage() == 17, "Outbound damage must use the configured base damage")
	for _physics_step in range(3):
		await physics_frame
	_check(rang.is_holding_at_endpoint(), "Banana Rang must hold at the endpoint")
	_check(is_equal_approx(rang.global_position.x, 20.0), "Banana Rang overshot its endpoint")
	_check(rang.get_current_damage() == 17, "Endpoint DPS must use outbound damage")
	for _physics_step in range(19):
		await physics_frame
	_check(rang.is_returning(), "Banana Rang must switch to the return pass")
	_check(rang.get_current_damage() == 34, "Return pass must deal double outbound damage")
	_check(sprite.is_playing(), "Banana Rang sprite must keep animating")
	var source := PlayerSource.new()
	root.add_child(source)
	var target := HitTarget.new()
	target.collision_layer = 2
	target.collision_mask = 0
	var target_shape := CollisionShape2D.new()
	var target_circle := CircleShape2D.new()
	target_circle.radius = 12.0
	target_shape.shape = target_circle
	target.add_child(target_shape)
	root.add_child(target)
	target.global_position = Vector2(80.0, 0.0)
	var collision_rang := BANANA_RANG_SCENE.instantiate() as BananaRang
	root.add_child(collision_rang)
	collision_rang.outbound_distance = 80.0
	collision_rang.outbound_speed = 480.0
	collision_rang.return_speed = 480.0
	collision_rang.endpoint_hold_duration = 0.2
	collision_rang.endpoint_damage_interval = 0.05
	collision_rang.launch(source, Vector2.RIGHT, 17)
	for _physics_step in range(70):
		await physics_frame
	_check(target.hits.count(17) >= 2, "Banana Rang missed outbound or endpoint DPS hits")
	_check(target.hits.count(34) >= 1, "Banana Rang missed its double-damage return hit")
	if failures == 0:
		print("BANANA_RANG_SMOKE_TEST_OK: ultra-rare weapon, endpoint DPS, return damage x2 and fast spin")
	quit(1 if failures else 0)
