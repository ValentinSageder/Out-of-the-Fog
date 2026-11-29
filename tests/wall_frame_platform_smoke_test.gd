extends Node

const PLATFORM_SCENE := preload("res://scenes/World/wall_frame_platform.tscn")

func _ready() -> void:
	var platform := PLATFORM_SCENE.instantiate() as StaticBody2D
	assert(platform != null, "Wall frame platform must be a StaticBody2D")
	assert(platform.collision_layer == CollisionLayers.WORLD, "Wall frame platform must be on the world collision layer")
	var sprite := platform.get_node_or_null("Sprite2D") as Sprite2D
	assert(sprite != null and sprite.texture != null, "Wall frame platform is missing its visual")
	var collision := platform.get_node_or_null("CollisionShape2D") as CollisionShape2D
	assert(collision != null and collision.shape is RectangleShape2D, "Wall frame platform is missing solid collision")
	var rectangle := collision.shape as RectangleShape2D
	assert(rectangle.size == Vector2(24, 12), "Wall frame platform collision has the wrong footprint")
	platform.free()
	print("wall_frame_platform_smoke_test: PASS")
	get_tree().quit()
