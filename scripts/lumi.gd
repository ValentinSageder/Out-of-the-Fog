extends "res://scripts/combatant.gd"

signal released_from_fog
signal lore_ability_cast(ability_name: StringName)

# Lumi is a friendly NPC now, so her body reads at the same world size as the
# player instead of the former miniature companion size.
const SPIRIT_SCALE := 0.86
const SPIRIT_BODY_OFFSET := Vector2(0.0, -7.0)

@export_group("Story State")
@export var starts_bound: bool = false
@export_group("Companion Combat")
@export var target_search_radius: float = 460.0
@export var preferred_attack_distance: float = 112.0
@export var player_leash_distance: float = 230.0
@export var light_thread_cooldown: float = 1.15
@export var echo_cooldown: float = 6.4
@export var golden_light_cooldown: float = 12.0

var _player: Node2D
var _combat_target: Node2D
var _bound: bool = false
var _casting: bool = false
var _facing := Vector2.DOWN
var _light_thread_left: float = 0.0
var _echo_left: float = 2.2
var _golden_light_left: float = 5.0

@onready var _anim: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	team_tag = &"player"
	base_max_health = 1200
	base_attack = 36
	base_defense = 18
	base_speed = 92.0
	base_crit_chance = 0.08
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	xp_reward = 0
	invulnerability_duration = 0.3
	collision_layer = PHYSICS_LAYERS.ACTORS
	collision_mask = PHYSICS_LAYERS.WORLD
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	super._ready()
	_configure_npc_collision_perception()
	# Lumi is allowed to overlap the player and other actors while following,
	# but must still obey every map collider.
	collision_mask = PHYSICS_LAYERS.WORLD
	movement_perception_mask = PHYSICS_LAYERS.WORLD
	current_health = current_max_health
	add_to_group("lumi")
	add_to_group("player_ally")
	if _anim != null:
		_anim.scale = Vector2.ONE * SPIRIT_SCALE
	set_bound(starts_bound)


func _physics_process(delta: float) -> void:
	_light_thread_left = maxf(0.0, _light_thread_left - delta)
	_echo_left = maxf(0.0, _echo_left - delta)
	_golden_light_left = maxf(0.0, _golden_light_left - delta)
	if _bound or not alive:
		velocity = Vector2.ZERO
		return
	_resolve_player()
	_resolve_combat_target()
	if _casting:
		velocity = Vector2.ZERO
		return
	if _player != null and global_position.distance_to(_player.global_position) > player_leash_distance:
		_move_toward(_player.global_position, _player)
		return
	if _golden_light_left <= 0.0 and _player_needs_light():
		_cast_golden_light()
		return
	if _combat_target == null:
		_follow_player_or_idle()
		return
	var target_distance := global_position.distance_to(_combat_target.global_position)
	if _echo_left <= 0.0 and target_distance <= target_search_radius:
		_cast_lumis_echo(_combat_target)
		return
	if target_distance > preferred_attack_distance:
		_move_toward(_combat_target.global_position, _combat_target)
		return
	velocity = Vector2.ZERO
	_play_idle()
	if _light_thread_left <= 0.0:
		_cast_light_thread(_combat_target)


func set_player(player_node: Node2D) -> void:
	_player = player_node


func set_combat_target(target_node: Node2D) -> void:
	_combat_target = target_node


func set_bound(bound_value: bool) -> void:
	_bound = bound_value
	_casting = false
	velocity = Vector2.ZERO
	if _anim != null:
		_anim.modulate = Color(0.56, 0.67, 0.76, 0.68) if _bound else Color.WHITE
		_anim.speed_scale = 0.55 if _bound else 1.0
		_play_idle()
	queue_redraw()


func is_bound() -> bool:
	return _bound


func release_from_fog() -> void:
	if not _bound:
		return
	set_bound(false)
	_light_thread_left = 1.05
	_echo_left = 1.2
	_golden_light_left = 3.5
	_spawn_radiant_ring(global_position + SPIRIT_BODY_OFFSET, 14.0, Color(0.78, 1.0, 0.95, 0.95), 0.72)
	_spawn_radiant_ring(global_position + SPIRIT_BODY_OFFSET, 20.0, Color(1.0, 0.82, 0.40, 0.82), 0.92)
	_show_floating_label("LUMIS LICHT KEHRT ZURÜCK", Color(0.94, 0.88, 0.58, 1.0))
	if _anim != null:
		_anim.scale = Vector2.ONE * SPIRIT_SCALE * 0.78
		var release_tween := _anim.create_tween()
		release_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		release_tween.tween_property(_anim, "scale", Vector2.ONE * SPIRIT_SCALE * 1.12, 0.28)
		release_tween.tween_property(_anim, "scale", Vector2.ONE * SPIRIT_SCALE, 0.18)
	released_from_fog.emit()


func celebrate() -> void:
	if _bound or not alive:
		return
	_casting = true
	_play_animation(&"cast_golden_light")
	_spawn_radiant_ring(global_position + SPIRIT_BODY_OFFSET, 22.0, Color(1.0, 0.86, 0.45, 0.95), 1.15)
	await get_tree().create_timer(0.62).timeout
	if is_inside_tree():
		_casting = false
		_play_idle()


func add_xp(amount: int) -> void:
	if _player != null and is_instance_valid(_player) and _player.has_method("add_xp"):
		_player.call("add_xp", amount)
		return
	super.add_xp(amount)


func _resolve_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _resolve_combat_target() -> void:
	if _is_valid_target(_combat_target):
		return
	_combat_target = null
	var nearest_distance := target_search_radius
	for candidate_node in get_tree().get_nodes_in_group("damageable_enemy"):
		var candidate := candidate_node as Node2D
		if not _is_valid_target(candidate):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			_combat_target = candidate


func _is_valid_target(candidate: Node2D) -> bool:
	if candidate == null or not is_instance_valid(candidate):
		return false
	if candidate.has_method("is_alive") and not bool(candidate.call("is_alive")):
		return false
	if candidate.has_method("get_team") and candidate.call("get_team") == team_tag:
		return false
	return candidate.has_method("take_damage")


func _follow_player_or_idle() -> void:
	if _player == null or not is_instance_valid(_player):
		velocity = Vector2.ZERO
		_play_idle()
		return
	var follow_offset := Vector2(-34.0, 24.0)
	var follow_point := _player.global_position + follow_offset
	if global_position.distance_to(follow_point) > 58.0:
		_move_toward(follow_point, _player)
	else:
		velocity = Vector2.ZERO
		_play_idle()


func _move_toward(world_position: Vector2, focus: Node2D) -> void:
	var direction := _get_world_path_direction(world_position, focus)
	if direction == Vector2.ZERO:
		velocity = Vector2.ZERO
		_play_idle()
		return
	_facing = direction
	velocity = direction * current_speed
	_play_walk(direction)
	_move_npc_and_slide(focus)


func _cast_light_thread(target: Node2D) -> void:
	if not _is_valid_target(target):
		return
	_casting = true
	_light_thread_left = light_thread_cooldown
	_facing = global_position.direction_to(target.global_position)
	_play_directional_attack(_facing)
	var start_position := global_position + SPIRIT_BODY_OFFSET
	var target_position := target.global_position + Vector2(0.0, -12.0)
	_spawn_light_thread(start_position, target_position)
	lore_ability_cast.emit(&"lichtfaden")
	await get_tree().create_timer(0.27).timeout
	if is_inside_tree() and _is_valid_target(target):
		_apply_lore_damage(target, _scaled_player_attack(0.38, 24), 10.0)
	await get_tree().create_timer(0.18).timeout
	if is_inside_tree():
		_casting = false
		_play_idle()


func _cast_lumis_echo(target: Node2D) -> void:
	if not _is_valid_target(target):
		return
	_casting = true
	_echo_left = echo_cooldown
	velocity = Vector2.ZERO
	_play_animation(&"cast_golden_light")
	var echo_center := target.global_position
	_spawn_radiant_ring(echo_center, 46.0, Color(0.38, 0.96, 0.94, 0.94), 0.72)
	_spawn_radiant_ring(echo_center, 68.0, Color(0.92, 0.95, 0.78, 0.78), 0.92)
	lore_ability_cast.emit(&"lumis_echo")
	await get_tree().create_timer(0.43).timeout
	if is_inside_tree():
		for enemy_node in get_tree().get_nodes_in_group("damageable_enemy"):
			var enemy := enemy_node as Node2D
			if _is_valid_target(enemy) and enemy.global_position.distance_to(echo_center) <= 82.0:
				_apply_lore_damage(enemy, _scaled_player_attack(0.58, 34), 22.0)
	await get_tree().create_timer(0.22).timeout
	if is_inside_tree():
		_casting = false
		_play_idle()


func _cast_golden_light() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_casting = true
	_golden_light_left = golden_light_cooldown
	velocity = Vector2.ZERO
	_play_animation(&"cast_golden_light")
	var light_center := _player.global_position
	_spawn_radiant_ring(light_center, 54.0, Color(1.0, 0.82, 0.36, 0.96), 0.9)
	_spawn_radiant_ring(light_center, 86.0, Color(0.62, 1.0, 0.94, 0.74), 1.12)
	_show_floating_label("GOLDENES LICHT", Color(1.0, 0.86, 0.46, 1.0), light_center)
	lore_ability_cast.emit(&"goldenes_licht")
	await get_tree().create_timer(0.48).timeout
	if is_inside_tree() and _player != null and is_instance_valid(_player):
		var max_health := maxi(1, int(_player.get("current_max_health")))
		if _player.has_method("heal"):
			_player.call("heal", maxi(1, int(round(float(max_health) * 0.08))))
		for enemy_node in get_tree().get_nodes_in_group("damageable_enemy"):
			var enemy := enemy_node as Node2D
			if _is_valid_target(enemy) and enemy.global_position.distance_to(light_center) <= 104.0:
				_apply_lore_damage(enemy, _scaled_player_attack(0.30, 20), 34.0)
	await get_tree().create_timer(0.24).timeout
	if is_inside_tree():
		_casting = false
		_play_idle()


func _player_needs_light() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var max_health := maxi(1, int(_player.get("current_max_health")))
	var health := maxi(0, int(_player.get("current_health")))
	return float(health) / float(max_health) <= 0.82


func _scaled_player_attack(multiplier: float, minimum_damage: int) -> int:
	var player_attack := current_attack
	if _player != null and is_instance_valid(_player):
		player_attack = maxi(player_attack, int(_player.get("current_attack")))
	return maxi(minimum_damage, int(round(float(player_attack) * multiplier)))


func _apply_lore_damage(target: Node2D, amount: int, knockback: float) -> void:
	if not _is_valid_target(target):
		return
	target.call("take_damage", {
		"source": self,
		"base_damage": maxi(1, amount),
		"crit_bonus": 1.35,
		"is_crit": _rng.randf() < current_crit_chance,
		"knockback": knockback,
		"team_tag": team_tag,
	})


func _play_walk(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		_anim.flip_h = direction.x < 0.0
		_play_animation(&"walk_side")
	elif direction.y < 0.0:
		_anim.flip_h = false
		_play_animation(&"walk_back")
	else:
		_anim.flip_h = false
		_play_animation(&"walk_front")


func _play_directional_attack(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		_anim.flip_h = direction.x < 0.0
		_play_animation(&"attack_side")
	elif direction.y < 0.0:
		_anim.flip_h = false
		_play_animation(&"attack_back")
	else:
		_anim.flip_h = false
		_play_animation(&"attack_front")


func _play_idle() -> void:
	if _anim == null or _anim.sprite_frames == null:
		return
	if absf(_facing.x) > absf(_facing.y):
		_anim.flip_h = _facing.x < 0.0
		_play_animation(&"walk_side")
		_anim.pause()
		_anim.frame = 0
	elif _facing.y < 0.0:
		_anim.flip_h = false
		_play_animation(&"walk_back")
		_anim.pause()
		_anim.frame = 0
	else:
		_anim.flip_h = false
		_play_animation(&"idle_front")


func _play_animation(animation_name: StringName) -> void:
	if _anim == null or _anim.sprite_frames == null:
		return
	if not _anim.sprite_frames.has_animation(animation_name):
		return
	if _anim.animation != animation_name or not _anim.is_playing():
		_anim.play(animation_name)


func _spawn_light_thread(from_world: Vector2, to_world: Vector2) -> void:
	var parent_node := get_parent() as Node2D
	if parent_node == null:
		return
	var thread := Line2D.new()
	thread.name = "LumisLichtfaden"
	thread.width = 3.0
	thread.default_color = Color(1.0, 0.88, 0.48, 0.96)
	thread.z_index = 24
	thread.antialiased = false
	var delta := to_world - from_world
	var bend := delta.orthogonal().normalized() * minf(15.0, delta.length() * 0.12)
	thread.points = PackedVector2Array([Vector2.ZERO, delta * 0.5 + bend, delta])
	parent_node.add_child(thread)
	thread.global_position = from_world
	var cyan_echo := thread.duplicate() as Line2D
	cyan_echo.width = 1.0
	cyan_echo.default_color = Color(0.38, 1.0, 0.96, 0.92)
	parent_node.add_child(cyan_echo)
	cyan_echo.global_position = from_world + Vector2(0.0, 2.0)
	var tween := thread.create_tween()
	tween.set_parallel(true)
	tween.tween_property(thread, "modulate:a", 0.0, 0.42)
	tween.tween_property(thread, "width", 6.0, 0.42)
	var echo_tween := cyan_echo.create_tween()
	echo_tween.tween_property(cyan_echo, "modulate:a", 0.0, 0.48)
	tween.finished.connect(thread.queue_free)
	echo_tween.finished.connect(cyan_echo.queue_free)


func _spawn_radiant_ring(world_position: Vector2, radius: float, color: Color, duration: float) -> void:
	var parent_node := get_parent() as Node2D
	if parent_node == null:
		return
	var ring := Line2D.new()
	ring.name = "LumisEchoRing"
	ring.width = 3.0
	ring.default_color = color
	ring.closed = true
	ring.antialiased = false
	ring.z_index = 23
	for index in range(33):
		var angle := TAU * float(index) / 32.0
		ring.add_point(Vector2(cos(angle), sin(angle)) * radius)
	parent_node.add_child(ring)
	ring.global_position = world_position
	ring.scale = Vector2.ONE * 0.55
	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "scale", Vector2.ONE * 1.35, duration)
	tween.tween_property(ring, "modulate:a", 0.0, duration)
	tween.finished.connect(ring.queue_free)


func _show_floating_label(text_value: String, color: Color, world_position: Vector2 = Vector2.INF) -> void:
	var parent_node := get_parent() as Node2D
	if parent_node == null:
		return
	if not is_finite(world_position.x) or not is_finite(world_position.y):
		world_position = global_position
	var label := Label.new()
	label.text = text_value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", color)
	label.position = parent_node.to_local(world_position) + Vector2(-95.0, -62.0)
	label.size = Vector2(190.0, 28.0)
	label.z_index = 30
	parent_node.add_child(label)
	var tween := label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 20.0, 1.1)
	tween.tween_property(label, "modulate:a", 0.0, 1.1).set_delay(0.35)
	tween.finished.connect(label.queue_free)


func _draw() -> void:
	draw_circle(SPIRIT_BODY_OFFSET, 7.0, Color(0.34, 0.93, 0.88, 0.055))
	draw_arc(SPIRIT_BODY_OFFSET, 6.0, 0.0, TAU, 20, Color(0.72, 1.0, 0.94, 0.16), 1.0)
	if _bound:
		var bind_center := Vector2(0.0, -2.0)
		draw_arc(bind_center, 7.0, 0.0, TAU, 20, Color(0.48, 0.40, 0.66, 0.88), 1.0)
		draw_arc(bind_center, 10.0, 0.0, TAU, 20, Color(0.70, 0.78, 0.82, 0.56), 1.0)
		for angle in [0.0, PI * 0.5, PI, PI * 1.5]:
			var inner := Vector2.RIGHT.rotated(angle) * 7.0 + bind_center
			var outer := Vector2.RIGHT.rotated(angle) * 12.0 + bind_center
			draw_line(inner, outer, Color(0.55, 0.43, 0.68, 0.9), 1.0)
