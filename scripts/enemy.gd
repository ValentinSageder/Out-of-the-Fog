extends "res://scripts/combatant.gd"

@export var attack_range: float = 24.0
@export var detection_layer_mask: int = 3
@export var stuck_frame_threshold: int = 16

@export_group("Fight Ring")
@export var ring_radius: float = 36.0
@export var ring_width: float = 8.0
@export_range(0.1, 0.9, 0.01) var safe_sector_ratio: float = 0.3333 # 1/3 green for slimes
@export var ring_black_color: Color = Color(0, 0, 0, 0.35)
@export var ring_green_color: Color = Color(0.2, 1.0, 0.2, 0.45)
@export var enforce_safe_sector_hits: bool = false

var player: Node2D = null
var player_in_attack_zone: bool = false

var _attack_timer: Timer
var _death_timer: Timer
var _detection_area: Area2D = null
var _enemy_hitbox: Area2D = null

var _last_position: Vector2
var _stuck_frames: int = 0

var _safe_sector_center: float = 0.0
var _safe_hit_consumed: bool = false
var _zone_rng := RandomNumberGenerator.new()

func _ready() -> void:
	team_tag = &"enemy"
	base_max_health = 120
	base_attack = 16
	base_defense = 5
	base_speed = 52.0
	base_crit_chance = 0.05
	health_growth = 18
	attack_growth = 4
	defense_growth = 2
	speed_growth = 1.5
	crit_growth = 0.005
	xp_reward = 20
	invulnerability_duration = 0.35
	super._ready()
	current_health = current_max_health

	_zone_rng.randomize()
	_roll_safe_sector()

	if has_node("detection_area"):
		_detection_area = $detection_area
	if has_node("enemy_hitbox"):
		_enemy_hitbox = $enemy_hitbox

	_attack_timer = Timer.new()
	_attack_timer.one_shot = true
	_attack_timer.wait_time = 0.9
	add_child(_attack_timer)

	_death_timer = Timer.new()
	_death_timer.one_shot = true
	_death_timer.wait_time = 0.65
	add_child(_death_timer)
	_death_timer.timeout.connect(_on_death_timeout)

	_connect_runtime_signals()
	_validate_collision_setup()
	_last_position = global_position

func _physics_process(_delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return

	if player == null or not is_instance_valid(player) or not player.has_method("is_alive") or not player.is_alive():
		player = null
		player_in_attack_zone = false
		_safe_hit_consumed = false
		velocity = Vector2.ZERO
		_play_idle_animation()
		move_and_slide()
		return

	var to_player: Vector2 = player.global_position - global_position
	var distance: float = to_player.length()
	var direction: Vector2 = Vector2.ZERO if distance <= 0.001 else to_player.normalized()

	if distance > attack_range and not player_in_attack_zone:
		velocity = direction * current_speed
		_apply_stuck_recovery(direction)
		_play_walk_animation(direction)
	else:
		velocity = Vector2.ZERO
		_try_attack()

	move_and_slide()

func _draw() -> void:
	# Full dark ring + green safe sector
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 56, ring_black_color, ring_width, true)
	var half_arc: float = TAU * safe_sector_ratio * 0.5
	var start_angle: float = _safe_sector_center - half_arc
	var end_angle: float = _safe_sector_center + half_arc
	_draw_wrapped_arc(start_angle, end_angle, ring_green_color)

func _draw_wrapped_arc(start_angle: float, end_angle: float, color: Color) -> void:
	var s: float = wrapf(start_angle, 0.0, TAU)
	var e: float = wrapf(end_angle, 0.0, TAU)
	if s <= e:
		draw_arc(Vector2.ZERO, ring_radius, s, e, 28, color, ring_width, true)
	else:
		draw_arc(Vector2.ZERO, ring_radius, s, TAU, 28, color, ring_width, true)
		draw_arc(Vector2.ZERO, ring_radius, 0.0, e, 28, color, ring_width, true)

func _roll_safe_sector() -> void:
	var delta_angle: float = deg_to_rad(_zone_rng.randf_range(30.0, 330.0))
	_safe_sector_center = wrapf(_safe_sector_center + delta_angle, 0.0, TAU)
	queue_redraw()

func _is_position_in_safe_sector(world_pos: Vector2) -> bool:
	var dir: Vector2 = world_pos - global_position
	if dir.length() <= 0.001:
		return false
	var angle: float = wrapf(dir.angle(), -PI, PI)
	var center: float = wrapf(_safe_sector_center, -PI, PI)
	var delta: float = wrapf(angle - center, -PI, PI)
	var half_arc: float = TAU * safe_sector_ratio * 0.5
	return abs(delta) <= half_arc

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
	var dealt: int = super.take_damage(damage_info)
	if source_is_player and dealt > 0:
		# Always rotate on successful player hits.
		_roll_safe_sector()
	return dealt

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
		_safe_hit_consumed = false

func _on_enemy_hitbox_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if player != null and body == player:
		player_in_attack_zone = true
	elif body.has_method("get_team") and body.get_team() == &"player":
		player = body
		player_in_attack_zone = true

func _on_enemy_hitbox_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_attack_zone = false

func _try_attack() -> void:
	if player == null or (not player_in_attack_zone and global_position.distance_to(player.global_position) > attack_range):
		return
	if not _attack_timer.is_stopped():
		return
	if not player.has_method("take_damage"):
		return

	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("attack"):
		$AnimatedSprite2D.play("attack")

	var payload := make_damage_payload(player, 0, 0.0)
	player.take_damage(payload)
	_attack_timer.start()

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
			velocity = (direction + side * 0.9).normalized() * current_speed
		_stuck_frames = 0

func _play_idle_animation() -> void:
	if not has_node("AnimatedSprite2D"):
		return
	$AnimatedSprite2D.play("Idle")

func _play_walk_animation(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("walk_side")
		$AnimatedSprite2D.flip_h = direction.x < 0
	else:
		if direction.y < 0:
			$AnimatedSprite2D.play("walk_back")
		else:
			$AnimatedSprite2D.play("walk_front")

func enemy() -> void:
	pass

func _on_died(killer: Node) -> void:
	if team_tag == &"enemy" and killer != null and killer.has_method("get_team") and killer.get_team() == &"player":
		global.tutorial_slime_killed = true
	velocity = Vector2.ZERO
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
		_death_timer.start()
	else:
		queue_free()

func _on_take_damage_cooldown_timeout() -> void:
	# Backward-compatible scene signal; base invulnerability timer is authoritative.
	can_take_damage = true

func _on_death_timeout() -> void:
	queue_free()
