extends Node2D

## The same visible bobber can hook actors on land. Reeling pulls enemies and
## tosses mushrooms without harvesting them (harvesting still requires a cut).
const BOBBER_SCENE := preload("res://scenes/fishing_bobber.tscn")
const CAST_SECONDS := 0.48
const CAST_DISTANCE := 78.0
const HOOK_RADIUS := 15.0

var _player: CharacterBody2D
var _bobber: FishingBobber
var _hooked: Node2D
var _cast_token := 0
var _reeling := false
var _origin := Vector2.ZERO
var _target := Vector2.ZERO
var _progress := 0.0
var _flight: Tween
var _reel: Tween

func configure(player: Node2D) -> void:
	_player = player as CharacterBody2D

func _process(_delta: float) -> void:
	if _bobber != null and is_instance_valid(_bobber):
		if _hooked != null and is_instance_valid(_hooked) and not _reeling:
			_bobber.global_position = _hooked.global_position + Vector2(0.0, -5.0)
		queue_redraw()

func cast_line() -> void:
	if _player == null or not is_instance_valid(_player) or bool(_player.call("is_in_boat")) or _reeling:
		return
	if _bobber != null and is_instance_valid(_bobber):
		_retract_line()
		return
	var direction := Vector2.DOWN
	match String(_player.get("current_dir")):
		"left": direction = Vector2.LEFT
		"right": direction = Vector2.RIGHT
		"up": direction = Vector2.UP
	_origin = _player.global_position + direction * 10.0 + Vector2.UP * 8.0
	_target = _player.global_position + direction * CAST_DISTANCE
	_progress = 0.0
	_hooked = null
	_cast_token += 1
	var token := _cast_token
	_bobber = BOBBER_SCENE.instantiate() as FishingBobber
	_bobber.bobber_scale = Vector2.ONE
	add_child(_bobber)
	_bobber.global_position = _origin
	_bobber.cast()
	_flight = create_tween()
	_flight.tween_method(_advance_cast, 0.0, 1.0, CAST_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await _flight.finished
	if token != _cast_token or not is_instance_valid(_bobber):
		return
	_bobber.land()
	_try_hook_at(_bobber.global_position)

func _advance_cast(value: float) -> void:
	if _bobber == null or not is_instance_valid(_bobber):
		return
	_progress = value
	_bobber.global_position = _origin.lerp(_target, value) + Vector2.UP * sin(value * PI) * 16.0
	_try_hook_at(_bobber.global_position)

func _try_hook_at(point: Vector2) -> void:
	if _hooked != null and is_instance_valid(_hooked):
		return
	var best_distance := HOOK_RADIUS * HOOK_RADIUS
	for group in ["damageable_enemy", "cuttable_mushrooms"]:
		for candidate in get_tree().get_nodes_in_group(group):
			var target := candidate as Node2D
			if target == null or not is_instance_valid(target) or target == _player:
				continue
			if target.has_method("is_alive") and not target.is_alive():
				continue
			var distance := point.distance_squared_to(target.global_position)
			if distance < best_distance:
				_hooked = target
				best_distance = distance
	if _hooked != null and is_instance_valid(_hooked):
		_bobber.global_position = _hooked.global_position + Vector2.UP * 5.0
		if _flight != null and _flight.is_running():
			_flight.kill()
		_bobber.land()
		queue_redraw()

func _retract_line() -> void:
	if _bobber == null or not is_instance_valid(_bobber) or _reeling:
		return
	_reeling = true
	_cast_token += 1
	if _flight != null and _flight.is_running():
		_flight.kill()
	if _hooked != null and is_instance_valid(_hooked):
		_fling_hooked_target(_hooked)
	var token := _cast_token
	_reel = create_tween()
	_reel.tween_property(_bobber, "global_position", _player.global_position + Vector2.UP * 8.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _reel.finished
	if token == _cast_token:
		_cancel_cast()

func _fling_hooked_target(target: Node2D) -> void:
	var toward_player := (_player.global_position - target.global_position).normalized()
	if toward_player == Vector2.ZERO:
		return
	if target.has_method("apply_external_pull"):
		target.call("apply_external_pull", _player, 72.0)
	elif target.is_in_group("cuttable_mushrooms"):
		var destination := target.global_position + toward_player * minf(58.0, target.global_position.distance_to(_player.global_position))
		var toss := create_tween().set_parallel(true)
		toss.tween_property(target, "global_position", destination, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		toss.tween_property(target, "rotation", target.rotation + TAU, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _cancel_cast() -> void:
	_cast_token += 1
	_reeling = false
	_hooked = null
	if _flight != null and _flight.is_running():
		_flight.kill()
	if _reel != null and _reel.is_running():
		_reel.kill()
	if _bobber != null and is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	queue_redraw()

func cancel_cast() -> void:
	_cancel_cast()

func _draw() -> void:
	if _bobber == null or not is_instance_valid(_bobber) or _player == null or not is_instance_valid(_player):
		return
	var start := to_local(_player.global_position + Vector2.UP * 8.0)
	var finish := to_local(_bobber.global_position)
	var chord := finish - start
	var points := PackedVector2Array()
	var sag := 0.0 if _bobber.is_casting() else minf(5.0, chord.length() * 0.08)
	for step in range(13):
		var t := float(step) / 12.0
		points.append(start.lerp(finish, t) + Vector2.DOWN * sin(t * PI) * sag)
	draw_polyline(points, Color(0.01, 0.015, 0.025, 0.95), 1.2, true)
