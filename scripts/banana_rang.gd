class_name BananaRang
extends Area2D

## Returning Banana Rang projectile.
##
## Outbound damage is applied once per target on the way out. The return pass
## gets its own hit registry and deals exactly twice the configured outbound
## base damage. The whole projectile spins quickly while it travels.

signal target_hit(target: Node, dealt_damage: int, returning: bool)
signal returned

const SPRITE_SHEET := preload("res://art/weapons/banana_rang.png")
const FRAME_SIZE := Vector2i(32, 32)
const FRAME_COUNT := 4

enum FlightPhase {
	OUTBOUND,
	HOLDING,
	RETURNING,
}

@export_range(40.0, 1200.0, 10.0, "or_greater", "suffix:px/s") var outbound_speed := 420.0
@export_range(40.0, 1600.0, 10.0, "or_greater", "suffix:px/s") var return_speed := 620.0
@export_range(24.0, 600.0, 4.0, "or_greater", "suffix:px") var outbound_distance := 190.0
@export_range(1.0, 30.0, 0.5, "or_greater", "suffix:turns/s") var spin_turns_per_second := 6.0
@export_range(0.1, 12.0, 0.1, "or_greater", "suffix:s") var endpoint_hold_duration := 4.0
@export_range(0.05, 2.0, 0.05, "or_greater", "suffix:s") var endpoint_damage_interval := 0.5
@export var sprite_scale := Vector2(1.5, 1.5)
@export var return_damage_multiplier := 2.0

var outbound_damage := 10
var _phase := FlightPhase.OUTBOUND
var _direction := Vector2.RIGHT
var _start_position := Vector2.ZERO
var _return_position := Vector2.ZERO
var _damage_source: Node2D
var _hit_targets: Dictionary = {}
var _sprite: AnimatedSprite2D
var _launched := false
var _hold_time_remaining := 0.0
var _hold_damage_accumulator := 0.0

func _ready() -> void:
	monitoring = true
	monitorable = false
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "BananaRangSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = sprite_scale
	_sprite.sprite_frames = _make_sprite_frames()
	_sprite.animation = &"spin"
	_sprite.play()
	add_child(_sprite)

func launch(source: Node2D, launch_direction: Vector2, damage: int) -> void:
	_damage_source = source
	outbound_damage = maxi(1, damage)
	_direction = launch_direction.normalized() if launch_direction.length_squared() > 0.001 else Vector2.RIGHT
	_start_position = global_position
	_return_position = global_position
	_phase = FlightPhase.OUTBOUND
	_hold_time_remaining = 0.0
	_hold_damage_accumulator = 0.0
	_hit_targets.clear()
	_launched = true
	rotation = 0.0
	if _sprite != null:
		_sprite.play(&"spin")

func is_returning() -> bool:
	return _launched and _phase == FlightPhase.RETURNING

func is_holding_at_endpoint() -> bool:
	return _launched and _phase == FlightPhase.HOLDING

func get_current_damage() -> int:
	return get_return_damage() if is_returning() else outbound_damage

func get_return_damage() -> int:
	return maxi(1, int(round(float(outbound_damage) * return_damage_multiplier)))

func get_spin_speed_radians_per_second() -> float:
	return TAU * spin_turns_per_second

func _physics_process(delta: float) -> void:
	if not _launched:
		return
	rotation = fposmod(rotation + get_spin_speed_radians_per_second() * delta, TAU)
	if _phase == FlightPhase.OUTBOUND:
		var traveled := global_position.distance_to(_start_position)
		var step := minf(outbound_speed * delta, maxf(0.0, outbound_distance - traveled))
		global_position += _direction * step
		_apply_overlaps()
		if traveled + step >= outbound_distance:
			_phase = FlightPhase.HOLDING
			_hold_time_remaining = endpoint_hold_duration
			_hold_damage_accumulator = endpoint_damage_interval
			_hit_targets.clear()
	elif _phase == FlightPhase.HOLDING:
		_hold_time_remaining -= delta
		_hold_damage_accumulator -= delta
		if _hold_damage_accumulator <= 0.0:
			_hold_damage_accumulator += endpoint_damage_interval
			# Holding is damage-over-time: allow every target to be hit once per tick.
			_hit_targets.clear()
			_apply_overlaps()
		if _hold_time_remaining <= 0.0:
			_phase = FlightPhase.RETURNING
			_hit_targets.clear()
	else:
		var target_position := _return_position
		if _damage_source != null and is_instance_valid(_damage_source):
			target_position = _damage_source.global_position
		var to_target := target_position - global_position
		if to_target.length() <= maxf(return_speed * delta, 10.0):
			global_position = target_position
			_apply_overlaps()
			_launched = false
			returned.emit()
			queue_free()
			return
		else:
			global_position += to_target.normalized() * return_speed * delta
		_apply_overlaps()

func _apply_overlaps() -> void:
	var candidates: Array[Node] = []
	for body in get_overlapping_bodies():
		candidates.append(body)
	for area in get_overlapping_areas():
		if area.name == "enemy_hitbox":
			candidates.append(area.get_parent())
	for candidate in candidates:
		_try_hit(candidate)

func _try_hit(target: Node) -> void:
	if target == null or not is_instance_valid(target) or target == _damage_source:
		return
	if not target.has_method("take_damage"):
		return
	if target.has_method("get_team") and _damage_source != null and _damage_source.has_method("get_team"):
		if target.get_team() == _damage_source.get_team():
			return
	var target_id := target.get_instance_id()
	if _hit_targets.has(target_id):
		return
	_hit_targets[target_id] = true
	var source_team: StringName = &"neutral"
	if _damage_source != null and _damage_source.has_method("get_team"):
		source_team = _damage_source.get_team()
	var payload := {
		"source": _damage_source,
		"base_damage": get_current_damage(),
		"crit_bonus": 1.5,
		"is_crit": false,
		"knockback": 26.0,
		"team_tag": source_team,
	}
	var dealt_damage := int(target.call("take_damage", payload))
	target_hit.emit(target, dealt_damage, is_returning())

func _make_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"spin")
	frames.set_animation_speed(&"spin", 16.0)
	frames.set_animation_loop(&"spin", true)
	for frame_index in range(FRAME_COUNT):
		var texture := AtlasTexture.new()
		texture.atlas = SPRITE_SHEET
		texture.region = Rect2(frame_index * FRAME_SIZE.x, 0, FRAME_SIZE.x, FRAME_SIZE.y)
		frames.add_frame(&"spin", texture)
	return frames
