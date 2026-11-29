extends Node2D

## Drag scenes/Buildings/forgotten_valley_house.tscn into a YSort layer.
## The house opens automatically near its door and enters its room on touch.

const SCENE_TRANSITION := preload("res://scripts/scene_transition.gd")

@export_file("*.tscn") var room_scene := "res://scenes/World/Room_1_House_1.tscn"
@export var door_open_distance := 42.0
@export var door_offset := Vector2(0.0, -28.0)
@export var player_front_boundary_y := -20.0
@export var house_cover_actor_z_index := 1
@export var house_behind_actor_z_index := -1

@onready var _day_closed := $DayHouseClosed as Sprite2D
@onready var _day_open := $DayHouseOpen as Sprite2D
@onready var _night_closed := $NightHouseClosed as Sprite2D
@onready var _night_open := $NightHouseOpen as Sprite2D

var _door_is_open := false
var _transition_started := false
var _player_front_collision_shape: CollisionShape2D

func _ready() -> void:
	_update_house_state()

func _process(_delta: float) -> void:
	_update_house_state()

func _update_house_state() -> void:
	var player := _find_nearest_player()
	_door_is_open = player != null and player.global_position.distance_to(global_position + door_offset) <= door_open_distance
	_update_house_depth(player)
	var cycle: Dictionary = global.get_current_world_day_cycle_state()
	var night := clampf(float(cycle.get("night", 0.0)), 0.0, 1.0)
	var twilight := maxf(float(cycle.get("dawn", 0.0)), float(cycle.get("dusk", 0.0)))
	var night_amount := clampf(maxf(night, twilight * 0.42), 0.0, 1.0)
	_set_sprite_alpha(_day_closed, (1.0 - night_amount) if not _door_is_open else 0.0)
	_set_sprite_alpha(_day_open, (1.0 - night_amount) if _door_is_open else 0.0)
	_set_sprite_alpha(_night_closed, night_amount if not _door_is_open else 0.0)
	_set_sprite_alpha(_night_open, night_amount if _door_is_open else 0.0)

func _find_nearest_player() -> Node2D:
	var nearest_player: Node2D = null
	var nearest_distance_squared := INF
	for player_variant in get_tree().get_nodes_in_group("player"):
		var player := player_variant as Node2D
		if player == null or not is_instance_valid(player):
			continue
		var distance_squared := global_position.distance_squared_to(player.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest_player = player
	return nearest_player

func _update_house_depth(player: Node2D) -> void:
	if player == null:
		z_index = 0
		return
	z_index = _get_house_z_for_player_position(player.global_position)

func _get_house_z_for_player_position(player_world_position: Vector2) -> int:
	var front_shape := _get_player_front_collision_shape()
	if front_shape != null and _is_position_inside_front_shape(front_shape, player_world_position):
		return house_behind_actor_z_index
	if front_shape == null and to_local(player_world_position).y > player_front_boundary_y:
		return house_behind_actor_z_index
	return house_cover_actor_z_index

func _get_player_front_collision_shape() -> CollisionShape2D:
	if _player_front_collision_shape != null and is_instance_valid(_player_front_collision_shape):
		return _player_front_collision_shape
	_player_front_collision_shape = find_child("Part where the player is infront of the house", true, false) as CollisionShape2D
	return _player_front_collision_shape

func _is_position_inside_front_shape(front_shape: CollisionShape2D, world_position: Vector2) -> bool:
	if front_shape == null or front_shape.disabled:
		return false
	var rectangle := front_shape.shape as RectangleShape2D
	if rectangle == null:
		return false
	var local_position := front_shape.to_local(world_position)
	var half_size := rectangle.size * 0.5
	return (
		absf(local_position.x) <= half_size.x
		and absf(local_position.y) <= half_size.y
	)

func _set_sprite_alpha(sprite: Sprite2D, alpha: float) -> void:
	if sprite == null:
		return
	sprite.modulate.a = alpha

func _on_door_body_entered(body: Node2D) -> void:
	if _transition_started or body == null or not body.is_in_group("player"):
		return
	if body.global_position.distance_to(global_position + door_offset) > door_open_distance + 8.0:
		return
	_transition_started = true
	if not ResourceLoader.exists(room_scene):
		push_warning("House room scene is missing: %s" % room_scene)
		_transition_started = false
		return
	var transition := SCENE_TRANSITION.new()
	get_tree().root.add_child(transition)
	transition.start(room_scene)
