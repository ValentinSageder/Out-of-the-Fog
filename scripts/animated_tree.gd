extends StaticBody2D

## Attackable map tree. Frame 2 is the standing state; frame 1 is the stump.
const REGEN_DELAY := 45.0

@onready var canopy: AnimatedSprite2D = $Canopy
@onready var roots: AnimatedSprite2D = $Roots

var _fallen := false
var _occlusion_player: Node2D

func _ready() -> void:
	add_to_group("map_trees")
	collision_layer = 3 # World obstacle and attackable actor.
	collision_mask = 0
	canopy.animation = &"stand"
	roots.animation = &"stand"
	canopy.play()
	roots.play()
	canopy.animation_finished.connect(_on_animation_finished)

func get_team() -> StringName:
	return &"neutral"

func configure_occlusion_player(player: Node2D) -> void:
	_occlusion_player = player

func _process(_delta: float) -> void:
	if _occlusion_player == null or not is_instance_valid(_occlusion_player):
		return
	# Sort at the root foot: approaching from above puts the tree in front;
	# approaching from below puts the whole tree behind the player.
	var tree_in_front := _occlusion_player.global_position.y < global_position.y
	var z_layer := 1 if tree_in_front else -1
	canopy.z_index = z_layer
	roots.z_index = z_layer

func take_damage(_damage_info: Dictionary = {}) -> int:
	if _fallen:
		return 0
	_fallen = true
	canopy.play(&"fall")
	roots.play(&"fall")
	return 1

func _on_animation_finished() -> void:
	if canopy.animation == &"fall":
		canopy.play(&"fallen")
		roots.play(&"fallen")
		_regrow_after_delay()
	elif canopy.animation == &"regrow":
		_fallen = false
		canopy.play(&"stand")
		roots.play(&"stand")

func _regrow_after_delay() -> void:
	await get_tree().create_timer(REGEN_DELAY).timeout
	if not is_inside_tree() or not _fallen:
		return
	canopy.play(&"regrow")
	roots.play(&"regrow")
