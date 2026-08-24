extends Node2D
class_name WeatherLightningStrike

signal struck(world_position: Vector2, hit_count: int)
signal major_player_hit(world_position: Vector2)
signal major_slime_hit(slime: Node2D)

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const PLAYER_DAMAGE_RATIO := 0.30
const ENEMY_ONE_HIT_CHANCE := 0.75
const ENEMY_SURVIVAL_DAMAGE_RATIO := 0.45
const OTHER_ACTOR_DAMAGE_RATIO := 0.45

var strike_radius: float = 38.0
var telegraph_duration: float = 0.72
var paralysis_duration: float = 0.85
var knockback_distance: float = 86.0
var enemy_roll_override: float = -1.0
var is_major_strike: bool = false

var _age: float = 0.0
var _impact_age: float = -1.0
var _rng := RandomNumberGenerator.new()
var _bolt_points := PackedVector2Array()

func configure(
	radius: float = 38.0,
	warning_seconds: float = 0.72,
	paralysis_seconds: float = 0.85,
	knockback: float = 86.0,
	forced_enemy_roll: float = -1.0,
	major_strike: bool = false
) -> void:
	strike_radius = maxf(12.0, radius)
	telegraph_duration = maxf(0.08, warning_seconds)
	paralysis_duration = maxf(0.05, paralysis_seconds)
	knockback_distance = maxf(0.0, knockback)
	enemy_roll_override = forced_enemy_roll
	is_major_strike = major_strike

func _ready() -> void:
	z_index = 1000
	z_as_relative = false
	_rng.seed = int(Time.get_ticks_usec()) ^ get_instance_id()
	set_physics_process(true)
	queue_redraw()

func _physics_process(delta: float) -> void:
	_age += delta
	if _impact_age < 0.0 and _age >= telegraph_duration:
		_impact_age = 0.0
		_build_bolt()
		_apply_strike()
	elif _impact_age >= 0.0:
		_impact_age += delta
		if _impact_age >= 0.34:
			queue_free()
			return
	queue_redraw()

func _draw() -> void:
	if _impact_age < 0.0:
		_draw_spark_warning()
	else:
		_draw_impact()

func _draw_spark_warning() -> void:
	var progress := clampf(_age / telegraph_duration, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(_age * 28.0)
	var major_scale := 1.45 if is_major_strike else 1.0
	var warning_color := Color(0.54, 0.84, 1.0, 0.46 + progress * 0.54) if is_major_strike else Color(0.36, 0.78, 1.0, 0.38 + progress * 0.52)
	draw_arc(Vector2.ZERO, strike_radius * major_scale * (1.08 - progress * 0.10), 0.0, TAU, 36, warning_color, 3.0 if is_major_strike else 2.0, false)
	draw_circle(Vector2.ZERO, strike_radius * (0.18 + pulse * 0.05), Color(0.42, 0.82, 1.0, 0.08 + progress * 0.16))
	for spark_index in range(10):
		var base_angle := float(spark_index) * (TAU / 10.0)
		var angle := base_angle + sin(_age * 9.0 + float(spark_index) * 1.7) * 0.22
		var inward := strike_radius * lerpf(0.92, 0.30, progress)
		var start := Vector2.RIGHT.rotated(angle) * inward
		var tangent := Vector2.RIGHT.rotated(angle + PI * 0.5)
		var middle := start * 0.72 + tangent * sin(_age * 31.0 + spark_index) * 4.0
		var end := start * 0.43
		draw_polyline(PackedVector2Array([start, middle, end]), Color(0.72, 0.94, 1.0, 0.45 + progress * 0.55), 3.0 if is_major_strike else 2.0, false)
	if progress > 0.68:
		var cross_alpha := smoothstep(0.68, 1.0, progress)
		draw_line(Vector2(-8.0, 0.0), Vector2(8.0, 0.0), Color(0.85, 0.98, 1.0, cross_alpha), 2.0, false)
		draw_line(Vector2(0.0, -8.0), Vector2(0.0, 8.0), Color(0.85, 0.98, 1.0, cross_alpha), 2.0, false)

func _draw_impact() -> void:
	var fade := 1.0 - clampf(_impact_age / 0.34, 0.0, 1.0)
	if _bolt_points.size() >= 2:
		var bolt_scale := 1.85 if is_major_strike else 1.0
		draw_polyline(_bolt_points, Color(0.22, 0.66, 1.0, fade * 0.75), 9.0 * bolt_scale, false)
		draw_polyline(_bolt_points, Color(0.92, 0.99, 1.0, fade), 3.0 * bolt_scale, false)
	for branch_index in range(3):
		if _bolt_points.size() < 8:
			break
		var origin: Vector2 = _bolt_points[3 + branch_index * 2]
		var side := -1.0 if branch_index % 2 == 0 else 1.0
		var branch := PackedVector2Array([
			origin,
			origin + Vector2(18.0 * side, 19.0),
			origin + Vector2(31.0 * side, 35.0),
		])
		draw_polyline(branch, Color(0.72, 0.92, 1.0, fade * 0.78), 2.0, false)
	draw_circle(Vector2.ZERO, strike_radius * (1.0 + (1.0 - fade) * 0.55), Color(0.45, 0.84, 1.0, fade * 0.32))
	draw_arc(Vector2.ZERO, strike_radius * (1.0 + (1.0 - fade) * 0.85), 0.0, TAU, 40, Color(0.78, 0.96, 1.0, fade), 3.0, false)
	draw_circle(Vector2.ZERO, 12.0 if is_major_strike else 7.0, Color(0.96, 1.0, 1.0, fade))

func _build_bolt() -> void:
	_bolt_points.clear()
	var segment_count := 13
	for segment_index in range(segment_count + 1):
		var progress := float(segment_index) / float(segment_count)
		var x_jitter := 0.0 if segment_index == segment_count else _rng.randf_range(-23.0, 23.0) * (0.45 + progress * 0.55)
		_bolt_points.append(Vector2(x_jitter, lerpf(-520.0, 0.0, progress)))

func _apply_strike() -> void:
	var world := get_world_2d()
	if world == null:
		struck.emit(global_position, 0)
		return
	var shape := CircleShape2D.new()
	shape.radius = strike_radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, global_position)
	query.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit_count := 0
	var hit_ids: Dictionary = {}
	for result in world.direct_space_state.intersect_shape(query, 64):
		var target := result.get("collider") as Node2D
		if target == null or not is_instance_valid(target) or hit_ids.has(target.get_instance_id()):
			continue
		hit_ids[target.get_instance_id()] = true
		if not target.has_method("apply_weather_lightning_hit"):
			continue
		var damage := calculate_damage_for_target(target, enemy_roll_override)
		if damage <= 0:
			continue
		target.call("apply_weather_lightning_hit", damage, self, knockback_distance, paralysis_duration, is_major_strike)
		if is_major_strike and target.is_in_group("player"):
			major_player_hit.emit(global_position)
		elif is_major_strike and _is_slime_target(target):
			major_slime_hit.emit(target)
		hit_count += 1
	struck.emit(global_position, hit_count)

func _is_slime_target(target: Node2D) -> bool:
	if target == null:
		return false
	return String(target.name).to_lower().contains("slime") and target.has_method("activate_storm_slime")

func calculate_damage_for_target(target: Node, forced_enemy_roll: float = -1.0) -> int:
	if target == null or not is_instance_valid(target):
		return 0
	var max_health := maxi(1, int(target.get("current_max_health")))
	var current_health := maxi(1, int(target.get("current_health")))
	if target.is_in_group("player"):
		return maxi(1, ceili(float(max_health) * PLAYER_DAMAGE_RATIO))
	var team := StringName(target.call("get_team")) if target.has_method("get_team") else &"neutral"
	if team == &"enemy" or team == &"boss":
		var roll := forced_enemy_roll if forced_enemy_roll >= 0.0 else _rng.randf()
		if roll < ENEMY_ONE_HIT_CHANCE:
			return current_health
		return maxi(1, ceili(float(max_health) * ENEMY_SURVIVAL_DAMAGE_RATIO))
	return maxi(1, ceili(float(max_health) * OTHER_ACTOR_DAMAGE_RATIO))
