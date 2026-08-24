extends Combatant

signal trade_requested(player: Node2D)
signal trade_range_exited(player: Node2D)

const RETALIATION_DAMAGE := 250000
const MONSTER_AURA_RADIUS := 180.0
const MONSTER_AURA_DAMAGE := 999999
const MONSTER_AURA_KNOCKBACK := 120.0
const MONSTER_AURA_INTERVAL := 0.25
const TRACK_WALK_ATTACK_DISTANCE := 72.0
const TRACK_RUN_ATTACK_DISTANCE := 140.0
const HURT_ANIM_LOCK := 0.24
const ATTACK_ANIM_LOCK := 0.52
const IDLE_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Idle_with_shadow.png")
const WALK_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Walk_with_shadow.png")
const RUN_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Run_with_shadow.png")
const ATTACK_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_attack_with_shadow.png")
const WALK_ATTACK_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Walk_Attack_with_shadow.png")
const RUN_ATTACK_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Run_Attack_with_shadow.png")
const HURT_SHEET := preload("res://art/Swordsman/PNG/Swordsman_lvl1/With_shadow/Swordsman_lvl1_Hurt_with_shadow.png")
const IDLE_FRAME_SIZE := Vector2i(48, 64)
const WALK_FRAME_SIZE := Vector2i(48, 64)
const RUN_FRAME_SIZE := Vector2i(64, 64)
const ATTACK_FRAME_SIZE := Vector2i(64, 64)
const WALK_ATTACK_FRAME_SIZE := Vector2i(48, 64)
const RUN_ATTACK_FRAME_SIZE := Vector2i(64, 64)
const HURT_FRAME_SIZE := Vector2i(64, 64)
const IDLE_FRAME_COUNT := 16
const WALK_FRAME_COUNT := 8
const RUN_FRAME_COUNT := 8
const ATTACK_FRAME_COUNT := 8
const WALK_ATTACK_FRAME_COUNT := 8
const RUN_ATTACK_FRAME_COUNT := 8
const HURT_FRAME_COUNT := 5
const IDLE_FPS := 8.0
const WALK_FPS := 11.0
const RUN_FPS := 12.0
const ATTACK_FPS := 15.0
const WALK_ATTACK_FPS := 12.0
const RUN_ATTACK_FPS := 14.0
const HURT_FPS := 14.0
const PLAYER_SIZED_SPRITE_SCALE := 0.75

var _trade_player: Node2D
var _monster_aura_cooldown: float = 0.0
var _anim_lock_time: float = 0.0
var _facing_anim_prefix: StringName = &"front"
var _anim_sprite: AnimatedSprite2D

func _ready() -> void:
	add_to_group("swordsmaster")
	team_tag = &"neutral"
	base_max_health = 2500000
	base_attack = RETALIATION_DAMAGE
	base_defense = 9999
	base_speed = 0.0
	base_crit_chance = 0.0
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 0
	invulnerability_duration = 0.05
	super._ready()
	current_health = current_max_health
	collision_layer = PHYSICS_LAYERS.ACTORS
	collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	input_pickable = true
	_anim_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_setup_animation_frames()
	if _anim_sprite != null:
		_anim_sprite.scale = Vector2.ONE * PLAYER_SIZED_SPRITE_SCALE
	_play_idle_animation()
	var trigger := get_node_or_null("trade_trigger") as Area2D
	if trigger != null:
		trigger.collision_layer = 0
		trigger.collision_mask = PHYSICS_LAYERS.PLAYER
		trigger.body_entered.connect(_on_trade_trigger_body_entered)
		trigger.body_exited.connect(_on_trade_trigger_body_exited)

func take_damage(damage_info: Dictionary) -> int:
	var dealt := super.take_damage(damage_info)
	var source: Object = damage_info.get("source", null) as Object
	if dealt > 0 and source is Node2D:
		_play_hurt_animation_toward((source as Node2D).global_position)
	if dealt > 0 and source != null and source.has_method("take_damage"):
		var payload: Dictionary = {
			"source": self,
			"base_damage": RETALIATION_DAMAGE,
			"crit_bonus": 1.0,
			"is_crit": false,
			"knockback": 24.0,
			"team_tag": &"neutral",
		}
		source.take_damage(payload)
	return dealt

func _physics_process(delta: float) -> void:
	_update_animation_state(delta)
	_update_monster_aura(delta)

func _update_monster_aura(delta: float) -> void:
	_monster_aura_cooldown = maxf(0.0, _monster_aura_cooldown - delta)
	if _monster_aura_cooldown > 0.0:
		return
	_monster_aura_cooldown = MONSTER_AURA_INTERVAL
	var nearest_enemy: Combatant = null
	var nearest_distance_sq := INF
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node) or not (node is Combatant):
			continue
		var enemy := node as Combatant
		if enemy == null or enemy == self or not enemy.is_inside_tree() or not enemy.is_alive():
			continue
		var distance_sq := global_position.distance_squared_to(enemy.global_position)
		if distance_sq > MONSTER_AURA_RADIUS * MONSTER_AURA_RADIUS:
			continue
		if distance_sq < nearest_distance_sq:
			nearest_distance_sq = distance_sq
			nearest_enemy = enemy
		var payload: Dictionary = {
			"source": self,
			"base_damage": MONSTER_AURA_DAMAGE,
			"crit_bonus": 1.0,
			"is_crit": false,
			"knockback": MONSTER_AURA_KNOCKBACK,
			"team_tag": &"neutral",
			"bypass_invulnerability": true,
		}
		enemy.take_damage(payload)
	if nearest_enemy != null:
		_face_toward(nearest_enemy.global_position)

func _on_died(_killer: Node) -> void:
	current_health = current_max_health
	alive = true
	can_take_damage = true
	_update_healthbar(false)

func _on_trade_trigger_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body.is_in_group("player") or (body.has_method("get_team") and body.get_team() == &"player"):
		_trade_player = body

func _on_trade_trigger_body_exited(body: Node2D) -> void:
	if body == null:
		return
	if body.is_in_group("player") or (body.has_method("get_team") and body.get_team() == &"player"):
		if body == _trade_player:
			_trade_player = null
		trade_range_exited.emit(body)

func _input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if not can_trade_with(_trade_player):
		return
	if _trade_player.has_method("_can_accept_world_input") and not bool(_trade_player.call("_can_accept_world_input")):
		return
	if not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_RIGHT:
		return
	trade_requested.emit(_trade_player)
	get_viewport().set_input_as_handled()

func can_trade_with(player: Node2D) -> bool:
	return player != null and is_instance_valid(player) and player == _trade_player

func request_trade_if_available(player: Node2D) -> bool:
	if not can_trade_with(player):
		return false
	if player.has_method("_can_accept_world_input") and not bool(player.call("_can_accept_world_input")):
		return false
	trade_requested.emit(player)
	return true

func _setup_animation_frames() -> void:
	if _anim_sprite == null:
		return
	var frames := SpriteFrames.new()
	_add_sheet_animation(frames, "front_idle", IDLE_SHEET, IDLE_FRAME_SIZE, 2, IDLE_FRAME_COUNT, IDLE_FPS)
	_add_sheet_animation(frames, "side_idle", IDLE_SHEET, IDLE_FRAME_SIZE, 1, IDLE_FRAME_COUNT, IDLE_FPS)
	_add_sheet_animation(frames, "back_idle", IDLE_SHEET, IDLE_FRAME_SIZE, 0, IDLE_FRAME_COUNT, IDLE_FPS)
	_add_sheet_animation(frames, "front_walk", WALK_SHEET, WALK_FRAME_SIZE, 2, WALK_FRAME_COUNT, WALK_FPS)
	_add_sheet_animation(frames, "side_walk", WALK_SHEET, WALK_FRAME_SIZE, 1, WALK_FRAME_COUNT, WALK_FPS)
	_add_sheet_animation(frames, "back_walk", WALK_SHEET, WALK_FRAME_SIZE, 0, WALK_FRAME_COUNT, WALK_FPS)
	_add_sheet_animation(frames, "front_run", RUN_SHEET, RUN_FRAME_SIZE, 2, RUN_FRAME_COUNT, RUN_FPS)
	_add_sheet_animation(frames, "side_run", RUN_SHEET, RUN_FRAME_SIZE, 1, RUN_FRAME_COUNT, RUN_FPS)
	_add_sheet_animation(frames, "back_run", RUN_SHEET, RUN_FRAME_SIZE, 0, RUN_FRAME_COUNT, RUN_FPS)
	_add_sheet_animation(frames, "front_attack", ATTACK_SHEET, ATTACK_FRAME_SIZE, 2, ATTACK_FRAME_COUNT, ATTACK_FPS, false)
	_add_sheet_animation(frames, "side_attack", ATTACK_SHEET, ATTACK_FRAME_SIZE, 1, ATTACK_FRAME_COUNT, ATTACK_FPS, false)
	_add_sheet_animation(frames, "back_attack", ATTACK_SHEET, ATTACK_FRAME_SIZE, 0, ATTACK_FRAME_COUNT, ATTACK_FPS, false)
	_add_sheet_animation(frames, "front_walk_attack", WALK_ATTACK_SHEET, WALK_ATTACK_FRAME_SIZE, 2, WALK_ATTACK_FRAME_COUNT, WALK_ATTACK_FPS, false)
	_add_sheet_animation(frames, "side_walk_attack", WALK_ATTACK_SHEET, WALK_ATTACK_FRAME_SIZE, 1, WALK_ATTACK_FRAME_COUNT, WALK_ATTACK_FPS, false)
	_add_sheet_animation(frames, "back_walk_attack", WALK_ATTACK_SHEET, WALK_ATTACK_FRAME_SIZE, 0, WALK_ATTACK_FRAME_COUNT, WALK_ATTACK_FPS, false)
	_add_sheet_animation(frames, "front_run_attack", RUN_ATTACK_SHEET, RUN_ATTACK_FRAME_SIZE, 2, RUN_ATTACK_FRAME_COUNT, RUN_ATTACK_FPS, false)
	_add_sheet_animation(frames, "side_run_attack", RUN_ATTACK_SHEET, RUN_ATTACK_FRAME_SIZE, 1, RUN_ATTACK_FRAME_COUNT, RUN_ATTACK_FPS, false)
	_add_sheet_animation(frames, "back_run_attack", RUN_ATTACK_SHEET, RUN_ATTACK_FRAME_SIZE, 0, RUN_ATTACK_FRAME_COUNT, RUN_ATTACK_FPS, false)
	_add_sheet_animation(frames, "front_hurt", HURT_SHEET, HURT_FRAME_SIZE, 2, HURT_FRAME_COUNT, HURT_FPS, false)
	_add_sheet_animation(frames, "side_hurt", HURT_SHEET, HURT_FRAME_SIZE, 1, HURT_FRAME_COUNT, HURT_FPS, false)
	_add_sheet_animation(frames, "back_hurt", HURT_SHEET, HURT_FRAME_SIZE, 0, HURT_FRAME_COUNT, HURT_FPS, false)
	_anim_sprite.sprite_frames = frames
	_anim_sprite.animation = &"front_idle"
	_anim_sprite.play()

func _add_sheet_animation(frames: SpriteFrames, animation_name: String, texture: Texture2D, frame_size: Vector2i, row: int, frame_count: int, fps: float, loop: bool = true) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, loop)
	for frame_index in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(frame_index * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
		frames.add_frame(animation_name, atlas)

func _update_animation_state(delta: float) -> void:
	if _anim_sprite == null:
		return
	_anim_lock_time = maxf(0.0, _anim_lock_time - delta)
	if _anim_lock_time > 0.0:
		return
	var focus_target := _get_focus_target()
	if focus_target != null:
		_face_toward(focus_target.global_position)
	_play_idle_animation()

func _get_focus_target() -> Node2D:
	var nearest_enemy: Node2D = null
	var nearest_enemy_distance_sq := INF
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy := node as Node2D
		if enemy == self or not enemy.is_inside_tree():
			continue
		if enemy is Combatant and not (enemy as Combatant).is_alive():
			continue
		var distance_sq := global_position.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_enemy_distance_sq and distance_sq <= MONSTER_AURA_RADIUS * MONSTER_AURA_RADIUS:
			nearest_enemy_distance_sq = distance_sq
			nearest_enemy = enemy
	if nearest_enemy != null:
		return nearest_enemy
	if _trade_player != null and is_instance_valid(_trade_player):
		return _trade_player
	return null

func _face_toward(target_position: Vector2) -> void:
	var direction := target_position - global_position
	if absf(direction.x) > absf(direction.y):
		_facing_anim_prefix = &"side"
		_anim_sprite.flip_h = direction.x < 0.0
	elif direction.y < 0.0:
		_facing_anim_prefix = &"back"
		_anim_sprite.flip_h = false
	else:
		_facing_anim_prefix = &"front"
		_anim_sprite.flip_h = false

func _play_idle_animation() -> void:
	if _anim_sprite == null:
		return
	var animation_name := String(_facing_anim_prefix) + "_idle"
	if _anim_sprite.animation != StringName(animation_name):
		_anim_sprite.play(animation_name)
	elif not _anim_sprite.is_playing():
		_anim_sprite.play(animation_name)

func _play_walk_animation() -> void:
	if _anim_sprite == null:
		return
	var animation_name := String(_facing_anim_prefix) + "_walk"
	if _anim_sprite.animation != StringName(animation_name):
		_anim_sprite.play(animation_name)
	elif not _anim_sprite.is_playing():
		_anim_sprite.play(animation_name)

func _play_attack_animation_toward(target_position: Vector2, distance: float = -1.0) -> void:
	if _anim_sprite == null:
		return
	_face_toward(target_position)
	var effective_distance := distance
	if effective_distance < 0.0:
		effective_distance = global_position.distance_to(target_position)
	_anim_lock_time = ATTACK_ANIM_LOCK
	if effective_distance >= TRACK_RUN_ATTACK_DISTANCE:
		_anim_sprite.play(String(_facing_anim_prefix) + "_run_attack")
	elif effective_distance >= TRACK_WALK_ATTACK_DISTANCE:
		_anim_sprite.play(String(_facing_anim_prefix) + "_walk_attack")
	else:
		_anim_sprite.play(String(_facing_anim_prefix) + "_attack")

func _play_hurt_animation_toward(target_position: Vector2) -> void:
	if _anim_sprite == null:
		return
	_face_toward(target_position)
	_anim_lock_time = HURT_ANIM_LOCK
	_anim_sprite.play(String(_facing_anim_prefix) + "_hurt")
