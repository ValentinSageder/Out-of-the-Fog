extends StaticBody2D

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sprite.frame = randi_range(0, 2)
