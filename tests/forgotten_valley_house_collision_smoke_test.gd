extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")

func _ready() -> void:
	var world := WORLD_SCENE.instantiate()
	var actor_layer := world.get_node_or_null("ysort") as Node2D
	assert(actor_layer != null and actor_layer.y_sort_enabled, "World actor layer does not Y-sort the house and player")
	var house := world.get_node_or_null("ysort/ForgottenValleyHouse") as Node2D
	assert(house != null, "Forgotten Valley house is missing")
	var chimney_smoke := house.get_node_or_null("ChimneySmoke") as CPUParticles2D
	assert(chimney_smoke != null and chimney_smoke.emitting, "House chimney has no rising smoke")
	assert(chimney_smoke.direction.y < 0.0 and chimney_smoke.gravity.y < 0.0, "Chimney smoke does not rise")
	var front_area := house.get_node_or_null("PlayerFrontArea") as Area2D
	var front_shape := house.get_node_or_null("PlayerFrontArea/Part where the player is infront of the house") as CollisionShape2D
	assert(front_area != null and front_area.collision_mask == 4, "Player-front shape is not a player-detection area")
	assert(front_shape != null and front_shape.shape is RectangleShape2D, "Player-front rectangle is missing")
	var front_rectangle := front_shape.shape as RectangleShape2D
	assert(front_rectangle.size == Vector2(96.0, 32.5), "Player-front rectangle changed size")
	var inside_front_area_z := int(house.call("_get_house_z_for_player_position", front_shape.global_position))
	var outside_front_area_z := int(house.call("_get_house_z_for_player_position", front_shape.global_position + Vector2(front_rectangle.size.x, 0.0)))
	assert(inside_front_area_z < 0, "Player inside the marked rectangle would not render in front of the house")
	assert(outside_front_area_z > 0, "Player outside the marked rectangle would not render behind the house")
	var source_body := world.get_node_or_null("ysort/ForgottenValleyHouse/HouseCollision") as StaticBody2D
	assert(source_body != null, "Forgotten Valley house collision is not backed by a StaticBody2D")
	assert(source_body.collision_layer == 1, "Forgotten Valley house is not on the world collision layer")
	assert(source_body.collision_mask == 6, "Forgotten Valley house does not collide with moving actors")
	var source_polygon := source_body.get_node_or_null("Collision") as CollisionPolygon2D
	assert(source_polygon != null and not source_polygon.disabled, "Forgotten Valley house collision polygon is missing or disabled")
	assert(source_polygon.polygon.size() >= 3, "Forgotten Valley house collision polygon is empty")

	var house_body := source_body.duplicate() as StaticBody2D
	world.free()
	assert(house_body != null, "Forgotten Valley house collision could not be duplicated for the physics check")
	house_body.position = Vector2.ZERO
	add_child(house_body)

	var probe := CharacterBody2D.new()
	probe.collision_layer = 4
	probe.collision_mask = 1
	probe.position = Vector2(75.0, -60.0)
	var probe_shape := CollisionShape2D.new()
	var probe_circle := CircleShape2D.new()
	probe_circle.radius = 4.0
	probe_shape.shape = probe_circle
	probe.add_child(probe_shape)
	add_child(probe)
	await get_tree().physics_frame

	var collision := probe.move_and_collide(Vector2(-150.0, 0.0), true)
	assert(collision != null, "Player-sized body can move through the marked house area")
	assert(collision.get_collider() == house_body, "Physics check collided with the wrong object")
	print("FORGOTTEN_VALLEY_HOUSE_COLLISION_SMOKE_TEST_OK")
	get_tree().quit(0)
