extends Node2D

## Direction-locked, pixel-drawn red beam: a narrow charge becomes a broad laser.

const LIFETIME := 0.92
const CHARGE_TIME := 0.28
const BEAM_LENGTH := 330.0
const SCARLET_ATLAS := preload("res://scripts/scarlet_taro_atlas.gd")

var _source: Node2D
var _target: Node2D
var _elapsed := 0.0
var _did_damage := false
var _sprite: Sprite2D

func configure(source: Node2D, target: Node2D, direction: Vector2) -> void:
	_source = source
	_target = target
	global_position = source.global_position + direction.normalized() * 18.0
	global_rotation = direction.angle()

func _ready() -> void:
	z_as_relative = false
	z_index = 175
	_sprite = Sprite2D.new()
	SCARLET_ATLAS.configure_pixel_sprite(_sprite, 0, 2)
	_sprite.position.x = 15.0
	_sprite.scale = Vector2(0.55, 0.55)
	add_child(_sprite)

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	if _elapsed >= CHARGE_TIME and not _did_damage:
		_did_damage = true
		_damage_target()
	_update_pixel_animation()

func _update_pixel_animation() -> void:
	if _sprite == null:
		return
	var progress := clampf(_elapsed / LIFETIME, 0.0, 1.0)
	var frame := 0
	if _elapsed >= CHARGE_TIME:
		frame = 3 if progress < 0.78 else 4
	elif progress > 0.18:
		frame = clampi(1 + int(progress * 5.0), 1, 2)
	_sprite.texture = SCARLET_ATLAS.texture_at(frame, 2)
	var length := lerpf(42.0, BEAM_LENGTH, clampf(_elapsed / CHARGE_TIME, 0.0, 1.0))
	_sprite.position.x = length * 0.5
	_sprite.scale.x = maxf(0.48, length / 92.0)
	_sprite.scale.y = 0.48
	_sprite.modulate.a = 1.0 - smoothstep(0.78, 1.0, progress)

func _damage_target() -> void:
	if _target == null or not is_instance_valid(_target) or not _target.has_method("take_damage"):
		return
	var local_target := to_local(_target.global_position)
	var width := 13.0
	if local_target.x < 0.0 or local_target.x > BEAM_LENGTH or absf(local_target.y) > width + 9.0:
		return
	# Scarlet Taro's completed beam is an execution attack: it deals exactly the
	# target's maximum health and bypasses ordinary defense mitigation.
	var damage := int(_target.get("current_max_health")) if _target.get("current_max_health") != null else 999999
	if _target.has_method("apply_weather_lightning_hit"):
		_target.call("apply_weather_lightning_hit", damage, _source, 0.0, 0.0, false)
		return
	if _source != null and _source.has_method("make_damage_payload"):
		var payload: Dictionary = _source.call("make_damage_payload", _target, 22, 0.08)
		payload["base_damage"] = maxi(damage, int(payload.get("base_damage", damage)))
		_target.call("take_damage", payload)
	else:
		_target.call("take_damage", {"source": _source, "base_damage": damage, "team_tag": &"enemy"})
