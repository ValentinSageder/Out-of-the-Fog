extends Node2D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")

var _taro: CharacterBody2D
var _preview_timer: Timer
var _direction_index := 0
var _lightning_preview_elapsed := 0.0
const PREVIEW_DIRECTIONS := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]

func _ready() -> void:
	queue_redraw()
	var player := PLAYER_SCENE.instantiate() as CharacterBody2D
	player.name = "player"
	player.position = Vector2(280, 320)
	add_child(player)

	_taro = TARO_SCENE.instantiate() as CharacterBody2D
	_taro.name = "ScarletEndbossTaro"
	_taro.position = Vector2(510, 320)
	add_child(_taro)
	_taro.call("set_taro_level", 5, true)
	_taro.call("set_scarlet_endboss", true)

	var camera := Camera2D.new()
	camera.position = Vector2(400, 280)
	camera.zoom = Vector2(2.175, 2.175)
	camera.enabled = true
	add_child(camera)

	_preview_timer = Timer.new()
	_preview_timer.wait_time = 1.1
	add_child(_preview_timer)
	_preview_timer.timeout.connect(_preview_next_attack)
	_preview_timer.start()

func _preview_next_attack() -> void:
	if _taro == null or not is_instance_valid(_taro):
		return
	var direction: Vector2 = PREVIEW_DIRECTIONS[_direction_index]
	_direction_index = (_direction_index + 1) % PREVIEW_DIRECTIONS.size()
	_taro.call("_play_attack", direction)

func _process(delta: float) -> void:
	_lightning_preview_elapsed += delta
	if _lightning_preview_elapsed >= 3.0:
		_lightning_preview_elapsed = 0.0
		get_tree().call_group("scarlet_taro_illusions", "reveal_by_lightning")

func _draw() -> void:
	draw_rect(Rect2(-160, -100, 1120, 760), Color(0.025, 0.012, 0.02, 1.0))
	for x in range(-120, 920, 32):
		for y in range(-80, 620, 32):
			var grid_sum := int(x / 32) + int(y / 32)
			var shade := Color(0.10, 0.025, 0.035, 1.0) if grid_sum % 2 == 0 else Color(0.075, 0.018, 0.028, 1.0)
			draw_rect(Rect2(x, y, 31, 31), shade)
	draw_circle(Vector2(510, 320), 70.0, Color(0.42, 0.01, 0.03, 0.18))
