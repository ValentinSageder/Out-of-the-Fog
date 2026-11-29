extends "res://scripts/enemy.gd"

signal encounter_finished(victory: bool, tier: int)

const BOSS_SFX := preload("res://scripts/boss_sfx.gd")
const BOSS_PRIMARY_ATTACK_SFX := preload("res://music/sfx/boss_primary_attack.wav")
const BOSS_AOE_SFX := preload("res://music/sfx/boss_aoe_cast.wav")
const FRAME_SIZE := Vector2(64.0, 64.0)
const BOSS_NAMES: Array[String] = [
	"Taro des 2. Ranges",
	"Der Namenlose Verräter",
	"Taro, Gott der Rache",
]
const BOSS_PHASE_TITLES: Array[String] = [
	"TARO-RÜSTUNG",
	"VERRAT IM NEBEL",
	"GOTT DER RACHE",
]
const BOSS_COLORS: Array[Color] = [
	Color(0.55, 0.82, 0.90, 1.0),
	Color(0.84, 0.30, 0.48, 1.0),
	Color(0.96, 0.56, 0.20, 1.0),
]
const BOSS_REQUIRED_HITS: Array[float] = [60.0, 100.0, 160.0]
const BOSS_PLAYER_HEALTH_FLOORS: Array[float] = [15.0, 30.0, 55.0]
const BOSS_ATTACK_HEALTH_RATIOS: Array[float] = [0.06, 0.085, 0.12]
const BOSS_DEFENSE_ATTACK_RATIOS: Array[float] = [0.05, 0.08, 0.12]

@export_range(1, 3, 1) var boss_tier: int = 1

var _ability_cooldown: float = 2.8
var _teleport_cooldown: float = 5.0
var _mist_shift_cooldown: float = 4.0
var _phase: int = 1
var _casting: bool = false
var _encounter_locked: bool = false
var _active_rites: int = 0
var _boss_ui_layer: CanvasLayer
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _phase_label: Label
var _local_rng := RandomNumberGenerator.new()
var _boss_primary_sfx_player: AudioStreamPlayer
var _boss_aoe_sfx_player: AudioStreamPlayer

func _ready() -> void:
	_install_vampire_frames()
	super._ready()
	_setup_boss_sfx()
	_local_rng.randomize()
	_apply_boss_profile()
	_setup_boss_ui()
	health_changed.connect(_on_boss_health_changed)
	_on_boss_health_changed(current_health, current_max_health)

func configure_boss(tier_value: int) -> void:
	boss_tier = clampi(tier_value, 1, 3)
	if is_inside_tree():
		_install_vampire_frames()
		_apply_boss_profile()
		_update_boss_labels()

func _apply_boss_profile() -> void:
	team_tag = &"boss"
	level = 1
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	enforce_safe_sector_hits = false
	can_dash_toward_player = boss_tier >= 2
	dash_chance_per_second = 0.22 + (float(boss_tier) * 0.08)
	dash_speed_multiplier = 2.0 + (float(boss_tier) * 0.18)
	dash_duration = 0.16
	dash_cooldown = 2.8 - (float(boss_tier) * 0.35)
	attack_range = 38.0 + (float(boss_tier) * 3.0)
	invulnerability_duration = 0.10
	knockback_resistance = 0.82
	match boss_tier:
		1:
			base_max_health = 24000
			base_attack = 34
			base_defense = 10
			base_speed = 82.0
			base_crit_chance = 0.08
			xp_reward = 1800
		2:
			base_max_health = 48000
			base_attack = 48
			base_defense = 16
			base_speed = 94.0
			base_crit_chance = 0.12
			xp_reward = 3600
		_:
			base_max_health = 90000
			base_attack = 66
			base_defense = 23
			base_speed = 108.0
			base_crit_chance = 0.16
			xp_reward = 7200
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	_apply_boss_challenge_scaling()
	current_health = current_max_health
	can_take_damage = true
	alive = true
	_phase = 1
	_ability_cooldown = 2.6
	_teleport_cooldown = 4.8
	_mist_shift_cooldown = 4.0
	if _attack_timer != null:
		_attack_timer.wait_time = maxf(0.48, 0.88 - (float(boss_tier) * 0.10))
	if _death_timer != null:
		_death_timer.wait_time = 1.0
	var sprite := _get_anim_sprite()
	if sprite != null:
		sprite.position = Vector2(0.0, -18.0)
		sprite.scale = Vector2.ONE * (1.18 + (float(boss_tier) * 0.10))
		sprite.modulate = Color.WHITE
		_play_idle_animation()
	_resize_collision("CollisionShape2D", 14.0 + (float(boss_tier) * 2.0))
	_resize_collision("enemy_hitbox/CollisionShape2D", attack_range)
	_resize_collision("detection_area/CollisionShape2D", 430.0)
	_update_boss_labels()

func _apply_boss_challenge_scaling() -> void:
	var source := _get_player_scaling_source()
	if source == null:
		return
	var tier_index := boss_tier - 1
	var player_health := maxi(1, int(source.get("current_max_health")))
	var player_attack := maxi(1, int(source.get("current_attack")))
	var player_defense := maxi(0, int(source.get("current_defense"))) + maxi(0, int(source.get("current_true_defense")))
	var health_from_hits := float(player_attack) * BOSS_REQUIRED_HITS[tier_index]
	var health_from_survival := float(player_health) * BOSS_PLAYER_HEALTH_FLOORS[tier_index]
	current_max_health = _clamp_positive_combat_int(maxf(float(current_max_health), maxf(health_from_hits, health_from_survival)), 1)
	var pressure_attack := float(player_defense) + (float(player_health) * BOSS_ATTACK_HEALTH_RATIOS[tier_index])
	current_attack = _clamp_positive_combat_int(maxf(float(current_attack), pressure_attack), 1)
	var adaptive_defense := float(player_attack) * BOSS_DEFENSE_ATTACK_RATIOS[tier_index]
	current_defense = maxi(current_defense, _clamp_positive_combat_int(adaptive_defense, 0))
	invulnerability_duration = 0.11 + (float(boss_tier) * 0.02)
	knockback_resistance = 0.86 + (float(boss_tier) * 0.025)
	current_health = current_max_health
	health_changed.emit(current_health, current_max_health)

func _resize_collision(path: String, radius: float) -> void:
	var collision := get_node_or_null(path) as CollisionShape2D
	if collision == null or not (collision.shape is CircleShape2D):
		return
	var duplicated_shape := collision.shape.duplicate() as CircleShape2D
	duplicated_shape.radius = radius
	collision.shape = duplicated_shape

func _physics_process(delta: float) -> void:
	if _encounter_locked or not alive:
		velocity = Vector2.ZERO
		return
	_resolve_player_reference()
	_update_phase()
	_ability_cooldown = maxf(0.0, _ability_cooldown - delta)
	_teleport_cooldown = maxf(0.0, _teleport_cooldown - delta)
	_mist_shift_cooldown = maxf(0.0, _mist_shift_cooldown - delta)
	if player == null or not is_instance_valid(player) or (player.has_method("is_alive") and not bool(player.call("is_alive"))):
		velocity = Vector2.ZERO
		_play_idle_animation()
		move_and_slide()
		return
	if not _casting and _ability_cooldown <= 0.0:
		_cast_tier_ability()
	if boss_tier == 2 and _mist_shift_cooldown <= 0.0 and not _casting:
		_mist_shift()
	if boss_tier == 3 and _teleport_cooldown <= 0.0 and not _casting:
		_teleport_to_flank()
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var direction := _get_world_path_direction(player.global_position, player)
	if _casting:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if distance > attack_range:
		velocity = direction * current_speed
		_play_walk_animation(direction)
	else:
		velocity = Vector2.ZERO
		_try_attack_target(player)
	_move_npc_and_slide(player)

func _resolve_player_reference() -> void:
	if player != null and is_instance_valid(player) and player.has_method("get_team") and player.call("get_team") == &"player":
		return
	var candidate := get_tree().get_first_node_in_group("player") as Node2D
	if candidate != null:
		player = candidate

func _try_attack_target(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target.has_method("is_hidden_by_bracelet") and bool(target.call("is_hidden_by_bracelet")):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	var sprite := _get_anim_sprite()
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"attack"):
		sprite.play(&"attack")
	_play_boss_primary_sfx()
	if target.has_method("take_torch_damage"):
		var torch_damage := maxi(1, int(round(float(current_attack) * 0.60 * _get_torch_damage_multiplier())))
		target.call("take_torch_damage", torch_damage)
		_attack_timer.start()
		return
	if not target.has_method("take_damage"):
		return
	target.take_damage(make_damage_payload(target, 0, 0.0))
	_attack_timer.start()

func _update_phase() -> void:
	var next_phase := 1
	if current_health <= int(current_max_health * 0.35):
		next_phase = 3
	elif current_health <= int(current_max_health * 0.68):
		next_phase = 2
	if next_phase == _phase:
		return
	_phase = next_phase
	current_speed *= 1.08
	_ability_cooldown = minf(_ability_cooldown, 1.2)
	if player != null and is_instance_valid(player) and player.has_method("activate_lore_awakening"):
		player.call("activate_lore_awakening", "Foggy Vampire", _phase)
	_update_boss_labels()

func _cast_tier_ability() -> void:
	if player == null or not is_instance_valid(player):
		return
	_ability_cooldown = maxf(2.2, 5.4 - (float(boss_tier) * 0.72) - (float(_phase - 1) * 0.42))
	_play_boss_aoe_sfx()
	var target_position := player.global_position
	match boss_tier:
		1:
			_cast_vengeance_burst(target_position, 54.0, 0.78, 0.82)
		2:
			_cast_vengeance_burst(target_position, 62.0, 0.70, 0.88)
			_cast_vengeance_burst(target_position + Vector2(72.0, 0.0).rotated(_local_rng.randf_range(0.0, TAU)), 46.0, 0.92, 0.62)
		_:
			_cast_vengeance_burst(target_position, 70.0, 0.62, 0.96)
			for index in range(2):
				var angle := _local_rng.randf_range(0.0, TAU) + (float(index) * PI)
				_cast_vengeance_burst(target_position + Vector2.RIGHT.rotated(angle) * 86.0, 52.0, 0.86, 0.72)

func _cast_vengeance_burst(target_position: Vector2, radius: float, delay: float, damage_scale: float) -> void:
	var parent_node := get_parent() as Node2D
	if parent_node == null:
		return
	_active_rites += 1
	_casting = true
	var telegraph := Line2D.new()
	telegraph.name = "VengeanceBurstTelegraph"
	telegraph.width = 4.0
	telegraph.default_color = BOSS_COLORS[boss_tier - 1]
	telegraph.closed = true
	telegraph.z_index = 18
	var center_local := parent_node.to_local(target_position)
	for index in range(49):
		var angle := TAU * float(index) / 48.0
		telegraph.add_point(center_local + Vector2(cos(angle), sin(angle)) * radius)
	parent_node.add_child(telegraph)
	var fill := Polygon2D.new()
	fill.name = "VengeanceBurstFill"
	fill.color = Color(BOSS_COLORS[boss_tier - 1], 0.12)
	fill.z_index = 17
	var fill_points := PackedVector2Array()
	for index in range(48):
		var angle := TAU * float(index) / 48.0
		fill_points.append(center_local + Vector2(cos(angle), sin(angle)) * radius)
	fill.polygon = fill_points
	parent_node.add_child(fill)
	var tween := telegraph.create_tween()
	tween.set_loops(3)
	tween.tween_property(telegraph, "modulate:a", 0.28, delay / 6.0)
	tween.tween_property(telegraph, "modulate:a", 1.0, delay / 6.0)
	await get_tree().create_timer(delay).timeout
	if is_instance_valid(player) and player.global_position.distance_to(target_position) <= radius and player.has_method("take_damage"):
		player.call("take_damage", {
			"source": self,
			"base_damage": maxi(1, int(round(float(current_attack) * damage_scale))),
			"crit_bonus": crit_bonus_multiplier,
			"is_crit": false,
			"knockback": 34.0 + (float(boss_tier) * 8.0),
			"team_tag": team_tag,
		})
	if is_instance_valid(telegraph):
		telegraph.queue_free()
	if is_instance_valid(fill):
		fill.queue_free()
	_active_rites = maxi(0, _active_rites - 1)
	_casting = _active_rites > 0

func _setup_boss_sfx() -> void:
	_boss_primary_sfx_player = BOSS_SFX.create_player(self, BOSS_PRIMARY_ATTACK_SFX, "RiftBossPrimaryAttackSFX", -5.5)
	_boss_aoe_sfx_player = BOSS_SFX.create_player(self, BOSS_AOE_SFX, "RiftBossAoeSFX", -7.0)

func _play_boss_primary_sfx() -> void:
	BOSS_SFX.play(_boss_primary_sfx_player, 0.92 + float(boss_tier) * 0.05, -5.5)

func _play_boss_aoe_sfx() -> void:
	BOSS_SFX.play(_boss_aoe_sfx_player, 0.86 + float(boss_tier) * 0.05, -7.0)

func _mist_shift() -> void:
	if player == null or not is_instance_valid(player):
		return
	_mist_shift_cooldown = 4.3 if _phase == 1 else 3.2
	_casting = true
	can_take_damage = false
	var sprite := _get_anim_sprite()
	if sprite != null:
		var fade_out := sprite.create_tween()
		fade_out.tween_property(sprite, "modulate:a", 0.05, 0.22)
	await get_tree().create_timer(0.30).timeout
	if not is_inside_tree() or not alive or player == null or not is_instance_valid(player):
		_casting = false
		return
	var angle := _local_rng.randf_range(0.0, TAU)
	global_position = player.global_position + Vector2.RIGHT.rotated(angle) * _local_rng.randf_range(120.0, 180.0)
	if sprite != null:
		var fade_in := sprite.create_tween()
		fade_in.tween_property(sprite, "modulate:a", 1.0, 0.30)
		await fade_in.finished
	can_take_damage = true
	_casting = false

func _teleport_to_flank() -> void:
	if player == null or not is_instance_valid(player):
		return
	_teleport_cooldown = maxf(3.0, 5.6 - (float(_phase) * 0.55))
	var angle := _local_rng.randf_range(0.0, TAU)
	global_position = player.global_position + Vector2.RIGHT.rotated(angle) * _local_rng.randf_range(92.0, 138.0)
	var sprite := _get_anim_sprite()
	if sprite != null:
		var tween := sprite.create_tween()
		sprite.modulate.a = 0.18
		tween.tween_property(sprite, "modulate:a", 1.0, 0.22)

func set_encounter_locked(locked: bool) -> void:
	_encounter_locked = locked
	can_take_damage = not locked
	visible = not locked
	_set_boss_ui_visible(not locked)
	for path in ["CollisionShape2D", "enemy_hitbox/CollisionShape2D", "detection_area/CollisionShape2D"]:
		var collision := get_node_or_null(path) as CollisionShape2D
		if collision != null:
			collision.set_deferred("disabled", locked)
	process_mode = Node.PROCESS_MODE_DISABLED if locked else Node.PROCESS_MODE_INHERIT

func _on_died(killer: Node) -> void:
	_set_boss_ui_visible(false)
	encounter_finished.emit(true, boss_tier)
	super._on_died(killer)

func _install_vampire_frames() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var prefix := "res://art/Vampires/Tiled/Vampires%d_" % boss_tier
	var idle_texture := load(prefix + "Idle_with_shadow.png") as Texture2D
	var walk_texture := load(prefix + "Walk_with_shadow.png") as Texture2D
	var attack_texture := load(prefix + "Attack_with_shadow.png") as Texture2D
	var death_texture := load(prefix + "Death_with_shadow.png") as Texture2D
	_add_sheet_animation(frames, &"Idle", idle_texture, 0, 4, 5.0, true)
	_add_sheet_animation(frames, &"walk_front", walk_texture, 0, 6, 8.0, true)
	_add_sheet_animation(frames, &"walk_back", walk_texture, 1, 6, 8.0, true)
	_add_sheet_animation(frames, &"walk_side", walk_texture, 2, 6, 8.0, true)
	_add_sheet_animation(frames, &"attack", attack_texture, 0, 12, 14.0, false)
	_add_sheet_animation(frames, &"death", death_texture, 0, 11, 12.0, false)
	sprite.sprite_frames = frames
	sprite.animation = &"Idle"

func _add_sheet_animation(
	frames: SpriteFrames,
	animation_name: StringName,
	texture: Texture2D,
	row: int,
	frame_count: int,
	fps: float,
	looped: bool
) -> void:
	if texture == null:
		return
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, looped)
	for column in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(Vector2(float(column) * FRAME_SIZE.x, float(row) * FRAME_SIZE.y), FRAME_SIZE)
		frames.add_frame(animation_name, atlas)

func _setup_boss_ui() -> void:
	_boss_ui_layer = CanvasLayer.new()
	_boss_ui_layer.name = "VampireBossUI"
	_boss_ui_layer.layer = 31
	add_child(_boss_ui_layer)
	_boss_panel = PanelContainer.new()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -270.0
	_boss_panel.offset_right = 270.0
	_boss_panel.offset_top = 48.0
	_boss_panel.offset_bottom = 116.0
	_boss_ui_layer.add_child(_boss_panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.018, 0.035, 0.90)
	panel_style.border_color = Color(BOSS_COLORS[boss_tier - 1], 0.76)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(5)
	_boss_panel.add_theme_stylebox_override("panel", panel_style)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(content)
	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 16)
	_boss_label.add_theme_color_override("font_color", Color(0.97, 0.91, 0.84, 1.0))
	content.add_child(_boss_label)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(508.0, 18.0)
	_boss_bar.show_percentage = true
	content.add_child(_boss_bar)
	_phase_label = Label.new()
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.add_theme_font_size_override("font_size", 11)
	_phase_label.add_theme_color_override("font_color", BOSS_COLORS[boss_tier - 1].lightened(0.18))
	content.add_child(_phase_label)
	_update_boss_labels()

func _on_boss_health_changed(current_value: int, max_value: int) -> void:
	if _boss_bar != null:
		_boss_bar.max_value = max_value
		_boss_bar.value = current_value
	_update_boss_labels()

func _update_boss_labels() -> void:
	if _boss_label != null:
		_boss_label.text = BOSS_NAMES[boss_tier - 1]
	if _phase_label != null:
		_phase_label.text = "%s  |  PHASE %d/3" % [BOSS_PHASE_TITLES[boss_tier - 1], _phase]

func _set_boss_ui_visible(show_flag: bool) -> void:
	if _boss_ui_layer != null:
		_boss_ui_layer.visible = show_flag
