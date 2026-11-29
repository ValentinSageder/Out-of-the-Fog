extends "res://scripts/combatant.gd"

const TARO_EYE_LIGHT_RADIUS := 18.0
const TARO_NIGHT_OUTLINE_SCALE := 1.08
const TARO_NIGHT_OUTLINE_ALPHA := 0.72
const TARO_NIGHT_PROJECTILE_STUN_DURATION := 1.0
const TARO_TORCH_SEARCH_RADIUS := 240.0
const TARO_TORCH_SPEED_MULTIPLIER := 0.74
const TARO_TORCH_DAMAGE_MULTIPLIER := 0.70
const TARO_TORCH_INCOMING_DAMAGE_MULTIPLIER := 1.35
const SCARLET_EYE_ATTACK_SCRIPT := preload("res://scripts/taro_scarlet_eye_attack.gd")
const SCARLET_CLONE_SCRIPT := preload("res://scripts/taro_scarlet_clone.gd")
const SCARLET_LASER_SCRIPT := preload("res://scripts/taro_scarlet_laser.gd")
const SCARLET_PORTAL_SCRIPT := preload("res://scripts/taro_scarlet_portal.gd")
const SCARLET_ATLAS := preload("res://scripts/scarlet_taro_atlas.gd")
const BOSS_SFX := preload("res://scripts/boss_sfx.gd")
const TARO_PRIMARY_ATTACK_SFX := preload("res://music/sfx/taro_attack.wav")
const BOSS_AOE_SFX := preload("res://music/sfx/boss_aoe_cast.wav")
const TARO_CIRCLE_SPAWN_SFX := preload("res://music/sfx/taro_circle_spawn.wav")
const TARO_CIRCLE_RUNES_ATLAS: Texture2D = preload("res://art/Taro/generated/taro_circle_runes_atlas.png")
const TARO_CIRCLE_RUNE_CELL_SIZE := Vector2(724.0, 724.0)
const SLAYER_MINIBOSS_SCENE := preload("res://scenes/Enemies/slime_slayer_miniboss.tscn")
const SPECIAL_SLIME_SCENE := preload("res://scenes/Enemies/slime1_craftpix.tscn")
const TARO_SCENE_PATH := "res://scenes/World/Taro.tscn"
const SCARLET_CLONE_COUNT := 20
const SCARLET_PHASE_THREE_HEALTH_RATIO := 0.33

@export var taro_level: int = 1
@export var is_slayer_summon: bool = false

@export_group("Scarlet Endboss")
@export var is_scarlet_endboss: bool = false
@export var scarlet_eye_attack_enabled: bool = true
@export var allow_scarlet_endboss: bool = true

@export var phase2_speed_bonus: float = 26.0
@export var attack_range: float = 34.0
@export var retreat_range: float = 110.0
@export var detection_layer_mask: int = PHYSICS_LAYERS.PLAYER
@export var stuck_frame_threshold: int = 14
@export_range(0.0, 1.0, 0.01) var combo_stun_chance: float = 0.28
@export var combo_stun_duration: float = 2.0

@export_group("Grave Pursuit")
@export var grave_rush_trigger_distance: float = 150.0
@export var grave_rush_charge_time: float = 1.8
@export var grave_rush_duration: float = 0.34
@export var grave_rush_speed: float = 310.0
@export var blood_pressure_reset_time: float = 3.0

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
var _grave_rush_charge: float = 0.0
var _grave_rush_time: float = 0.0
var _grave_rush_direction: Vector2 = Vector2.ZERO
var _blood_pressure_stacks: int = 0
var _blood_pressure_elapsed: float = 0.0
var _initialized: bool = false
var dungeon_challenge_floor: int = 0
var dungeon_challenge_rank: int = 0
var _dungeon_challenge_scaled: bool = false
var _eye_light_texture: Texture2D
var _left_eye_light: PointLight2D
var _right_eye_light: PointLight2D
var _night_outline_sprite: AnimatedSprite2D
var _base_sprite_material: Material
var _scarlet_armor_material: ShaderMaterial
var _scarlet_armor_sprite: Sprite2D
var _scarlet_phase: int = 0
var _scarlet_phase_elapsed := 0.0
var _scarlet_laser_elapsed := 0.25
var _scarlet_portal_elapsed := 1.4
var _scarlet_stun_elapsed := 0.0
var _scarlet_clones: Array[Node2D] = []
var _scarlet_summons: Array[Node2D] = []
var _scarlet_rng := RandomNumberGenerator.new()
var _boss_primary_sfx_player: AudioStreamPlayer
var _boss_aoe_sfx_player: AudioStreamPlayer
var _circle_spawn_sfx_player: AudioStreamPlayer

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
	_setup_boss_sfx()
	current_health = current_max_health
	_combo_rng.randomize()
	_zone_rng.randomize()
	_ability_rng.randomize()
	_scarlet_rng.randomize()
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
	_setup_eye_lights()
	_setup_night_outline()
	_refresh_scarlet_endboss_appearance()
	_initialized = true

func set_taro_level(new_level: int, quest_summon: bool = false) -> void:
	taro_level = clampi(new_level, 1, 5)
	is_slayer_summon = quest_summon
	if _initialized:
		_apply_taro_level_scaling()
		_configure_detection_radius()
		_refresh_scarlet_endboss_appearance()


func configure_dungeon_challenge(floor_value: int, challenge_rank: int) -> void:
	dungeon_challenge_floor = maxi(0, floor_value)
	dungeon_challenge_rank = maxi(0, challenge_rank)
	_dungeon_challenge_scaled = false
	set_meta("dungeon_taro_trial", dungeon_challenge_rank > 0)
	if _initialized:
		_apply_taro_level_scaling()

func set_scarlet_endboss(enabled: bool = true) -> void:
	is_scarlet_endboss = enabled
	if _initialized:
		_refresh_scarlet_endboss_appearance()

func configure_scarlet_from_stat_snapshot(snapshot: Dictionary) -> void:
	# The Great Fog mirrors exactly one half of the hero as they were before the
	# severing.  Assign runtime values after normal Taro scaling so difficulty
	# multipliers cannot silently change the promised 50/50 duel.
	if snapshot.is_empty():
		return
	current_max_health = maxi(1, int(round(float(snapshot.get("max_health", 2)) * 0.5)))
	current_health = current_max_health
	current_attack = maxi(1, int(round(float(snapshot.get("attack", 2)) * 0.5)))
	current_defense = maxi(0, int(round(float(snapshot.get("defense", 0)) * 0.5)))
	current_speed = maxf(20.0, float(snapshot.get("speed", 80.0)) * 0.5)
	current_crit_chance = clampf(float(snapshot.get("crit_chance", 0.0)) * 0.5, 0.0, 1.0)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

func _is_scarlet_endboss() -> bool:
	return allow_scarlet_endboss and (is_scarlet_endboss or (is_slayer_summon and taro_level >= 5))

func _refresh_scarlet_endboss_appearance() -> void:
	var sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		return
	if _base_sprite_material == null:
		_base_sprite_material = sprite.material
	if not _is_scarlet_endboss():
		sprite.material = _base_sprite_material
		sprite.visible = true
		if _scarlet_armor_sprite != null:
			_scarlet_armor_sprite.visible = false
		return
	_setup_scarlet_armor_sprite(sprite)
	sprite.visible = false
	if _scarlet_armor_material == null:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 pixel = texture(TEXTURE, UV) * COLOR;\n\tfloat lightness = dot(pixel.rgb, vec3(0.299, 0.587, 0.114));\n\tvec3 scarlet = mix(vec3(0.10, 0.004, 0.008), vec3(1.0, 0.055, 0.075), smoothstep(0.04, 0.86, lightness));\n\tfloat mirror = smoothstep(0.72, 0.98, sin((UV.x - UV.y) * 38.0 + TIME * 4.0) * 0.5 + 0.5);\n\tscarlet += vec3(0.42, 0.07, 0.09) * mirror;\n\tpixel.rgb = mix(pixel.rgb, scarlet, 0.90);\n\tCOLOR = pixel;\n}"
		_scarlet_armor_material = ShaderMaterial.new()
		_scarlet_armor_material.shader = shader
	sprite.material = _scarlet_armor_material

func _setup_scarlet_armor_sprite(base_sprite: AnimatedSprite2D) -> void:
	if _scarlet_armor_sprite == null:
		_scarlet_armor_sprite = Sprite2D.new()
		_scarlet_armor_sprite.name = "ScarletMirrorArmor"
		_scarlet_armor_sprite.scale = Vector2(0.52, 0.52)
		_scarlet_armor_sprite.z_index = base_sprite.z_index
		add_child(_scarlet_armor_sprite)
	_scarlet_armor_sprite.visible = true
	_scarlet_armor_sprite.position = base_sprite.position
	SCARLET_ATLAS.configure_pixel_sprite(_scarlet_armor_sprite, 0, 0)

func _set_scarlet_armor_frame(column: int, row: int = 0, flip_h: bool = false) -> void:
	if not _is_scarlet_endboss() or _scarlet_armor_sprite == null:
		return
	_scarlet_armor_sprite.texture = SCARLET_ATLAS.texture_at(column, row)
	_scarlet_armor_sprite.flip_h = flip_h

func _physics_process(delta: float) -> void:
	_update_eye_lights(delta)
	_update_night_outline(delta)
	if not alive:
		velocity = Vector2.ZERO
		return

	_update_black_rays(delta)
	_update_black_holes(delta)
	_update_red_circles(delta)
	if _is_night_mode() and (not _black_holes.is_empty() or not _red_circles.is_empty()):
		_clear_area_denial_attacks()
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
	if _is_scarlet_endboss():
		_update_scarlet_endboss(delta)
		return

	var torch_target := _get_priority_torch_target()
	if torch_target != null and is_instance_valid(torch_target):
		var to_torch: Vector2 = torch_target.global_position - global_position
		var torch_distance: float = to_torch.length()
		var torch_direction := _get_world_path_direction(torch_target.global_position, torch_target)
		var torch_speed := (current_speed if phase == 1 else (current_speed + phase2_speed_bonus)) * _get_torch_speed_multiplier()
		if torch_distance > attack_range * 1.1:
			velocity = torch_direction * torch_speed
			_apply_stuck_recovery(torch_direction)
			_play_walk(torch_direction)
		else:
			velocity = Vector2.ZERO
			_try_attack_torch(torch_target, torch_direction)
		_move_npc_and_slide(torch_target)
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
	var direction := _get_world_path_direction(player.global_position, player)
	var speed: float = (current_speed if phase == 1 else (current_speed + phase2_speed_bonus)) * _get_torch_speed_multiplier()
	_update_blood_pressure(delta)
	if _update_grave_rush(delta, direction, distance):
		_move_npc_and_slide(player)
		return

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

	_move_npc_and_slide(player)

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
	var adjusted_info := damage_info.duplicate(true)
	if source_is_player:
		var incoming_multiplier := _get_torch_incoming_damage_multiplier()
		if incoming_multiplier > 1.001:
			var incoming_damage := _coerce_combat_int(adjusted_info.get("base_damage", 1), 1)
			adjusted_info["base_damage"] = _clamp_positive_combat_int(float(incoming_damage) * incoming_multiplier, 1)
	var dealt: int = super.take_damage(adjusted_info)
	if source_is_player and dealt > 0:
		_roll_safe_sector()
		if _is_scarlet_endboss() and _scarlet_phase == 1:
			_begin_scarlet_phase_two()
	return dealt

func _process_chase(direction: Vector2, distance: float, speed: float) -> void:
	if distance > attack_range and not player_in_attack_zone:
		velocity = direction * speed
		_apply_stuck_recovery(direction)
		_play_walk(direction)
	else:
		velocity = Vector2.ZERO
		_try_attack(direction)

func _update_scarlet_endboss(delta: float) -> void:
	if _scarlet_phase == 0:
		_begin_scarlet_phase_one()
	match _scarlet_phase:
		1:
			velocity = Vector2.ZERO
			_play_idle()
			if _scarlet_clones.is_empty():
				_spawn_scarlet_clones()
			move_and_slide()
		2:
			_update_scarlet_phase_two(delta)
		3:
			_update_scarlet_stun(delta)
		4:
			_update_scarlet_phase_three(delta)

func _begin_scarlet_phase_one() -> void:
	_scarlet_phase = 1
	_scarlet_phase_elapsed = 0.0
	_spawn_scarlet_clones()
	global.queue_tutorial_text("Scarlet Taro fractures into mirrored selves. Lightning reveals the false ones.")

func _spawn_scarlet_clones() -> void:
	var base_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if base_sprite == null or base_sprite.sprite_frames == null or get_parent() == null:
		return
	for index in range(SCARLET_CLONE_COUNT):
		var clone := Node2D.new()
		clone.set_script(SCARLET_CLONE_SCRIPT)
		clone.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(index) / float(SCARLET_CLONE_COUNT)) * 54.0
		get_parent().add_child(clone)
		clone.call("configure", player, self, base_sprite.sprite_frames, TAU * float(index) / float(SCARLET_CLONE_COUNT))
		_scarlet_clones.append(clone)

func _begin_scarlet_phase_two() -> void:
	if _scarlet_phase != 1:
		return
	_clear_scarlet_clones()
	_scarlet_phase = 2
	_scarlet_phase_elapsed = 0.0
	_scarlet_laser_elapsed = 0.2
	_scarlet_portal_elapsed = 0.8
	global.queue_tutorial_text("The true Taro is struck. He opens scarlet portals and turns the mirror into a weapon.")

func _update_scarlet_phase_two(delta: float) -> void:
	_scarlet_phase_elapsed += delta
	_scarlet_laser_elapsed -= delta
	_scarlet_portal_elapsed -= delta
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var direction := to_player.normalized() if distance > 0.001 else Vector2.RIGHT
	var dodge := (-direction + direction.rotated(PI * 0.5) * sin(_scarlet_phase_elapsed * 2.4)).normalized()
	velocity = dodge * (current_speed + 56.0)
	_play_walk(dodge)
	move_and_slide()
	if distance <= attack_range * 1.25 and _attack_timer != null and _attack_timer.is_stopped():
		_try_scarlet_melee(direction)
	if _scarlet_portal_elapsed <= 0.0:
		_spawn_scarlet_portal()
		_scarlet_portal_elapsed = 3.5
	if _scarlet_laser_elapsed <= 0.0 and _scarlet_phase_elapsed < 20.0:
		_spawn_scarlet_laser(direction)
		_scarlet_laser_elapsed = 2.0
	if _scarlet_phase_elapsed >= 20.0:
		_scarlet_phase = 3
		_scarlet_stun_elapsed = 5.0
		velocity = Vector2.ZERO
		global.queue_tutorial_text("The scarlet beam overloads. Taro is stunned for five seconds.")

func _try_scarlet_melee(direction: Vector2) -> void:
	if _attack_timer == null or not _attack_timer.is_stopped() or player == null:
		return
	var payload := make_damage_payload(player, 18, 0.08)
	player.take_damage(payload)
	_play_attack(direction)
	_attack_timer.start()

func _spawn_scarlet_laser(direction: Vector2) -> void:
	if get_parent() == null:
		return
	var laser := Node2D.new()
	laser.set_script(SCARLET_LASER_SCRIPT)
	get_parent().add_child(laser)
	laser.call("configure", self, player, direction)
	_play_attack(direction)

func _spawn_scarlet_portal() -> void:
	if get_parent() == null:
		return
	var portal := Node2D.new()
	portal.set_script(SCARLET_PORTAL_SCRIPT)
	portal.global_position = player.global_position + Vector2.RIGHT.rotated(_scarlet_rng.randf_range(0.0, TAU)) * _scarlet_rng.randf_range(64.0, 116.0)
	get_parent().add_child(portal)

func _update_scarlet_stun(delta: float) -> void:
	_scarlet_stun_elapsed -= delta
	velocity = Vector2.ZERO
	_play_idle()
	_set_scarlet_armor_frame(4, 3)
	if _scarlet_stun_elapsed <= 0.0:
		if float(current_health) <= float(current_max_health) * SCARLET_PHASE_THREE_HEALTH_RATIO:
			_begin_scarlet_phase_three()
		else:
			_resume_scarlet_laser_cycle()

func _resume_scarlet_laser_cycle() -> void:
	_scarlet_phase = 2
	_scarlet_phase_elapsed = 0.0
	_scarlet_laser_elapsed = 0.25
	_scarlet_portal_elapsed = 1.2
	global.queue_tutorial_text("The scarlet mirror reforms. The laser barrage begins again.")

func _begin_scarlet_phase_three() -> void:
	_scarlet_phase = 4
	_spawn_scarlet_phase_three_army()
	global.queue_tutorial_text("The mirror breaks. Scarlet Taro summons his reflected army.")

func _update_scarlet_phase_three(_delta: float) -> void:
	var direction := (player.global_position - global_position).normalized()
	velocity = direction * (current_speed + 18.0)
	_play_walk(direction)
	move_and_slide()
	if global_position.distance_to(player.global_position) <= attack_range and _attack_timer != null and _attack_timer.is_stopped():
		_try_scarlet_melee(direction)

func _spawn_scarlet_phase_three_army() -> void:
	if get_parent() == null:
		return
	_spawn_scarlet_slayer_miniboss()
	_spawn_scarlet_taro_slayer()
	for index in range(8):
		var slime := SPECIAL_SLIME_SCENE.instantiate() as Node2D
		if slime == null:
			continue
		slime.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(index) / 8.0) * 86.0
		get_parent().add_child(slime)
		_apply_scarlet_reflection(slime)
		_scarlet_summons.append(slime)

func _spawn_scarlet_slayer_miniboss() -> void:
	var miniboss := SLAYER_MINIBOSS_SCENE.instantiate() as Node2D
	if miniboss == null:
		return
	miniboss.global_position = global_position + Vector2(-74.0, 48.0)
	get_parent().add_child(miniboss)
	if miniboss.has_method("configure_for_miniboss"):
		miniboss.call("configure_for_miniboss", 5, 1)
	_apply_scarlet_reflection(miniboss)
	_scarlet_summons.append(miniboss)

func _spawn_scarlet_taro_slayer() -> void:
	var taro_scene := load(TARO_SCENE_PATH) as PackedScene
	if taro_scene == null:
		return
	var slayer := taro_scene.instantiate() as Node2D
	if slayer == null:
		return
	slayer.set("allow_scarlet_endboss", false)
	slayer.global_position = global_position + Vector2(74.0, 48.0)
	get_parent().add_child(slayer)
	if slayer.has_method("set_taro_level"):
		slayer.call("set_taro_level", 5, true)
	_apply_scarlet_reflection(slayer)
	_scarlet_summons.append(slayer)

func _apply_scarlet_reflection(unit: Node2D) -> void:
	var sprite := unit.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if sprite != null:
		sprite.modulate = Color(1.0, 0.17, 0.24, 1.0)

func _clear_scarlet_clones() -> void:
	for clone in _scarlet_clones:
		if clone != null and is_instance_valid(clone):
			clone.queue_free()
	_scarlet_clones.clear()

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
	collision_layer = PHYSICS_LAYERS.ACTORS
	collision_mask = PHYSICS_LAYERS.ACTOR_MOVEMENT_MASK
	_configure_npc_collision_perception()
	if _detection_area != null:
		_detection_area.collision_layer = 0
		_detection_area.collision_mask = detection_layer_mask
	if _enemy_hitbox != null:
		_enemy_hitbox.collision_layer = 0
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

func _setup_eye_lights() -> void:
	_eye_light_texture = _build_eye_light_texture()
	if _eye_light_texture == null:
		return
	_left_eye_light = _create_eye_light("LeftEyeLight")
	_right_eye_light = _create_eye_light("RightEyeLight")

func _setup_night_outline() -> void:
	var base_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if base_sprite == null:
		return
	_night_outline_sprite = AnimatedSprite2D.new()
	_night_outline_sprite.name = "NightOutline"
	_night_outline_sprite.sprite_frames = base_sprite.sprite_frames
	_night_outline_sprite.animation = base_sprite.animation
	_night_outline_sprite.frame = base_sprite.frame
	_night_outline_sprite.centered = base_sprite.centered
	_night_outline_sprite.position = base_sprite.position + Vector2(0.0, 1.0)
	_night_outline_sprite.scale = base_sprite.scale * TARO_NIGHT_OUTLINE_SCALE
	_night_outline_sprite.z_as_relative = base_sprite.z_as_relative
	_night_outline_sprite.z_index = base_sprite.z_index - 1
	_night_outline_sprite.modulate = Color(0.14, 0.14, 0.16, 0.0)
	add_child(_night_outline_sprite)

func _update_night_outline(delta: float) -> void:
	if _night_outline_sprite == null or not is_instance_valid(_night_outline_sprite):
		return
	var base_sprite := get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if base_sprite == null:
		return
	_night_outline_sprite.sprite_frames = base_sprite.sprite_frames
	_night_outline_sprite.visible = base_sprite.visible
	_night_outline_sprite.position = base_sprite.position + Vector2(0.0, 1.0)
	_night_outline_sprite.scale = base_sprite.scale * TARO_NIGHT_OUTLINE_SCALE
	_night_outline_sprite.flip_h = base_sprite.flip_h
	if _night_outline_sprite.animation != base_sprite.animation:
		_night_outline_sprite.play(base_sprite.animation)
	_night_outline_sprite.frame = base_sprite.frame
	var target_alpha := 0.0
	if alive:
		target_alpha = smoothstep(0.38, 0.78, global.get_active_night_factor()) * TARO_NIGHT_OUTLINE_ALPHA
	_night_outline_sprite.modulate = _night_outline_sprite.modulate.lerp(Color(0.16, 0.16, 0.18, target_alpha), clampf(delta * 8.0, 0.0, 1.0))

func _create_eye_light(node_name: String) -> PointLight2D:
	var light := PointLight2D.new()
	light.name = node_name
	light.texture = _eye_light_texture
	light.texture_scale = TARO_EYE_LIGHT_RADIUS / 128.0
	light.color = Color(1.0, 1.0, 1.0, 1.0)
	light.energy = 0.0
	light.shadow_enabled = false
	light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(light)
	return light

func _build_eye_light_texture() -> Texture2D:
	var size := 128
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var max_dist := center.x
	for y in range(size):
		for x in range(size):
			var dist := Vector2(float(x), float(y)).distance_to(center) / max_dist
			if dist >= 1.0:
				continue
			var alpha := pow(1.0 - dist, 3.4)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return ImageTexture.create_from_image(image)

func _update_eye_lights(delta: float) -> void:
	if _left_eye_light == null or _right_eye_light == null:
		return
	var target_energy := 0.0
	if alive:
		var night := global.get_active_night_factor()
		var time_now := Time.get_ticks_msec() / 1000.0
		var flicker := 0.92 + (0.08 * sin(time_now * 6.6 + (global_position.y * 0.04)))
		target_energy = night * flicker * 0.58
	var eye_offsets := _get_eye_light_offsets()
	_left_eye_light.position = eye_offsets[0]
	_right_eye_light.position = eye_offsets[1]
	_left_eye_light.energy = move_toward(_left_eye_light.energy, target_energy, delta * 8.0)
	_right_eye_light.energy = move_toward(_right_eye_light.energy, target_energy, delta * 8.0)
	_left_eye_light.enabled = _left_eye_light.energy > 0.02
	_right_eye_light.enabled = _right_eye_light.energy > 0.02

func _get_eye_light_offsets() -> Array[Vector2]:
	var left := Vector2(-4.0, -17.0)
	var right := Vector2(4.0, -17.0)
	if not has_node("AnimatedSprite2D"):
		return [left, right]
	var sprite := $AnimatedSprite2D as AnimatedSprite2D
	var animation := String(sprite.animation)
	if animation.begins_with("back_"):
		left = Vector2(-4.0, -21.0)
		right = Vector2(4.0, -21.0)
	elif animation.begins_with("side_"):
		if sprite.flip_h:
			left = Vector2(-2.0, -18.0)
			right = Vector2(1.0, -18.0)
		else:
			left = Vector2(-1.0, -18.0)
			right = Vector2(2.0, -18.0)
	else:
		left = Vector2(-4.0, -17.0)
		right = Vector2(4.0, -17.0)
	return [left, right]

func get_night_glow_points() -> Array[Dictionary]:
	if not alive:
		return []
	var offsets := _get_eye_light_offsets()
	return [
		{
			"world_position": global_position + offsets[0],
			"radius_px": 12.0,
		},
		{
			"world_position": global_position + offsets[1],
			"radius_px": 12.0,
		},
	]

func _is_night_mode() -> bool:
	return global.get_active_night_factor() >= 0.55

func _get_priority_torch_target() -> Node2D:
	var nearest_torch := _get_nearest_active_torch(TARO_TORCH_SEARCH_RADIUS)
	if nearest_torch == null:
		return null
	var suppression := _get_torch_effect_from(nearest_torch)
	if suppression <= 0.06 and global_position.distance_to(nearest_torch.global_position) > attack_range * 2.8:
		return null
	return nearest_torch

func _get_nearest_active_torch(max_distance: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := max_distance
	for torch_variant in get_tree().get_nodes_in_group("placed_torch"):
		var torch_node := torch_variant as Node2D
		if torch_node == null or not is_instance_valid(torch_node):
			continue
		if torch_node.has_method("is_torch_alive") and not bool(torch_node.call("is_torch_alive")):
			continue
		var distance := global_position.distance_to(torch_node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = torch_node
	return nearest

func _get_torch_effect_from(torch_node: Node2D) -> float:
	if torch_node == null or not is_instance_valid(torch_node):
		return 0.0
	if not torch_node.has_method("get_torch_effect_strength_at"):
		return 0.0
	return clampf(float(torch_node.call("get_torch_effect_strength_at", global_position)), 0.0, 1.0)

func _get_torch_suppression_factor() -> float:
	return _get_torch_effect_from(_get_nearest_active_torch(TARO_TORCH_SEARCH_RADIUS))

func _get_torch_speed_multiplier() -> float:
	return lerpf(1.0, TARO_TORCH_SPEED_MULTIPLIER, _get_torch_suppression_factor())

func _get_torch_damage_multiplier() -> float:
	return lerpf(1.0, TARO_TORCH_DAMAGE_MULTIPLIER, _get_torch_suppression_factor())

func _get_torch_incoming_damage_multiplier() -> float:
	return lerpf(1.0, TARO_TORCH_INCOMING_DAMAGE_MULTIPLIER, _get_torch_suppression_factor())

func _clear_area_denial_attacks() -> void:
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

func _try_attack_torch(torch_target: Node2D, direction: Vector2) -> void:
	if torch_target == null or not is_instance_valid(torch_target):
		return
	if _combo_stunned:
		return
	if not _attack_timer.is_stopped():
		return
	if not torch_target.has_method("take_torch_damage"):
		return
	is_attacking = true
	var torch_damage := maxi(1, int(round(float(current_attack) * 0.85 * _get_torch_damage_multiplier())))
	torch_target.call("take_torch_damage", torch_damage)
	_play_attack(direction if direction != Vector2.ZERO else Vector2.DOWN)
	_attack_timer.start()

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
	var pressure_bonus := _blood_pressure_stacks * maxi(2, int(round(float(current_attack) * 0.08)))
	var payload := make_damage_payload(player, (8 if phase == 2 else 0) + pressure_bonus, 0.0)
	payload["base_damage"] = maxi(1, int(round(float(payload.get("base_damage", 1)) * _get_torch_damage_multiplier())))
	player.take_damage(payload)
	_blood_pressure_stacks = mini(5, _blood_pressure_stacks + 1)
	_blood_pressure_elapsed = 0.0
	_play_attack(direction)
	_attack_timer.start()

	_retaliation_unlocked = false
	_safe_hit_consumed = false

func _update_blood_pressure(delta: float) -> void:
	if _blood_pressure_stacks <= 0:
		return
	_blood_pressure_elapsed += delta
	if _blood_pressure_elapsed >= blood_pressure_reset_time:
		_blood_pressure_stacks = 0
		_blood_pressure_elapsed = 0.0

func _update_grave_rush(delta: float, direction: Vector2, distance: float) -> bool:
	if _grave_rush_time > 0.0:
		_grave_rush_time = maxf(0.0, _grave_rush_time - delta)
		velocity = _grave_rush_direction * grave_rush_speed * (1.18 if phase == 2 else 1.0)
		_play_walk(_grave_rush_direction)
		return true
	if distance <= grave_rush_trigger_distance or direction == Vector2.ZERO:
		_grave_rush_charge = maxf(0.0, _grave_rush_charge - delta * 2.0)
		return false
	_grave_rush_charge += delta
	if _grave_rush_charge < grave_rush_charge_time:
		return false
	_grave_rush_charge = 0.0
	_grave_rush_time = grave_rush_duration
	_grave_rush_direction = direction.normalized()
	_retaliation_unlocked = true
	# The narrow fan warns the player and makes repeatedly kiting Taro costly.
	for offset in [-0.16, 0.0, 0.16]:
		_spawn_black_ray(_grave_rush_direction.rotated(offset))
	velocity = _grave_rush_direction * grave_rush_speed
	_play_attack(_grave_rush_direction)
	return true

func _try_ranged_attack(direction: Vector2) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if _ranged_timer != null and not _ranged_timer.is_stopped():
		return false
	if direction.length() <= 0.001:
		return false
	if _is_night_mode():
		return _try_night_ranged_attack(direction)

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

func _try_night_ranged_attack(direction: Vector2) -> bool:
	var ray_count := 2 + int(floor(float(taro_level) * 0.5)) + (1 if phase == 2 else 0)
	var spread := 0.16
	var center_shift := (float(ray_count - 1) * 0.5)
	for i in range(ray_count):
		var offset := (float(i) - center_shift) * spread
		var dir := direction.rotated(offset + _ability_rng.randf_range(-0.035, 0.035)).normalized()
		var is_bright := i % 2 == 0
		var projectile_speed := black_ray_speed * (0.62 + (0.04 * float(taro_level)))
		var homing_strength := 3.6 + (0.42 * float(taro_level))
		var bonus_damage := black_ray_bonus_damage + (taro_level * 3) + (4 if phase == 2 else 0)
		_spawn_night_homing_orb(
			dir,
			projectile_speed,
			homing_strength,
			bonus_damage,
			TARO_NIGHT_PROJECTILE_STUN_DURATION,
			is_bright,
			Color(0.96, 0.96, 0.98, 0.84) if is_bright else Color(0.54, 0.56, 0.60, 0.78),
			Color(1.0, 1.0, 1.0, 0.98) if is_bright else Color(0.74, 0.74, 0.78, 0.94),
			4.2
		)

	if _ranged_timer != null:
		var cooldown_scale := maxf(0.58, 1.0 - (float(taro_level - 1) * 0.06))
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
		"mode": "day_ray",
	})

func _spawn_night_homing_orb(
	direction: Vector2,
	speed: float,
	homing_strength: float,
	bonus_damage: int,
	stun_duration: float,
	bright_variant: bool,
	fill_color: Color,
	ring_color: Color,
	lifetime: float
) -> void:
	var orb_node := Node2D.new()
	orb_node.z_as_relative = false
	orb_node.z_index = 230
	get_parent().add_child(orb_node)
	orb_node.global_position = global_position + (direction * 10.0)

	# Night projectiles are readable as distinct moonlight and void runes instead
	# of plain filled circles. Bright projectiles use the white rune; dark ones
	# use the obsidian rune.
	var rune := _add_taro_circle_rune(orb_node, 2 if bright_variant else 1, 21.0 if bright_variant else 18.0)
	rune.name = "NightRune"
	rune.modulate = Color(fill_color.r, fill_color.g, fill_color.b, 0.96)

	_black_rays.append({
		"node": orb_node,
		"velocity": direction * speed,
		"speed": speed,
		"age": 0.0,
		"mode": "night_orb",
		"homing_strength": homing_strength,
		"bonus_damage": bonus_damage,
		"stun_duration": stun_duration,
		"bright_variant": bright_variant,
		"hit_radius": 18.0,
		"pulse_offset": _ability_rng.randf_range(0.0, TAU),
		"lifetime": lifetime,
	})

func _get_night_orb_percent_damage(player_node: Node, bright_variant: bool) -> int:
	if player_node == null or not is_instance_valid(player_node):
		return 1
	var player_max_health := maxi(1, int(player_node.get("current_max_health")))
	var player_attack := maxi(1, int(player_node.get("current_attack")))
	var player_defense := maxi(0, int(player_node.get("current_defense")))
	var player_true_defense := maxi(0, int(player_node.get("current_true_defense")))
	var strength_score := float(player_attack + player_defense + player_true_defense)
	var base_ratio := 0.10 if bright_variant else 0.075
	var scaling_ratio := clampf(strength_score / 2800.0, 0.0, 0.22)
	var health_portion := float(player_max_health) * (base_ratio + scaling_ratio)
	var stat_portion := (float(player_attack) * (0.34 if bright_variant else 0.24)) + (float(player_defense + player_true_defense) * (0.22 if bright_variant else 0.16))
	return maxi(1, int(round(health_portion + stat_portion)))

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
		var mode := String(r.get("mode", "day_ray"))
		if mode == "night_orb":
			var move_speed := float(r.get("speed", black_ray_speed))
			if player != null and is_instance_valid(player):
				var desired_direction := (player.global_position - node.global_position).normalized()
				if desired_direction != Vector2.ZERO:
					var current_direction := ray_velocity.normalized()
					if current_direction == Vector2.ZERO:
						current_direction = desired_direction
					var steering := clampf(delta * float(r.get("homing_strength", 3.0)), 0.0, 1.0)
					ray_velocity = current_direction.lerp(desired_direction, steering).normalized() * move_speed
			node.global_position += ray_velocity * delta
			node.rotation = ray_velocity.angle()
			var pulse := 0.92 + (0.10 * sin((age * 8.6) + float(r.get("pulse_offset", 0.0))))
			node.scale = Vector2.ONE * pulse
		else:
			node.global_position += ray_velocity * delta

		if player != null and is_instance_valid(player):
			var hit_radius := black_ray_hit_radius if mode != "night_orb" else float(r.get("hit_radius", 18.0))
			if node.global_position.distance_to(player.global_position) <= hit_radius:
				if player.has_method("take_damage"):
					var bonus_damage := black_ray_bonus_damage + (taro_level - 1) * 4
					if mode == "night_orb":
						bonus_damage = _get_night_orb_percent_damage(player, bool(r.get("bright_variant", false)))
					bonus_damage = maxi(1, int(round(float(bonus_damage) * _get_torch_damage_multiplier())))
					var dealt: int = player.take_damage(make_damage_payload(player, bonus_damage, 0.0))
					if mode == "night_orb" and dealt > 0 and player.has_method("apply_taro_night_stun"):
						player.apply_taro_night_stun(float(r.get("stun_duration", TARO_NIGHT_PROJECTILE_STUN_DURATION)))
				node.queue_free()
				_black_rays.remove_at(i)
				continue

		var lifetime := black_ray_lifetime if mode != "night_orb" else float(r.get("lifetime", 4.2))
		if age >= lifetime:
			node.queue_free()
			_black_rays.remove_at(i)
		else:
			r["age"] = age
			r["velocity"] = ray_velocity
			_black_rays[i] = r

func _try_spawn_black_holes() -> void:
	if taro_level < 2:
		return
	if player == null or not is_instance_valid(player):
		return
	if _black_hole_timer != null and not _black_hole_timer.is_stopped():
		return
	_play_circle_spawn_sfx(0.78)
	if _is_night_mode():
		_spawn_controlled_night_circle_wave(false)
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

func _spawn_controlled_night_circle_wave(bright_variant: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	var count := (1 if bright_variant else 2) + int(floor(float(taro_level - 1) * 0.5))
	if phase == 2:
		count += 1
	var base_direction := (player.global_position - global_position).normalized()
	if base_direction == Vector2.ZERO:
		base_direction = Vector2.DOWN
	var spread := 0.22 if bright_variant else 0.18
	var center_shift := (float(count - 1) * 0.5)
	for i in range(count):
		var offset := (float(i) - center_shift) * spread
		var dir := base_direction.rotated(offset + _ability_rng.randf_range(-0.04, 0.04)).normalized()
		_spawn_night_homing_orb(
			dir,
			black_ray_speed * (0.58 if bright_variant else 0.52),
			4.2 if bright_variant else 3.8,
			(red_circle_damage_bonus - 4 + (taro_level * 2)) if bright_variant else (black_hole_damage_bonus + taro_level),
			TARO_NIGHT_PROJECTILE_STUN_DURATION,
			bright_variant,
			Color(0.96, 0.96, 0.98, 0.80) if bright_variant else Color(0.44, 0.46, 0.50, 0.76),
			Color(0.84, 0.84, 0.90, 0.96) if bright_variant else Color(0.68, 0.68, 0.72, 0.92),
			4.8 if bright_variant else 4.4
		)
	if bright_variant:
		if _red_circle_timer != null:
			_red_circle_timer.wait_time = 2.0
			_red_circle_timer.start()
	else:
		if _black_hole_timer != null:
			_black_hole_timer.wait_time = 1.55
			_black_hole_timer.start()

func _spawn_black_hole(center: Vector2) -> void:
	var node := Node2D.new()
	node.z_as_relative = false
	node.z_index = 160
	get_parent().add_child(node)
	node.global_position = center

	var rune := _add_taro_circle_rune(node, 1, black_hole_radius * 1.20)
	rune.name = "BlackHoleRune"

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
	_play_circle_spawn_sfx(1.10)
	if _is_night_mode():
		_spawn_controlled_night_circle_wave(true)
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

	var rune := _add_taro_circle_rune(node, 0, red_circle_radius * 1.16)
	rune.name = "RedCircleRune"
	rune.modulate = Color(1.0, 0.48, 0.48, 0.36)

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
		var rune := node.get_node_or_null("BlackHoleRune") as Sprite2D
		if rune != null:
			rune.rotation += delta * 0.36
			rune.modulate.a = 0.82 + sin(age * 5.0) * 0.12
		if player != null and is_instance_valid(player):
			if player.global_position.distance_to(node.global_position) <= black_hole_radius and tick >= black_hole_tick_interval:
				if player.has_method("take_damage"):
					var hole_damage := maxi(1, int(round(float(black_hole_damage_bonus + (taro_level - 2) * 5) * _get_torch_damage_multiplier())))
					player.take_damage(make_damage_payload(player, hole_damage, 0.0))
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
		var rune := node.get_node_or_null("RedCircleRune") as Sprite2D
		if rune != null:
			var telegraph_progress := clampf(age / maxf(0.01, red_circle_telegraph_time), 0.0, 1.0)
			rune.modulate = Color(1.0, 0.48, 0.48, 0.36).lerp(Color(1.0, 0.12, 0.12, 0.98), telegraph_progress)
		if not did_hit and age >= red_circle_telegraph_time:
			if player != null and is_instance_valid(player):
				if player.global_position.distance_to(node.global_position) <= red_circle_radius:
					if player.has_method("take_damage"):
						var circle_damage := maxi(1, int(round(float(red_circle_damage_bonus + (taro_level - 3) * 9) * _get_torch_damage_multiplier())))
						player.take_damage(make_damage_payload(player, circle_damage, 0.0))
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

func _add_taro_circle_rune(parent: Node2D, variant: int, visual_radius: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = TARO_CIRCLE_RUNES_ATLAS
	atlas.region = Rect2(Vector2(float(clampi(variant, 0, 2)) * TARO_CIRCLE_RUNE_CELL_SIZE.x, 0.0), TARO_CIRCLE_RUNE_CELL_SIZE)
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	var scale_factor := maxf(0.001, (visual_radius * 2.0) / TARO_CIRCLE_RUNE_CELL_SIZE.x)
	sprite.scale = Vector2.ONE * scale_factor
	parent.add_child(sprite)
	return sprite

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
	if _is_night_mode():
		_clear_area_denial_attacks()
		if _black_hole_timer != null and _black_hole_timer.is_stopped():
			_spawn_controlled_night_circle_wave(false)
		if _red_circle_timer != null and _red_circle_timer.is_stopped():
			_spawn_controlled_night_circle_wave(true)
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
		var recovery_speed := current_speed + (phase2_speed_bonus if phase == 2 else 0.0)
		velocity = _get_stuck_recovery_velocity(direction, recovery_speed)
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
	_dungeon_challenge_scaled = false
	_apply_dungeon_challenge_scaling()
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)


func _apply_dungeon_challenge_scaling() -> void:
	if _dungeon_challenge_scaled or dungeon_challenge_rank <= 0:
		return
	var rank_offset := float(dungeon_challenge_rank - 1)
	var health_multiplier := 3.0 * pow(1.70, rank_offset)
	var attack_multiplier := 1.55 * pow(1.32, rank_offset)
	var defense_multiplier := 1.35 * pow(1.24, rank_offset)
	var speed_multiplier := minf(1.48, 1.10 + rank_offset * 0.045)
	current_max_health = _scale_combat_int(current_max_health, health_multiplier, 1)
	current_attack = _scale_combat_int(current_attack, attack_multiplier, 1)
	current_defense = _scale_combat_int(current_defense, defense_multiplier, 0)
	current_speed = minf(185.0, current_speed * speed_multiplier)
	xp_reward = _scale_combat_int(xp_reward, 1.5 + rank_offset * 0.25, 1)
	combo_stun_chance = minf(0.82, combo_stun_chance + 0.04 + rank_offset * 0.015)
	_dungeon_challenge_scaled = true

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
	_set_scarlet_armor_frame(0)

func _play_walk(direction: Vector2) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_walk")
		$AnimatedSprite2D.flip_h = direction.x < 0
		_set_scarlet_armor_frame(2 if direction.x >= 0.0 else 1)
	elif direction.y < 0:
		$AnimatedSprite2D.play("back_walk")
		_set_scarlet_armor_frame(3)
	else:
		$AnimatedSprite2D.play("front_walk")
		_set_scarlet_armor_frame(0)
	if _scarlet_armor_sprite != null and _is_scarlet_endboss():
		_scarlet_armor_sprite.position.y = -9.0 + sin(Time.get_ticks_msec() * 0.018) * 0.7

func _play_attack(direction: Vector2) -> void:
	_play_boss_primary_sfx(1.02 if _is_scarlet_endboss() else 0.96)
	if not has_node("AnimatedSprite2D"):
		return
	if abs(direction.x) > abs(direction.y):
		$AnimatedSprite2D.play("side_attack")
		$AnimatedSprite2D.flip_h = direction.x < 0
	elif direction.y < 0:
		$AnimatedSprite2D.play("back_attack")
	else:
		$AnimatedSprite2D.play("front_attack")
	_set_scarlet_armor_frame(4, 0, direction.x < 0.0)
	if _is_scarlet_endboss() and scarlet_eye_attack_enabled and direction.length() > 0.001:
		_spawn_scarlet_eye_attack(direction.normalized())

func _setup_boss_sfx() -> void:
	_boss_primary_sfx_player = BOSS_SFX.create_player(self, TARO_PRIMARY_ATTACK_SFX, "TaroPrimaryAttackSFX", -4.5)
	_boss_aoe_sfx_player = BOSS_SFX.create_player(self, BOSS_AOE_SFX, "TaroAoeSFX", -7.0)
	_circle_spawn_sfx_player = BOSS_SFX.create_player(self, TARO_CIRCLE_SPAWN_SFX, "TaroCircleSpawnSFX", -6.0)

func _play_boss_primary_sfx(pitch: float = 1.0) -> void:
	BOSS_SFX.play(_boss_primary_sfx_player, pitch, -4.5)

func _play_boss_aoe_sfx(pitch: float = 1.0) -> void:
	BOSS_SFX.play(_boss_aoe_sfx_player, pitch, -7.0)

func _play_circle_spawn_sfx(pitch: float = 1.0) -> void:
	BOSS_SFX.play(_circle_spawn_sfx_player, pitch, -6.0)

func _spawn_scarlet_eye_attack(direction: Vector2) -> void:
	var eye_attack := Node2D.new()
	eye_attack.name = "ScarletEyeAttack"
	eye_attack.set_script(SCARLET_EYE_ATTACK_SCRIPT)
	eye_attack.global_position = global_position + direction * 18.0
	eye_attack.global_rotation = direction.angle()
	get_parent().add_child(eye_attack)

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
	var is_prime_summon := bool(get_meta("prime_taro_summon", false))
	if not is_prime_summon:
		var coin_reward := 5 * int(pow(2.0, float(taro_level - 1)))
		if killer != null and killer.has_method("add_coins"):
			killer.add_coins(coin_reward)
	if bool(get_meta("rift_enemy", false)) and killer != null and killer.has_method("register_rift_enemy_kill"):
		killer.call("register_rift_enemy_kill", self)
	if not is_prime_summon:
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
