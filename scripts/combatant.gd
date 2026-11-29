extends CharacterBody2D
class_name Combatant

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

signal health_changed(current: int, max_value: int)
signal xp_changed(current_xp: int, xp_required: int, level_value: int)
signal leveled_up(level_value: int)
signal damage_taken(attacker: Node, amount: int, is_crit: bool)
signal damage_dealt(target: Node, amount: int, is_crit: bool)
signal died(victim: Node, killer: Node)

@export var team_tag: StringName = &"neutral"

@export_group("Base Stats")
@export var base_max_health: int = 100
@export var base_attack: int = 12
@export var base_defense: int = 4
@export var base_speed: float = 120.0
@export_range(0.0, 1.0, 0.01) var base_crit_chance: float = 0.1

@export_group("Growth Per Level")
@export var health_growth: int = 15
@export var attack_growth: int = 3
@export var defense_growth: int = 2
@export var speed_growth: float = 2.0
@export_range(0.0, 0.2, 0.005) var crit_growth: float = 0.01

@export_group("Progression")
@export var level: int = 1
@export var base_xp_to_next_level: int = 40
@export var xp_curve_multiplier: float = 1.35
@export var xp_reward: int = 0

@export_group("Combat")
@export var invulnerability_duration: float = 0.35
@export_range(0.5, 3.0, 0.1) var crit_bonus_multiplier: float = 1.5
@export var knockback_resistance: float = 0.0
@export var floating_text_enabled: bool = true

@export_group("NPC Collision Perception")
@export var collision_avoidance_enabled: bool = true
@export_range(12.0, 80.0, 1.0) var collision_perception_radius: float = 30.0
@export_range(8.0, 72.0, 1.0) var obstacle_lookahead: float = 30.0
@export_range(0.0, 2.0, 0.05) var actor_separation_strength: float = 0.85
@export_flags_2d_physics var movement_perception_mask: int = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
@export_range(16.0, 96.0, 1.0) var path_probe_distance: float = 44.0

const DAMAGE_TEXT_MIN_INTERVAL := 0.08
const DAMAGE_TEXT_HARD_INTERVAL := 0.16
const DAMAGE_TEXT_HARD_THRESHOLD := 50000
const MAX_COMBAT_INT := 9000000000000000000
const MAX_KNOCKBACK_DISTANCE := 220.0

var current_health: int = 1
var current_max_health: int = 1
var current_attack: int = 1
var current_defense: int = 0
var current_speed: float = 0.0
var current_crit_chance: float = 0.0

var current_xp: int = 0
var xp_to_next_level: int = 40
var can_take_damage: bool = true
var alive: bool = true

var _rng := RandomNumberGenerator.new()
var _invuln_timer: Timer
var _lightning_paralysis_timer: Timer
var _physics_was_processing_before_lightning: bool = true
var _sprite: AnimatedSprite2D = null
var _healthbar: ProgressBar = null
var _last_damage_text_at: float = -1000.0
var _avoidance_side_bias: float = 1.0
var _avoidance_blocked_frames: int = 0
var _collision_perception_shape: CircleShape2D
var _collision_perception_query: PhysicsShapeQueryParameters2D
var _motion_clearance_query: PhysicsShapeQueryParameters2D
var _path_wall_following: bool = false
var _path_wall_side: float = 1.0
var _path_target_position: Vector2 = Vector2.ZERO
var _path_last_position: Vector2 = Vector2.ZERO
var _path_stuck_frames: int = 0

func _ready() -> void:
	_rng.randomize()
	_avoidance_side_bias = -1.0 if get_instance_id() % 2 == 0 else 1.0
	_path_wall_side = _avoidance_side_bias
	_path_last_position = global_position
	if has_node("AnimatedSprite2D"):
		_sprite = $AnimatedSprite2D
	if has_node("healthbar"):
		_healthbar = $healthbar

	_invuln_timer = Timer.new()
	_invuln_timer.one_shot = true
	_invuln_timer.wait_time = invulnerability_duration
	add_child(_invuln_timer)
	_invuln_timer.timeout.connect(_on_invulnerability_timeout)
	_lightning_paralysis_timer = Timer.new()
	_lightning_paralysis_timer.name = "LightningParalysisTimer"
	_lightning_paralysis_timer.one_shot = true
	add_child(_lightning_paralysis_timer)
	_lightning_paralysis_timer.timeout.connect(_on_lightning_paralysis_timeout)

	_recalculate_stats(true)
	_update_healthbar(false)
	emit_signal("xp_changed", current_xp, xp_to_next_level, level)

func _configure_npc_collision_perception() -> void:
	# Top-down actors should treat every contact as a wall, not as floor/slope geometry.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	max_slides = 4
	safe_margin = 0.06
	collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	if _collision_perception_shape == null:
		_collision_perception_shape = CircleShape2D.new()
	if _collision_perception_query == null:
		_collision_perception_query = PhysicsShapeQueryParameters2D.new()

func _move_npc_and_slide(focus_target: Node2D = null) -> void:
	if collision_avoidance_enabled and velocity.length_squared() > 0.01:
		velocity = _get_collision_aware_velocity(velocity, focus_target)
	move_and_slide()

func _get_collision_aware_velocity(desired_velocity: Vector2, focus_target: Node2D = null) -> Vector2:
	var desired_speed := desired_velocity.length()
	if desired_speed <= 0.01 or not is_inside_tree():
		return desired_velocity

	var desired_direction := desired_velocity / desired_speed
	var separation := _get_nearby_actor_separation(focus_target)
	var steered_direction := (desired_direction + separation * actor_separation_strength).normalized()
	if steered_direction == Vector2.ZERO:
		steered_direction = desired_direction

	var check_distance := obstacle_lookahead + minf(24.0, desired_speed * 0.12)
	if _is_movement_direction_clear(steered_direction, check_distance, focus_target):
		_avoidance_blocked_frames = 0
		return steered_direction * desired_speed

	_avoidance_blocked_frames += 1
	if _avoidance_blocked_frames >= 10:
		_avoidance_side_bias *= -1.0
		_avoidance_blocked_frames = 0

	var angle_offsets: Array[float] = [
		0.48 * _avoidance_side_bias,
		-0.48 * _avoidance_side_bias,
		0.86 * _avoidance_side_bias,
		-0.86 * _avoidance_side_bias,
		1.22 * _avoidance_side_bias,
		-1.22 * _avoidance_side_bias,
	]
	for angle_offset in angle_offsets:
		var candidate := steered_direction.rotated(angle_offset).normalized()
		if _is_movement_direction_clear(candidate, check_distance, focus_target):
			_avoidance_side_bias = signf(angle_offset)
			return candidate * desired_speed

	# Never keep pushing into a wall. That fallback caused the visible vibration
	# at TileMap seams and let fast NPCs creep around collision corners.
	if separation.length_squared() > 0.01 and _is_movement_direction_clear(separation, check_distance * 0.55, focus_target):
		return separation.normalized() * desired_speed * 0.55
	return Vector2.ZERO

func _get_nearby_actor_separation(focus_target: Node2D = null) -> Vector2:
	if _collision_perception_shape == null or _collision_perception_query == null:
		_configure_npc_collision_perception()
	_collision_perception_shape.radius = collision_perception_radius
	_collision_perception_query.shape = _collision_perception_shape
	_collision_perception_query.transform = Transform2D(0.0, global_position)
	_collision_perception_query.collision_mask = PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER
	_collision_perception_query.collide_with_areas = false
	_collision_perception_query.collide_with_bodies = true
	_collision_perception_query.exclude = [get_rid()]

	var separation := Vector2.ZERO
	for hit in get_world_2d().direct_space_state.intersect_shape(_collision_perception_query, 16):
		var collider := hit.get("collider") as Node2D
		if collider == null or not is_instance_valid(collider) or collider == self:
			continue
		var away := global_position - collider.global_position
		var distance := away.length()
		if collider == focus_target and distance > 10.0:
			continue
		if distance <= 0.001:
			var tie_break_angle := float((get_instance_id() + collider.get_instance_id()) % 12) * (TAU / 12.0)
			away = Vector2.RIGHT.rotated(tie_break_angle)
			distance = 0.001
		var weight := 1.0 - clampf(distance / collision_perception_radius, 0.0, 1.0)
		separation += away.normalized() * weight * weight
	return separation.limit_length(1.0)

func _is_movement_direction_clear(direction: Vector2, distance: float, focus_target: Node2D = null) -> bool:
	if direction.length_squared() <= 0.001 or distance <= 1.0:
		return true
	return _get_shape_motion_clearance(direction, distance, movement_perception_mask, focus_target) >= distance - 0.5

func _get_world_path_direction(target_position: Vector2, focus_target: Node2D = null) -> Vector2:
	var to_target := target_position - global_position
	var target_distance := to_target.length()
	if target_distance <= 0.5:
		_reset_world_path_state()
		return Vector2.ZERO
	var direct_direction := to_target / target_distance
	if _path_target_position == Vector2.ZERO or _path_target_position.distance_to(target_position) > 72.0:
		_reset_world_path_state()
	_path_target_position = target_position

	var probe_distance := minf(maxf(path_probe_distance, obstacle_lookahead), target_distance)
	var direct_clearance := _get_world_direction_clearance(direct_direction, probe_distance, focus_target)
	if direct_clearance >= probe_distance - 0.5:
		_reset_world_path_state()
		_path_target_position = target_position
		_path_last_position = global_position
		return direct_direction

	if not _path_wall_following:
		_path_wall_following = true
		_path_wall_side = _choose_world_path_side(direct_direction, focus_target)
		_avoidance_side_bias = _path_wall_side
		_path_last_position = global_position
		_path_stuck_frames = 0

	var moved := global_position.distance_to(_path_last_position)
	if moved < 0.18:
		_path_stuck_frames += 1
	else:
		_path_stuck_frames = 0
	_path_last_position = global_position
	if _path_stuck_frames >= 20:
		_path_wall_side *= -1.0
		_avoidance_side_bias = _path_wall_side
		_path_stuck_frames = 0

	var best_direction := _select_world_path_direction(direct_direction, probe_distance, _path_wall_side, focus_target)
	if best_direction != Vector2.ZERO:
		return best_direction

	var opposite_direction := _select_world_path_direction(direct_direction, probe_distance, -_path_wall_side, focus_target)
	if opposite_direction != Vector2.ZERO:
		_path_wall_side *= -1.0
		_avoidance_side_bias = _path_wall_side
		_path_stuck_frames = 0
		return opposite_direction
	return Vector2.ZERO

func _select_world_path_direction(direct_direction: Vector2, probe_distance: float, side: float, focus_target: Node2D = null) -> Vector2:
	var offsets: Array[float] = [0.32, 0.52, 0.76, 1.0, 1.24, 1.48, 1.72, 2.02]
	var best_direction := Vector2.ZERO
	var best_score := -INF
	for offset in offsets:
		var candidate := direct_direction.rotated(offset * side).normalized()
		var clearance := _get_world_direction_clearance(candidate, probe_distance, focus_target)
		if clearance < minf(16.0, probe_distance * 0.50):
			continue
		var alignment := candidate.dot(direct_direction)
		var score := clearance + alignment * 9.0 - offset * 1.25
		if score > best_score:
			best_score = score
			best_direction = candidate
	return best_direction

func _choose_world_path_side(direct_direction: Vector2, focus_target: Node2D = null) -> float:
	var probe_distance := maxf(path_probe_distance, obstacle_lookahead * 1.35)
	var left_score := 0.0
	var right_score := 0.0
	for offset in [0.48, 0.86, 1.22]:
		left_score += _get_world_direction_clearance(direct_direction.rotated(-offset), probe_distance, focus_target)
		right_score += _get_world_direction_clearance(direct_direction.rotated(offset), probe_distance, focus_target)
	if absf(left_score - right_score) <= 2.0:
		return _avoidance_side_bias
	return -1.0 if left_score > right_score else 1.0

func _get_world_direction_clearance(direction: Vector2, distance: float, focus_target: Node2D = null) -> float:
	return _get_shape_motion_clearance(direction, distance, PHYSICS_LAYERS.WORLD, focus_target)

func _get_stuck_recovery_velocity(direction: Vector2, speed: float) -> Vector2:
	if direction.length_squared() <= 0.001 or speed <= 0.01:
		return Vector2.ZERO
	_path_wall_side *= -1.0
	_avoidance_side_bias = _path_wall_side
	_path_stuck_frames = 0
	var forward := direction.normalized()
	for angle in [1.18 * _path_wall_side, -1.18 * _path_wall_side, 1.55 * _path_wall_side, -1.55 * _path_wall_side]:
		var candidate := forward.rotated(angle).normalized()
		if _get_world_direction_clearance(candidate, maxf(20.0, obstacle_lookahead)) >= maxf(20.0, obstacle_lookahead) - 0.5:
			return candidate * speed
	# Stopping is intentional: an unchecked fallback keeps pushing CharacterBody2D
	# into TileMap corners and is the main source of wall jitter.
	return Vector2.ZERO

func _is_world_segment_clear(from_position: Vector2, to_position: Vector2, focus_target: Node2D = null) -> bool:
	var motion := to_position - from_position
	var distance := motion.length()
	if distance <= 1.0:
		return true
	return _get_shape_motion_clearance(motion, distance, PHYSICS_LAYERS.WORLD, focus_target, from_position) >= distance - 0.5

func _get_shape_motion_clearance(
	direction: Vector2,
	distance: float,
	mask: int,
	focus_target: Node2D = null,
	from_position: Vector2 = Vector2.INF
) -> float:
	if direction.length_squared() <= 0.001 or distance <= 0.0 or not is_inside_tree():
		return 0.0
	var shape_node := _get_body_collision_shape_node()
	if shape_node == null or shape_node.shape == null:
		var ray_origin := global_position if not from_position.is_finite() else from_position
		var ray_end := ray_origin + direction.normalized() * distance
		return distance if _cast_collision_ray(ray_origin, ray_end, mask, focus_target).is_empty() else 0.0
	if _motion_clearance_query == null:
		_motion_clearance_query = PhysicsShapeQueryParameters2D.new()
	var query := _motion_clearance_query
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	if from_position.is_finite():
		query.transform.origin += from_position - global_position
	query.motion = direction.normalized() * distance
	query.margin = maxf(0.02, safe_margin)
	query.collision_mask = mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = _get_collision_exclusions(focus_target)
	var cast_result := get_world_2d().direct_space_state.cast_motion(query)
	if cast_result.size() < 1:
		return 0.0
	return distance * clampf(cast_result[0], 0.0, 1.0)

func _get_body_collision_shape_node() -> CollisionShape2D:
	var preferred := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if preferred != null and not preferred.disabled and preferred.shape != null:
		return preferred
	for child: Node in get_children():
		var shape_node := child as CollisionShape2D
		if shape_node != null and not shape_node.disabled and shape_node.shape != null:
			return shape_node
	return null

func _get_collision_exclusions(focus_target: Node2D = null) -> Array[RID]:
	var exclusions: Array[RID] = [get_rid()]
	if focus_target != null and is_instance_valid(focus_target) and focus_target.has_method("get_rid"):
		exclusions.append(focus_target.get_rid())
	return exclusions

func _cast_collision_ray(from_position: Vector2, to_position: Vector2, mask: int, focus_target: Node2D = null) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(
		from_position,
		to_position,
		mask,
		_get_collision_exclusions(focus_target)
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_from_inside = false
	return get_world_2d().direct_space_state.intersect_ray(query)

func _cast_world_ray(from_position: Vector2, to_position: Vector2, focus_target: Node2D = null) -> Dictionary:
	return _cast_collision_ray(from_position, to_position, PHYSICS_LAYERS.WORLD, focus_target)

func _is_world_point_open(point: Vector2) -> bool:
	var shape_node := _get_body_collision_shape_node()
	if shape_node == null or shape_node.shape == null:
		var point_query := PhysicsPointQueryParameters2D.new()
		point_query.position = point
		point_query.collision_mask = PHYSICS_LAYERS.WORLD
		point_query.collide_with_areas = false
		point_query.collide_with_bodies = true
		return get_world_2d().direct_space_state.intersect_point(point_query, 1).is_empty()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	query.transform = shape_node.global_transform
	query.transform.origin += point - global_position
	query.collision_mask = PHYSICS_LAYERS.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _reset_world_path_state() -> void:
	_path_wall_following = false
	_path_stuck_frames = 0

func get_team() -> StringName:
	return team_tag

func is_alive() -> bool:
	return alive

func heal(amount: int) -> void:
	if not alive:
		return
	current_health = mini(current_max_health, current_health + maxi(0, amount))
	_update_healthbar(true)
	emit_signal("health_changed", current_health, current_max_health)

func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		xp_to_next_level = maxi(1, int(round(float(xp_to_next_level) * xp_curve_multiplier)))
		_recalculate_stats(true)
		current_health = current_max_health
		emit_signal("leveled_up", level)
		emit_signal("health_changed", current_health, current_max_health)
	emit_signal("xp_changed", current_xp, xp_to_next_level, level)

func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 26.0, forced_crit: bool = false) -> Dictionary:
	var crit_roll := _rng.randf() < clampf(current_crit_chance, 0.0, 1.0)
	var is_crit := forced_crit or crit_roll
	var payload := {
		"source": self,
		"base_damage": _clamp_positive_combat_int(float(current_attack) + float(bonus_damage), 1),
		"crit_bonus": crit_bonus_multiplier,
		"is_crit": is_crit,
		"knockback": knockback_strength,
		"team_tag": team_tag,
	}
	if target != null:
		payload["target"] = target
	return payload

func take_damage(damage_info: Dictionary) -> int:
	var bypass_invulnerability := bool(damage_info.get("bypass_invulnerability", false))
	if not alive or (not can_take_damage and not bypass_invulnerability):
		return 0

	var source: Node = damage_info.get("source", null)
	var source_team: StringName = damage_info.get("team_tag", &"neutral")
	if source_team == team_tag and source_team != &"neutral":
		return 0

	var base_damage := _coerce_combat_int(damage_info.get("base_damage", 1), 1)
	var is_crit := bool(damage_info.get("is_crit", false))
	var crit_bonus := float(damage_info.get("crit_bonus", 1.5))
	var knockback_strength := float(damage_info.get("knockback", 0.0))

	var mitigated := maxi(1, base_damage - current_defense)
	if is_crit:
		mitigated = _scale_combat_int(mitigated, crit_bonus, 1)

	var lethal_hit := mitigated >= current_health
	current_health = maxi(0, current_health - mitigated)
	can_take_damage = false
	_invuln_timer.wait_time = invulnerability_duration
	_invuln_timer.start()

	# A defeated enemy should remain where it died. Moving it after a lethal hit
	# was the source of the visible "flying slime" launches.
	if not lethal_hit:
		_apply_knockback(source, knockback_strength)
	_flash_sprite()
	_spawn_damage_text(mitigated, is_crit)

	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

	if source != null and is_instance_valid(source) and source.has_method("_emit_damage_dealt"):
		source.call("_emit_damage_dealt", self, mitigated, is_crit)
	elif source != null and is_instance_valid(source) and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)

	if current_health <= 0:
		_die(source)

	return mitigated

func apply_weather_lightning_hit(
	damage_amount: int,
	strike_source: Node2D,
	knockback_distance: float = 86.0,
	paralysis_duration: float = 0.85,
	pull_to_impact: bool = false
) -> int:
	# Weather lightning is a fixed natural hazard. It deliberately bypasses
	# defense, shields and ordinary invulnerability so its advertised ratios stay exact.
	if not alive:
		return 0
	var applied_damage := mini(current_health, clampi(damage_amount, 1, MAX_COMBAT_INT))
	current_health = maxi(0, current_health - applied_damage)
	can_take_damage = false
	if _invuln_timer != null:
		_invuln_timer.wait_time = maxf(invulnerability_duration, 0.18)
		_invuln_timer.start()

	if current_health > 0:
		if pull_to_impact:
			_apply_weather_lightning_pull(strike_source)
		else:
			_apply_weather_lightning_knockback(strike_source, knockback_distance)
		apply_lightning_paralysis(paralysis_duration)
	_flash_lightning_sprite()
	_spawn_damage_text(applied_damage, true)
	damage_taken.emit(strike_source, applied_damage, true)
	health_changed.emit(current_health, current_max_health)
	_update_healthbar(true)

	if current_health <= 0:
		_die(strike_source)
	return applied_damage

func apply_lightning_paralysis(duration: float = 0.85) -> void:
	if not alive or duration <= 0.0:
		return
	velocity = Vector2.ZERO
	if _lightning_paralysis_timer == null:
		_lightning_paralysis_timer = Timer.new()
		_lightning_paralysis_timer.name = "LightningParalysisTimer"
		_lightning_paralysis_timer.one_shot = true
		add_child(_lightning_paralysis_timer)
		_lightning_paralysis_timer.timeout.connect(_on_lightning_paralysis_timeout)
	if _lightning_paralysis_timer.is_stopped():
		_physics_was_processing_before_lightning = is_physics_processing()
	var remaining := _lightning_paralysis_timer.time_left
	_lightning_paralysis_timer.start(maxf(duration, remaining))
	set_meta("weather_lightning_paralyzed", true)
	set_physics_process(false)

func apply_combat_stun(duration: float = 1.0) -> void:
	apply_lightning_paralysis(duration)

func apply_external_knockback(source: Node, knockback_strength: float) -> void:
	_apply_knockback(source, knockback_strength)

func apply_external_pull(source: Node, pull_strength: float) -> void:
	if source == null or not is_instance_valid(source):
		return
	if pull_strength <= 0.0 or not is_finite(pull_strength):
		return
	var source_2d := source as Node2D
	if source_2d == null:
		return
	var toward_source := source_2d.global_position - global_position
	if toward_source.length_squared() <= 0.001:
		return
	var distance := minf(
		minf(MAX_KNOCKBACK_DISTANCE, toward_source.length()),
		pull_strength * (1.0 - clampf(knockback_resistance, 0.0, 0.95))
	)
	if distance <= 0.01:
		return
	var safe_distance := _get_shape_motion_clearance(
		toward_source.normalized(),
		distance,
		PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK,
		source_2d
	)
	if safe_distance > 0.01:
		global_position += toward_source.normalized() * safe_distance

func _on_lightning_paralysis_timeout() -> void:
	remove_meta("weather_lightning_paralyzed")
	if alive and _physics_was_processing_before_lightning:
		set_physics_process(true)

func _apply_weather_lightning_knockback(strike_source: Node2D, requested_distance: float) -> void:
	if strike_source == null or requested_distance <= 0.0:
		return
	var away := global_position - strike_source.global_position
	if away.length_squared() <= 0.001:
		var fallback_angle := float(get_instance_id() % 16) * (TAU / 16.0)
		away = Vector2.RIGHT.rotated(fallback_angle)
	var direction := away.normalized()
	var distance := minf(MAX_KNOCKBACK_DISTANCE, requested_distance)
	var safe_distance := _get_shape_motion_clearance(
		direction,
		distance,
		PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK,
		strike_source
	)
	if safe_distance > 0.01:
		global_position += direction * safe_distance

func _apply_weather_lightning_pull(strike_source: Node2D) -> void:
	if strike_source == null:
		return
	velocity = Vector2.ZERO
	# Major storm strikes are placed at the player, so this magical pull is safe
	# and visibly lands the player in the middle of the impact marker.
	if is_in_group("player"):
		global_position = strike_source.global_position
		return
	var toward_impact := strike_source.global_position - global_position
	if toward_impact.length_squared() <= 0.001:
		return
	var safe_distance := _get_shape_motion_clearance(
		toward_impact.normalized(),
		toward_impact.length(),
		PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK,
		strike_source
	)
	if safe_distance > 0.01:
		global_position += toward_impact.normalized() * safe_distance

func _flash_lightning_sprite() -> void:
	if _sprite == null:
		return
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color(0.62, 0.90, 1.45, 1.0), 0.04)
	tween.tween_property(_sprite, "modulate", Color(1.25, 1.25, 1.0, 1.0), 0.05)
	tween.tween_property(_sprite, "modulate", Color.WHITE, 0.14)

func _die(killer: Node) -> void:
	if not alive:
		return
	alive = false
	current_health = 0
	if killer != null and xp_reward > 0 and killer.has_method("add_xp"):
		killer.add_xp(xp_reward)
	emit_signal("died", self, killer)
	_on_died(killer)

func _on_died(_killer: Node) -> void:
	queue_free()

func _emit_damage_dealt(target: Node, amount: int, is_crit: bool) -> void:
	damage_dealt.emit(target, amount, is_crit)

func _on_invulnerability_timeout() -> void:
	can_take_damage = true

func _is_difficulty_scaled_enemy() -> bool:
	return team_tag == &"enemy" or team_tag == &"boss"

func _recalculate_stats(reset_xp_threshold: bool = false) -> void:
	var level_offset := maxi(0, level - 1)
	var health_value := float(base_max_health) + (float(health_growth) * float(level_offset))
	var attack_value := float(base_attack) + (float(attack_growth) * float(level_offset))
	var defense_value := float(base_defense) + (float(defense_growth) * float(level_offset))
	var speed_value := base_speed + (speed_growth * float(level_offset))
	if _is_difficulty_scaled_enemy():
		health_value *= global.get_enemy_health_multiplier()
		attack_value *= global.get_enemy_attack_multiplier()
		defense_value *= global.get_enemy_defense_multiplier()
		speed_value *= global.get_enemy_speed_multiplier()
	current_max_health = _clamp_positive_combat_int(health_value, 1)
	current_attack = _clamp_positive_combat_int(attack_value, 1)
	current_defense = maxi(0, _clamp_positive_combat_int(defense_value, 0))
	current_speed = speed_value
	current_crit_chance = clampf(base_crit_chance + (crit_growth * float(level_offset)), 0.0, 1.0)
	current_health = clampi(current_health, 0, current_max_health)
	if reset_xp_threshold:
		xp_to_next_level = maxi(1, base_xp_to_next_level)
	emit_signal("health_changed", current_health, current_max_health)

func _apply_knockback(source: Node, knockback_strength: float) -> void:
	if source == null or not is_instance_valid(source):
		return
	if knockback_strength <= 0.0 or not is_finite(knockback_strength):
		return
	var source_2d: Node2D = source as Node2D
	if source_2d == null:
		return
	var from_vector: Vector2 = global_position - source_2d.global_position
	if from_vector.length() <= 0.001:
		return
	var distance := minf(
		MAX_KNOCKBACK_DISTANCE,
		knockback_strength * (1.0 - clampf(knockback_resistance, 0.0, 0.95))
	)
	if distance <= 0.01:
		return
	var direction := from_vector.normalized()
	# Resolve knockback against terrain and actors before changing position. The
	# old direct position assignment let strong hits teleport slimes through cliffs.
	var safe_distance := _get_shape_motion_clearance(
		direction,
		distance,
		PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK,
		source_2d
	)
	if safe_distance <= 0.01:
		return
	global_position += direction * safe_distance

func _flash_sprite() -> void:
	if _sprite == null:
		return
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate", Color(1.0, 0.45, 0.45), 0.06)
	tween.tween_property(_sprite, "modulate", Color(1, 1, 1), 0.12)

func _spawn_damage_text(amount: int, is_crit: bool) -> void:
	if not floating_text_enabled:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var interval := DAMAGE_TEXT_HARD_INTERVAL if amount >= DAMAGE_TEXT_HARD_THRESHOLD else DAMAGE_TEXT_MIN_INTERVAL
	if now - _last_damage_text_at < interval:
		return
	_last_damage_text_at = now
	var label := Label.new()
	label.text = ("CRIT " if is_crit else "") + _format_compact_damage_text(amount)
	label.z_index = 200
	label.position = Vector2(-14, -24)
	add_child(label)

	var tween := create_tween()
	tween.tween_property(label, "position", label.position + Vector2(0, -22), 0.5)
	tween.parallel().tween_property(label, "modulate", Color(1, 1, 1, 0), 0.5)
	tween.finished.connect(func():
		if is_instance_valid(label):
			label.queue_free()
	)

func _format_compact_damage_text(amount: int) -> String:
	if amount >= 1000000000:
		return "%.1fB" % (float(amount) / 1000000000.0)
	if amount >= 1000000:
		return "%.1fM" % (float(amount) / 1000000.0)
	if amount >= 1000:
		return "%.1fK" % (float(amount) / 1000.0)
	return str(amount)

func _clamp_positive_combat_int(value: float, minimum: int = 1) -> int:
	if not is_finite(value):
		return MAX_COMBAT_INT
	if value >= float(MAX_COMBAT_INT):
		return MAX_COMBAT_INT
	if value <= float(minimum):
		return minimum
	return int(round(value))

func _scale_combat_int(value: int, multiplier: float, minimum: int = 1) -> int:
	return _clamp_positive_combat_int(float(maxi(minimum, value)) * multiplier, minimum)

func _coerce_combat_int(value: Variant, minimum: int = 1) -> int:
	if value is int:
		return clampi(value as int, minimum, MAX_COMBAT_INT)
	if value is float:
		return _clamp_positive_combat_int(value as float, minimum)
	if value is String:
		var text := String(value)
		if text.is_valid_float():
			return _clamp_positive_combat_int(text.to_float(), minimum)
		if text.is_valid_int():
			return clampi(text.to_int(), minimum, MAX_COMBAT_INT)
	return minimum

func _update_healthbar(in_combat: bool) -> void:
	if _healthbar == null:
		return
	_healthbar.max_value = current_max_health
	_healthbar.value = current_health
	_healthbar.visible = in_combat and alive and current_health < current_max_health
