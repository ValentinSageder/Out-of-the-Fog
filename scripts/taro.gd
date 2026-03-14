extends "res://scripts/combatant.gd"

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
@export_range(0.1, 0.9, 0.01) var safe_sector_ratio: float = 0.25 # 1/4 green for Taro
@export var ring_black_color: Color = Color(0, 0, 0, 0.35)
@export var ring_green_color: Color = Color(0.2, 1.0, 0.2, 0.45)
@export var enforce_safe_sector_hits: bool = false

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
var _last_position: Vector2
var _stuck_frames: int = 0
var _combo_stunned: bool = false
var _combo_rng := RandomNumberGenerator.new()

var _safe_sector_center: float = 0.0
var _safe_hit_consumed: bool = false
var _retaliation_unlocked: bool = false
var _zone_rng := RandomNumberGenerator.new()
var _player_was_in_black_sector: bool = false

func _ready() -> void:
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

	_attack_timer.timeout.connect(_on_attack_cooldown_timeout)
	damage_taken.connect(_on_damage_taken_for_combo)

	_connect_runtime_signals()
	_validate_collision_setup()
	_last_position = global_position
	_play_idle()
	_update_healthbar(false)

func _physics_process(_delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return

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
		# On entering black sector, Taro can auto retaliate.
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

	if phase == 2:
		if not retreating and randi() % 120 == 0:
			retreating = true
		if retreating:
			if distance < retreat_range:
				velocity = -direction * speed
				_apply_stuck_recovery(-direction)
				_play_walk(-direction)
			else:
				retreating = false
				velocity = Vector2.ZERO
		else:
			_process_chase(direction, distance, speed)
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
	if enforce_safe_sector_hits and source != null and source.has_method("get_team") and source.get_team() == &"player":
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
		# Always rotate on successful player hits.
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

	# One retaliation per successful player hit.
	_retaliation_unlocked = false
	_safe_hit_consumed = false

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
		retreating = false
		if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("back_attack"):
			$AnimatedSprite2D.play("back_attack")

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

func _play_idle() -> void:
	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("front_idle")

func _play_walk(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_walk")
		$AnimatedSprite2D.flip_h = direction.x < 0
	else:
		if direction.y < 0:
			$AnimatedSprite2D.play("back_walk")
		else:
			$AnimatedSprite2D.play("front_walk")

func _play_attack(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_attack")
		$AnimatedSprite2D.flip_h = direction.x < 0
	else:
		if direction.y < 0:
			$AnimatedSprite2D.play("back_attack")
		else:
			$AnimatedSprite2D.play("front_attack")

func _update_healthbar(in_combat: bool) -> void:
	if not has_node("healthbar"):
		return
	$healthbar.max_value = current_max_health
	$healthbar.value = current_health
	$healthbar.visible = alive and in_combat

func enemy() -> void:
	pass

func _on_died(_killer: Node) -> void:
	velocity = Vector2.ZERO
	is_attacking = false
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
		_death_timer.start()
	else:
		queue_free()

func _on_death_timeout() -> void:
	queue_free()
