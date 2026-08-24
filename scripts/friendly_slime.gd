extends "res://scripts/enemy.gd"

const TARGET_SEARCH_RADIUS := 520.0
const POWER_REFRESH_INTERVAL := 1.0
const TARGET_REFRESH_MIN := 0.14
const TARGET_REFRESH_MAX := 0.26
const PATH_REFRESH_INTERVAL := 0.08
const STEERING_REFRESH_INTERVAL := 0.05
const WANDER_RADIUS_MIN := 18.0
const WANDER_RADIUS_MAX := 112.0
const WANDER_REPATH_MIN := 0.8
const WANDER_REPATH_MAX := 1.9
const MAGE_SPECIAL_EXPLOSION_RADIUS := 110.0
const MAGE_SPECIAL_EXPLOSION_DAMAGE_RATIO := 0.05
const MAGMA_SPECIAL_ATTACK_MULT := 1.30
const MAGMA_SPECIAL_HEALTH_MULT := 0.92
const WIND_SPECIAL_SPEED_MULT := 1.28
const WIND_SPECIAL_RANGE_BONUS := 20.0
const POISON_SPECIAL_HEALTH_MULT := 1.18
const POISON_SPECIAL_DEFENSE_MULT := 1.30
const POISON_SPECIAL_ATTACK_MULT := 0.88

var owner_player: Node2D = null
var summon_power_level: int = 1
var summon_index: int = 0
var summon_multiplier: int = 1
var summon_kind: StringName = &"army"
var _target_enemy: Node2D = null
var _power_refresh_cooldown: float = 0.0
var _wander_rng := RandomNumberGenerator.new()
var _wander_target: Vector2 = Vector2.ZERO
var _wander_repath_cooldown: float = 0.0
var _target_refresh_cooldown: float = 0.0
var _path_refresh_cooldown: float = 0.0
var _steering_refresh_cooldown: float = 0.0
var _cached_path_direction: Vector2 = Vector2.ZERO
var _cached_steering_direction: Vector2 = Vector2.ZERO

func _ensure_friendly_alignment() -> void:
	team_tag = &"player"
	set_meta("is_friendly_summon", true)
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	if is_in_group("enemy"):
		remove_from_group("enemy")
	if not is_in_group("friendly_summon"):
		add_to_group("friendly_summon")

func _ready() -> void:
	_wander_rng.randomize()
	base_max_health = 90
	base_attack = 10
	base_defense = 2
	base_speed = 112.0
	base_crit_chance = 0.0
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 0
	attack_range = 26.0
	can_dash_toward_player = false
	invulnerability_duration = 0.12
	_ensure_friendly_alignment()
	super._ready()
	_ensure_friendly_alignment()
	_apply_friendly_setup()

func configure_friendly_slime(owner: Node2D, player_level: int, index_value: int = 0, power_multiplier: int = 1, summon_kind_value: StringName = &"army") -> void:
	owner_player = owner
	summon_power_level = maxi(1, player_level)
	summon_index = maxi(0, index_value)
	summon_multiplier = clampi(power_multiplier, 1, 6)
	summon_kind = summon_kind_value
	_ensure_friendly_alignment()
	_wander_target = global_position
	_wander_repath_cooldown = 0.0
	_target_refresh_cooldown = 0.0
	_path_refresh_cooldown = 0.0
	_steering_refresh_cooldown = 0.0
	if is_inside_tree():
		_apply_friendly_setup()

func _apply_friendly_setup() -> void:
	_ensure_friendly_alignment()
	ring_width = 0.0
	ring_radius = 0.0
	ring_black_color = Color(0.0, 0.0, 0.0, 0.0)
	ring_green_color = Color(0.0, 0.0, 0.0, 0.0)
	var level_mult := 1.0 + (float(maxi(1, summon_power_level) - 1) * 0.03)
	var owner_attack := 0
	var owner_defense := 0
	var owner_max_health := 0
	var owner_speed := 0.0
	if owner_player != null and is_instance_valid(owner_player):
		owner_attack = int(owner_player.get("current_attack"))
		owner_defense = int(owner_player.get("current_defense"))
		owner_max_health = int(owner_player.get("current_max_health"))
		owner_speed = float(owner_player.call("_get_effective_speed")) if owner_player.has_method("_get_effective_speed") else float(owner_player.get("current_speed"))
	var stat_scale := 1.0
	var speed_scale := 1.0
	var attack_scale := 1.0
	var defense_scale := 1.0
	var extra_range := 0.0
	var sprite_color := Color(0.80, 1.12, 0.92, 1.0)
	base_max_health = maxi(110, int(round((90.0 * level_mult) + (float(owner_max_health) * 0.22)))) * summon_multiplier
	base_attack = maxi(10, int(round((10.0 + (float(summon_power_level) * 0.40) + (float(owner_attack) * 0.30)))) * summon_multiplier)
	base_defense = maxi(2, int(round((2.0 + (float(summon_power_level) * 0.08) + (float(owner_defense) * 0.22)))) * summon_multiplier)
	base_speed = (112.0 + minf(54.0, float(summon_power_level) * 0.22) + minf(80.0, owner_speed * 0.12)) * lerpf(1.0, 1.25, float(summon_multiplier - 1) / 5.0)
	attack_range = 26.0 + minf(18.0, float(summon_power_level) * 0.08) + minf(22.0, float(owner_attack) * 0.02)
	if summon_kind == &"mage_special":
		stat_scale = 0.72
		speed_scale = 0.90
		sprite_color = Color(0.62, 0.90, 1.18, 1.0)
	elif summon_kind == &"magma_special":
		stat_scale = MAGMA_SPECIAL_HEALTH_MULT
		attack_scale = MAGMA_SPECIAL_ATTACK_MULT
		speed_scale = 0.96
		sprite_color = Color(1.25, 0.62, 0.34, 1.0)
	elif summon_kind == &"wind_special":
		speed_scale = WIND_SPECIAL_SPEED_MULT
		extra_range = WIND_SPECIAL_RANGE_BONUS
		sprite_color = Color(0.78, 1.26, 0.88, 1.0)
	elif summon_kind == &"poison_special":
		stat_scale = POISON_SPECIAL_HEALTH_MULT
		attack_scale = POISON_SPECIAL_ATTACK_MULT
		defense_scale = POISON_SPECIAL_DEFENSE_MULT
		speed_scale = 0.94
		sprite_color = Color(0.86, 1.05, 0.42, 1.0)
	base_max_health = maxi(1, int(round(float(base_max_health) * stat_scale)))
	base_attack = maxi(1, int(round(float(base_attack) * stat_scale * attack_scale)))
	base_defense = maxi(0, int(round(float(base_defense) * stat_scale * defense_scale)))
	base_speed *= speed_scale
	attack_range += extra_range
	level = 1
	_recalculate_stats(false)
	current_health = current_max_health
	_update_healthbar(false)
	if has_node("AnimatedSprite2D"):
		var sprite := $AnimatedSprite2D as AnimatedSprite2D
		sprite.modulate = sprite_color
		sprite.scale = Vector2.ONE * 0.92
	queue_redraw()

func _draw() -> void:
	return

func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return
	_cleanup_owner_reference()
	_power_refresh_cooldown -= delta
	if _power_refresh_cooldown <= 0.0:
		_power_refresh_cooldown = POWER_REFRESH_INTERVAL
		_refresh_from_owner_power()
	_target_refresh_cooldown -= delta
	if _should_refresh_target():
		var refreshed_target := _find_best_target()
		if refreshed_target != _target_enemy:
			_path_refresh_cooldown = 0.0
			_steering_refresh_cooldown = 0.0
		_target_enemy = refreshed_target
		_target_refresh_cooldown = _wander_rng.randf_range(TARGET_REFRESH_MIN, TARGET_REFRESH_MAX)
	if _target_enemy != null and is_instance_valid(_target_enemy):
		var to_enemy := _target_enemy.global_position - global_position
		var distance := to_enemy.length()
		_path_refresh_cooldown -= delta
		if _path_refresh_cooldown <= 0.0 or _cached_path_direction == Vector2.ZERO:
			_cached_path_direction = _get_world_path_direction(_target_enemy.global_position, _target_enemy)
			_path_refresh_cooldown = PATH_REFRESH_INTERVAL
		var direction := _cached_path_direction
		if distance > attack_range:
			velocity = direction * current_speed
			_apply_stuck_recovery(direction)
			_play_walk_animation(direction)
		else:
			velocity = Vector2.ZERO
			_try_attack()
	else:
		_cached_path_direction = Vector2.ZERO
		_wander_randomly(delta)
	_move_friendly_and_slide(delta)

func _move_friendly_and_slide(delta: float) -> void:
	_steering_refresh_cooldown -= delta
	if collision_avoidance_enabled and velocity.length_squared() > 0.01:
		if _steering_refresh_cooldown <= 0.0 or _cached_steering_direction == Vector2.ZERO:
			var steered_velocity := _get_collision_aware_velocity(velocity, _target_enemy)
			_cached_steering_direction = steered_velocity.normalized()
			_steering_refresh_cooldown = STEERING_REFRESH_INTERVAL
		if _cached_steering_direction != Vector2.ZERO:
			velocity = _cached_steering_direction * velocity.length()
		else:
			velocity = Vector2.ZERO
	else:
		_cached_steering_direction = Vector2.ZERO
	move_and_slide()

func _refresh_from_owner_power() -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		return
	var owner_level := maxi(1, int(owner_player.get("level")))
	var owner_multiplier := 1
	if owner_player.has_method("_get_slime_army_power_multiplier"):
		owner_multiplier = int(owner_player.call("_get_slime_army_power_multiplier"))
	summon_power_level = owner_level
	summon_multiplier = clampi(owner_multiplier, 1, 6)
	var hp_ratio := 1.0
	if current_max_health > 0:
		hp_ratio = clampf(float(current_health) / float(current_max_health), 0.0, 1.0)
	_apply_friendly_setup()
	current_health = maxi(1, int(round(float(current_max_health) * hp_ratio)))
	_update_healthbar(false)

func _cleanup_owner_reference() -> void:
	if owner_player != null and is_instance_valid(owner_player):
		return
	owner_player = null

func _should_refresh_target() -> bool:
	var maximum_distance_squared := TARGET_SEARCH_RADIUS * 1.15
	maximum_distance_squared *= maximum_distance_squared
	if _target_refresh_cooldown > 0.0:
		if _target_enemy == null or not is_instance_valid(_target_enemy):
			return true
		if _target_enemy.has_method("is_alive") and not _target_enemy.is_alive():
			return true
		if global_position.distance_squared_to(_target_enemy.global_position) > maximum_distance_squared:
			return true
		return false
	return true

func _find_best_target() -> Node2D:
	var best: Node2D = null
	var best_distance_squared := INF
	var search_radius_squared := TARGET_SEARCH_RADIUS * TARGET_SEARCH_RADIUS
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if not (node is Node2D):
			continue
		var candidate := node as Node2D
		if candidate == self or not is_instance_valid(candidate):
			continue
		if not candidate.has_method("get_team") or candidate.get_team() == &"player":
			continue
		if candidate.has_method("is_alive") and not candidate.is_alive():
			continue
		var distance_squared := global_position.distance_squared_to(candidate.global_position)
		if distance_squared > search_radius_squared or distance_squared >= best_distance_squared:
			continue
		best_distance_squared = distance_squared
		best = candidate
	return best

func _wander_randomly(delta: float) -> void:
	_wander_repath_cooldown -= delta
	if _wander_repath_cooldown <= 0.0 or global_position.distance_to(_wander_target) <= 10.0:
		var angle := _wander_rng.randf_range(0.0, TAU)
		var distance := _wander_rng.randf_range(WANDER_RADIUS_MIN, WANDER_RADIUS_MAX)
		_wander_target = global_position + (Vector2.RIGHT.rotated(angle) * distance)
		_wander_repath_cooldown = _wander_rng.randf_range(WANDER_REPATH_MIN, WANDER_REPATH_MAX)
	var to_target := _wander_target - global_position
	var distance_to_target := to_target.length()
	if distance_to_target <= 8.0:
		velocity = Vector2.ZERO
		_play_idle_animation()
		return
	var direction := to_target / maxf(distance_to_target, 0.001)
	velocity = direction * (current_speed * 0.72)
	_play_walk_animation(direction)

func _try_attack() -> void:
	if _target_enemy == null or not is_instance_valid(_target_enemy):
		return
	if global_position.distance_to(_target_enemy.global_position) > attack_range:
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	if not _target_enemy.has_method("take_damage"):
		return
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("attack"):
		$AnimatedSprite2D.play("attack")
	var payload := make_damage_payload(_target_enemy, 0, 12.0)
	_target_enemy.take_damage(payload)
	_attack_timer.start()

func take_damage(damage_info: Dictionary) -> int:
	var adjusted := damage_info.duplicate(true)
	if owner_player != null and is_instance_valid(owner_player) and owner_player.has_method("get_active_tank_shared_damage_reduction"):
		var shared_reduction := float(owner_player.get_active_tank_shared_damage_reduction())
		if shared_reduction > 0.0:
			var scaled_damage := maxi(1, int(round(float(int(adjusted.get("base_damage", 1))) * (1.0 - clampf(shared_reduction, 0.0, 0.9)))))
			adjusted["base_damage"] = scaled_damage
	return super.take_damage(adjusted)

func _explode_mage_special() -> void:
	if summon_kind != &"mage_special":
		return
	var explosion_radius_squared := MAGE_SPECIAL_EXPLOSION_RADIUS * MAGE_SPECIAL_EXPLOSION_RADIUS
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if not (node is Node2D):
			continue
		var target := node as Node2D
		if target == self or not is_instance_valid(target):
			continue
		if target.has_method("get_team") and target.get_team() == &"player":
			continue
		if global_position.distance_squared_to(target.global_position) > explosion_radius_squared:
			continue
		if not target.has_method("take_damage"):
			continue
		var total_health := int(target.get("current_max_health"))
		var payload := make_damage_payload(target, 0, 18.0)
		payload["base_damage"] = maxi(1, int(round(float(maxi(1, total_health)) * MAGE_SPECIAL_EXPLOSION_DAMAGE_RATIO)))
		target.take_damage(payload)

func _on_died(_killer: Node) -> void:
	_explode_mage_special()
	queue_free()
