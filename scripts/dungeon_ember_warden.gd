extends "res://scripts/enemy.gd"

const BOSS_TEXTURE := preload("res://art/Bosses/ember_warden.png")
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")
const BOSS_LASER_TEXTURE := preload("res://art/Bosses/vfx/boss_laser_cyan_pixel.png")
const BOSS_LASER_END_TEXTURE := preload("res://art/Bosses/vfx/boss_laser_end_pixel.png")
const BOSS_CIRCLE_RED_TEXTURE := preload("res://art/Bosses/vfx/boss_circle_red_pixel.png")
const BOSS_CIRCLE_BLUE_TEXTURE := preload("res://art/Bosses/vfx/boss_circle_blue_pixel.png")
const PRIME_FIRE_PROJECTILE_TEXTURE := preload("res://art/Bosses/vfx/boss_fire_projectile_pixel.png")
const PSYCHO_WAVE_SCENE := preload("res://scenes/wave.tscn")
const BOSS_SFX := preload("res://scripts/boss_sfx.gd")
const TARO_PRIMARY_ATTACK_SFX := preload("res://music/sfx/taro_attack.wav")
const BOSS_AOE_SFX := preload("res://music/sfx/boss_aoe_cast.wav")
const PRIME_FIRE_PROJECTILE_FRAME_SIZE := Vector2(32.0, 32.0)
const PRIME_FIRE_PROJECTILE_FRAME_COUNT := 4
const FRAME_SIZE := Vector2(48.0, 48.0)
const FRAME_ORIGIN_Y := 560.0
const MAX_BOSS_STAT := 9000000000000000000
const MAX_ACTIVE_PROJECTILES := 44
const MAX_ACTIVE_METEORS := 18
const MAX_ACTIVE_SHOCKWAVES := 4
const MAX_ACTIVE_PSYCHO_WAVES := 12
const PHASE_SURVIVAL_DURATION := 20.0
const PSYCHO_WAVE_BASE_COOLDOWN := 4.8
const PSYCHO_WAVE_SPEED := 168.0
const PSYCHO_WAVE_LIFETIME := 3.4
const PSYCHO_WAVE_HIT_RADIUS := 18.0

var dungeon_floor: int = 10
var milestone_rank: int = 1
var prime_taro_level: int = 1
var phase_count: int = 2
var phase: int = 1

var _phase_health_base: int = 1
var _phase_survival_time_left: float = PHASE_SURVIVAL_DURATION
var _phase_damage_open: bool = false
var _survival_ui_tick: float = 0.0
var _special_cooldown: float = 1.5
var _psycho_wave_cooldown: float = 2.6
var _attack_sequence: int = 0
var _phase_transition_lock: float = 0.0
var _facing_direction := Vector2.DOWN
var _local_rng := RandomNumberGenerator.new()
var _hazard_root: Node2D
var _projectiles: Array[Dictionary] = []
var _meteors: Array[Dictionary] = []
var _shockwaves: Array[Dictionary] = []
var _psycho_waves: Array[Dictionary] = []
var _orbit_flames: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _prime_summons: Array[Node2D] = []
var _prime_fire_projectile_frames: SpriteFrames
var _boss_ui_layer: CanvasLayer
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _info_label: Label
var _boss_primary_sfx_player: AudioStreamPlayer
var _boss_aoe_sfx_player: AudioStreamPlayer


func configure_floor(floor_value: int) -> void:
	dungeon_floor = maxi(10, floor_value)
	milestone_rank = get_milestone_rank_for_floor(dungeon_floor)
	prime_taro_level = get_prime_taro_level_for_floor(dungeon_floor)
	phase_count = get_phase_count_for_floor(dungeon_floor)
	if is_inside_tree():
		_apply_floor_stats()
		_update_boss_ui()


func get_milestone_rank_for_floor(floor_value: int) -> int:
	return maxi(1, floor_value / 10)


func get_phase_count_for_floor(floor_value: int) -> int:
	var base_phases := clampi(1 + get_milestone_rank_for_floor(floor_value), 2, 6)
	return clampi(base_phases + global.get_boss_extra_phase_count(), 2, 9)


func get_prime_taro_level_for_floor(floor_value: int) -> int:
	return clampi(floor_value, 1, 50)


func get_max_summon_taro_level_for_floor(floor_value: int) -> int:
	return clampi(get_milestone_rank_for_floor(floor_value), 1, 5)


func get_special_cooldown_for_floor(floor_value: int, phase_value: int) -> float:
	var rank_value := get_milestone_rank_for_floor(floor_value)
	return maxf(0.48, 2.05 - (float(phase_value - 1) * 0.22) - (float(rank_value - 1) * 0.07))


func _ready() -> void:
	show_fight_ring = false
	enforce_safe_sector_hits = false
	can_dash_toward_player = false
	attack_range = 42.0
	invulnerability_duration = 0.08
	team_tag = &"boss"
	super._ready()
	_fight_ring_charge = 0.0
	_fight_ring_broken = false
	_setup_boss_sfx()
	team_tag = &"boss"
	_local_rng.randomize()
	_apply_floor_stats()
	_setup_sprite_frames()
	_setup_collision_shapes()
	_setup_hazard_root()
	_setup_boss_ui()
	health_changed.connect(_on_boss_health_changed)
	_start_phase(1, true)
	_on_boss_health_changed(current_health, current_max_health)


func _apply_floor_stats() -> void:
	milestone_rank = get_milestone_rank_for_floor(dungeon_floor)
	prime_taro_level = get_prime_taro_level_for_floor(dungeon_floor)
	phase_count = get_phase_count_for_floor(dungeon_floor)
	phase = clampi(phase, 1, phase_count)
	var rank_power := pow(1.85, float(milestone_rank - 1))
	base_max_health = _bounded_stat(35000.0 * rank_power, 1)
	base_attack = _bounded_stat((48.0 + float(milestone_rank * 16)) * pow(1.18, float(milestone_rank - 1)), 1)
	base_defense = _bounded_stat(16.0 + float(milestone_rank * 8), 0)
	base_speed = minf(142.0, 84.0 + float(milestone_rank * 6))
	base_crit_chance = minf(0.28, 0.08 + float(milestone_rank) * 0.018)
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	level = 1
	xp_reward = _bounded_stat(350.0 * pow(1.35, float(milestone_rank - 1)), 1)
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	_phase_health_base = current_max_health
	current_health = current_max_health
	can_take_damage = false
	alive = true
	_special_cooldown = 1.35
	_psycho_wave_cooldown = 2.6
	if _attack_timer != null:
		_attack_timer.wait_time = maxf(0.34, 0.88 - float(milestone_rank - 1) * 0.035)


func _bounded_stat(value: float, minimum: int) -> int:
	if not is_finite(value):
		return MAX_BOSS_STAT
	return clampi(int(round(value)), minimum, MAX_BOSS_STAT)


func _setup_sprite_frames() -> void:
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		return
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	_add_sheet_animation(frames, &"Idle", 0, 3, 5.0, true)
	_add_sheet_animation(frames, &"walk_front", 3, 6, 8.0, true)
	_add_sheet_animation(frames, &"walk_side", 4, 6, 8.0, true)
	_add_sheet_animation(frames, &"walk_back", 5, 4, 8.0, true)
	_add_sheet_animation(frames, &"attack", 6, 4, 10.0, false)
	_add_sheet_animation(frames, &"attack_front", 6, 4, 10.0, false)
	_add_sheet_animation(frames, &"attack_side", 7, 4, 10.0, false)
	_add_sheet_animation(frames, &"attack_back", 8, 4, 10.0, false)
	_add_sheet_animation(frames, &"special", 6, 4, 9.0, false)
	_add_sheet_animation(frames, &"death", 9, 3, 7.0, false)
	sprite.sprite_frames = frames
	sprite.animation = &"Idle"
	sprite.position = Vector2(0.0, -17.0)
	sprite.scale = Vector2.ONE * 2.15
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.play(&"Idle")


func _add_sheet_animation(frames: SpriteFrames, animation_name: StringName, row: int, count: int, fps: float, looped: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looped)
	for column in range(count):
		var atlas := AtlasTexture.new()
		atlas.atlas = BOSS_TEXTURE
		var frame_position := Vector2(float(column) * FRAME_SIZE.x, FRAME_ORIGIN_Y + float(row) * FRAME_SIZE.y)
		var available_size := Vector2(
			minf(FRAME_SIZE.x, float(BOSS_TEXTURE.get_width()) - frame_position.x),
			minf(FRAME_SIZE.y, float(BOSS_TEXTURE.get_height()) - frame_position.y)
		)
		if available_size.x <= 0.0 or available_size.y <= 0.0:
			continue
		atlas.region = Rect2(frame_position, available_size)
		frames.add_frame(animation_name, atlas)


func _setup_collision_shapes() -> void:
	var body_shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if body_shape_node != null:
		var body_shape := CircleShape2D.new()
		body_shape.radius = 17.0
		body_shape_node.shape = body_shape
		body_shape_node.position = Vector2(0.0, 2.0)
	var hit_shape_node := get_node_or_null("enemy_hitbox/CollisionShape2D") as CollisionShape2D
	if hit_shape_node != null:
		var hit_shape := CircleShape2D.new()
		hit_shape.radius = 28.0
		hit_shape_node.shape = hit_shape
		hit_shape_node.position = Vector2(0.0, -2.0)
	var detection_shape_node := get_node_or_null("detection_area/CollisionShape2D") as CollisionShape2D
	if detection_shape_node != null:
		var detection_shape := CircleShape2D.new()
		detection_shape.radius = 420.0
		detection_shape_node.shape = detection_shape
	var small_bar := get_node_or_null("healthbar") as Control
	if small_bar != null:
		small_bar.visible = false


func _setup_hazard_root() -> void:
	_hazard_root = Node2D.new()
	_hazard_root.name = "EmberWardenHazards"
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.add_child.call_deferred(_hazard_root)
	else:
		add_child(_hazard_root)


func _physics_process(delta: float) -> void:
	_update_hazards(delta)
	if not alive:
		velocity = Vector2.ZERO
		return
	_resolve_player_reference()
	if _is_player_combat_ready() and not _phase_damage_open:
		_phase_survival_time_left = maxf(0.0, _phase_survival_time_left - delta)
		_survival_ui_tick -= delta
		if _phase_survival_time_left <= 0.0:
			_open_damage_window()
		elif _survival_ui_tick <= 0.0:
			_survival_ui_tick = 0.1
			_update_boss_ui()
	_phase_transition_lock = maxf(0.0, _phase_transition_lock - delta)
	_special_cooldown = maxf(0.0, _special_cooldown - delta)
	_psycho_wave_cooldown = maxf(0.0, _psycho_wave_cooldown - delta)
	if _phase_transition_lock <= 0.0 and _special_cooldown <= 0.0 and _is_player_combat_ready():
		_execute_special_pattern()
	if _phase_transition_lock <= 0.0 and _psycho_wave_cooldown <= 0.0 and _is_player_combat_ready():
		_spawn_psycho_wave_attack()

	if not _is_player_combat_ready():
		velocity = Vector2.ZERO
		_play_idle_animation()
		move_and_slide()
		return
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var direction := _get_world_path_direction(player.global_position, player)
	if _phase_transition_lock > 0.0:
		velocity = Vector2.ZERO
	elif distance > attack_range:
		velocity = direction * current_speed
		_play_walk_animation(direction)
	else:
		velocity = Vector2.ZERO
		player_in_attack_zone = true
		_try_attack_target(player)
	_move_npc_and_slide(player)


func _play_walk_animation(direction: Vector2) -> void:
	if direction.length_squared() > 0.001:
		_facing_direction = direction.normalized()
	var sprite := _get_anim_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	if absf(direction.x) > absf(direction.y):
		if sprite.sprite_frames.has_animation(&"walk_side"):
			sprite.play(&"walk_side")
		# The unmirrored side frame in this sheet faces right.
		sprite.flip_h = direction.x < 0.0
	elif direction.y < 0.0:
		sprite.flip_h = false
		if sprite.sprite_frames.has_animation(&"walk_back"):
			sprite.play(&"walk_back")
	else:
		sprite.flip_h = false
		if sprite.sprite_frames.has_animation(&"walk_front"):
			sprite.play(&"walk_front")


func _try_attack_target(target: Node2D) -> void:
	if target == null or not is_instance_valid(target) or not _attack_timer.is_stopped():
		return
	if target.has_method("is_hidden_by_bracelet") and bool(target.call("is_hidden_by_bracelet")):
		return
	_play_boss_primary_sfx()
	var attack_direction := target.global_position - global_position
	if attack_direction.length_squared() > 0.001:
		_facing_direction = attack_direction.normalized()
	_play_directional_attack_animation(_facing_direction)
	if target.has_method("take_torch_damage"):
		var torch_damage := maxi(1, int(round(float(current_attack) * 0.85 * _get_torch_damage_multiplier())))
		target.call("take_torch_damage", torch_damage)
		_attack_timer.start()
		return
	if not target.has_method("take_damage"):
		return
	if target == player:
		_damage_player_ratio(0.18 + minf(0.07, float(phase - 1) * 0.012 + float(milestone_rank - 1) * 0.005), 0, false)
	else:
		target.take_damage(make_damage_payload(target, 0, 0.0))
	_attack_timer.start()


func _play_directional_attack_animation(direction: Vector2) -> void:
	var sprite := _get_anim_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	var animation_name := &"attack_front"
	if absf(direction.x) > absf(direction.y):
		animation_name = &"attack_side"
		sprite.flip_h = direction.x < 0.0
	elif direction.y < 0.0:
		animation_name = &"attack_back"
		sprite.flip_h = false
	else:
		sprite.flip_h = false
	if sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)


func _is_player_combat_ready() -> bool:
	return player != null and is_instance_valid(player) and (not player.has_method("is_alive") or player.is_alive())


func _resolve_player_reference() -> void:
	if _is_player_combat_ready():
		return
	player = null
	var tree := get_tree()
	if tree == null:
		return
	var group_player := tree.get_first_node_in_group("player")
	var player_node := group_player as Node2D
	if player_node != null:
		player = player_node
		return
	var scene := tree.current_scene
	if scene != null:
		player = scene.get_node_or_null("ground/cliff/ysort/player") as Node2D


func take_damage(damage_info: Dictionary) -> int:
	# Pets, neutral hazards, and projectiles must respect the phase boundary too.
	if not _phase_damage_open:
		return 0
	# Prime Taro has no fight ring. A hidden ring must never double the hit after
	# the phase-boundary damage calculation and accidentally kill an early phase.
	_fight_ring_broken = false
	_fight_ring_charge = 0.0
	if phase < phase_count and current_health <= 1:
		_complete_phase()
		return 0
	var adjusted_info := damage_info.duplicate(true)
	if phase < phase_count:
		_cap_damage_before_phase_end(adjusted_info)
	var dealt := super.take_damage(adjusted_info)
	if dealt > 0 and alive and phase < phase_count and current_health <= 1:
		_complete_phase()
	return dealt


func _charge_fight_ring() -> void:
	# Enemy.take_damage() invokes this hook even when the ring is not shown.
	pass


func apply_weather_lightning_hit(
	damage_amount: int,
	strike_source: Node2D,
	knockback_distance: float = 86.0,
	paralysis_duration: float = 0.85,
	pull_to_impact: bool = false
) -> int:
	if not _phase_damage_open:
		return 0
	if phase < phase_count and current_health <= 1:
		_complete_phase()
		return 0
	var bounded_damage := damage_amount
	if phase < phase_count:
		bounded_damage = mini(damage_amount, current_health - 1)
	var dealt := super.apply_weather_lightning_hit(bounded_damage, strike_source, knockback_distance, paralysis_duration, pull_to_impact)
	if dealt > 0 and alive and phase < phase_count and current_health <= 1:
		_complete_phase()
	return dealt


func _cap_damage_before_phase_end(damage_info: Dictionary) -> void:
	var allowed := maxi(1, current_health - 1)
	var original_base := _coerce_combat_int(damage_info.get("base_damage", 1), 1)
	var is_crit := bool(damage_info.get("is_crit", false))
	var crit_bonus := float(damage_info.get("crit_bonus", 1.5))
	if _predict_damage(original_base, is_crit, crit_bonus) <= allowed:
		return
	if _predict_damage(1, is_crit, crit_bonus) > allowed:
		# At 2 HP even a minimum critical hit can deal 2+. Preserve the phase.
		damage_info["is_crit"] = false
		damage_info["base_damage"] = 1
		return
	var low := 1
	var high := original_base
	var best := 1
	while low <= high:
		var middle := (low + high) / 2
		if _predict_damage(middle, is_crit, crit_bonus) <= allowed:
			best = middle
			low = middle + 1
		else:
			high = middle - 1
	damage_info["base_damage"] = best


func _predict_damage(base_damage_value: int, is_crit: bool, crit_bonus: float) -> int:
	var result := maxi(1, base_damage_value - current_defense)
	if is_crit:
		result = _scale_combat_int(result, crit_bonus, 1)
	return result


func _complete_phase() -> void:
	if phase >= phase_count or not alive:
		return
	_start_phase(phase + 1, false)


func _start_phase(new_phase: int, initial_setup: bool) -> void:
	_clear_phase_hazards()
	phase = clampi(new_phase, 1, phase_count)
	_phase_transition_lock = 0.0 if initial_setup else 0.65
	_special_cooldown = 0.9 if initial_setup else 0.55
	_psycho_wave_cooldown = 2.2 if initial_setup else 1.15
	_phase_survival_time_left = PHASE_SURVIVAL_DURATION
	_survival_ui_tick = 0.0
	_phase_damage_open = false
	can_take_damage = false
	if _invuln_timer != null:
		_invuln_timer.stop()
	current_max_health = _bounded_stat(float(_phase_health_base) * (1.0 + float(phase - 1) * 0.38), 1)
	current_health = current_max_health
	if not initial_setup:
		_play_special_animation()
	_rebuild_phase_boss_panel()
	if phase >= 3:
		_spawn_orbit_flames(mini(2 + phase, 7), 62.0 + float(phase * 4))
	if phase >= 4:
		_spawn_rotating_beams(mini(phase - 2, 3))
	if phase >= 2:
		_spawn_prime_taros(mini(1 + ((phase - 2) / 2), 3))
	health_changed.emit(current_health, current_max_health)
	_update_boss_ui()


func _open_damage_window() -> void:
	if _phase_damage_open or not alive:
		return
	_phase_survival_time_left = 0.0
	_phase_damage_open = true
	can_take_damage = true
	_update_boss_ui()


func _execute_special_pattern() -> void:
	_attack_sequence += 1
	_play_boss_aoe_sfx(0.94 + minf(0.18, float(phase) * 0.025))
	_play_special_animation()
	var pattern_count := clampi(phase, 1, 4)
	match (_attack_sequence - 1) % pattern_count:
		0:
			_spawn_radial_burst(6 + (phase * 2) + mini(milestone_rank, 6), 86.0 + float(milestone_rank * 4))
		1:
			_spawn_meteor_pattern(2 + phase + mini(milestone_rank / 2, 3))
		2:
			_spawn_shockwave(112.0 + float(milestone_rank * 4))
			if phase >= 5:
				_spawn_shockwave(86.0, 0.38)
		_:
			_spawn_aimed_fan(3 + mini(phase, 5))
			if phase >= 6:
				_spawn_meteor_pattern(4)
	_special_cooldown = get_special_cooldown_for_floor(dungeon_floor, phase)


func _play_special_animation() -> void:
	if _is_player_combat_ready():
		var special_direction := player.global_position - global_position
		if special_direction.length_squared() > 0.001:
			_facing_direction = special_direction.normalized()
	_play_directional_attack_animation(_facing_direction)

func _setup_boss_sfx() -> void:
	_boss_primary_sfx_player = BOSS_SFX.create_player(self, TARO_PRIMARY_ATTACK_SFX, "PrimeTaroPrimaryAttackSFX", -4.0)
	_boss_aoe_sfx_player = BOSS_SFX.create_player(self, BOSS_AOE_SFX, "PrimeTaroAoeSFX", -5.5)

func _play_boss_primary_sfx() -> void:
	BOSS_SFX.play(_boss_primary_sfx_player, 0.92 + minf(0.18, float(phase) * 0.025), -4.0)

func _play_boss_aoe_sfx(pitch: float) -> void:
	BOSS_SFX.play(_boss_aoe_sfx_player, pitch, -5.5)


func _spawn_radial_burst(count: int, projectile_speed: float) -> void:
	if _hazard_root == null or not is_instance_valid(_hazard_root):
		return
	var offset := _local_rng.randf_range(0.0, TAU)
	for i in range(count):
		var direction := Vector2.RIGHT.rotated(offset + TAU * float(i) / float(maxi(1, count)))
		_spawn_projectile(global_position, direction, projectile_speed)


func _spawn_aimed_fan(count: int) -> void:
	if not _is_player_combat_ready():
		return
	var center_angle := (player.global_position - global_position).angle()
	var spread := deg_to_rad(minf(105.0, 34.0 + float(phase * 10)))
	for i in range(count):
		var t := 0.5 if count <= 1 else float(i) / float(count - 1)
		var direction := Vector2.RIGHT.rotated(center_angle + lerpf(-spread * 0.5, spread * 0.5, t))
		_spawn_projectile(global_position, direction, 112.0 + float(milestone_rank * 5))


func _spawn_psycho_wave_attack() -> void:
	if not _is_player_combat_ready() or _hazard_root == null or not is_instance_valid(_hazard_root):
		return
	_play_boss_aoe_sfx(0.78 + minf(0.12, float(phase) * 0.015))
	_play_special_animation()
	var wave_count := clampi(1 + ((phase - 1) / 2), 1, 5)
	var center_angle := (player.global_position - global_position).angle()
	var spread := deg_to_rad(12.0 + float(wave_count - 1) * 8.0)
	for index in range(wave_count):
		_trim_oldest_dictionary_hazard(_psycho_waves, MAX_ACTIVE_PSYCHO_WAVES)
		var t := 0.5 if wave_count <= 1 else float(index) / float(wave_count - 1)
		var direction := Vector2.RIGHT.rotated(center_angle + lerpf(-spread * 0.5, spread * 0.5, t))
		var wave := PSYCHO_WAVE_SCENE.instantiate() as Node2D
		if wave == null:
			continue
		wave.global_position = global_position + direction * 24.0
		wave.global_rotation = direction.angle()
		wave.scale = Vector2.ONE * 1.55
		wave.z_index = 185
		_hazard_root.add_child(wave)
		_psycho_waves.append({
			"node": wave,
			"direction": direction,
			"speed": PSYCHO_WAVE_SPEED + float(milestone_rank * 5),
			"life": PSYCHO_WAVE_LIFETIME,
			"elapsed": 0.0,
			"sway_phase": float(index) * 1.7,
		})
	_psycho_wave_cooldown = maxf(2.4, PSYCHO_WAVE_BASE_COOLDOWN - float(phase - 1) * 0.28 - float(milestone_rank - 1) * 0.08)
	if _info_label != null:
		_info_label.text = "PSYCHO WAVE"


func _spawn_projectile(origin: Vector2, direction: Vector2, projectile_speed: float) -> void:
	_trim_oldest_dictionary_hazard(_projectiles, MAX_ACTIVE_PROJECTILES)
	var node := AnimatedSprite2D.new()
	node.sprite_frames = _get_prime_fire_projectile_frames()
	node.animation = &"fly"
	node.autoplay = &"fly"
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.global_position = origin
	node.rotation = direction.angle()
	node.play()
	_hazard_root.add_child(node)
	_projectiles.append({"node": node, "direction": direction.normalized(), "speed": projectile_speed, "life": 3.4})


func _get_prime_fire_projectile_frames() -> SpriteFrames:
	if _prime_fire_projectile_frames != null:
		return _prime_fire_projectile_frames
	_prime_fire_projectile_frames = SpriteFrames.new()
	_prime_fire_projectile_frames.add_animation(&"fly")
	_prime_fire_projectile_frames.set_animation_speed(&"fly", 12.0)
	_prime_fire_projectile_frames.set_animation_loop(&"fly", true)
	for frame_index in range(PRIME_FIRE_PROJECTILE_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = PRIME_FIRE_PROJECTILE_TEXTURE
		frame.region = Rect2(Vector2(float(frame_index) * PRIME_FIRE_PROJECTILE_FRAME_SIZE.x, 0.0), PRIME_FIRE_PROJECTILE_FRAME_SIZE)
		_prime_fire_projectile_frames.add_frame(&"fly", frame)
	return _prime_fire_projectile_frames


func _spawn_meteor_pattern(count: int) -> void:
	if not _is_player_combat_ready() or _hazard_root == null:
		return
	for i in range(count):
		_trim_oldest_dictionary_hazard(_meteors, MAX_ACTIVE_METEORS)
		var delay := 0.70 + float(i) * 0.16
		var lead := Vector2.ZERO
		var body_player := player as CharacterBody2D
		if body_player != null:
			lead = body_player.velocity * minf(0.55, delay * 0.45)
		var target := player.global_position + lead + Vector2(
			_local_rng.randf_range(-62.0, 62.0),
			_local_rng.randf_range(-62.0, 62.0)
		)
		var radius := 25.0 + float(mini(phase, 5) * 2)
		var ring := _make_ring(radius, Color(1.0, 0.18, 0.03, 0.80), 2.2)
		ring.visible = false
		ring.global_position = target
		_hazard_root.add_child(ring)
		var sprite := _make_circle_sprite(BOSS_CIRCLE_RED_TEXTURE, radius, target)
		_meteors.append({"node": ring, "sprite": sprite, "delay": delay, "total": delay, "radius": radius})


func _spawn_shockwave(expansion_speed: float, delay: float = 0.0) -> void:
	if _hazard_root == null:
		return
	_trim_oldest_dictionary_hazard(_shockwaves, MAX_ACTIVE_SHOCKWAVES)
	var ring := _make_ring(8.0, Color(1.0, 0.48, 0.06, 0.84), 3.0)
	ring.visible = false
	ring.global_position = global_position
	_hazard_root.add_child(ring)
	var sprite := _make_circle_sprite(BOSS_CIRCLE_BLUE_TEXTURE, 8.0, global_position)
	_shockwaves.append({"node": ring, "sprite": sprite, "radius": 8.0, "speed": expansion_speed, "delay": delay, "hit": false})


func _spawn_orbit_flames(count: int, radius: float) -> void:
	if _hazard_root == null:
		return
	for i in range(count):
		var flame := Polygon2D.new()
		flame.polygon = PackedVector2Array([Vector2(-6, 5), Vector2(0, -9), Vector2(6, 5), Vector2(0, 2)])
		flame.color = Color(1.0, 0.34, 0.04, 0.90)
		_hazard_root.add_child(flame)
		_orbit_flames.append({
			"node": flame,
			"angle": TAU * float(i) / float(maxi(1, count)),
			"radius": radius,
			"speed": 0.75 + float(phase) * 0.08,
			"cooldown": 0.0,
		})


func _spawn_rotating_beams(count: int) -> void:
	if _hazard_root == null:
		return
	for i in range(count):
		var beam := Line2D.new()
		beam.width = 5.0
		beam.default_color = Color(1.0, 0.16, 0.02, 0.53)
		beam.points = PackedVector2Array([Vector2.ZERO, Vector2(270.0, 0.0)])
		beam.visible = false
		beam.global_position = global_position
		_hazard_root.add_child(beam)
		var sprite := Sprite2D.new()
		sprite.texture = BOSS_LASER_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(270.0 / float(BOSS_LASER_TEXTURE.get_width()), 0.16)
		sprite.z_index = 180
		sprite.modulate = Color(1.0, 0.72, 0.62, 0.96)
		_hazard_root.add_child(sprite)
		var end_sprite := Sprite2D.new()
		end_sprite.texture = BOSS_LASER_END_TEXTURE
		end_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		end_sprite.scale = Vector2.ONE * 0.55
		end_sprite.z_index = 181
		end_sprite.modulate = Color(1.0, 0.72, 0.62, 0.96)
		_hazard_root.add_child(end_sprite)
		_beams.append({
			"node": beam,
			"sprite": sprite,
			"end_sprite": end_sprite,
			"angle": TAU * float(i) / float(maxi(1, count)),
			"speed": (0.34 + float(phase) * 0.04) * (-1.0 if i % 2 else 1.0),
			"cooldown": 0.0,
		})


func _spawn_prime_taros(count: int) -> void:
	if _hazard_root == null or not is_instance_valid(_hazard_root):
		return
	_cleanup_prime_summons()
	var summon_count := clampi(count, 1, 3)
	var max_summon_level := get_max_summon_taro_level_for_floor(dungeon_floor)
	for index in range(summon_count):
		var taro_instance := TARO_SCENE.instantiate()
		var summon := taro_instance as Node2D
		if summon == null:
			continue
		var summon_level := 1 + ((phase + index - 2) % maxi(1, max_summon_level))
		summon_level = clampi(summon_level, 1, max_summon_level)
		if taro_instance.has_method("set_taro_level"):
			taro_instance.call("set_taro_level", summon_level, false)
		taro_instance.set_meta("prime_taro_summon", true)
		summon.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(index) / float(summon_count)) * 92.0
		_hazard_root.add_child(summon)
		_prime_summons.append(summon)
	if _info_label != null and not _prime_summons.is_empty():
		_info_label.text = "TARO PRIME SUMMONED %d TARO%s (MAX L%d)" % [
			_prime_summons.size(),
			"S" if _prime_summons.size() != 1 else "",
			max_summon_level,
		]


func _cleanup_prime_summons() -> void:
	var alive_summons: Array[Node2D] = []
	for summon in _prime_summons:
		if summon != null and is_instance_valid(summon) and summon.is_inside_tree():
			alive_summons.append(summon)
	_prime_summons = alive_summons


func _clear_prime_summons() -> void:
	for summon in _prime_summons:
		if summon != null and is_instance_valid(summon):
			summon.queue_free()
	_prime_summons.clear()


func _trim_oldest_dictionary_hazard(collection: Array[Dictionary], limit: int) -> void:
	while collection.size() >= maxi(1, limit):
		var oldest: Dictionary = collection.pop_front()
		var node := oldest.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
		var sprite := oldest.get("sprite") as Node
		if sprite != null and is_instance_valid(sprite):
			sprite.queue_free()
		var end_sprite := oldest.get("end_sprite") as Node
		if end_sprite != null and is_instance_valid(end_sprite):
			end_sprite.queue_free()


func _make_ring(radius: float, color: Color, width: float) -> Line2D:
	var ring := Line2D.new()
	ring.closed = true
	ring.width = width
	ring.default_color = color
	ring.points = _circle_points(radius, 40)
	return ring


func _make_circle_sprite(texture: Texture2D, radius: float, position_value: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.global_position = position_value
	sprite.scale = Vector2.ONE * ((radius * 2.0) / float(texture.get_width()))
	sprite.z_index = 179
	_hazard_root.add_child(sprite)
	return sprite


func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(maxi(8, segments)):
		points.append(Vector2.RIGHT.rotated(TAU * float(i) / float(maxi(8, segments))) * radius)
	return points


func _update_hazards(delta: float) -> void:
	_update_projectiles(delta)
	_update_psycho_waves(delta)
	_update_meteors(delta)
	_update_shockwaves(delta)
	_update_orbit_flames(delta)
	_update_beams(delta)


func _update_psycho_waves(delta: float) -> void:
	for index in range(_psycho_waves.size() - 1, -1, -1):
		var hazard := _psycho_waves[index]
		var wave := hazard.get("node") as Node2D
		if wave == null or not is_instance_valid(wave):
			_psycho_waves.remove_at(index)
			continue
		var elapsed := float(hazard.get("elapsed", 0.0)) + delta
		var direction := hazard.get("direction", Vector2.RIGHT) as Vector2
		var perpendicular := Vector2(-direction.y, direction.x)
		var sway_velocity := cos(elapsed * 8.0 + float(hazard.get("sway_phase", 0.0))) * 34.0
		wave.global_position += (direction * float(hazard.get("speed", PSYCHO_WAVE_SPEED)) + perpendicular * sway_velocity) * delta
		wave.rotation = direction.angle() + sin(elapsed * 8.0 + float(hazard.get("sway_phase", 0.0))) * 0.12
		hazard["elapsed"] = elapsed
		hazard["life"] = float(hazard.get("life", 0.0)) - delta
		if _is_player_combat_ready() and wave.global_position.distance_to(player.global_position) <= PSYCHO_WAVE_HIT_RADIUS:
			_damage_player_ratio(0.14 + minf(0.08, float(phase - 1) * 0.012), milestone_rank, false)
			hazard["life"] = 0.0
		if float(hazard.get("life", 0.0)) <= 0.0:
			wave.queue_free()
			_psycho_waves.remove_at(index)
		else:
			_psycho_waves[index] = hazard


func _update_projectiles(delta: float) -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var hazard := _projectiles[i]
		var node := hazard.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			_projectiles.remove_at(i)
			continue
		hazard["life"] = float(hazard.get("life", 0.0)) - delta
		var direction := hazard.get("direction", Vector2.RIGHT) as Vector2
		node.global_position += direction * float(hazard.get("speed", 80.0)) * delta
		node.rotation = direction.angle()
		if _is_player_combat_ready() and node.global_position.distance_to(player.global_position) <= 16.0:
			_damage_player_ratio(0.09 + minf(0.06, float(milestone_rank - 1) * 0.006), 0, false)
			hazard["life"] = 0.0
		if float(hazard.get("life", 0.0)) <= 0.0:
			node.queue_free()
			_projectiles.remove_at(i)
		else:
			_projectiles[i] = hazard


func _update_meteors(delta: float) -> void:
	for i in range(_meteors.size() - 1, -1, -1):
		var hazard := _meteors[i]
		var ring := hazard.get("node") as Line2D
		if ring == null or not is_instance_valid(ring):
			_meteors.remove_at(i)
			continue
		var delay := float(hazard.get("delay", 0.0)) - delta
		hazard["delay"] = delay
		var total := maxf(0.01, float(hazard.get("total", 1.0)))
		var pulse := 0.82 + sin((1.0 - delay / total) * TAU * 4.0) * 0.12
		ring.modulate = Color(1.0, pulse, pulse, 1.0)
		var sprite := hazard.get("sprite") as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.modulate = Color(1.0, pulse, pulse, 1.0)
		if delay <= 0.0:
			if _is_player_combat_ready() and ring.global_position.distance_to(player.global_position) <= float(hazard.get("radius", 28.0)):
				_damage_player_ratio(0.18 + minf(0.09, float(phase - 1) * 0.015), milestone_rank * 2, true)
			ring.queue_free()
			if sprite != null and is_instance_valid(sprite):
				sprite.queue_free()
			_meteors.remove_at(i)
		else:
			_meteors[i] = hazard


func _update_shockwaves(delta: float) -> void:
	for i in range(_shockwaves.size() - 1, -1, -1):
		var hazard := _shockwaves[i]
		var ring := hazard.get("node") as Line2D
		if ring == null or not is_instance_valid(ring):
			_shockwaves.remove_at(i)
			continue
		var delay := float(hazard.get("delay", 0.0)) - delta
		hazard["delay"] = delay
		if delay > 0.0:
			_shockwaves[i] = hazard
			continue
		ring.global_position = global_position
		var radius := float(hazard.get("radius", 8.0)) + float(hazard.get("speed", 100.0)) * delta
		hazard["radius"] = radius
		ring.points = _circle_points(radius, 48)
		var sprite := hazard.get("sprite") as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.global_position = global_position
			sprite.scale = Vector2.ONE * ((radius * 2.0) / float(BOSS_CIRCLE_BLUE_TEXTURE.get_width()))
		if not bool(hazard.get("hit", false)) and _is_player_combat_ready():
			var player_distance := global_position.distance_to(player.global_position)
			if absf(player_distance - radius) <= 12.0:
				hazard["hit"] = true
				_damage_player_ratio(0.22 + minf(0.10, float(milestone_rank - 1) * 0.008), milestone_rank * 2, true)
		if radius >= 310.0:
			ring.queue_free()
			if sprite != null and is_instance_valid(sprite):
				sprite.queue_free()
			_shockwaves.remove_at(i)
		else:
			_shockwaves[i] = hazard


func _update_orbit_flames(delta: float) -> void:
	for i in range(_orbit_flames.size()):
		var hazard := _orbit_flames[i]
		var node := hazard.get("node") as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var angle := float(hazard.get("angle", 0.0)) + float(hazard.get("speed", 1.0)) * delta
		hazard["angle"] = angle
		hazard["cooldown"] = maxf(0.0, float(hazard.get("cooldown", 0.0)) - delta)
		node.global_position = global_position + Vector2.RIGHT.rotated(angle) * float(hazard.get("radius", 72.0))
		node.rotation = angle + PI * 0.5
		if float(hazard.get("cooldown", 0.0)) <= 0.0 and _is_player_combat_ready() and node.global_position.distance_to(player.global_position) <= 18.0:
			hazard["cooldown"] = 0.70
			_damage_player_ratio(0.12 + float(phase) * 0.008, 0, false)
		_orbit_flames[i] = hazard


func _update_beams(delta: float) -> void:
	for i in range(_beams.size()):
		var hazard := _beams[i]
		var beam := hazard.get("node") as Line2D
		if beam == null or not is_instance_valid(beam):
			continue
		var angle := float(hazard.get("angle", 0.0)) + float(hazard.get("speed", 0.4)) * delta
		hazard["angle"] = angle
		hazard["cooldown"] = maxf(0.0, float(hazard.get("cooldown", 0.0)) - delta)
		beam.global_position = global_position
		beam.rotation = angle
		var sprite := hazard.get("sprite") as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.global_position = global_position + Vector2.RIGHT.rotated(angle) * 135.0
			sprite.rotation = angle
		var end_sprite := hazard.get("end_sprite") as Sprite2D
		if end_sprite != null and is_instance_valid(end_sprite):
			end_sprite.global_position = global_position + Vector2.RIGHT.rotated(angle) * 270.0
			end_sprite.rotation = angle
		if float(hazard.get("cooldown", 0.0)) <= 0.0 and _is_player_combat_ready():
			var beam_end := global_position + Vector2.RIGHT.rotated(angle) * 270.0
			var closest := Geometry2D.get_closest_point_to_segment(player.global_position, global_position, beam_end)
			if closest.distance_to(player.global_position) <= 8.0:
				hazard["cooldown"] = 0.55
				_damage_player_ratio(0.15 + float(phase) * 0.008, milestone_rank, false)
		_beams[i] = hazard


func _damage_player_ratio(health_ratio: float, flat_bonus: int, forced_crit: bool) -> void:
	if not _is_player_combat_ready() or not player.has_method("take_damage"):
		return
	var player_max_health := maxi(1, int(player.get("current_max_health")))
	var player_defense := maxi(0, int(player.get("current_defense")))
	var intended_damage := maxi(1, int(ceil(float(player_max_health) * health_ratio)) + flat_bonus)
	if forced_crit:
		intended_damage = maxi(1, int(ceil(float(intended_damage) * 1.20)))
	player.take_damage({
		"source": self,
		"base_damage": _bounded_stat(float(intended_damage) + float(player_defense), 1),
		"crit_bonus": 1.25,
		"is_crit": false,
		"knockback": 10.0,
		"team_tag": &"boss",
	})


func _clear_phase_hazards() -> void:
	_clear_dictionary_nodes(_projectiles)
	_clear_dictionary_nodes(_meteors)
	_clear_dictionary_nodes(_shockwaves)
	_clear_dictionary_nodes(_psycho_waves)
	_clear_dictionary_nodes(_orbit_flames)
	_clear_dictionary_nodes(_beams)
	_clear_prime_summons()


func _clear_dictionary_nodes(collection: Array[Dictionary]) -> void:
	for hazard in collection:
		var node := hazard.get("node") as Node
		if node != null and is_instance_valid(node):
			node.queue_free()
		var sprite := hazard.get("sprite") as Node
		if sprite != null and is_instance_valid(sprite):
			sprite.queue_free()
		var end_sprite := hazard.get("end_sprite") as Node
		if end_sprite != null and is_instance_valid(end_sprite):
			end_sprite.queue_free()
	collection.clear()


func _setup_boss_ui() -> void:
	_boss_ui_layer = CanvasLayer.new()
	_boss_ui_layer.layer = 31
	add_child(_boss_ui_layer)


func _rebuild_phase_boss_panel() -> void:
	if _boss_ui_layer == null or not is_instance_valid(_boss_ui_layer):
		return
	if _boss_panel != null and is_instance_valid(_boss_panel):
		_boss_ui_layer.remove_child(_boss_panel)
		_boss_panel.queue_free()
	_boss_panel = PanelContainer.new()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -285.0
	_boss_panel.offset_right = 285.0
	_boss_panel.offset_top = 44.0
	_boss_panel.offset_bottom = 124.0
	_boss_ui_layer.add_child(_boss_panel)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.04, 0.025, 0.84)
	style.border_color = Color(1.0, 0.30, 0.04, 0.78)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	_boss_panel.add_theme_stylebox_override("panel", style)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(vbox)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 16)
	_boss_label.add_theme_color_override("font_color", Color(1.0, 0.76, 0.38))
	vbox.add_child(_boss_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(540.0, 19.0)
	_boss_bar.show_percentage = true
	vbox.add_child(_boss_bar)
	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_font_size_override("font_size", 12)
	_info_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.74))
	vbox.add_child(_info_label)
	_boss_bar.max_value = maxi(1, current_max_health)
	_boss_bar.value = current_health
	_update_boss_ui()


func _on_boss_health_changed(current_value: int, max_value: int) -> void:
	if _boss_bar != null:
		_boss_bar.max_value = maxi(1, max_value)
		_boss_bar.value = current_value
	_update_boss_ui()


func _update_boss_ui() -> void:
	if _boss_label == null:
		return
	_boss_label.text = "TARO PRIME  •  LVL %d  •  F%d  •  PHASE %d/%d" % [prime_taro_level, dungeon_floor, phase, phase_count]
	if _info_label != null:
		if _phase_damage_open:
			_info_label.text = "DAMAGE WINDOW — BREAK PHASE %d" % phase
		else:
			_info_label.text = "SURVIVE %.1fs — INVULNERABLE" % maxf(0.0, _phase_survival_time_left)


func _on_died(killer: Node) -> void:
	_clear_phase_hazards()
	if _hazard_root != null and is_instance_valid(_hazard_root):
		_hazard_root.queue_free()
	if _boss_ui_layer != null:
		_boss_ui_layer.visible = false
	super._on_died(killer)


func _exit_tree() -> void:
	if _hazard_root != null and is_instance_valid(_hazard_root):
		_hazard_root.queue_free()
