extends Node2D

@onready var eye_sprite: AnimatedSprite2D = $AnimatedSprite2D

const GAZE_FRAMES := [0, 1, 2, 3]

var _gaze_timer := 0.0
var _gaze_duration := 0.8
var _gaze_index := 0
var _time := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	eye_sprite.stop()
	_choose_next_gaze()

func _process(delta: float) -> void:
	_time += delta
	_gaze_timer -= delta
	if _gaze_timer <= 0.0:
		_choose_next_gaze()
	# A subtle hover keeps the gaze alive without shifting its domain position.
	eye_sprite.position = Vector2(sin(_time * 1.8) * 0.55, cos(_time * 2.2) * 0.35)

func _choose_next_gaze() -> void:
	var next_index := _rng.randi_range(0, GAZE_FRAMES.size() - 1)
	if next_index == _gaze_index:
		next_index = (next_index + 1) % GAZE_FRAMES.size()
	_gaze_index = next_index
	eye_sprite.frame = GAZE_FRAMES[_gaze_index]
	_gaze_duration = _rng.randf_range(0.55, 1.35)
	_gaze_timer = _gaze_duration
