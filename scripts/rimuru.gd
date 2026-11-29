extends "res://scripts/enemy.gd"

const BLUE_CORE_SCRIPT := preload("res://scripts/rimuru_blue_core.gd")
const SCENE_TRANSITION_SCRIPT := preload("res://scripts/scene_transition.gd")
const BOSS_ROOM_CIRCLE_VFX_SCRIPT := preload("res://scripts/boss_room_circle_vfx.gd")
const DEVASTATION_BRACELET_TEXTURE := preload("res://art/Accessories/generated/bracelet_of_devastation_atlas.png")
const BOSS_SFX := preload("res://scripts/boss_sfx.gd")
const BOSS_PRIMARY_ATTACK_SFX := preload("res://music/sfx/boss_primary_attack.wav")
const BOSS_AOE_SFX := preload("res://music/sfx/boss_aoe_cast.wav")

@export_group("Phases")
@export var phase2_attack_bonus: int = 10
@export var phase2_speed_multiplier: float = 1.12
@export var phase3_attack_multiplier: float = 1.45
@export var phase3_speed_multiplier: float = 1.25
@export var phase3_defense_bonus: int = 8
@export var phase2_self_damage_per_second: float = 4.0
@export var respawn_delay: float = 1.3
@export var final_xp_reward: int = 320

@export_group("Hazard Circles")
@export var hazard_radius: float = 42.0
@export var hazard_spawn_interval_phase2: float = 0.14
@export var hazard_spawn_interval_phase3: float = 0.45
@export var hazard_telegraph_time: float = 1.6
@export var hazard_total_lifetime: float = 5.2
@export var hazard_grace_time: float = 0.9
@export var hazard_damage_tick: float = 0.20
@export var hazard_damage_bonus_phase2: int = 20
@export var hazard_damage_bonus_phase3: int = 34
@export var hazard_max_active: int = 40
@export var hazard_player_spawn_count: int = 1
@export var hazard_random_env_min_per_wave: int = 2
@export var hazard_random_env_max_per_wave: int = 4
@export var hazard_around_rimuru_min_per_wave: int = 2
@export var hazard_around_rimuru_max_per_wave: int = 4
@export var hazard_random_env_min_distance: float = 120.0
@export var hazard_random_env_max_distance: float = 340.0
@export var hazard_around_rimuru_min_distance: float = 60.0
@export var hazard_around_rimuru_max_distance: float = 180.0
@export var hazard_player_delay: float = 0.35
@export var hazard_player_sample_interval: float = 0.15
@export var hazard_spawn_jitter: float = 18.0
@export_range(0.0, 1.0, 0.01) var hazard_exact_spawn_ratio: float = 0.5

@export_group("Phase 3 Blue Circle")
@export var blue_circle_radius: float = 44.0
@export var blue_circle_time_limit: float = 12.0
@export var blue_circle_spawn_min_distance: float = 80.0
@export var blue_circle_spawn_max_distance: float = 400.0
@export var blue_circle_fail_damage_bonus: int = 42
@export var blue_core_recast_delay: float = 3.0
@export var blue_core_teleport_offset_radius: float = 12.0
@export var blue_core_teleport_min_distance: float = 58.0
@export var blue_core_teleport_max_distance: float = 86.0

@export_group("Guidance UI")
@export var minimap_world_radius: float = 260.0

var _phase: int = 1
var _encounter_started: bool = false
var _is_respawning: bool = false
var _respawn_timer: Timer

var _hazard_rng := RandomNumberGenerator.new()
var _hazard_timer: Timer
var _hazard_root: Node2D
var _hazards: Array[Dictionary] = []
var _player_position_history: Array[Dictionary] = []
var _last_player_sample_time: float = -1000.0
var _blue_goal_node: Node2D
var _blue_goal_time_left: float = 0.0
var _blue_core_recast_timer: Timer
var _rimuru_shielded_by_blue_core: bool = false
var _phase1_melee_damage: int = 1
var _phase2_self_damage_accum: float = 0.0
var _boss_room_trigger: Area2D
var _boss_room_shape: CollisionShape2D

var _boss_ui_layer: CanvasLayer
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _minimap_panel: PanelContainer
var _minimap_surface: Control
var _minimap_player_dot: ColorRect
var _minimap_blue_dot: ColorRect
var _minimap_hazard_dots: Array[ColorRect] = []
var _danger_arrow_holder: Node2D
var _danger_arrow_poly: Polygon2D
var _boss_primary_sfx_player: AudioStreamPlayer
var _boss_aoe_sfx_player: AudioStreamPlayer

func _ready() -> void:
	if not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	team_tag = &"boss"
	base_max_health = 1500
	base_attack = 38
	base_defense = 12
	base_speed = 78.0
	base_crit_chance = 0.12
	health_growth = 35
	attack_growth = 8
	defense_growth = 4
	speed_growth = 2.6
	crit_growth = 0.01
	xp_reward = 0
	attack_range = 40.0
	stuck_frame_threshold = 12
	detection_layer_mask = PHYSICS_LAYERS.PLAYER

	# Phase 1 behavior: slime-like ring, but only 1/8 safe (green).
	ring_radius = 58.0
	ring_width = 10.0
	safe_sector_ratio = 0.125
	ring_black_color = Color(0.0, 0.0, 0.0, 0.40)
	ring_green_color = Color(0.12, 0.95, 0.18, 0.52)

	super._ready()
	_setup_boss_sfx()
	_hazard_rng.randomize()
	_setup_hazard_system()
	_setup_boss_bar()
	_setup_guidance_ui()
	_setup_respawn_timer()
	_setup_blue_core_recast_timer()
	_apply_phase_modifiers()
	apply_player_strength_scaling(true)
	_on_health_changed_for_bossbar(current_health, current_max_health)
	health_changed.connect(_on_health_changed_for_bossbar)

func _physics_process(delta: float) -> void:
	if _is_respawning:
		return
	_resolve_player_reference()
	super._physics_process(delta)

	if not alive:
		_clear_all_hazards()
		_set_bossbar_visible(false)
		_set_guidance_visible(false)
		return

	if not _encounter_started and (player != null or current_health < current_max_health):
		_encounter_started = true
		_set_bossbar_visible(true)
		_set_guidance_visible(true)

	_record_player_position_history(delta)
	_apply_phase2_self_damage(delta)
	_update_hazards(delta)
	_update_phase3_blue_goal(delta)
	_update_guidance_ui()

func _on_died(killer: Node) -> void:
	_clear_all_hazards()
	_clear_blue_goal()
	if _hazard_timer != null:
		_hazard_timer.stop()
	if _blue_core_recast_timer != null:
		_blue_core_recast_timer.stop()

	if _phase < 3:
		_phase += 1
		_awaken_lore_player(_phase)
		_start_phase_respawn()
		return

	# Final kill should always count for progression.
	global.in_rimuru_trial = false
	if killer != null and killer.has_method("add_xp"):
		killer.add_xp(final_xp_reward)
	if killer != null and killer.has_method("ensure_min_level"):
		killer.ensure_min_level(4)
	if killer != null and killer.has_method("grant_bracelet_of_devastation"):
		killer.call("grant_bracelet_of_devastation")
	global.rimuru_phase3_defeated = true
	global.rimuru_trial_completed = true
	_set_bossbar_visible(false)
	_set_guidance_visible(false)
	if _is_underground_encounter():
		_spawn_bracelet_reward_visual()
		global.queue_tutorial_text("The Slime King drops the Bracelet of Devastation. Equip it in Accessories, then reach the blue teleportation point.")
	else:
		_run_transition_to_path_1()
	super._on_died(killer)

func _is_underground_encounter() -> bool:
	var current_scene := get_tree().current_scene if get_tree() != null else null
	return current_scene != null and String(current_scene.scene_file_path).ends_with("underground.tscn")

func _spawn_bracelet_reward_visual() -> void:
	if get_tree() == null or get_tree().current_scene == null:
		return
	var reward := Node2D.new()
	reward.name = "BraceletOfDevastationDrop"
	reward.global_position = global_position + Vector2(0.0, -20.0)
	reward.z_index = 12
	get_tree().current_scene.add_child(reward)
	var sprite := AnimatedSprite2D.new()
	var frames := SpriteFrames.new()
	frames.add_animation(&"drop")
	frames.set_animation_loop(&"drop", true)
	frames.set_animation_speed(&"drop", 4.0)
	for frame_index in range(8):
		var atlas := AtlasTexture.new()
		atlas.atlas = DEVASTATION_BRACELET_TEXTURE
		atlas.region = Rect2(float(frame_index * 64), 0.0, 64.0, 64.0)
		atlas.filter_clip = true
		frames.add_frame(&"drop", atlas)
	sprite.sprite_frames = frames
	sprite.animation = &"drop"
	# Keep the reward readable while preserving the supplied 16px bracelet artwork.
	sprite.scale = Vector2(1.6, 1.6)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reward.add_child(sprite)
	sprite.play()
	var label := Label.new()
	label.text = "Bracelet of Devastation"
	label.position = Vector2(-68.0, -54.0)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color(1.0, 0.80, 0.30, 1.0))
	reward.add_child(label)
	var tween := reward.create_tween()
	tween.tween_property(reward, "position:y", reward.position.y - 16.0, 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.1)
	tween.tween_property(reward, "modulate:a", 0.0, 0.45)
	tween.tween_callback(reward.queue_free)

func _run_transition_to_path_1() -> void:
	if get_tree() == null or get_tree().root == null:
		get_tree().change_scene_to_file.call_deferred("res://scenes/World/World.tscn")
		return
	var transition := SCENE_TRANSITION_SCRIPT.new()
	get_tree().root.add_child(transition)
	if transition.has_method("start"):
		transition.start("res://scenes/World/World.tscn")
	else:
		get_tree().change_scene_to_file.call_deferred("res://scenes/World/World.tscn")

func _fully_heal_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	if player.has_method("heal"):
		var max_hp := int(player.get("current_max_health"))
		if max_hp <= 0:
			max_hp = 999999
		player.heal(max_hp)

func _awaken_lore_player(phase_value: int) -> void:
	var awakening_target := player
	if awakening_target == null or not is_instance_valid(awakening_target):
		awakening_target = get_tree().get_first_node_in_group("player") as Node2D
	if awakening_target != null and awakening_target.has_method("activate_lore_awakening"):
		awakening_target.call("activate_lore_awakening", "Slime King", phase_value)

func _apply_phase_modifiers() -> void:
	# Reset to baseline stats for current level, then apply phase package.
	_recalculate_stats(false)
	_phase1_melee_damage = maxi(1, current_attack)
	match _phase:
		1:
			_rimuru_shielded_by_blue_core = false
			safe_sector_ratio = 0.125
			if _hazard_timer != null:
				_hazard_timer.stop()
			if _blue_core_recast_timer != null:
				_blue_core_recast_timer.stop()
			_clear_blue_goal()
		2:
			_rimuru_shielded_by_blue_core = false
			safe_sector_ratio = 0.125
			current_attack += phase2_attack_bonus
			current_speed *= phase2_speed_multiplier
			_start_hazard_spawning(hazard_spawn_interval_phase2)
		_:
			_rimuru_shielded_by_blue_core = true
			safe_sector_ratio = 0.10
			current_attack += phase2_attack_bonus
			current_attack = int(round(float(current_attack) * phase3_attack_multiplier))
			current_speed *= phase2_speed_multiplier * phase3_speed_multiplier
			current_defense += phase3_defense_bonus
			_start_hazard_spawning(hazard_spawn_interval_phase3)
			if _blue_goal_node == null:
				_spawn_blue_goal_circle()
	queue_redraw()
	_update_healthbar(player != null)
	_update_boss_label()

func _setup_respawn_timer() -> void:
	_respawn_timer = Timer.new()
	_respawn_timer.one_shot = true
	_respawn_timer.wait_time = respawn_delay
	add_child(_respawn_timer)
	_respawn_timer.timeout.connect(_on_respawn_timer_timeout)

func _setup_blue_core_recast_timer() -> void:
	_blue_core_recast_timer = Timer.new()
	_blue_core_recast_timer.one_shot = true
	_blue_core_recast_timer.wait_time = blue_core_recast_delay
	add_child(_blue_core_recast_timer)
	_blue_core_recast_timer.timeout.connect(_on_blue_core_recast_timeout)

func _on_blue_core_recast_timeout() -> void:
	if _phase < 3 or not alive or _is_respawning:
		return
	if _blue_goal_node != null and is_instance_valid(_blue_goal_node):
		return
	_spawn_blue_goal_circle()

func _start_phase_respawn() -> void:
	_is_respawning = true
	_encounter_started = true
	_set_bossbar_visible(true)
	visible = false
	velocity = Vector2.ZERO
	_set_guidance_visible(false)
	player = null
	player_in_attack_zone = false
	_safe_hit_consumed = false
	_player_position_history.clear()
	_rimuru_shielded_by_blue_core = false
	_clear_blue_goal()
	if _blue_core_recast_timer != null:
		_blue_core_recast_timer.stop()
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if _detection_area != null:
		_detection_area.monitoring = false
	if _enemy_hitbox != null:
		_enemy_hitbox.monitoring = false
	if _respawn_timer != null:
		_respawn_timer.wait_time = respawn_delay
		_respawn_timer.start()

func _on_respawn_timer_timeout() -> void:
	alive = true
	can_take_damage = true
	visible = true
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", false)
	if _detection_area != null:
		_detection_area.monitoring = true
	if _enemy_hitbox != null:
		_enemy_hitbox.monitoring = true
	_apply_phase_modifiers()
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)
	_on_health_changed_for_bossbar(current_health, current_max_health)
	_is_respawning = false
	_set_guidance_visible(true)

func _setup_hazard_system() -> void:
	_hazard_timer = Timer.new()
	_hazard_timer.one_shot = false
	_hazard_timer.wait_time = hazard_spawn_interval_phase2
	add_child(_hazard_timer)
	_hazard_timer.timeout.connect(_on_hazard_timer_timeout)

	_hazard_root = Node2D.new()
	_hazard_root.name = "RimuruHazards"
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.call_deferred("add_child", _hazard_root)
	else:
		call_deferred("add_child", _hazard_root)

func _start_hazard_spawning(interval: float) -> void:
	if _hazard_timer == null:
		return
	_hazard_timer.wait_time = maxf(0.4, interval)
	if _hazard_timer.is_stopped():
		_hazard_timer.start()
	_spawn_hazard_wave()

func _on_hazard_timer_timeout() -> void:
	if not alive or _phase < 2:
		return
	_spawn_hazard_wave()

func _spawn_hazard_wave() -> void:
	if _hazard_root == null:
		return
	if not _resolve_boss_room():
		return
	_resolve_player_reference()
	if player == null or not is_instance_valid(player):
		return
	_play_boss_aoe_sfx()
	var player_center := player.global_position

	for _i in range(maxi(0, hazard_player_spawn_count)):
		_spawn_hazard_at(player_center)

	var env_count := _hazard_rng.randi_range(
		maxi(0, hazard_random_env_min_per_wave),
		maxi(hazard_random_env_min_per_wave, hazard_random_env_max_per_wave)
	)
	for _i in range(env_count):
		var env_angle := _hazard_rng.randf_range(0.0, TAU)
		var env_dist := _hazard_rng.randf_range(
			maxf(0.0, hazard_random_env_min_distance),
			maxf(hazard_random_env_min_distance + 0.01, hazard_random_env_max_distance)
		)
		var env_center := player_center + Vector2.RIGHT.rotated(env_angle) * env_dist
		_spawn_hazard_at(env_center)

	var rimuru_count := _hazard_rng.randi_range(
		maxi(0, hazard_around_rimuru_min_per_wave),
		maxi(hazard_around_rimuru_min_per_wave, hazard_around_rimuru_max_per_wave)
	)
	for _i in range(rimuru_count):
		var rim_angle := _hazard_rng.randf_range(0.0, TAU)
		var rim_dist := _hazard_rng.randf_range(
			maxf(0.0, hazard_around_rimuru_min_distance),
			maxf(hazard_around_rimuru_min_distance + 0.01, hazard_around_rimuru_max_distance)
		)
		var rim_center := global_position + Vector2.RIGHT.rotated(rim_angle) * rim_dist
		_spawn_hazard_at(rim_center)

func _spawn_hazard_at(center: Vector2) -> void:
	if _hazard_root == null:
		return
	if not _resolve_boss_room():
		return
	center = _clamp_to_boss_room(center, hazard_radius + 6.0)

	var hazard_node := Node2D.new()
	hazard_node.z_as_relative = false
	hazard_node.z_index = 140
	_hazard_root.add_child(hazard_node)
	hazard_node.global_position = center

	var poly := Polygon2D.new()
	poly.polygon = _make_circle_polygon(hazard_radius, 36)
	poly.color = Color(1.0, 0.0, 0.0, 0.04)
	poly.z_as_relative = false
	poly.z_index = 420
	hazard_node.add_child(poly)

	var ring := Line2D.new()
	ring.width = 7.0
	ring.default_color = Color(1.0, 0.55, 0.55, 0.10)
	ring.closed = true
	ring.antialiased = true
	var points := PackedVector2Array()
	for i in range(36):
		var a := TAU * float(i) / 36.0
		points.append(Vector2(cos(a), sin(a)) * hazard_radius)
	ring.points = points
	ring.z_as_relative = false
	ring.z_index = 421
	hazard_node.add_child(ring)
	var vfx := BOSS_ROOM_CIRCLE_VFX_SCRIPT.new()
	vfx.name = "RedCircleLaserVFX"
	vfx.configure(false)
	hazard_node.add_child(vfx)

	_hazards.append({
		"node": hazard_node,
		"poly": poly,
		"vfx": vfx,
		"age": 0.0,
		"stay_time": 0.0,
		"tick_time": 0.0,
	})
	while _hazards.size() > hazard_max_active:
		var old_h := _hazards[0]
		var old_node: Node2D = old_h.get("node", null)
		if old_node != null and is_instance_valid(old_node):
			old_node.queue_free()
		_hazards.remove_at(0)

func _apply_phase2_self_damage(delta: float) -> void:
	if _phase != 2 or not alive:
		_phase2_self_damage_accum = 0.0
		return
	if phase2_self_damage_per_second <= 0.0:
		return
	_phase2_self_damage_accum += phase2_self_damage_per_second * delta
	var damage_ticks := int(floor(_phase2_self_damage_accum))
	if damage_ticks <= 0:
		return
	_phase2_self_damage_accum -= float(damage_ticks)
	current_health = maxi(0, current_health - damage_ticks)
	emit_signal("health_changed", current_health, current_max_health)
	_on_health_changed_for_bossbar(current_health, current_max_health)
	if current_health <= 0:
		_die(null)

func _record_player_position_history(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if (now - _last_player_sample_time) < hazard_player_sample_interval:
		return
	_last_player_sample_time = now
	_player_position_history.append({
		"time": now,
		"position": player.global_position
	})
	# Keep a short history window.
	while _player_position_history.size() > 0 and (now - float(_player_position_history[0].get("time", now))) > 3.0:
		_player_position_history.remove_at(0)

func _get_delayed_player_position() -> Vector2:
	var now := Time.get_ticks_msec() / 1000.0
	var target_time := now - maxf(0.1, hazard_player_delay)
	var fallback := global_position
	if player != null and is_instance_valid(player):
		fallback = player.global_position
	for i in range(_player_position_history.size() - 1, -1, -1):
		var point: Dictionary = _player_position_history[i]
		if float(point.get("time", 0.0)) <= target_time:
			return point.get("position", fallback)
	return fallback

func take_damage(damage_info: Dictionary) -> int:
	if _phase >= 3:
		var source: Node = damage_info.get("source", null)
		if source != null and source.has_method("get_team") and source.get_team() == &"player":
			return 0
	return super.take_damage(damage_info)

func _try_attack() -> void:
	if player == null or (not player_in_attack_zone and global_position.distance_to(player.global_position) > attack_range):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	if not player.has_method("take_damage"):
		return
	_play_boss_primary_sfx()

	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("attack"):
		$AnimatedSprite2D.play("attack")

	if _phase >= 3:
		var payload := {
			"source": self,
			"base_damage": get_fight_ring_adjusted_outgoing_base_damage(_phase1_melee_damage, player),
			"crit_bonus": 1.0,
			"is_crit": false,
			"knockback": 0.0,
			"team_tag": team_tag,
		}
		player.take_damage(payload)
	else:
		player.take_damage(make_damage_payload(player, 0, 0.0))
	_attack_timer.start()

func _setup_boss_sfx() -> void:
	_boss_primary_sfx_player = BOSS_SFX.create_player(self, BOSS_PRIMARY_ATTACK_SFX, "RimuruPrimaryAttackSFX", -5.0)
	_boss_aoe_sfx_player = BOSS_SFX.create_player(self, BOSS_AOE_SFX, "RimuruAoeSFX", -7.0)

func _play_boss_primary_sfx() -> void:
	BOSS_SFX.play(_boss_primary_sfx_player, 0.96 + float(_phase) * 0.03, -5.0)

func _play_boss_aoe_sfx() -> void:
	BOSS_SFX.play(_boss_aoe_sfx_player, 0.88 + float(_phase) * 0.05, -7.0)

func _update_phase3_blue_goal(delta: float) -> void:
	if _phase < 3 or not alive or _is_respawning:
		return
	if _blue_goal_node == null or not is_instance_valid(_blue_goal_node):
		return

	_blue_goal_time_left -= delta
	if _blue_goal_node != null and _blue_goal_node.has_method("set_time_progress"):
		var p := clampf(_blue_goal_time_left / maxf(0.1, blue_circle_time_limit), 0.0, 1.0)
		_blue_goal_node.set_time_progress(p)

	var player_world := _get_player_world_position()
	if player != null and is_instance_valid(player) and player_world.distance_to(_blue_goal_node.global_position) <= blue_circle_radius:
		var phase_damage := maxi(1, int(round(float(current_max_health) * 0.20)))
		current_health = maxi(0, current_health - phase_damage)
		emit_signal("health_changed", current_health, current_max_health)
		_on_health_changed_for_bossbar(current_health, current_max_health)
		_teleport_to_point(_blue_goal_node.global_position)
		_clear_blue_goal()
		if current_health <= 0:
			_die(player)
			return
		_spawn_blue_goal_circle()
		return

	if _blue_goal_time_left <= 0.0:
		_clear_blue_goal()
		_spawn_blue_goal_circle()

func _spawn_blue_goal_circle() -> void:
	_clear_blue_goal()
	if _hazard_root == null:
		return

	_resolve_player_reference()
	if player == null or not is_instance_valid(player):
		return
	if not _resolve_boss_room():
		return
	var spawn_center := _pick_boss_room_point(player.global_position, blue_circle_radius + 8.0)

	_blue_goal_node = BLUE_CORE_SCRIPT.new()
	if _blue_goal_node.has_method("configure"):
		_blue_goal_node.configure(blue_circle_radius)
	if _blue_goal_node.has_signal("destroyed"):
		_blue_goal_node.destroyed.connect(_on_blue_core_destroyed)
	_hazard_root.add_child(_blue_goal_node)
	_blue_goal_node.global_position = spawn_center

	_blue_goal_time_left = blue_circle_time_limit
	_rimuru_shielded_by_blue_core = true

func _clear_blue_goal() -> void:
	if _blue_goal_node != null and is_instance_valid(_blue_goal_node):
		_blue_goal_node.queue_free()
	_blue_goal_node = null
	_blue_goal_time_left = 0.0

func _on_blue_core_destroyed(_world_position: Vector2, _attacker: Node) -> void:
	_blue_goal_node = null
	_blue_goal_time_left = 0.0
	_rimuru_shielded_by_blue_core = false
	_teleport_to_point(_world_position)
	if _blue_core_recast_timer != null:
		_blue_core_recast_timer.wait_time = blue_core_recast_delay
		_blue_core_recast_timer.start()

func _teleport_to_point(target_point: Vector2) -> void:
	var target := target_point
	if player != null and is_instance_valid(player):
		var from_player := target_point - player.global_position
		var angle := _hazard_rng.randf_range(0.0, TAU)
		if from_player.length() > 0.001:
			angle = from_player.angle()
		var min_dist := maxf(0.0, blue_core_teleport_min_distance)
		var max_dist := maxf(min_dist + 0.01, blue_core_teleport_max_distance)
		target = player.global_position + Vector2.RIGHT.rotated(angle) * _hazard_rng.randf_range(min_dist, max_dist)
	elif blue_core_teleport_offset_radius > 0.0:
		var fallback_angle := _hazard_rng.randf_range(0.0, TAU)
		target += Vector2.RIGHT.rotated(fallback_angle) * blue_core_teleport_offset_radius
	global_position = _clamp_to_boss_room(target, 18.0) if _resolve_boss_room() else target
	velocity = Vector2.ZERO

func _resolve_player_reference() -> void:
	if player != null and is_instance_valid(player) and player.has_method("get_team") and player.get_team() == &"player":
		return
	var tree := get_tree()
	if tree == null:
		return
	var by_group := tree.get_first_node_in_group("player")
	if by_group != null and by_group is Node2D and by_group.has_method("get_team") and by_group.get_team() == &"player":
		player = by_group as Node2D
		return
	if tree.current_scene == null:
		return
	var by_name := tree.current_scene.find_child("player", true, false)
	if by_name != null and by_name is Node2D and by_name.has_method("get_team") and by_name.get_team() == &"player":
		player = by_name as Node2D

func _get_player_world_position() -> Vector2:
	_resolve_player_reference()
	if player != null and is_instance_valid(player):
		return player.global_position
	return global_position

func _make_circle_polygon(radius: float, points: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points):
		var a := TAU * float(i) / float(points)
		result.append(Vector2(cos(a), sin(a)) * radius)
	return result

func _update_hazards(delta: float) -> void:
	if _hazards.is_empty():
		return

	for i in range(_hazards.size() - 1, -1, -1):
		var h := _hazards[i]
		var node: Node2D = h.get("node", null)
		var poly: Polygon2D = h.get("poly", null)
		if node == null or not is_instance_valid(node) or poly == null:
			_hazards.remove_at(i)
			continue

		var age: float = float(h.get("age", 0.0)) + delta
		var stay_time: float = float(h.get("stay_time", 0.0))
		var tick_time: float = float(h.get("tick_time", 0.0))
		var telegraph_progress := clampf(age / maxf(0.01, hazard_telegraph_time), 0.0, 1.0)
		var vfx: Node = h.get("vfx", null)
		if vfx != null and is_instance_valid(vfx) and vfx.has_method("set_hazard_timing"):
			vfx.call("set_hazard_timing", age, hazard_telegraph_time, hazard_total_lifetime)

		# Light red -> dark red telegraph.
		var light := Color(1.0, 0.18, 0.18, 0.72)
		var dark := Color(0.72, 0.04, 0.04, 0.92)
		poly.color = light.lerp(dark, telegraph_progress)
		poly.color.a = 0.06

		var player_inside := false
		if player != null and is_instance_valid(player):
			player_inside = player.global_position.distance_to(node.global_position) <= hazard_radius

		if player_inside:
			stay_time += delta
			tick_time += delta
			if age >= hazard_telegraph_time and stay_time >= hazard_grace_time and tick_time >= hazard_damage_tick:
				var bonus := hazard_damage_bonus_phase3 if _phase >= 3 else hazard_damage_bonus_phase2
				if player.has_method("take_damage"):
					player.take_damage(make_damage_payload(player, bonus, 0.0))
				tick_time = 0.0
		else:
			stay_time = 0.0
			tick_time = 0.0

		if age >= hazard_total_lifetime:
			node.queue_free()
			_hazards.remove_at(i)
		else:
			h["age"] = age
			h["stay_time"] = stay_time
			h["tick_time"] = tick_time
			_hazards[i] = h

func _clear_all_hazards() -> void:
	for h in _hazards:
		var node: Node2D = h.get("node", null)
		if node != null and is_instance_valid(node):
			node.queue_free()
	_hazards.clear()

func _resolve_boss_room() -> bool:
	if _boss_room_trigger != null and is_instance_valid(_boss_room_trigger) and _boss_room_shape != null and is_instance_valid(_boss_room_shape):
		return _boss_room_shape.shape is RectangleShape2D
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene == null:
		return false
	_boss_room_trigger = scene.get_node_or_null("BossRoomTrigger") as Area2D
	if _boss_room_trigger == null:
		return false
	_boss_room_shape = _boss_room_trigger.get_node_or_null("CollisionShape2D") as CollisionShape2D
	return _boss_room_shape != null and _boss_room_shape.shape is RectangleShape2D

func _get_boss_room_rect(margin: float = 0.0) -> Rect2:
	if not _resolve_boss_room():
		return Rect2()
	var rectangle := _boss_room_shape.shape as RectangleShape2D
	var rect := Rect2(_boss_room_shape.global_position - rectangle.size * 0.5, rectangle.size)
	var safe_margin := minf(maxf(0.0, margin), minf(rect.size.x, rect.size.y) * 0.45)
	return rect.grow(-safe_margin)

func _clamp_to_boss_room(point: Vector2, margin: float = 0.0) -> Vector2:
	var rect := _get_boss_room_rect(margin)
	if rect.size == Vector2.ZERO:
		return point
	return Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))

func _pick_boss_room_point(anchor: Vector2, margin: float) -> Vector2:
	var rect := _get_boss_room_rect(margin)
	if rect.size == Vector2.ZERO:
		return anchor
	for _attempt in range(20):
		var angle := _hazard_rng.randf_range(0.0, TAU)
		var distance := _hazard_rng.randf_range(blue_circle_spawn_min_distance, blue_circle_spawn_max_distance)
		var candidate := anchor + Vector2.RIGHT.rotated(angle) * distance
		if rect.has_point(candidate):
			return candidate
	return rect.get_center()

func _setup_boss_bar() -> void:
	_boss_ui_layer = CanvasLayer.new()
	_boss_ui_layer.layer = 32
	add_child(_boss_ui_layer)

	_boss_panel = PanelContainer.new()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.anchor_top = 0.0
	_boss_panel.anchor_bottom = 0.0
	_boss_panel.offset_left = -260
	_boss_panel.offset_right = 260
	_boss_panel.offset_top = 56
	_boss_panel.offset_bottom = 110
	_boss_ui_layer.add_child(_boss_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.02, 0.02, 0.36)
	panel_style.border_color = Color(0.65, 0.14, 0.16, 0.50)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	_boss_panel.add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(vbox)

	_boss_label = Label.new()
	_boss_label.text = "SLIME KING"
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_boss_label)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(496, 18)
	_boss_bar.show_percentage = true
	vbox.add_child(_boss_bar)

	_set_bossbar_visible(false)

func _set_bossbar_visible(show_flag: bool) -> void:
	if _boss_ui_layer != null:
		_boss_ui_layer.visible = show_flag

func _on_health_changed_for_bossbar(current_value: int, max_value: int) -> void:
	if _boss_bar == null:
		return
	_boss_bar.max_value = max_value
	_boss_bar.value = current_value

func _update_boss_label() -> void:
	if _boss_label != null:
		_boss_label.text = "SLIME KING  PHASE %d/3" % _phase

func _setup_guidance_ui() -> void:
	if _boss_ui_layer == null:
		return

	_minimap_panel = PanelContainer.new()
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.anchor_top = 0.0
	_minimap_panel.anchor_bottom = 0.0
	_minimap_panel.offset_left = -196
	_minimap_panel.offset_right = -16
	_minimap_panel.offset_top = 124
	_minimap_panel.offset_bottom = 278
	_boss_ui_layer.add_child(_minimap_panel)

	var mini_style := StyleBoxFlat.new()
	mini_style.bg_color = Color(0.03, 0.03, 0.05, 0.40)
	mini_style.border_color = Color(0.58, 0.58, 0.62, 0.56)
	mini_style.set_border_width_all(1)
	mini_style.set_corner_radius_all(6)
	_minimap_panel.add_theme_stylebox_override("panel", mini_style)

	_minimap_surface = Control.new()
	_minimap_surface.custom_minimum_size = Vector2(146, 146)
	_minimap_panel.add_child(_minimap_surface)

	_minimap_player_dot = ColorRect.new()
	_minimap_player_dot.size = Vector2(6, 6)
	_minimap_player_dot.color = Color(0.10, 0.95, 0.22, 0.95)
	_minimap_surface.add_child(_minimap_player_dot)

	_minimap_blue_dot = ColorRect.new()
	_minimap_blue_dot.size = Vector2(5, 5)
	_minimap_blue_dot.color = Color(0.20, 0.62, 1.0, 0.95)
	_minimap_blue_dot.visible = false
	_minimap_surface.add_child(_minimap_blue_dot)

	_danger_arrow_holder = Node2D.new()
	_boss_ui_layer.add_child(_danger_arrow_holder)
	_danger_arrow_poly = Polygon2D.new()
	_danger_arrow_poly.polygon = PackedVector2Array([
		Vector2(16, 0),
		Vector2(-9, -7),
		Vector2(-4, 0),
		Vector2(-9, 7),
	])
	_danger_arrow_poly.color = Color(1.0, 0.35, 0.35, 0.9)
	_danger_arrow_holder.add_child(_danger_arrow_poly)
	_set_guidance_visible(false)

func _set_guidance_visible(show_flag: bool) -> void:
	if _minimap_panel != null:
		_minimap_panel.visible = show_flag
	if _danger_arrow_holder != null:
		_danger_arrow_holder.visible = show_flag

func _update_guidance_ui() -> void:
	if _minimap_surface == null or _minimap_player_dot == null:
		return

	var map_size := _minimap_surface.custom_minimum_size
	var map_center := map_size * 0.5
	var player_world := _get_player_world_position()
	var map_anchor := player_world

	var player_map := _to_minimap_point(player_world, map_center, map_anchor)
	_minimap_player_dot.position = player_map - (_minimap_player_dot.size * 0.5)

	if _blue_goal_node != null and is_instance_valid(_blue_goal_node):
		_minimap_blue_dot.visible = true
		var blue_map := _to_minimap_point(_blue_goal_node.global_position, map_center, map_anchor)
		_minimap_blue_dot.position = blue_map - (_minimap_blue_dot.size * 0.5)
	else:
		_minimap_blue_dot.visible = false

	var active_hazards: Array[Vector2] = []
	for h in _hazards:
		var n: Node2D = h.get("node", null)
		if n != null and is_instance_valid(n):
			active_hazards.append(n.global_position)
	_set_minimap_hazard_dots(active_hazards, map_center)
	var has_blue_target := _blue_goal_node != null and is_instance_valid(_blue_goal_node)
	var blue_target := Vector2.ZERO
	if has_blue_target:
		blue_target = _blue_goal_node.global_position
	_update_danger_arrow(has_blue_target, blue_target, player_world)
	
func _set_minimap_hazard_dots(active_hazards: Array[Vector2], map_center: Vector2) -> void:
	if _minimap_surface == null:
		return
	var map_anchor := _get_player_world_position()
	while _minimap_hazard_dots.size() < active_hazards.size():
		var dot := ColorRect.new()
		dot.size = Vector2(4, 4)
		dot.color = Color(1.0, 0.28, 0.28, 0.95)
		_minimap_surface.add_child(dot)
		_minimap_hazard_dots.append(dot)
	for i in range(_minimap_hazard_dots.size()):
		var dot: ColorRect = _minimap_hazard_dots[i]
		if i < active_hazards.size():
			var pos := _to_minimap_point(active_hazards[i], map_center, map_anchor)
			dot.position = pos - (dot.size * 0.5)
			dot.visible = true
		else:
			dot.visible = false

func _to_minimap_point(world_pos: Vector2, map_center: Vector2, anchor_world: Vector2) -> Vector2:
	var delta := (world_pos - anchor_world) / maxf(1.0, minimap_world_radius)
	delta.x = clampf(delta.x, -1.0, 1.0)
	delta.y = clampf(delta.y, -1.0, 1.0)
	return map_center + Vector2(delta.x, delta.y) * (map_center - Vector2(10, 10))

func _update_danger_arrow(has_target: bool, target_world: Vector2, player_world: Vector2) -> void:
	if _danger_arrow_holder == null:
		return
	if not has_target:
		_danger_arrow_holder.visible = false
		return
	if player_world.distance_to(target_world) <= (blue_circle_radius + 6.0):
		_danger_arrow_holder.visible = false
		return
	_danger_arrow_holder.visible = true

	var vp_rect := get_viewport().get_visible_rect()
	_danger_arrow_holder.position = Vector2(vp_rect.size.x - 228.0, 188.0)

	var to_target := target_world - player_world
	_danger_arrow_holder.rotation = to_target.angle()
