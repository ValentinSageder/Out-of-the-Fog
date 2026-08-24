extends Combatant

const FOX_IDLE_SHEET := preload("res://art/Wild animals/Tiled/Fox_Idle_with_shadow.png")
const FOX_WALK_SHEET := preload("res://art/Wild animals/Tiled/Fox_walk_with_shadow.png")
const FOX_RUN_SHEET := preload("res://art/Wild animals/Tiled/Fox_Run_with_shadow.png")
const FOX_HURT_SHEET := preload("res://art/Wild animals/Tiled/Fox_Hurt_with_shadow.png")
const FOX_DEATH_SHEET := preload("res://art/Wild animals/Tiled/Fox_Death_with_shadow.png")
const DEER_IDLE_SHEET := preload("res://art/Wild animals/Tiled/Deer_Idle_with_shadow.png")
const DEER_WALK_SHEET := preload("res://art/Wild animals/Tiled/Deer_Walk_with_shadow.png")
const DEER_RUN_SHEET := preload("res://art/Wild animals/Tiled/Deer_Run_with_shadow.png")
const DEER_HURT_SHEET := preload("res://art/Wild animals/Tiled/Deer_Hurt_with_shadow.png")
const DEER_DEATH_SHEET := preload("res://art/Wild animals/Tiled/Deer_Death_with_shadow.png")
const TURKEY_SHEET := preload("res://art/half wild animal/Tiled/Turkey_animation_with_shadow.png")
const FRAME_SIZE := Vector2i(32, 32)
const FOX_ATTACK_RANGE := 18.0
const FOX_TAMED_ATTACK_RANGE := 20.0
const FOX_AGGRO_SECONDS := 8.0
const FOX_HUNT_CHANCE := 0.38
const FOX_HUNT_DURATION := 3.2
const FOX_HUNT_TRIGGER_COOLDOWN := 1.6
const FOX_HUNT_SIGNAL_SECONDS := 0.42
const FOX_DEER_HUNT_CHANCE := 0.28
const FOX_DEER_HUNT_LEASH := 220.0
const FOX_PREY_DAMAGE := 8
const DEER_FLEE_SECONDS := 5.0
const DEER_FLEE_STAMINA_MAX := 4.8
const DEER_FLEE_STAMINA_DRAIN := 1.0
const DEER_FLEE_STAMINA_RECOVER := 0.55
const DEER_EXHAUSTED_SECONDS := 1.2
const DEER_TAME_ATTACK_WINDOW := 12.0
const TAME_FOLLOW_DISTANCE := 48.0
const TAME_TARGET_RADIUS := 140.0
const FOX_PREY_NOTICE_RADIUS := 120.0
const FOX_PREY_CHASE_RANGE := 16.0
const FOX_PREY_TOUCH_DISTANCE := 8.0
const FOX_THREAT_RADIUS := 88.0
const PATROL_POINT_REACHED_DISTANCE := 8.0
const ESCAPE_POINT_REACHED_DISTANCE := 10.0
const PATROL_ROUTE_POINT_COUNT := 4
const ESCAPE_ROUTE_POINT_COUNT := 3
const OBSTACLE_LOOKAHEAD := 32.0
const PATROL_PAUSE_MIN := 0.14
const PATROL_PAUSE_MAX := 0.34
const ROUTE_CORNER_LOOKAHEAD := 18.0
const DODGE_SIDE_STEP := 28.0
const DODGE_FORWARD_STEP := 36.0
const IDLE_DURATION_MIN := 0.9
const IDLE_DURATION_MAX := 2.1
const WANDER_DURATION_MIN := 1.4
const WANDER_DURATION_MAX := 3.2
const PET_RETREAT_FOLLOW_DISTANCE := 22.0
const JUMP_LANDING_STEP := 4.0
const JUMP_PATH_SAMPLE_DISTANCE := 6.0

const STATE_IDLE: StringName = &"idle"
const STATE_WANDER: StringName = &"wander"
const STATE_FLEE: StringName = &"flee"
const STATE_HUNT: StringName = &"hunt"

@export var animal_kind: StringName = &"fox"

@export_group("Terrain Jump")
@export var terrain_jump_enabled: bool = true
@export_range(28.0, 72.0, 1.0) var terrain_jump_distance: float = 46.0
@export_range(0.25, 0.9, 0.01) var terrain_jump_duration: float = 0.46
@export_range(8.0, 32.0, 1.0) var terrain_jump_height: float = 18.0
@export_range(0.2, 3.0, 0.05) var terrain_jump_cooldown: float = 1.0

var _anim_sprite: AnimatedSprite2D
var _player: Node2D
var _home_position: Vector2 = Vector2.ZERO
var _patrol_route: Array[Vector2] = []
var _patrol_index: int = 0
var _escape_route: Array[Vector2] = []
var _escape_index: int = 0
var _route_pause_until: float = -1.0
var _attack_cooldown: float = 0.0
var _hurt_until: float = 0.0
var _aggro_until: float = -1.0
var _flee_until: float = -1.0
var _hunt_until: float = -1.0
var _hunt_cooldown_until: float = 0.0
var _hunt_signal_until: float = -1.0
var _active_prey: Node2D
var _predator_fox: Node2D
var _deer_flee_stamina: float = DEER_FLEE_STAMINA_MAX
var _deer_exhausted_until: float = -1.0
var _friendly_to_player: bool = false
var _friendly_attack_enabled: bool = false
var _forced_idle_back: bool = false
var _tamed: bool = false
var _tamed_owner: Node2D
var _tame_candidate_owner: Node2D
var _tame_candidate_until: float = -1.0
var _pet_profile: Dictionary = {}
var _pet_retreating: bool = false
var _pet_hide_health_ratio: float = 0.01
var _pet_recover_health_ratio: float = 0.20
var _pet_hide_regen_ratio: float = 0.06
var _pet_attack_multiplier: float = 1.0
var _pet_speed_multiplier: float = 1.0
var _pet_spawn_idle_until: float = -1.0
var _last_direction: Vector2 = Vector2.DOWN
var _route_heading: Vector2 = Vector2.RIGHT
var _avoid_side_bias: float = 1.0
var _move_state: StringName = STATE_IDLE
var _state_until: float = -1.0
var _wander_target: Vector2 = Vector2.ZERO
var _wildlife_rng := RandomNumberGenerator.new()
var _death_timer: Timer
var _movement_focus: Node2D
var _terrain_jumping: bool = false
var _terrain_jump_elapsed: float = 0.0
var _terrain_jump_start: Vector2 = Vector2.ZERO
var _terrain_jump_end: Vector2 = Vector2.ZERO
var _terrain_jump_direction: Vector2 = Vector2.ZERO
var _terrain_jump_cooldown_until: float = 0.0
var _terrain_jump_original_layer: int = 0
var _terrain_jump_original_mask: int = 0
var _terrain_jump_sprite_position: Vector2 = Vector2.ZERO

func configure_animal(kind_value: StringName, player_node: Node2D = null) -> void:
	animal_kind = kind_value
	_player = player_node
	if is_inside_tree():
		_apply_kind_setup()
		_sync_kind_groups()
		_refresh_patrol_route(_get_patrol_radius())

func can_be_tamed() -> bool:
	return (animal_kind == &"fox" or animal_kind == &"deer" or animal_kind == &"turkey") and alive and not _tamed

func can_be_tamed_by(tame_owner: Node2D) -> bool:
	return can_be_tamed() and tame_owner != null and is_instance_valid(tame_owner)

func is_tamed() -> bool:
	return _tamed

func tame(tame_owner: Node2D) -> bool:
	if not can_be_tamed_by(tame_owner):
		return false
	become_friendly(tame_owner, true)
	return _tamed and _friendly_to_player and _tamed_owner == tame_owner

func become_friendly(summon_owner: Node2D, attack_enabled: bool = false) -> void:
	if summon_owner == null or not is_instance_valid(summon_owner):
		return
	_tamed = true
	_friendly_to_player = true
	_friendly_attack_enabled = attack_enabled
	_forced_idle_back = false
	_pet_spawn_idle_until = (Time.get_ticks_msec() / 1000.0) + 0.18
	_tamed_owner = summon_owner
	_player = summon_owner
	_home_position = summon_owner.global_position
	velocity = Vector2.ZERO
	_aggro_until = -1.0
	_flee_until = -1.0
	_hunt_until = -1.0
	_hunt_signal_until = -1.0
	_hurt_until = 0.0
	_predator_fox = null
	_active_prey = null
	_hunt_cooldown_until = 0.0
	_tame_candidate_owner = null
	_tame_candidate_until = -1.0
	_deer_flee_stamina = DEER_FLEE_STAMINA_MAX
	_deer_exhausted_until = -1.0
	_escape_route.clear()
	_escape_index = 0
	_patrol_route.clear()
	_patrol_index = 0
	_route_pause_until = -1.0
	team_tag = &"player"
	set_meta("summon_owner", summon_owner)
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	if not is_in_group("friendly_summon"):
		add_to_group("friendly_summon")
	current_health = current_max_health
	_enter_idle_state()
	_last_direction = Vector2.UP
	_play_animation("idle", Vector2.UP)

func apply_pet_profile(profile: Dictionary) -> void:
	if not _tamed:
		return
	_forced_idle_back = false
	_pet_profile = profile.duplicate(true)
	_pet_hide_health_ratio = clampf(float(profile.get("hide_ratio", _pet_hide_health_ratio)), 0.005, 0.25)
	_pet_recover_health_ratio = clampf(float(profile.get("recover_ratio", _pet_recover_health_ratio)), 0.05, 0.8)
	_pet_hide_regen_ratio = clampf(float(profile.get("hide_regen_ratio", _pet_hide_regen_ratio)), 0.005, 0.5)
	_pet_attack_multiplier = maxf(1.0, float(profile.get("attack_multiplier", _pet_attack_multiplier)))
	_pet_speed_multiplier = maxf(1.0, float(profile.get("speed_multiplier", _pet_speed_multiplier)))
	var previous_max := maxi(1, current_max_health)
	var previous_ratio := clampf(float(current_health) / float(previous_max), 0.0, 1.0)
	base_max_health = maxi(1, int(profile.get("max_health", base_max_health)))
	base_attack = maxi(1, int(profile.get("attack", base_attack)))
	current_max_health = maxi(1, base_max_health)
	current_attack = maxi(1, base_attack)
	current_health = clampi(int(round(float(current_max_health) * previous_ratio)), 1, current_max_health)
	_update_healthbar(true)
	emit_signal("health_changed", current_health, current_max_health)

func set_unequipped_idle_back() -> void:
	_friendly_attack_enabled = false
	_pet_retreating = false
	_forced_idle_back = true
	velocity = Vector2.ZERO
	_last_direction = Vector2.UP
	_enter_idle_state()
	_play_animation("idle", Vector2.UP)

func set_equipped_idle_back() -> void:
	_forced_idle_back = false
	_friendly_to_player = true
	_friendly_attack_enabled = true
	_pet_retreating = false
	_pet_spawn_idle_until = (Time.get_ticks_msec() / 1000.0) + 0.18
	velocity = Vector2.ZERO
	_last_direction = Vector2.UP
	_enter_idle_state()
	_play_animation("idle", Vector2.UP)

func get_pet_level() -> int:
	return int(_pet_profile.get("level", 1))

func is_friendly_wildlife() -> bool:
	return _friendly_to_player

func get_summon_owner() -> Node2D:
	return _tamed_owner

func _ready() -> void:
	_wildlife_rng.randomize()
	_anim_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if _anim_sprite != null:
		_terrain_jump_sprite_position = _anim_sprite.position
	_death_timer = Timer.new()
	_death_timer.one_shot = true
	_death_timer.wait_time = 0.9
	add_child(_death_timer)
	_death_timer.timeout.connect(queue_free)
	_apply_kind_setup()
	super._ready()
	current_health = current_max_health
	_deer_flee_stamina = DEER_FLEE_STAMINA_MAX
	_home_position = global_position
	_refresh_patrol_route(_get_patrol_radius())
	if not is_in_group("wildlife"):
		add_to_group("wildlife")
	_sync_kind_groups()
	if not _tamed and not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	_enter_idle_state()
	_play_animation("idle", Vector2.DOWN)

func _sync_kind_groups() -> void:
	for group_name in [&"wildlife_fox", &"wildlife_deer", &"wildlife_turkey"]:
		if is_in_group(group_name):
			remove_from_group(group_name)
	match animal_kind:
		&"deer":
			add_to_group("wildlife_deer")
		&"turkey":
			add_to_group("wildlife_turkey")
		_:
			add_to_group("wildlife_fox")

func _apply_kind_setup() -> void:
	floating_text_enabled = false
	collision_layer = PHYSICS_LAYERS.ACTORS
	collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	_configure_npc_collision_perception()
	if animal_kind == &"deer":
		base_max_health = 36
		base_attack = 0
		base_defense = 1
		base_speed = 44.0
		xp_reward = 12
	elif animal_kind == &"turkey":
		base_max_health = 24
		base_attack = 0
		base_defense = 0
		base_speed = 42.0
		xp_reward = 8
	else:
		base_max_health = 40
		base_attack = 6
		base_defense = 1
		base_speed = 54.0
		xp_reward = 18
	if _anim_sprite != null:
		_anim_sprite.sprite_frames = _build_sprite_frames()
		_anim_sprite.centered = true

func _physics_process(delta: float) -> void:
	_ensure_player_ref()
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var now := Time.get_ticks_msec() / 1000.0
	if not alive:
		_cancel_terrain_jump()
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if _terrain_jumping:
		_update_terrain_jump(delta, now)
		return
	if now < _hurt_until:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if _friendly_to_player and now < _pet_spawn_idle_until:
		velocity = Vector2.ZERO
		_last_direction = Vector2.UP
		_play_animation("idle", Vector2.UP)
		move_and_slide()
		return
	if _forced_idle_back:
		velocity = Vector2.ZERO
		_last_direction = Vector2.UP
		_play_animation("idle", Vector2.UP)
		move_and_slide()
		return
	var desired_velocity := Vector2.ZERO
	_movement_focus = null
	if _friendly_to_player and _friendly_attack_enabled:
		desired_velocity = _get_tamed_velocity(delta)
	elif _friendly_to_player:
		desired_velocity = _get_friendly_passive_velocity(now)
	elif animal_kind == &"deer":
		desired_velocity = _get_deer_velocity(now, delta)
	elif animal_kind == &"turkey":
		desired_velocity = _get_turkey_velocity(now)
	else:
		desired_velocity = _get_fox_velocity(now)
	if desired_velocity.length_squared() > 0.01 and _movement_focus != null and is_instance_valid(_movement_focus):
		var desired_speed := desired_velocity.length()
		var path_direction := _get_world_path_direction(_movement_focus.global_position, _movement_focus)
		if path_direction != Vector2.ZERO:
			desired_velocity = path_direction * desired_speed
	var acceleration := current_speed * 8.0
	velocity = velocity.move_toward(desired_velocity, acceleration * delta)
	if desired_velocity.length() <= 0.01 and velocity.length() <= 2.0:
		velocity = Vector2.ZERO
	if velocity.length() > 0.01:
		_last_direction = velocity.normalized()
	if _try_start_terrain_jump(desired_velocity, now):
		return
	_move_npc_and_slide(_movement_focus)
	if get_slide_collision_count() > 0 and velocity.length() > 8.0:
		_on_route_blocked(now)

func _on_route_blocked(now: float) -> void:
	_route_pause_until = now + _wildlife_rng.randf_range(0.08, 0.18)
	_avoid_side_bias *= -1.0
	if not _escape_route.is_empty():
		_escape_route.clear()
		_escape_index = 0
		return
	_refresh_patrol_route(_get_patrol_radius())

func _try_start_terrain_jump(desired_velocity: Vector2, now: float) -> bool:
	if not terrain_jump_enabled or now < _terrain_jump_cooldown_until:
		return false
	if desired_velocity.length_squared() <= 16.0 or not is_inside_tree():
		return false
	var direction := desired_velocity.normalized()
	var landing: Variant = _find_terrain_jump_landing(direction)
	if not (landing is Vector2):
		return false
	_begin_terrain_jump(direction, landing as Vector2, now)
	return true

func _find_terrain_jump_landing(direction: Vector2) -> Variant:
	if direction.length_squared() <= 0.001 or not is_inside_tree():
		return null
	direction = direction.normalized()
	var probe_origin := _get_body_collision_center()
	var probe_end := probe_origin + direction * terrain_jump_distance
	var query := PhysicsRayQueryParameters2D.create(
		probe_origin,
		probe_end,
		PHYSICS_LAYERS.WORLD,
		[get_rid()]
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.hit_from_inside = false
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not _is_jumpable_cliff(hit.get("collider") as Object):
		return null
	var hit_position: Vector2 = hit.get("position", probe_origin) as Vector2
	var body_radius := _get_body_collision_radius()
	var minimum_landing_distance := probe_origin.distance_to(hit_position) + body_radius + 5.0
	var landing_distance := terrain_jump_distance
	while landing_distance >= minimum_landing_distance:
		var landing_position := global_position + direction * landing_distance
		if _jump_path_crosses_only_cliffs(direction, landing_distance) and _is_clear_jump_landing(landing_position):
			return landing_position
		landing_distance -= JUMP_LANDING_STEP
	return null

func _begin_terrain_jump(direction: Vector2, landing_position: Vector2, now: float) -> void:
	_terrain_jumping = true
	_terrain_jump_elapsed = 0.0
	_terrain_jump_start = global_position
	_terrain_jump_end = landing_position
	_terrain_jump_direction = direction.normalized()
	_terrain_jump_original_layer = collision_layer
	_terrain_jump_original_mask = collision_mask
	_terrain_jump_cooldown_until = now + terrain_jump_cooldown
	collision_layer = 0
	collision_mask = 0
	velocity = Vector2.ZERO
	_last_direction = _terrain_jump_direction
	_play_animation("run", _terrain_jump_direction)

func _update_terrain_jump(delta: float, now: float) -> void:
	if not _terrain_jumping:
		return
	_terrain_jump_elapsed += delta
	var progress := clampf(_terrain_jump_elapsed / maxf(terrain_jump_duration, 0.01), 0.0, 1.0)
	global_position = _terrain_jump_start.lerp(_terrain_jump_end, progress)
	if _anim_sprite != null:
		_anim_sprite.position = _terrain_jump_sprite_position + Vector2.UP * sin(progress * PI) * terrain_jump_height
	if progress < 1.0:
		return
	var landed := _is_clear_jump_landing(_terrain_jump_end)
	global_position = _terrain_jump_end if landed else _terrain_jump_start
	_finish_terrain_jump(now, landed)

func _finish_terrain_jump(now: float, landed: bool) -> void:
	_terrain_jumping = false
	_terrain_jump_elapsed = 0.0
	collision_layer = _terrain_jump_original_layer
	collision_mask = _terrain_jump_original_mask
	if _anim_sprite != null:
		_anim_sprite.position = _terrain_jump_sprite_position
	velocity = Vector2.ZERO
	if landed:
		_home_position = _home_position.lerp(global_position, 0.15)
	else:
		_on_route_blocked(now)

func _cancel_terrain_jump() -> void:
	if not _terrain_jumping:
		return
	global_position = _terrain_jump_start
	_terrain_jumping = false
	_terrain_jump_elapsed = 0.0
	collision_layer = _terrain_jump_original_layer
	collision_mask = _terrain_jump_original_mask
	if _anim_sprite != null:
		_anim_sprite.position = _terrain_jump_sprite_position

func _jump_path_crosses_only_cliffs(direction: Vector2, distance: float) -> bool:
	var samples := maxi(2, int(ceil(distance / JUMP_PATH_SAMPLE_DISTANCE)))
	var saw_cliff := false
	var body_offset := _get_body_collision_center() - global_position
	for sample_index in range(1, samples):
		var progress := float(sample_index) / float(samples)
		var query := PhysicsPointQueryParameters2D.new()
		query.position = global_position + body_offset + direction * distance * progress
		query.collision_mask = PHYSICS_LAYERS.WORLD
		query.collide_with_areas = false
		query.collide_with_bodies = true
		for result in get_world_2d().direct_space_state.intersect_point(query, 8):
			var collider := result.get("collider") as Object
			if not _is_jumpable_cliff(collider):
				return false
			saw_cliff = true
	return saw_cliff

func _is_clear_jump_landing(landing_position: Vector2) -> bool:
	var shape_node := _get_body_collision_shape()
	if shape_node == null or shape_node.shape == null:
		return false
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape_node.shape
	var local_offset := shape_node.position.rotated(global_rotation)
	query.transform = Transform2D(global_rotation, landing_position + local_offset)
	query.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 8).is_empty()

func _is_jumpable_cliff(collider: Object) -> bool:
	if collider == null:
		return false
	if collider is TileMapLayer:
		return String((collider as TileMapLayer).name).to_lower().contains("cliff")
	return collider is Node and (collider as Node).is_in_group("wildlife_jumpable")

func _get_body_collision_shape() -> CollisionShape2D:
	var preferred := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if preferred != null and not preferred.disabled:
		return preferred
	for child: Node in get_children():
		if child is CollisionShape2D and not (child as CollisionShape2D).disabled:
			return child as CollisionShape2D
	return null

func _get_body_collision_center() -> Vector2:
	var shape_node := _get_body_collision_shape()
	return global_position if shape_node == null else global_position + shape_node.position.rotated(global_rotation)

func _get_body_collision_radius() -> float:
	var shape_node := _get_body_collision_shape()
	if shape_node == null or shape_node.shape == null:
		return 8.0
	if shape_node.shape is CircleShape2D:
		return (shape_node.shape as CircleShape2D).radius
	if shape_node.shape is CapsuleShape2D:
		return (shape_node.shape as CapsuleShape2D).radius
	if shape_node.shape is RectangleShape2D:
		return maxf((shape_node.shape as RectangleShape2D).size.x, (shape_node.shape as RectangleShape2D).size.y) * 0.5
	return 8.0

func _get_deer_velocity(now: float, delta: float) -> Vector2:
	if _predator_fox != null and (not is_instance_valid(_predator_fox) or (_predator_fox.has_method("is_alive") and not _predator_fox.is_alive())):
		_clear_predator_hunt()
	if _predator_fox != null and is_instance_valid(_predator_fox):
		_move_state = STATE_FLEE
		if now < _deer_exhausted_until:
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
		if _deer_flee_stamina > 0.01:
			if _escape_route.is_empty() or _escape_index >= _escape_route.size():
				_refresh_escape_route(_predator_fox, 108.0)
			var flee_velocity := _follow_escape_route(1.34)
			if flee_velocity.length() <= 0.01:
				_refresh_escape_route(_predator_fox, 108.0)
				flee_velocity = _follow_escape_route(1.34)
			if flee_velocity.length() > 0.01:
				_deer_flee_stamina = maxf(0.0, _deer_flee_stamina - (DEER_FLEE_STAMINA_DRAIN * delta))
				return flee_velocity
		if _deer_flee_stamina <= 0.01:
			_deer_exhausted_until = now + DEER_EXHAUSTED_SECONDS
			_clear_escape_route()
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
	_deer_flee_stamina = minf(DEER_FLEE_STAMINA_MAX, _deer_flee_stamina + (DEER_FLEE_STAMINA_RECOVER * delta))
	var threat := _get_primary_threat(58.0, 0.0)
	if threat != null:
		_move_state = STATE_FLEE
		_flee_until = maxf(_flee_until, now + 1.0)
		_refresh_escape_route(threat, 92.0)
	if now < _flee_until and not _escape_route.is_empty():
		return _follow_escape_route(1.18)
	_clear_escape_route()
	return _get_passive_wander_velocity(now, _get_patrol_radius(), 0.56)

func _get_turkey_velocity(now: float) -> Vector2:
	var threat := _get_primary_threat(44.0, 76.0)
	if threat != null:
		_move_state = STATE_FLEE
		_flee_until = maxf(_flee_until, now + 1.0)
		_refresh_escape_route(threat, 86.0)
	if now < _flee_until and not _escape_route.is_empty():
		return _follow_escape_route(1.04)
	_clear_escape_route()
	return _get_passive_wander_velocity(now, _get_patrol_radius(), 0.52)

func _get_fox_velocity(now: float) -> Vector2:
	if _aggro_until > 0.0 and now >= _aggro_until:
		_aggro_until = -1.0
	if _hunt_until > 0.0 and now >= _hunt_until:
		_hunt_until = -1.0
	if _active_prey != null and (not is_instance_valid(_active_prey) or (_active_prey.has_method("is_alive") and not _active_prey.is_alive())):
		_clear_active_prey()
	if _aggro_until > now and _player != null and is_instance_valid(_player):
		_movement_focus = _player
		var to_player := _player.global_position - global_position
		var distance := to_player.length()
		if distance > FOX_ATTACK_RANGE:
			var chase_dir := to_player.normalized()
			_play_animation("run", chase_dir)
			return chase_dir * current_speed * 1.08
		_try_attack_target(_player, 6)
		_play_animation("idle", to_player)
		return Vector2.ZERO
	if _active_prey != null and is_instance_valid(_active_prey):
		_movement_focus = _active_prey
		_move_state = STATE_HUNT
		var to_active_prey := _active_prey.global_position - global_position
		var active_prey_distance := to_active_prey.length()
		if active_prey_distance > FOX_DEER_HUNT_LEASH:
			_clear_active_prey()
		else:
			var active_dir := to_active_prey.normalized() if active_prey_distance > 0.001 else _last_direction
			if now < _hunt_signal_until:
				_play_animation("idle", active_dir)
				return Vector2.ZERO
			var prey_exhausted := _active_prey.has_method("is_predator_exhausted_target") and bool(_active_prey.call("is_predator_exhausted_target", self))
			if not prey_exhausted or active_prey_distance > FOX_ATTACK_RANGE:
				_play_animation("run", active_dir)
				return active_dir * current_speed * 1.1
			_try_attack_target(_active_prey, FOX_PREY_DAMAGE)
			_play_animation("idle", active_dir)
			return Vector2.ZERO
	var prey := _find_nearest_prey(FOX_PREY_NOTICE_RADIUS)
	if prey != null and not _tamed:
		_move_state = STATE_HUNT
		if prey.is_in_group("wildlife_deer") and now >= _hunt_cooldown_until and _wildlife_rng.randf() <= FOX_DEER_HUNT_CHANCE:
			if prey.has_method("start_predator_hunt") and bool(prey.call("start_predator_hunt", self)):
				_active_prey = prey
				_hunt_signal_until = now + FOX_HUNT_SIGNAL_SECONDS
				_hunt_cooldown_until = now + FOX_HUNT_TRIGGER_COOLDOWN
				var signal_dir := (prey.global_position - global_position).normalized()
				_play_animation("idle", signal_dir)
				return Vector2.ZERO
		if _hunt_until < now and now >= _hunt_cooldown_until:
			_hunt_cooldown_until = now + FOX_HUNT_TRIGGER_COOLDOWN
			if _wildlife_rng.randf() <= FOX_HUNT_CHANCE:
				_hunt_until = now + FOX_HUNT_DURATION
		if _hunt_until > now:
			_movement_focus = prey
			var to_prey := prey.global_position - global_position
			var prey_distance := to_prey.length()
			var chase_dir := to_prey.normalized() if prey_distance > 0.001 else _last_direction
			if prey_distance > FOX_ATTACK_RANGE:
				_play_animation("run", chase_dir)
				return chase_dir * current_speed * 1.05
			_try_attack_target(prey, FOX_PREY_DAMAGE)
			_play_animation("idle", chase_dir)
			return Vector2.ZERO
	if _player != null and is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= 46.0:
		_move_state = STATE_FLEE
		var away := (global_position - _player.global_position).normalized()
		_play_animation("run", away)
		return away * current_speed
	return _get_passive_wander_velocity(now, _get_patrol_radius(), 0.62)

func _get_tamed_velocity(delta: float) -> Vector2:
	if _pet_retreating:
		return _get_pet_retreat_velocity(delta)
	var hostile := _find_nearest_hostile_target(TAME_TARGET_RADIUS)
	if hostile != null:
		_movement_focus = hostile
		var to_target := hostile.global_position - global_position
		var distance := to_target.length()
		if distance > FOX_TAMED_ATTACK_RANGE:
			var chase_dir := to_target.normalized()
			_play_animation("run", chase_dir)
			return chase_dir * current_speed * (1.18 * _pet_speed_multiplier)
		_try_attack_target(hostile, 12)
		if animal_kind == &"turkey":
			_play_animation("run", to_target)
		else:
			_play_animation("idle", to_target)
		return Vector2.ZERO
	if _tamed_owner != null and is_instance_valid(_tamed_owner):
		_movement_focus = _tamed_owner
		var to_owner := _tamed_owner.global_position - global_position
		var distance_to_owner := to_owner.length()
		if distance_to_owner > TAME_FOLLOW_DISTANCE:
			var follow_dir := to_owner.normalized()
			_play_animation("run" if animal_kind == &"turkey" else "walk", follow_dir)
			return follow_dir * current_speed * (0.92 * _pet_speed_multiplier)
	_play_animation("idle", _last_direction)
	return Vector2.ZERO

func _get_pet_retreat_velocity(delta: float) -> Vector2:
	if not _tamed or _tamed_owner == null or not is_instance_valid(_tamed_owner):
		_pet_retreating = false
		return Vector2.ZERO
	var regen_amount := maxi(1, int(round(float(current_max_health) * _pet_hide_regen_ratio * delta)))
	current_health = mini(current_max_health, current_health + regen_amount)
	_update_healthbar(true)
	emit_signal("health_changed", current_health, current_max_health)
	if float(current_health) / float(maxi(1, current_max_health)) >= _pet_recover_health_ratio:
		_pet_retreating = false
	var hide_anchor := _tamed_owner.global_position + Vector2(-18.0, 22.0)
	if _active_prey != null and is_instance_valid(_active_prey):
		var away_from_prey := (_tamed_owner.global_position - _active_prey.global_position).normalized()
		if away_from_prey != Vector2.ZERO:
			hide_anchor = _tamed_owner.global_position + (away_from_prey * 28.0)
	var to_hide_anchor := hide_anchor - global_position
	if to_hide_anchor.length() > PET_RETREAT_FOLLOW_DISTANCE:
		var retreat_dir := to_hide_anchor.normalized()
		_play_animation("run", retreat_dir)
		return retreat_dir * current_speed * 1.18
	_play_animation("idle", _last_direction)
	return Vector2.ZERO

func _get_friendly_passive_velocity(now: float) -> Vector2:
	if _tamed_owner == null or not is_instance_valid(_tamed_owner):
		return _get_passive_wander_velocity(now, _get_patrol_radius() * 0.6, 0.48)
	var to_owner := _tamed_owner.global_position - global_position
	var distance_to_owner := to_owner.length()
	if distance_to_owner > 120.0:
		var run_dir := to_owner.normalized()
		_play_animation("run", run_dir)
		return run_dir * current_speed * 1.04
	if distance_to_owner > 68.0:
		var walk_dir := to_owner.normalized()
		_play_animation("walk", walk_dir)
		return walk_dir * current_speed * 0.82
	_home_position = _tamed_owner.global_position
	return _get_passive_wander_velocity(now, 56.0, 0.42)

func _get_passive_wander_velocity(now: float, radius: float, speed_multiplier: float) -> Vector2:
	if _move_state == STATE_IDLE:
		if now < _state_until:
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
		_begin_wander_state(now, radius)
	if _move_state != STATE_WANDER:
		_begin_wander_state(now, radius)
	var to_target := _wander_target - global_position
	if to_target.length() <= PATROL_POINT_REACHED_DISTANCE or now >= _state_until:
		_enter_idle_state()
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	var direction := _get_obstacle_aware_direction(_wander_target)
	if direction == Vector2.ZERO:
		_begin_wander_state(now, radius)
		direction = _get_obstacle_aware_direction(_wander_target)
		if direction == Vector2.ZERO:
			_enter_idle_state()
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
	_play_animation("walk", direction)
	return direction * current_speed * speed_multiplier

func _enter_idle_state() -> void:
	_move_state = STATE_IDLE
	_state_until = (Time.get_ticks_msec() / 1000.0) + _wildlife_rng.randf_range(IDLE_DURATION_MIN, IDLE_DURATION_MAX)
	_wander_target = global_position

func _begin_wander_state(now: float, radius: float) -> void:
	_move_state = STATE_WANDER
	_state_until = now + _wildlife_rng.randf_range(WANDER_DURATION_MIN, WANDER_DURATION_MAX)
	var point := _pick_walkable_point(global_position, radius * 0.22, radius * 0.72)
	if point == Vector2.ZERO:
		point = _pick_walkable_point(_home_position if _home_position != Vector2.ZERO else global_position, radius * 0.18, radius * 0.52)
	_wander_target = point if point != Vector2.ZERO else global_position

func _follow_patrol_route(radius: float, speed_multiplier: float, running: bool, now: float) -> Vector2:
	if now < _route_pause_until:
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	if _patrol_route.is_empty() or _patrol_index >= _patrol_route.size():
		_refresh_patrol_route(radius)
	if _patrol_route.is_empty():
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	var target := _patrol_route[_patrol_index]
	var to_target := target - global_position
	if to_target.length() <= PATROL_POINT_REACHED_DISTANCE:
		_patrol_index += 1
		_route_pause_until = now + _wildlife_rng.randf_range(PATROL_PAUSE_MIN, PATROL_PAUSE_MAX)
		if _patrol_index >= _patrol_route.size():
			_refresh_patrol_route(radius)
		if _patrol_route.is_empty() or _patrol_index >= _patrol_route.size():
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
		target = _patrol_route[_patrol_index]
		to_target = target - global_position
	if to_target.length() <= 0.001:
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	var motion_target := _get_route_motion_target(_patrol_route, _patrol_index, PATROL_POINT_REACHED_DISTANCE)
	var direction := _get_obstacle_aware_direction(motion_target)
	if direction == Vector2.ZERO:
		_refresh_patrol_route(radius)
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	_play_animation("run" if running else "walk", direction)
	return direction * current_speed * speed_multiplier

func _follow_escape_route(speed_multiplier: float) -> Vector2:
	if _escape_route.is_empty() or _escape_index >= _escape_route.size():
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	var target := _escape_route[_escape_index]
	var to_target := target - global_position
	if to_target.length() <= ESCAPE_POINT_REACHED_DISTANCE:
		_escape_index += 1
		if _escape_index >= _escape_route.size():
			_play_animation("idle", _last_direction)
			return Vector2.ZERO
		target = _escape_route[_escape_index]
		to_target = target - global_position
	if to_target.length() <= 0.001:
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	var motion_target := _get_route_motion_target(_escape_route, _escape_index, ESCAPE_POINT_REACHED_DISTANCE)
	var direction := _get_obstacle_aware_direction(motion_target)
	if direction == Vector2.ZERO:
		_play_animation("idle", _last_direction)
		return Vector2.ZERO
	_play_animation("run", direction)
	return direction * current_speed * speed_multiplier

func _get_obstacle_aware_direction(target: Vector2) -> Vector2:
	var to_target := target - global_position
	if to_target.length() <= 0.001:
		return Vector2.ZERO
	var base_direction := to_target.normalized()
	var check_distance := minf(OBSTACLE_LOOKAHEAD, to_target.length())
	if not _is_direction_blocked(base_direction, check_distance):
		return base_direction
	var now := Time.get_ticks_msec() / 1000.0
	if terrain_jump_enabled and now >= _terrain_jump_cooldown_until:
		var jump_landing: Variant = _find_terrain_jump_landing(base_direction)
		if jump_landing is Vector2:
			# Keep moving toward the target so _physics_process starts the visible jump.
			return base_direction
	var path_direction := _get_world_path_direction(target)
	if path_direction != Vector2.ZERO:
		return path_direction
	var dodge_direction := _get_dodge_direction(base_direction, check_distance)
	if dodge_direction != Vector2.ZERO:
		return dodge_direction
	for angle_offset in [0.42 * _avoid_side_bias, -0.42 * _avoid_side_bias, 0.84 * _avoid_side_bias, -0.84 * _avoid_side_bias, 1.26 * _avoid_side_bias, -1.26 * _avoid_side_bias]:
		var candidate := base_direction.rotated(angle_offset)
		if not _is_direction_blocked(candidate, check_distance):
			_avoid_side_bias = signf(angle_offset) if absf(angle_offset) > 0.001 else _avoid_side_bias
			return candidate.normalized()
	return Vector2.ZERO

func _get_route_motion_target(route: Array[Vector2], index: int, reached_distance: float) -> Vector2:
	if route.is_empty() or index >= route.size():
		return global_position
	var current_target := route[index]
	if index + 1 >= route.size():
		return current_target
	var next_target := route[index + 1]
	var current_to_next := next_target - current_target
	if current_to_next.length() <= 0.001:
		return current_target
	var distance_to_current := global_position.distance_to(current_target)
	if distance_to_current > ROUTE_CORNER_LOOKAHEAD + reached_distance:
		return current_target
	var lookahead := minf(ROUTE_CORNER_LOOKAHEAD, current_to_next.length() * 0.45)
	return current_target + current_to_next.normalized() * lookahead

func _get_dodge_direction(base_direction: Vector2, check_distance: float) -> Vector2:
	var normalized_base: Vector2 = base_direction.normalized()
	var side: Vector2 = normalized_base.orthogonal().normalized()
	for bias in [_avoid_side_bias, -_avoid_side_bias]:
		var lateral: Vector2 = side * bias
		var sidestep_point: Vector2 = global_position + lateral * DODGE_SIDE_STEP
		var around_point: Vector2 = sidestep_point + normalized_base * DODGE_FORWARD_STEP
		if _is_direction_blocked(lateral, DODGE_SIDE_STEP * 0.9):
			continue
		if not _is_path_segment_clear(sidestep_point, around_point):
			continue
		var candidate: Vector2 = (around_point - global_position).normalized()
		if not _is_direction_blocked(candidate, maxf(check_distance, DODGE_FORWARD_STEP * 0.75)):
			_avoid_side_bias = bias
			return candidate
	return Vector2.ZERO

func _is_direction_blocked(direction: Vector2, distance: float) -> bool:
	if direction == Vector2.ZERO or distance <= 1.0:
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + (direction.normalized() * distance))
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	query.exclude = [self]
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	return not result.is_empty()

func _refresh_patrol_route(radius: float) -> void:
	_patrol_route.clear()
	_patrol_index = 0
	var anchor := global_position if _home_position == Vector2.ZERO else _home_position.lerp(global_position, 0.28)
	_home_position = anchor
	var heading := _last_direction if _last_direction.length() > 0.01 else _route_heading
	if heading.length() <= 0.01:
		heading = Vector2.RIGHT.rotated(_wildlife_rng.randf_range(0.0, TAU))
	heading = heading.normalized()
	var current_anchor := anchor
	for i in range(PATROL_ROUTE_POINT_COUNT):
		var turn_direction := -1.0 if i % 2 == 0 else 1.0
		var angle_offset := _wildlife_rng.randf_range(0.14, 0.38) * turn_direction
		heading = heading.rotated(angle_offset).normalized()
		var step_distance := _wildlife_rng.randf_range(radius * 0.48, radius * 0.82)
		var point := _pick_walkable_point_in_direction(current_anchor, heading, step_distance)
		if point == Vector2.ZERO:
			point = _pick_walkable_point(current_anchor, radius * 0.30, radius * 0.60)
		if point != Vector2.ZERO:
			_patrol_route.append(point)
			current_anchor = point
	_route_heading = heading
	if _patrol_route.is_empty():
		_patrol_route.append(global_position)

func _refresh_escape_route(threat: Node2D, step_distance: float) -> void:
	if threat == null or not is_instance_valid(threat):
		return
	if not _escape_route.is_empty() and _escape_index < _escape_route.size():
		var remaining_target := _escape_route[_escape_index]
		if global_position.distance_to(remaining_target) > ESCAPE_POINT_REACHED_DISTANCE:
			return
	_escape_route.clear()
	_escape_index = 0
	var away := (global_position - threat.global_position).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT.rotated(_wildlife_rng.randf_range(0.0, TAU))
	var origin := global_position
	for i in range(ESCAPE_ROUTE_POINT_COUNT):
		var angle_offset := _wildlife_rng.randf_range(-0.45, 0.45)
		var candidate_dir := away.rotated(angle_offset).normalized()
		var point := _pick_walkable_point(origin + candidate_dir * step_distance * float(i + 1), step_distance * 0.3, step_distance * 0.8)
		if point != Vector2.ZERO:
			_escape_route.append(point)
	if _escape_route.is_empty():
		var fallback := global_position + away * step_distance
		_escape_route.append(fallback)

func _clear_escape_route() -> void:
	_escape_route.clear()
	_escape_index = 0

func _pick_walkable_point_in_direction(anchor: Vector2, direction: Vector2, distance: float) -> Vector2:
	var base_direction := direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
	for _i in range(12):
		var angle_offset := _wildlife_rng.randf_range(-0.26, 0.26)
		var distance_scale := _wildlife_rng.randf_range(0.82, 1.08)
		var candidate_direction := base_direction.rotated(angle_offset).normalized()
		var candidate := anchor + candidate_direction * distance * distance_scale
		if _is_walkable_point(candidate):
			return candidate
	return Vector2.ZERO

func _pick_walkable_point(anchor: Vector2, min_distance: float, max_distance: float) -> Vector2:
	for _i in range(20):
		var angle := _wildlife_rng.randf_range(0.0, TAU)
		var distance := _wildlife_rng.randf_range(min_distance, max_distance)
		var candidate := anchor + Vector2.RIGHT.rotated(angle) * distance
		if _is_walkable_point(candidate):
			return candidate
	return anchor if _is_walkable_point(anchor) else Vector2.ZERO

func _is_path_segment_clear(from_point: Vector2, to_point: Vector2) -> bool:
	var delta := to_point - from_point
	if delta.length() <= 2.0:
		return true
	var query := PhysicsRayQueryParameters2D.create(from_point, to_point)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	query.exclude = [self]
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	return result.is_empty()

func _is_walkable_point(point: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = point
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	var result := get_world_2d().direct_space_state.intersect_point(query, 6)
	return result.is_empty()

func _get_patrol_radius() -> float:
	if animal_kind == &"deer":
		return 104.0
	if animal_kind == &"turkey":
		return 86.0
	return 132.0

func _get_primary_threat(player_radius: float, fox_radius: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := INF
	if _player != null and is_instance_valid(_player):
		var player_distance := global_position.distance_to(_player.global_position)
		if player_distance <= player_radius:
			nearest = _player
			nearest_distance = player_distance
	for node in get_tree().get_nodes_in_group("wildlife_fox"):
		if not _is_wild_fox(node):
			continue
		var fox_node := node as Node2D
		var fox_distance := global_position.distance_to(fox_node.global_position)
		if fox_distance <= fox_radius and fox_distance < nearest_distance:
			nearest = fox_node
			nearest_distance = fox_distance
	return nearest

func _is_wild_fox(node: Node) -> bool:
	if node == null or not is_instance_valid(node) or node == self or not (node is Node2D):
		return false
	if node.has_method("is_alive") and not node.is_alive():
		return false
	if node.has_method("is_tamed") and bool(node.call("is_tamed")):
		return false
	if node.has_method("is_friendly_wildlife") and bool(node.call("is_friendly_wildlife")):
		return false
	return true

func _find_nearest_prey(max_distance: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_sq := max_distance * max_distance
	for group_name in ["wildlife_deer", "wildlife_turkey"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node == null or not is_instance_valid(node) or not (node is Node2D):
				continue
			if node.has_method("is_alive") and not node.is_alive():
				continue
			if node.is_in_group("friendly_summon"):
				continue
			var distance_sq := global_position.distance_squared_to((node as Node2D).global_position)
			if distance_sq < nearest_sq:
				nearest_sq = distance_sq
				nearest = node as Node2D
	return nearest

func _try_attack_target(target: Node2D, damage_amount: int) -> void:
	if target == null or not is_instance_valid(target):
		return
	if _attack_cooldown > 0.0:
		return
	if not target.has_method("take_damage"):
		return
	_attack_cooldown = 0.8
	var payload := make_damage_payload(target, 0, 12.0, false)
	var resolved_damage := damage_amount
	if _tamed and animal_kind == &"fox":
		resolved_damage = maxi(1, int(round(float(damage_amount) * _pet_attack_multiplier)))
	payload["base_damage"] = resolved_damage
	payload["team_tag"] = team_tag
	target.take_damage(payload)

func _find_nearest_hostile_target(max_distance: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_sq := max_distance * max_distance
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node) or node == self:
			continue
		if node.is_in_group("wildlife"):
			continue
		if not (node is Node2D):
			continue
		if node.has_method("is_alive") and not node.is_alive():
			continue
		var distance_sq := global_position.distance_squared_to((node as Node2D).global_position)
		if distance_sq < nearest_sq:
			nearest_sq = distance_sq
			nearest = node as Node2D
	return nearest

func _ensure_player_ref() -> void:
	if _tamed_owner != null and is_instance_valid(_tamed_owner):
		_player = _tamed_owner
		return
	if _player != null and is_instance_valid(_player):
		return
	var scene := get_tree().current_scene
	if scene != null:
		_player = scene.find_child("player", true, false) as Node2D

func start_predator_hunt(predator: Node2D) -> bool:
	if animal_kind != &"deer" or predator == null or not is_instance_valid(predator) or not alive:
		return false
	_predator_fox = predator
	_deer_flee_stamina = DEER_FLEE_STAMINA_MAX
	_deer_exhausted_until = -1.0
	_flee_until = Time.get_ticks_msec() / 1000.0 + 8.0
	_refresh_escape_route(predator, 112.0)
	return true

func is_predator_exhausted_target(predator: Node2D) -> bool:
	return animal_kind == &"deer" and predator != null and predator == _predator_fox and Time.get_ticks_msec() / 1000.0 < _deer_exhausted_until

func _clear_predator_hunt() -> void:
	_predator_fox = null
	_deer_exhausted_until = -1.0
	_clear_escape_route()

func _clear_active_prey() -> void:
	_active_prey = null
	_hunt_signal_until = -1.0

func _take_damage_as_pet(damage_info: Dictionary) -> int:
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
	var low_health_threshold := maxi(1, int(round(float(current_max_health) * _pet_hide_health_ratio)))
	current_health = maxi(low_health_threshold, current_health - mitigated)
	_pet_retreating = current_health <= low_health_threshold
	if _pet_retreating:
		_clear_active_prey()
	can_take_damage = false
	if _invuln_timer != null:
		_invuln_timer.wait_time = invulnerability_duration
		_invuln_timer.start()
	_apply_knockback(source, knockback_strength)
	_flash_sprite()
	_spawn_damage_text(mitigated, is_crit)
	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)
	if source is Combatant:
		var combat_source: Combatant = source as Combatant
		if combat_source != null:
			combat_source._emit_damage_dealt(self, mitigated, is_crit)
	elif source != null and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)
	var now := Time.get_ticks_msec() / 1000.0
	_hurt_until = now + 0.22
	if source is Node2D:
		_last_direction = (global_position - (source as Node2D).global_position).normalized()
	_play_animation("hurt", _last_direction)
	return mitigated

func take_damage(damage_info: Dictionary) -> int:
	if _tamed and animal_kind == &"fox":
		return _take_damage_as_pet(damage_info)
	var source: Variant = damage_info.get("source", null)
	var dealt := super.take_damage(damage_info)
	if dealt <= 0:
		return dealt
	var now := Time.get_ticks_msec() / 1000.0
	_hurt_until = now + 0.22
	if source is Node2D:
		_last_direction = (global_position - (source as Node2D).global_position).normalized()
	if animal_kind == &"deer":
		var tame_owner := _resolve_tame_owner_from_source(source)
		if tame_owner != null:
			_tame_candidate_owner = tame_owner
			_tame_candidate_until = now + DEER_TAME_ATTACK_WINDOW
			if tame_owner.has_method("_try_claim_attacked_deer_for_taming") and bool(tame_owner.call("_try_claim_attacked_deer_for_taming", self)):
				return dealt
		_flee_until = now + DEER_FLEE_SECONDS
		if source is Node2D:
			if source.is_in_group("wildlife_fox"):
				_predator_fox = source as Node2D
				_deer_exhausted_until = -1.0
			_refresh_escape_route(source as Node2D, 92.0)
	elif animal_kind == &"turkey":
		_flee_until = now + DEER_FLEE_SECONDS
		if source is Node2D:
			_refresh_escape_route(source as Node2D, 86.0)
	elif animal_kind == &"fox" and not _tamed:
		if source != null and source.has_method("get_team") and source.get_team() == &"player":
			_aggro_until = now + FOX_AGGRO_SECONDS
	_enter_idle_state()
	_play_animation("hurt", _last_direction)
	return dealt

func _resolve_tame_owner_from_source(source: Variant) -> Node2D:
	if not (source is Node2D):
		return null
	var source_node := source as Node2D
	if source_node.has_method("get_summon_owner"):
		var summon_owner: Variant = source_node.call("get_summon_owner")
		if summon_owner is Node2D and is_instance_valid(summon_owner):
			var summon_owner_node := summon_owner as Node2D
			if summon_owner_node.has_method("get_team") and summon_owner_node.get_team() == &"player":
				return summon_owner_node
	if source_node.has_method("get_team") and source_node.get_team() == &"player":
		return source_node
	return null

func _on_died(killer: Node) -> void:
	_cancel_terrain_jump()
	if _predator_fox != null and is_instance_valid(_predator_fox) and _predator_fox.has_method("_clear_active_prey"):
		_predator_fox.call("_clear_active_prey")
	var loot_receiver: Node = killer
	if (loot_receiver == null or not loot_receiver.has_method("add_inventory_loot")) and killer != null and killer.has_method("get_summon_owner"):
		var summon_owner: Variant = killer.call("get_summon_owner")
		if summon_owner != null and summon_owner.has_method("add_inventory_loot"):
			loot_receiver = summon_owner as Node
	if loot_receiver != null and loot_receiver.has_method("add_inventory_loot"):
		match animal_kind:
			&"deer":
				loot_receiver.add_inventory_loot("deer_meat", 1, false)
			&"fox":
				loot_receiver.add_inventory_loot("fox_pelt", 1, false)
			&"turkey":
				loot_receiver.add_inventory_loot("turkey_drumstick", 1, false)
	velocity = Vector2.ZERO
	_play_animation("death", _last_direction)
	if is_in_group("damageable_enemy"):
		remove_from_group("damageable_enemy")
	collision_layer = 0
	collision_mask = 0
	if _death_timer != null:
		_death_timer.start()
	else:
		queue_free()

func _play_animation(action: String, direction: Vector2) -> void:
	if _anim_sprite == null or _anim_sprite.sprite_frames == null:
		return
	var anim_name := _get_anim_name(action, direction)
	if _anim_sprite.animation != StringName(anim_name):
		_anim_sprite.play(StringName(anim_name))
	elif not _anim_sprite.is_playing():
		_anim_sprite.play(StringName(anim_name))
	_anim_sprite.flip_h = false

func _get_anim_name(action: String, direction: Vector2) -> String:
	if absf(direction.x) > absf(direction.y):
		var horizontal := "%s_right" % action if direction.x >= 0.0 else "%s_left" % action
		if _has_animation(horizontal):
			return horizontal
		var side_name := "%s_side" % action
		if _has_animation(side_name):
			return side_name
	if direction.y < 0.0:
		var back_name := "%s_back" % action
		if _has_animation(back_name):
			return back_name
	var front_name := "%s_front" % action
	if _has_animation(front_name):
		return front_name
	if action == "death" and _has_animation("death_right"):
		return "death_right"
	return String(action)

func _has_animation(animation_name: String) -> bool:
	return _anim_sprite != null and _anim_sprite.sprite_frames != null and _anim_sprite.sprite_frames.has_animation(StringName(animation_name))

func _build_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	var data := _get_sheet_data()
	_add_action_frames(frames, "idle", data.get("idle", {}), 4, 7.0)
	_add_action_frames(frames, "walk", data.get("walk", {}), 6, 8.5)
	_add_action_frames(frames, "run", data.get("run", {}), 6, 10.5)
	_add_action_frames(frames, "hurt", data.get("hurt", {}), 4, 10.0)
	_add_action_frames(frames, "death", data.get("death", {}), int(data.get("death_frames", 6)), 8.0)
	return frames

func _add_action_frames(frames: SpriteFrames, action: String, sheet_data: Dictionary, frame_count: int, speed: float) -> void:
	var sheet := sheet_data.get("sheet", null) as Texture2D
	if sheet == null:
		return
	var rows: Dictionary = sheet_data.get("rows", {"back": 0, "left": 1, "front": 2, "right": 3})
	for direction_name in rows.keys():
		var animation_name := "%s_%s" % [action, direction_name]
		frames.add_animation(animation_name)
		frames.set_animation_loop(animation_name, action != "death" and action != "hurt")
		frames.set_animation_speed(animation_name, speed)
		var row := int(rows[direction_name])
		for frame_index in range(frame_count):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(float(frame_index * FRAME_SIZE.x), float(row * FRAME_SIZE.y), float(FRAME_SIZE.x), float(FRAME_SIZE.y))
			frames.add_frame(animation_name, atlas)

func _get_sheet_data() -> Dictionary:
	if animal_kind == &"deer":
		return {
			"idle": {"sheet": DEER_IDLE_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"walk": {"sheet": DEER_WALK_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"run": {"sheet": DEER_RUN_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"hurt": {"sheet": DEER_HURT_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"death": {"sheet": DEER_DEATH_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"death_frames": 7,
		}
	if animal_kind == &"turkey":
		return {
			"idle": {"sheet": TURKEY_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"walk": {"sheet": TURKEY_SHEET, "rows": {"back": 4, "left": 5, "front": 6, "right": 7}},
			"run": {"sheet": TURKEY_SHEET, "rows": {"back": 4, "left": 5, "front": 6, "right": 7}},
			"hurt": {"sheet": TURKEY_SHEET, "rows": {"back": 0, "left": 1, "front": 2, "right": 3}},
			"death": {"sheet": TURKEY_SHEET, "rows": {"back": 2, "left": 1, "front": 2, "right": 3}},
			"death_frames": 6,
		}
	return {
		"idle": {"sheet": FOX_IDLE_SHEET, "rows": {"front": 0, "left": 1, "back": 2, "right": 3}},
		"walk": {"sheet": FOX_WALK_SHEET, "rows": {"front": 0, "left": 1, "back": 2, "right": 3}},
		"run": {"sheet": FOX_RUN_SHEET, "rows": {"front": 0, "left": 1, "back": 2, "right": 3}},
		"hurt": {"sheet": FOX_HURT_SHEET, "rows": {"front": 0, "left": 1, "back": 2, "right": 3}},
		"death": {"sheet": FOX_DEATH_SHEET, "rows": {"front": 0, "left": 1, "back": 2, "right": 3}},
		"death_frames": 6,
	}
