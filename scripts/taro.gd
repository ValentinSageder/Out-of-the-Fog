extends "res://scripts/combatant.gd"

@export var taro_level: int = 1
@export var is_slayer_summon: bool = false

@export var phase2_speed_bonus: float = 26.0
@export var attack_range: float = 34.0
@export var retreat_range: float = 110.0
@export var detection_layer_mask: int = 3
@export var stuck_frame_threshold: int = 14
@export_range(0.0, 1.0, 0.01) var combo_stun_chance: float = 0.28
@export var combo_stun_duration: float = 2.0

@export_group("Fight Ring")
@export var ring_radius: float = 44.0
@export var ring_width: float = 10.0
@export_range(0.1, 0.9, 0.01) var safe_sector_ratio: float = 0.25
@export var ring_black_color: Color = Color(0, 0, 0, 0.35)
@export var ring_green_color: Color = Color(0.2, 1.0, 0.2, 0.45)
@export var enforce_safe_sector_hits: bool = false

@export_group("Miniboss Ranged")
@export var long_vision_range: float = 340.0
@export var ranged_attack_range: float = 260.0
@export var black_ray_speed: float = 260.0
@export var black_ray_bonus_damage: int = 10
@export var black_ray_hit_radius: float = 12.0
@export var black_ray_lifetime: float = 2.8
@export var black_ray_cooldown_base: float = 1.7

@export_group("Miniboss Black Holes")
@export var black_hole_radius: float = 30.0
@export var black_hole_lifetime: float = 4.2
@export var black_hole_tick_interval: float = 0.28
@export var black_hole_damage_bonus: int = 12
@export var black_hole_cooldown_base: float = 6.2
@export var black_hole_count_base: int = 2

@export_group("Miniboss Red Circles")
@export var red_circle_radius: float = 40.0
@export var red_circle_telegraph_time: float = 0.8
@export var red_circle_lifetime: float = 1.4
@export var red_circle_damage_bonus: int = 20

var player: Node2D = null
var phase: int = 1
var retreating: bool = false
var is_attacking: bool = false
var player_in_attack_zone: bool = false

var _detection_area: Area2D = null
var _enemy_hitbox: Area2D = null
var _attack_timer: Timer
var _death_timer: Timer
var _combo_stun_timer: Timer
var _ranged_timer: Timer
var _black_hole_timer: Timer
var _red_circle_timer: Timer
var _last_position: Vector2
var _stuck_frames: int = 0
var _combo_stunned: bool = false
var _combo_rng := RandomNumberGenerator.new()
var _ability_rng := RandomNumberGenerator.new()

var _safe_sector_center: float = 0.0
var _safe_hit_consumed: bool = false
var _retaliation_unlocked: bool = false
var _zone_rng := RandomNumberGenerator.new()
var _player_was_in_black_sector: bool = false
var _black_rays: Array[Dictionary] = []
var _black_holes: Array[Dictionary] = []
var _red_circles: Array[Dictionary] = []
var _enrage_started: bool = false
var _enrage_elapsed: float = 0.0
var _enrage_black_start: int = 10
var _enrage_red_start: int = 10
var _initialized: bool = false

func _ready() -> void:
	if not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	team_tag = &"enemy"
	base_max_health = 260
	base_attack = 22
	base_defense = 7
	base_speed = 78.0
	base_crit_chance = 0.05
	health_growth = 20
	attack_growth = 4
	defense_growth = 2
	speed_growth = 1.8
	crit_growth = 0.004
	xp_reward = 70
	invulnerability_duration = 0.5
	super._ready()
	current_health = current_max_health
	_combo_rng.randomize()
	_zone_rng.randomize()
	_ability_rng.randomize()
	_roll_safe_sector()

	if has_node("detection_area"):
		_detection_area = $detection_area
	if has_node("enemy_hitbox"):
		_enemy_hitbox = $enemy_hitbox

	if has_node("deal_damage_cooldown"):
		_attack_timer = $deal_damage_cooldown
	else:
		_attack_timer = Timer.new()
		_attack_timer.one_shot = true
		_attack_timer.wait_time = 0.33
		add_child(_attack_timer)

	if has_node("take_damage_cooldown"):
		var take_damage_timer: Timer = $take_damage_cooldown
		take_damage_timer.one_shot = true
		take_damage_timer.wait_time = invulnerability_duration

	_death_timer = Timer.new()
	_death_timer.one_shot = true
	_death_timer.wait_time = 0.8
	add_child(_death_timer)
	_death_timer.timeout.connect(_on_death_timeout)

	_combo_stun_timer = Timer.new()
	_combo_stun_timer.one_shot = true
	_combo_stun_timer.wait_time = combo_stun_duration
	add_child(_combo_stun_timer)
	_combo_stun_timer.timeout.connect(_on_combo_stun_timeout)

	_ranged_timer = Timer.new()
	_ranged_timer.one_shot = true
	_ranged_timer.wait_time = black_ray_cooldown_base
	add_child(_ranged_timer)

	_black_hole_timer = Timer.new()
	_black_hole_timer.one_shot = true
	_black_hole_timer.wait_time = black_hole_cooldown_base
	add_child(_black_hole_timer)

	_red_circle_timer = Timer.new()
	_red_circle_timer.one_shot = true
	_red_circle_timer.wait_time = 2.4
	add_child(_red_circle_timer)

	_attack_timer.timeout.connect(_on_attack_cooldown_timeout)
	damage_taken.connect(_on_damage_taken_for_combo)

	_connect_runtime_signals()
	_validate_collision_setup()
	_last_position = global_position
	_play_idle()
	_apply_taro_level_scaling()
	_configure_detection_radius()
	_update_healthbar(false)
	_initialized = true

func set_taro_level(new_level: int, quest_summon: bool = false) -> void:
	taro_level = clampi(new_level, 1, 5)
	is_slayer_summon = quest_summon
	if _initialized:
		_apply_taro_level_scaling()
		_configure_detection_radius()

func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return

	_update_black_rays(delta)
	_update_black_holes(delta)
	_update_red_circles(delta)
	_check_phase_change()
	_update_healthbar(player != null)

	if player == null or not is_instance_valid(player) or (player.has_method("is_alive") and not player.is_alive()):
		player = null
		is_attacking = false
		player_in_attack_zone = false
		_retaliation_unlocked = false
		_safe_hit_consumed = false
		_player_was_in_black_sector = false
		velocity = Vector2.ZERO
		_play_idle()
		move_and_slide()
		return

	var in_black_sector_now: bool = _is_player_in_black_sector()
	if in_black_sector_now:
		_retaliation_unlocked = true
	if in_black_sector_now and not _player_was_in_black_sector:
		_retaliation_unlocked = true
		_try_attack((player.global_position - global_position).normalized())
	_player_was_in_black_sector = in_black_sector_now

	if is_attacking or _combo_stunned:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_player: Vector2 = player.global_position - global_position
	var distance: float = to_player.length()
	var direction: Vector2 = Vector2.ZERO if distance <= 0.001 else to_player.normalized()
	var speed: float = current_speed if phase == 1 else (current_speed + phase2_speed_bonus)

	var did_ranged_attack := false
	if distance <= ranged_attack_range and distance > attack_range * 1.25:
		did_ranged_attack = _try_ranged_attack(direction)

	if _enrage_started:
		_enrage_elapsed += delta
		_update_enrage_spam()
	elif taro_level >= 2 and distance <= (ranged_attack_range + 80.0):
		_try_spawn_black_holes()
	if (not _enrage_started) and taro_level >= 3 and distance <= (ranged_attack_range + 110.0):
		_try_spawn_red_circles()

	if phase == 2:
		if not _enrage_started and not retreating and randi() % 120 == 0:
			retreating = true
		if retreating:
			if _enrage_started or distance < retreat_range:
				var flee_speed := speed * (1.0 if not _enrage_started else 1.15)
				velocity = -direction * flee_speed
				_apply_stuck_recovery(-direction)
				_play_walk(-direction)
			else:
				retreating = false
				velocity = Vector2.ZERO
		elif did_ranged_attack and distance > attack_range * 1.6:
			velocity = Vector2.ZERO
			_play_idle()
		else:
			_process_chase(direction, distance, speed)
	elif did_ranged_attack and distance > attack_range * 1.6:
		velocity = Vector2.ZERO
		_play_idle()
	else:
		_process_chase(direction, distance, speed)

	move_and_slide()

func _draw() -> void:
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 64, ring_black_color, ring_width, true)
	var half_arc: float = TAU * safe_sector_ratio * 0.5
	var start_angle: float = _safe_sector_center - half_arc
	var end_angle: float = _safe_sector_center + half_arc
	_draw_wrapped_arc(start_angle, end_angle, ring_green_color)

func _draw_wrapped_arc(start_angle: float, end_angle: float, color: Color) -> void:
	var s: float = wrapf(start_angle, 0.0, TAU)
	var e: float = wrapf(end_angle, 0.0, TAU)
	if s <= e:
		draw_arc(Vector2.ZERO, ring_radius, s, e, 32, color, ring_width, true)
	else:
		draw_arc(Vector2.ZERO, ring_radius, s, TAU, 32, color, ring_width, true)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, e, 32, color, ring_width, true)

func _roll_safe_sector() -> void:
	var delta_angle: float = deg_to_rad(_zone_rng.randf_range(30.0, 330.0))
	_safe_sector_center = wrapf(_safe_sector_center + delta_angle, 0.0, TAU)
	queue_redraw()

func _is_position_in_safe_sector(world_pos: Vector2) -> bool:
	var dir: Vector2 = world_pos - global_position
	if dir.length() <= 0.001:
		return false
	if not _is_within_ring_distance(world_pos):
		return false
	var angle: float = wrapf(dir.angle(), -PI, PI)
	var center: float = wrapf(_safe_sector_center, -PI, PI)
	var delta: float = wrapf(angle - center, -PI, PI)
	var half_arc: float = TAU * safe_sector_ratio * 0.5
	return abs(delta) <= half_arc

func _is_within_ring_distance(world_pos: Vector2) -> bool:
	var dist: float = global_position.distance_to(world_pos)
	return dist <= (ring_radius + ring_width)

func _is_player_in_black_sector() -> bool:
	if player == null:
		return false
	if not _is_within_ring_distance(player.global_position):
		return false
	return not _is_position_in_safe_sector(player.global_position)

func take_damage(damage_info: Dictionary) -> int:
	var source: Node = damage_info.get("source", null)
	var source_is_player: bool = source != null and source.has_method("get_team") and source.get_team() == &"player"
	if enforce_safe_sector_hits and source_is_player:
		var source_2d: Node2D = source as Node2D
		if source_2d == null:
			return 0
		if _safe_hit_consumed:
			return 0
		if not _is_position_in_safe_sector(source_2d.global_position):
			return 0
		_safe_hit_consumed = true
		_retaliation_unlocked = true
	var dealt: int = super.take_damage(damage_info)
	if source_is_player and dealt > 0:
		_roll_safe_sector()
	return dealt

func _process_chase(direction: Vector2, distance: float, speed: float) -> void:
	if distance > attack_range and not player_in_attack_zone:
		velocity = direction * speed
		_apply_stuck_recovery(direction)
		_play_walk(direction)
	else:
		velocity = Vector2.ZERO
		_try_attack(direction)

func _connect_runtime_signals() -> void:
	if _detection_area != null:
		var enter_call := Callable(self, "_on_detection_area_body_entered")
		var exit_call := Callable(self, "_on_detection_area_body_exited")
		if not _detection_area.body_entered.is_connected(enter_call):
			_detection_area.body_entered.connect(enter_call)
		if not _detection_area.body_exited.is_connected(exit_call):
			_detection_area.body_exited.connect(exit_call)

	if _enemy_hitbox != null:
		var enter_hit_call := Callable(self, "_on_enemy_hitbox_body_entered")
		var exit_hit_call := Callable(self, "_on_enemy_hitbox_body_exited")
		if not _enemy_hitbox.body_entered.is_connected(enter_hit_call):
			_enemy_hitbox.body_entered.connect(enter_hit_call)
		if not _enemy_hitbox.body_exited.is_connected(exit_hit_call):
			_enemy_hitbox.body_exited.connect(exit_hit_call)

func _validate_collision_setup() -> void:
	collision_layer = 2
	collision_mask = 1
	if _detection_area != null:
		_detection_area.collision_mask = detection_layer_mask
	if _enemy_hitbox != null:
		_enemy_hitbox.collision_mask = detection_layer_mask

func _configure_detection_radius() -> void:
	if _detection_area == null:
		return
	for child in _detection_area.get_children():
		if child is CollisionShape2D:
			var shape_node := child as CollisionShape2D
			if shape_node.shape is CircleShape2D:
				var circle := shape_node.shape as CircleShape2D
				circle.radius = maxf(long_vision_range, circle.radius)

func _on_detection_area_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body.has_method("get_team") and body.get_team() == &"player":
		player = body
	elif body.name.to_lower().find("player") != -1:
		player = body

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == player:
		player = null
		player_in_attack_zone = false
		is_attacking = false
		_retaliation_unlocked = false
		_safe_hit_consumed = false
		_player_was_in_black_sector = false

func _on_enemy_hitbox_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body == player or (body.has_method("get_team") and body.get_team() == &"player"):
		player = body
		player_in_attack_zone = true

func _on_enemy_hitbox_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_attack_zone = false

func _try_attack(direction: Vector2) -> void:
	if player == null:
		return
	if _combo_stunned:
		return
	if not _retaliation_unlocked:
		return
	if not _attack_timer.is_stopped():
		return
	if not player.has_method("take_damage"):
		return

	is_attacking = true
	var payload := make_damage_payload(player, 8 if phase == 2 else 0, 0.0)
	player.take_damage(payload)
	_play_attack(direction)
	_attack_timer.start()

	_retaliation_unlocked = false
	_safe_hit_consumed = false

func _try_ranged_attack(direction: Vector2) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if _ranged_timer != null and not _ranged_timer.is_stopped():
		return false
	if direction.length() <= 0.001:
		return false

	var ray_count := 1
	if taro_level >= 3:
		ray_count = 2
	if taro_level >= 5:
		ray_count = 3
	var spread := 0.16
	for i in range(ray_count):
		var offset := (float(i) - (float(ray_count) / 2.0)) * spread
		var dir := direction.rotated(offset).normalized()
		_spawn_black_ray(dir)

	if _ranged_timer != null:
		var cooldown_scale := maxf(0.45, 1.0 - (float(taro_level - 1) * 0.08))
		_ranged_timer.wait_time = black_ray_cooldown_base * cooldown_scale
		_ranged_timer.start()
	return true

func _spawn_black_ray(direction: Vector2) -> void:
	var ray_node := Node2D.new()
	ray_node.z_as_relative = false
	ray_node.z_index = 190
	get_parent().add_child(ray_node)
	ray_node.global_position = global_position

	var line := Line2D.new()
	line.width = 5.0
	line.default_color = Color(0.02, 0.02, 0.02, 0.98)
	line.antialiased = true
	line.points = PackedVector2Array([Vector2(-8, 0), Vector2(14, 0)])
	ray_node.add_child(line)
	ray_node.rotation = direction.angle()

	_black_rays.append({
		"node": ray_node,
		"velocity": direction * black_ray_speed,
		"age": 0.0,
	})

func _update_black_rays(delta: float) -> void:
	if _black_rays.is_empty():
		return
	for i in range(_black_rays.size() - 1, -1, -1):
		var r := _black_rays[i]
		var node: Node2D = r.get("node", null)
		if node == null or not is_instance_valid(node):
			_black_rays.remove_at(i)
			continue
		var ray_velocity: Vector2 = r.get("velocity", Vector2.ZERO)
		var age: float = float(r.get("age", 0.0)) + delta
		node.global_position += ray_velocity * delta

		if player != null and is_instance_valid(player):
			if node.global_position.distance_to(player.global_position) <= black_ray_hit_radius:
				if player.has_method("take_damage"):
					player.take_damage(make_damage_payload(player, black_ray_bonus_damage + (taro_level - 1) * 4, 0.0))
				node.queue_free()
				_black_rays.remove_at(i)
				continue

		if age >= black_ray_lifetime:
			node.queue_free()
			_black_rays.remove_at(i)
		else:
			r["age"] = age
			_black_rays[i] = r

func _try_spawn_black_holes() -> void:
	if taro_level < 2:
		return
	if player == null or not is_instance_valid(player):
		return
	if _black_hole_timer != null and not _black_hole_timer.is_stopped():
		return

	var count := black_hole_count_base + int(floor(float(taro_level - 2) * 0.5))
	count = clampi(count, black_hole_count_base, black_hole_count_base + 2)
	if taro_level == 3:
		count += 1
	for _i in range(count):
		var angle := _ability_rng.randf_range(0.0, TAU)
		var dist := _ability_rng.randf_range(42.0, 120.0)
		_spawn_black_hole(player.global_position + Vector2.RIGHT.rotated(angle) * dist)

	if _black_hole_timer != null:
		if taro_level == 3:
			_black_hole_timer.wait_time = 0.75
		else:
			var cooldown_scale := maxf(0.45, 1.0 - (float(taro_level - 1) * 0.10))
			_black_hole_timer.wait_time = black_hole_cooldown_base * cooldown_scale
		_black_hole_timer.start()

func _spawn_black_hole(center: Vector2) -> void:
	var node := Node2D.new()
	node.z_as_relative = false
	node.z_index = 160
	get_parent().add_child(node)
	node.global_position = center

	var poly := Polygon2D.new()
	poly.polygon = _make_circle_polygon(black_hole_radius, 28)
	poly.color = Color(0.02, 0.02, 0.02, 0.72)
	node.add_child(poly)

	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(0.18, 0.18, 0.18, 0.86)
	ring.closed = true
	ring.antialiased = true
	var points := PackedVector2Array()
	for j in range(28):
		var a := TAU * float(j) / 28.0
		points.append(Vector2(cos(a), sin(a)) * black_hole_radius)
	ring.points = points
	node.add_child(ring)

	_black_holes.append({
		"node": node,
		"age": 0.0,
		"tick": 0.0,
	})

func _try_spawn_red_circles() -> void:
	if taro_level < 3:
		return
	if player == null or not is_instance_valid(player):
		return
	if _red_circle_timer != null and not _red_circle_timer.is_stopped():
		return

	var count := taro_level - 2
	for _i in range(count):
		var angle := _ability_rng.randf_range(0.0, TAU)
		var dist := _ability_rng.randf_range(22.0, 90.0)
		_spawn_red_circle(player.global_position + Vector2.RIGHT.rotated(angle) * dist)

	if _red_circle_timer != null:
		if taro_level == 3:
			_red_circle_timer.wait_time = 2.2
		elif taro_level == 4:
			_red_circle_timer.wait_time = 1.6
		else:
			_red_circle_timer.wait_time = 1.1
		_red_circle_timer.start()

func _spawn_red_circle(center: Vector2) -> void:
	var node := Node2D.new()
	node.z_as_relative = false
	node.z_index = 170
	get_parent().add_child(node)
	node.global_position = center

	var poly := Polygon2D.new()
	poly.polygon = _make_circle_polygon(red_circle_radius, 32)
	poly.color = Color(1.0, 0.12, 0.12, 0.42)
	node.add_child(poly)

	var ring := Line2D.new()
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.0, 0.0, 0.96)
	ring.closed = true
	ring.antialiased = true
	var points := PackedVector2Array()
	for j in range(32):
		var a := TAU * float(j) / 32.0
		points.append(Vector2(cos(a), sin(a)) * red_circle_radius)
	ring.points = points
	node.add_child(ring)

	_red_circles.append({
		"node": node,
		"age": 0.0,
		"did_hit": false,
	})

func _update_black_holes(delta: float) -> void:
	if _black_holes.is_empty():
		return
	for i in range(_black_holes.size() - 1, -1, -1):
		var h := _black_holes[i]
		var node: Node2D = h.get("node", null)
		if node == null or not is_instance_valid(node):
			_black_holes.remove_at(i)
			continue
		var age := float(h.get("age", 0.0)) + delta
		var tick := float(h.get("tick", 0.0)) + delta
		if player != null and is_instance_valid(player):
			if player.global_position.distance_to(node.global_position) <= black_hole_radius and tick >= black_hole_tick_interval:
				if player.has_method("take_damage"):
					player.take_damage(make_damage_payload(player, black_hole_damage_bonus + (taro_level - 2) * 5, 0.0))
				tick = 0.0
		if age >= black_hole_lifetime:
			node.queue_free()
			_black_holes.remove_at(i)
		else:
			h["age"] = age
			h["tick"] = tick
			_black_holes[i] = h

func _update_red_circles(delta: float) -> void:
	if _red_circles.is_empty():
		return
	for i in range(_red_circles.size() - 1, -1, -1):
		var c := _red_circles[i]
		var node: Node2D = c.get("node", null)
		if node == null or not is_instance_valid(node):
			_red_circles.remove_at(i)
			continue
		var age := float(c.get("age", 0.0)) + delta
		var did_hit := bool(c.get("did_hit", false))
		var poly := node.get_child(0) as Polygon2D
		if poly != null:
			var telegraph_progress := clampf(age / maxf(0.01, red_circle_telegraph_time), 0.0, 1.0)
			poly.color = Color(1.0, 0.35, 0.35, 0.30).lerp(Color(1.0, 0.0, 0.0, 0.85), telegraph_progress)
		if not did_hit and age >= red_circle_telegraph_time:
			if player != null and is_instance_valid(player):
				if player.global_position.distance_to(node.global_position) <= red_circle_radius:
					if player.has_method("take_damage"):
						player.take_damage(make_damage_payload(player, red_circle_damage_bonus + (taro_level - 3) * 9, 0.0))
			did_hit = true
		if age >= red_circle_lifetime:
			node.queue_free()
			_red_circles.remove_at(i)
		else:
			c["age"] = age
			c["did_hit"] = did_hit
			_red_circles[i] = c

func _make_circle_polygon(radius_value: float, points_count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points_count):
		var a := TAU * float(i) / float(points_count)
		result.append(Vector2(cos(a), sin(a)) * radius_value)
	return result

func _on_attack_cooldown_timeout() -> void:
	is_attacking = false

func _on_damage_taken_for_combo(attacker: Node, _amount: int, _is_crit: bool) -> void:
	if attacker == null:
		return
	if not attacker.has_method("get_team"):
		return
	if attacker.get_team() != &"player":
		return
	if _combo_rng.randf() <= combo_stun_chance:
		_combo_stunned = true
		is_attacking = false
		velocity = Vector2.ZERO
		_play_idle()
		_combo_stun_timer.wait_time = combo_stun_duration
		_combo_stun_timer.start()

func _on_combo_stun_timeout() -> void:
	_combo_stunned = false

func _check_phase_change() -> void:
	if phase == 1 and current_health <= int(current_max_health * 0.5):
		phase = 2
		retreating = true
		_enrage_started = true
		_enrage_elapsed = 0.0
		_enrage_black_start = _ability_rng.randi_range(10, 20)
		_enrage_red_start = _ability_rng.randi_range(10, 20)
		if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("back_attack"):
			$AnimatedSprite2D.play("back_attack")

func _update_enrage_spam() -> void:
	if player == null or not is_instance_valid(player):
		return
	var growth := int(floor(_enrage_elapsed * 2.0))
	var target_black := mini(80, _enrage_black_start + growth)
	var target_red := mini(30, _enrage_red_start + growth)
	var missing_black := maxi(0, target_black - _black_holes.size())
	var missing_red := maxi(0, target_red - _red_circles.size())
	var spawn_black_now := mini(12, missing_black)
	var spawn_red_now := mini(8, missing_red)
	for _i in range(spawn_black_now):
		var angle := _ability_rng.randf_range(0.0, TAU)
		var dist := _ability_rng.randf_range(28.0, 150.0)
		_spawn_black_hole(player.global_position + Vector2.RIGHT.rotated(angle) * dist)
	for _j in range(spawn_red_now):
		var red_angle := _ability_rng.randf_range(0.0, TAU)
		var red_dist := _ability_rng.randf_range(20.0, 120.0)
		_spawn_red_circle(player.global_position + Vector2.RIGHT.rotated(red_angle) * red_dist)

func _apply_stuck_recovery(direction: Vector2) -> void:
	if velocity.length() < 0.1:
		_stuck_frames = 0
		_last_position = global_position
		return

	var moved_distance := global_position.distance_to(_last_position)
	if moved_distance < 0.45:
		_stuck_frames += 1
	else:
		_stuck_frames = 0
	_last_position = global_position

	if _stuck_frames >= stuck_frame_threshold:
		var side := Vector2(-direction.y, direction.x)
		if side.length() > 0.001:
			velocity = (direction + side * 0.95).normalized() * (current_speed + (phase2_speed_bonus if phase == 2 else 0.0))
		_stuck_frames = 0

func _apply_taro_level_scaling() -> void:
	taro_level = clampi(taro_level, 1, 5)
	_recalculate_stats(false)
	var level_offset := float(taro_level - 1)
	current_max_health = 500 * taro_level
	current_attack = maxi(1, int(round(float(current_attack) * (1.0 + (0.24 * level_offset)))))
	current_defense = maxi(0, current_defense + (2 * (taro_level - 1)))
	current_speed = current_speed * (1.0 + (0.08 * level_offset))
	phase2_speed_bonus = 26.0 + (6.0 * level_offset)
	combo_stun_chance = clampf(0.28 + (0.03 * level_offset), 0.0, 0.75)
	var player_multiplier := _get_player_strength_multiplier()
	if player_multiplier > 1.001:
		current_max_health = maxi(1, int(round(float(current_max_health) * player_multiplier)))
		current_attack = maxi(1, int(round(float(current_attack) * lerpf(1.0, player_multiplier, 0.60))))
		current_defense = maxi(0, int(round(float(current_defense) * lerpf(1.0, player_multiplier, 0.50))))
		current_speed = maxf(32.0, current_speed * lerpf(1.0, player_multiplier, 0.18))
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)

func _get_player_scaling_source() -> Node:
	if player != null and is_instance_valid(player):
		return player
	for node in get_tree().get_nodes_in_group("player"):
		if node != null and is_instance_valid(node):
			return node
	return null

func _get_player_strength_multiplier() -> float:
	var source := _get_player_scaling_source()
	if source == null:
		return 1.0
	var player_level := int(source.get("level"))
	var skill_total := int(source.get("health_skill_level")) + int(source.get("attack_skill_level")) + int(source.get("defense_skill_level")) + int(source.get("speed_skill_level")) + int(source.get("crit_skill_level"))
	skill_total += int(source.get("attack_speed_skill_level")) + int(source.get("crit_damage_skill_level")) + int(source.get("true_defense_skill_level")) + int(source.get("stamina_skill_level")) + int(source.get("regeneration_skill_level"))
	var rebirths := int(source.get("high_level_rebirth_count"))
	var combat_score := maxi(0, int(source.get("current_attack")) + int(source.get("current_defense")) + int(source.get("current_true_defense")) - 40)
	var multiplier := 1.0
	multiplier += maxf(0.0, float(player_level - 1) * 0.004)
	multiplier += float(skill_total) * 0.006
	multiplier += float(rebirths) * 0.10
	multiplier += float(combat_score) * 0.0015
	return clampf(multiplier, 1.0, 6.0)

func _play_idle() -> void:
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("front_idle")

func _play_walk(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_walk")
		$AnimatedSprite2D.flip_h = direction.x < 0
	elif direction.y < 0:
		$AnimatedSprite2D.play("back_walk")
	else:
		$AnimatedSprite2D.play("front_walk")

func _play_attack(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_attack")
		$AnimatedSprite2D.flip_h = direction.x < 0
	elif direction.y < 0:
		$AnimatedSprite2D.play("back_attack")
	else:
		$AnimatedSprite2D.play("front_attack")

func _clear_runtime_abilities() -> void:
	for r in _black_rays:
		var rnode: Node2D = r.get("node", null)
		if rnode != null and is_instance_valid(rnode):
			rnode.queue_free()
	_black_rays.clear()
	for h in _black_holes:
		var hnode: Node2D = h.get("node", null)
		if hnode != null and is_instance_valid(hnode):
			hnode.queue_free()
	_black_holes.clear()
	for c in _red_circles:
		var cnode: Node2D = c.get("node", null)
		if cnode != null and is_instance_valid(cnode):
			cnode.queue_free()
	_red_circles.clear()

func _on_died(killer: Node) -> void:
	var coin_reward := 5 * int(pow(2.0, float(taro_level - 1)))
	if killer != null and killer.has_method("add_coins"):
		killer.add_coins(coin_reward)
	global.record_taro_defeat(taro_level)
	_clear_runtime_abilities()
	velocity = Vector2.ZERO
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
		_death_timer.start()
	else:
		queue_free()

func _on_take_damage_cooldown_timeout() -> void:
	can_take_damage = true

func _on_death_timeout() -> void:
	queue_free()
#s
