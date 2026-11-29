extends "res://scripts/enemy.gd"

const BLUE_CORE_SCRIPT := preload("res://scripts/rimuru_blue_core.gd")
const MINIBOSS_SCENE := preload("res://scenes/Enemies/slime_slayer_miniboss.tscn")
const BOSS_LASER_TEXTURE := preload("res://art/Bosses/vfx/boss_laser_cyan_pixel.png")
const BOSS_LASER_END_TEXTURE := preload("res://art/Bosses/vfx/boss_laser_end_pixel.png")
const BOSS_CIRCLE_RED_TEXTURE := preload("res://art/Bosses/vfx/boss_circle_red_pixel.png")
const BOSS_CIRCLE_BLUE_TEXTURE := preload("res://art/Bosses/vfx/boss_circle_blue_pixel.png")
const BOSS_SFX := preload("res://scripts/boss_sfx.gd")
const SLIME_PRIMARY_ATTACK_SFX := preload("res://music/sfx/slime_attack.wav")
const BOSS_AOE_SFX := preload("res://music/sfx/boss_aoe_cast.wav")

signal encounter_finished(victory: bool, tier: int)

@export var beacon_radius: float = 28.0
@export var laser_length: float = 220.0
@export var toxic_lake_radius: float = 118.0

const BEACON_ROOM_MARGIN := 54.0
const BEACON_MIN_SEPARATION := 84.0

var slime_tier: int = 1
var _phase: int = 1
var _phase_count: int = 3
var _is_floor60_rebirth_slayer: bool = false
var _phase2_triggered: bool = false
var _phase3_triggered: bool = false
var _shield_hits_remaining: int = 0
var _resonance_shield_hits: int = 0
var _resonance_window_time: float = 0.0
var _resonance_window_duration: float = 7.0
var _phase3_full_heal_used: bool = false
var _player_damage_tick_accum: float = 0.0
var _toxic_tick_accum: float = 0.0
var _head_tick_accum: float = 0.0
var _hazard_root: Node2D
var _beacons: Array[Node2D] = []
var _clones: Array[Node2D] = []
var _minibosses: Array[Node2D] = []
var _lasers: Array[Dictionary] = []
var _heads: Array[Dictionary] = []
var _phase_circles: Array[Dictionary] = []
var _following_orbs: Array[Dictionary] = []
var _beacon_fail_timer: Timer
var _phase3_heal_timer: Timer
var _boss_ui_layer: CanvasLayer
var _boss_panel: PanelContainer
var _boss_label: Label
var _boss_bar: ProgressBar
var _info_label: Label
var _toxic_poly: Polygon2D
var _toxic_ring: Line2D
var _local_rng := RandomNumberGenerator.new()
var _boss_primary_sfx_player: AudioStreamPlayer
var _boss_aoe_sfx_player: AudioStreamPlayer

func _ready() -> void:
	base_max_health = 100000
	base_attack = 54
	base_defense = 12
	base_speed = 76.0
	base_crit_chance = 0.10
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 0
	attack_range = 38.0
	can_dash_toward_player = false
	invulnerability_duration = 0.06
	team_tag = &"boss"
	super._ready()
	# Keep the legacy Electro Slime sheet for the Slime Boss. Regular Electro
	# Slimes use the newer supplied animation instead.
	_apply_storm_slime_sprite_sheet()
	_setup_boss_sfx()
	_local_rng.randomize()
	_setup_hazard_root()
	_setup_timers()
	_setup_boss_ui()
	health_changed.connect(_on_health_changed_for_bossbar)
	_apply_tier_setup()
	_apply_phase_package(1, true)
	_set_bossbar_visible(true)
	_on_health_changed_for_bossbar(current_health, current_max_health)

func configure_tier(tier_value: int) -> void:
	slime_tier = clampi(tier_value, 1, 6)
	if is_inside_tree():
		_apply_tier_setup()


func configure_floor60_rebirth() -> void:
	_is_floor60_rebirth_slayer = true
	slime_tier = 6
	if is_inside_tree():
		_apply_tier_setup()

func _apply_tier_setup() -> void:
	_phase_count = clampi(3 + global.get_boss_extra_phase_count() + (1 if _is_floor60_rebirth_slayer else 0), 3, 7)
	var hp_value := 100000 * int(pow(2.0, float(slime_tier - 1)))
	if _is_floor60_rebirth_slayer:
		hp_value *= 3
	base_max_health = hp_value
	base_attack = (54 + (slime_tier * 12)) * (2 if _is_floor60_rebirth_slayer else 1)
	base_defense = (12 + (slime_tier * 4)) * (2 if _is_floor60_rebirth_slayer else 1)
	base_speed = 78.0 + float(slime_tier * 3) + (14.0 if _is_floor60_rebirth_slayer else 0.0)
	level = 1
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	can_take_damage = true
	alive = true
	if has_node("AnimatedSprite2D"):
		var sprite := $AnimatedSprite2D as AnimatedSprite2D
		const VISUAL_SCALE := 2.45
		sprite.scale = Vector2.ONE * VISUAL_SCALE
		sprite.modulate = Color(0.80, 1.08, 0.96, 1.0)
		_align_slime_combat_hitboxes_to_visual_scale(VISUAL_SCALE)
	if has_node("CollisionShape2D"):
		var body_shape: Shape2D = $CollisionShape2D.shape
		if body_shape is CircleShape2D:
			(body_shape as CircleShape2D).radius = 18.0
	if has_node("enemy_hitbox/CollisionShape2D"):
		var hit_shape: Shape2D = $"enemy_hitbox/CollisionShape2D".shape
		if hit_shape is CircleShape2D:
			(hit_shape as CircleShape2D).radius = 26.0
	if has_node("detection_area/CollisionShape2D"):
		var detect_shape: Shape2D = $"detection_area/CollisionShape2D".shape
		if detect_shape is CircleShape2D:
			(detect_shape as CircleShape2D).radius = 320.0
	_update_boss_label()

func _physics_process(delta: float) -> void:
	if not alive:
		velocity = Vector2.ZERO
		return
	_resolve_player_reference()
	_update_phase_triggers()
	_update_lasers(delta)
	_update_heads(delta)
	_update_phase_circles(delta)
	_update_following_orbs(delta)
	_update_toxic_lake(delta)
	_update_player_contact_damage(delta)
	_update_resonance_cycle(delta)
	_update_boss_label()

	if player == null or not is_instance_valid(player) or (player.has_method("is_alive") and not player.is_alive()):
		player = null
		player_in_attack_zone = false
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var direction := _get_world_path_direction(player.global_position, player)
	if distance > attack_range * 1.1:
		velocity = direction * current_speed
		_play_walk_animation(direction)
	else:
		velocity = Vector2.ZERO
		_try_attack()
	_move_npc_and_slide(player)

func take_damage(damage_info: Dictionary) -> int:
	var source: Node = damage_info.get("source", null)
	var source_is_player: bool = source != null and source.has_method("get_team") and source.get_team() == &"player"
	if source_is_player and _shield_hits_remaining > 0:
		_shield_hits_remaining = maxi(0, _shield_hits_remaining - 1)
		_spawn_damage_text(1, false)
		if _shield_hits_remaining <= 0:
			_open_resonance_window()
		return 1
	if source_is_player and _has_alive_clones():
		return 0
	var adjusted_info := damage_info.duplicate(true)
	if source_is_player and _player_is_weakened():
		adjusted_info["base_damage"] = _scale_combat_int(_coerce_combat_int(adjusted_info.get("base_damage", 1), 1), 0.55, 1)
	var damage_blocked := _cap_damage_to_single_phase(adjusted_info, source_is_player)
	if damage_blocked:
		return 0
	var dealt := super.take_damage(adjusted_info)
	if dealt > 0:
		_update_phase_triggers()
	return dealt

func _cap_damage_to_single_phase(damage_info: Dictionary, source_is_player: bool) -> bool:
	var phase_floor_health := _get_current_phase_health_floor()
	if phase_floor_health <= 0:
		return false
	var max_allowed_damage := current_health - phase_floor_health
	if max_allowed_damage <= 0:
		_update_phase_triggers()
		return true
	var original_base_damage := _coerce_combat_int(damage_info.get("base_damage", 1), 1)
	var is_crit := bool(damage_info.get("is_crit", false))
	var crit_bonus := float(damage_info.get("crit_bonus", 1.5))
	if _predict_incoming_damage(original_base_damage, is_crit, crit_bonus, source_is_player) <= max_allowed_damage:
		return false
	var low := 1
	var high := original_base_damage
	var best_base_damage := 0
	while low <= high:
		var mid := (low + high) / 2
		var predicted := _predict_incoming_damage(mid, is_crit, crit_bonus, source_is_player)
		if predicted <= max_allowed_damage:
			best_base_damage = mid
			low = mid + 1
		else:
			high = mid - 1
	if best_base_damage == 0:
		# Even the minimum hit would overshoot the boundary after ring/crit bonuses.
		current_health = phase_floor_health
		health_changed.emit(current_health, current_max_health)
		_update_healthbar(true)
		_update_phase_triggers()
		return true
	damage_info["base_damage"] = best_base_damage
	return false

func _predict_incoming_damage(base_damage: int, is_crit: bool, crit_bonus: float, source_is_player: bool) -> int:
	# Mirror Enemy.take_damage's night reduction and broken-ring amplification
	# before applying Combatant's defense and critical-hit calculation.
	var adjusted_base := base_damage
	var night_multiplier := _get_slime_night_power_multiplier()
	if night_multiplier > 1.01:
		adjusted_base = _clamp_positive_combat_int(float(adjusted_base) / night_multiplier, 1)
	if _fight_ring_broken and source_is_player:
		var post_defense := maxi(1, adjusted_base - current_defense)
		adjusted_base = current_defense + _clamp_positive_combat_int(float(post_defense) * ring_break_incoming_damage_multiplier, 1)
	var mitigated := maxi(1, adjusted_base - current_defense)
	if is_crit:
		mitigated = _scale_combat_int(mitigated, crit_bonus, 1)
	return mitigated

func apply_weather_lightning_hit(
	damage_amount: int,
	strike_source: Node2D,
	knockback_distance: float = 86.0,
	paralysis_duration: float = 0.85,
	pull_to_impact: bool = false
) -> int:
	var phase_floor_health := _get_current_phase_health_floor()
	if phase_floor_health > 0 and current_health <= phase_floor_health:
		_update_phase_triggers()
		return 0
	var bounded_damage := damage_amount
	if phase_floor_health > 0:
		bounded_damage = mini(damage_amount, current_health - phase_floor_health)
	var dealt := super.apply_weather_lightning_hit(bounded_damage, strike_source, knockback_distance, paralysis_duration, pull_to_impact)
	if dealt > 0 and alive:
		_update_phase_triggers()
	return dealt

func _get_current_phase_health_floor() -> int:
	if _phase >= _phase_count:
		return 0
	return _get_phase_threshold(_phase + 1)

func _try_attack() -> void:
	if player == null or (not player_in_attack_zone and global_position.distance_to(player.global_position) > attack_range):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
	_play_boss_primary_sfx()
	_damage_player(get_fight_ring_adjusted_outgoing_base_damage(current_attack, player), false, false)
	_attack_timer.start()

func _on_died(killer: Node) -> void:
	_clear_all_hazards()
	_set_bossbar_visible(false)
	encounter_finished.emit(true, slime_tier)
	super._on_died(killer)

func _setup_hazard_root() -> void:
	_hazard_root = Node2D.new()
	_hazard_root.name = "SlimeSlayerHazards"
	var parent_node := get_parent()
	if parent_node != null:
		parent_node.add_child(_hazard_root)
	else:
		add_child(_hazard_root)

func _setup_timers() -> void:
	_beacon_fail_timer = Timer.new()
	_beacon_fail_timer.one_shot = true
	add_child(_beacon_fail_timer)
	_beacon_fail_timer.timeout.connect(_on_beacon_fail_timeout)

	_phase3_heal_timer = Timer.new()
	_phase3_heal_timer.one_shot = true
	add_child(_phase3_heal_timer)
	_phase3_heal_timer.timeout.connect(_on_phase3_heal_timeout)

func _setup_boss_sfx() -> void:
	_boss_primary_sfx_player = BOSS_SFX.create_player(self, SLIME_PRIMARY_ATTACK_SFX, "SlimeSlayerPrimaryAttackSFX", -5.0)
	_boss_aoe_sfx_player = BOSS_SFX.create_player(self, BOSS_AOE_SFX, "SlimeSlayerAoeSFX", -7.0)

func _play_boss_primary_sfx() -> void:
	BOSS_SFX.play(_boss_primary_sfx_player, 0.94 + float(slime_tier) * 0.025, -5.0)

func _play_boss_aoe_sfx(pitch: float) -> void:
	BOSS_SFX.play(_boss_aoe_sfx_player, pitch, -7.0)

func _setup_boss_ui() -> void:
	_boss_ui_layer = CanvasLayer.new()
	_boss_ui_layer.layer = 31
	add_child(_boss_ui_layer)

	_boss_panel = PanelContainer.new()
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.anchor_top = 0.0
	_boss_panel.anchor_bottom = 0.0
	_boss_panel.offset_left = -280
	_boss_panel.offset_right = 280
	_boss_panel.offset_top = 54
	_boss_panel.offset_bottom = 122
	_boss_ui_layer.add_child(_boss_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.03, 0.08, 0.06, 0.72)
	panel_style.border_color = Color(0.44, 0.84, 0.72, 0.56)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	_boss_panel.add_theme_stylebox_override("panel", panel_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(vbox)

	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_boss_label)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(528, 18)
	_boss_bar.show_percentage = true
	vbox.add_child(_boss_bar)

	_info_label = Label.new()
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info_label.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_info_label)

func _set_bossbar_visible(show_flag: bool) -> void:
	if _boss_ui_layer != null:
		_boss_ui_layer.visible = show_flag

func _on_health_changed_for_bossbar(current_value: int, max_value: int) -> void:
	if _boss_bar == null:
		return
	_boss_bar.max_value = max_value
	_boss_bar.value = current_value

func _update_boss_label() -> void:
	if _boss_label == null:
		return
	var text := "%s T%d  PHASE %d/%d" % [
		"F60 REBIRTH SLAYER" if _is_floor60_rebirth_slayer else "SLIME SLAYER",
		slime_tier,
		_phase,
		_phase_count,
	]
	if _shield_hits_remaining > 0:
		text += "  |  %d HITS LEFT" % _shield_hits_remaining
	elif _resonance_window_time > 0.0:
		text += "  |  EXPOSED %.1fs" % _resonance_window_time
	elif _has_alive_clones():
		text += "  |  KILL THE CLONES"
	_boss_label.text = text

func _resolve_player_reference() -> void:
	if player != null and is_instance_valid(player) and player.has_method("get_team") and player.get_team() == &"player":
		return
	var tree := get_tree()
	if tree == null:
		return
	var by_group := tree.get_first_node_in_group("player")
	var player_node := by_group as Node2D
	if player_node != null:
		player = player_node

func _update_phase_triggers() -> void:
	while _phase < _phase_count and current_health <= _get_phase_threshold(_phase + 1):
		_phase += 1
		_apply_phase_package(_phase, false)
		_awaken_lore_player(_phase)
	_on_health_changed_for_bossbar(current_health, current_max_health)


func _get_phase_threshold(phase_value: int) -> int:
	var ratios := [1.0, 0.75, 0.50, 0.25, 0.12, 0.05, 0.01]
	var index := clampi(phase_value - 1, 0, ratios.size() - 1)
	return int(round(float(current_max_health) * float(ratios[index])))

func _awaken_lore_player(phase_value: int) -> void:
	_resolve_player_reference()
	if player != null and is_instance_valid(player) and player.has_method("activate_lore_awakening"):
		player.call("activate_lore_awakening", "Slime Slayer", phase_value)

func _apply_phase_package(phase_value: int, initial_setup: bool) -> void:
	_clear_phase_lasers()
	_clear_heads()
	_clear_phase_circles()
	_clear_following_orbs()
	_clear_toxic_lake()
	if not initial_setup:
		_info_label.text = "Phase %d has begun." % phase_value
	match phase_value:
		1:
			match slime_tier:
				1:
					pass
				2:
					_start_hit_phase(15)
				3:
					_start_hit_phase(30)
				_:
					_spawn_beacons(3, 5.0)
					_start_hit_phase(30)
		2:
			match slime_tier:
				1:
					_start_hit_phase(7)
				2:
					_start_hit_phase(20)
					_spawn_minibosses(5, false)
				3:
					_spawn_beacons(5, 5.2)
				4:
					_spawn_lasers(1, false, false, 0.72, 140)
				_:
					_spawn_lasers(5, false, false, 0.82, 160)
		3:
			match slime_tier:
				1:
					_start_hit_phase(15)
					_spawn_minibosses(3, false)
				2:
					_start_hit_phase(20)
					_spawn_beacons(5, 4.6)
				3:
					_spawn_clones(3)
				4:
					_start_hit_phase(50)
					_spawn_lasers(3, true, true, 1.05, 220)
					_spawn_heads(3, 74.0)
					_spawn_minibosses(3, false)
					_start_phase3_heal_timer()
				_:
					_start_hit_phase(50)
					_spawn_lasers(8, true, true, 1.15, 260)
					_spawn_heads(5, 84.0)
					_spawn_minibosses(5, true)
					_spawn_toxic_lake()
					_start_phase3_heal_timer()
		_:
			# Rebirth-only phases: overlapping movement checks rather than a raw stat wall.
			_start_hit_phase(65 + ((_phase - 4) * 20))
			_spawn_lasers(mini(10, 5 + _phase), true, true, 1.20 + float(_phase) * 0.08, 280 + (_phase * 35))
			_spawn_phase_circles(2 + _phase)
			_spawn_following_orbs(mini(5, _phase - 1))
			_spawn_heads(mini(7, 2 + _phase), 80.0 + float(_phase * 6))
			_spawn_toxic_lake()
			_spawn_minibosses(mini(7, 2 + _phase), true)
			_start_phase3_heal_timer()

func _start_hit_phase(hit_count: int) -> void:
	_resonance_shield_hits = maxi(0, hit_count)
	_shield_hits_remaining = _resonance_shield_hits
	_resonance_window_time = 0.0
	if _info_label != null and _shield_hits_remaining > 0:
		_info_label.text = "Break the Resonance Guard: %d hits." % _shield_hits_remaining

func _open_resonance_window() -> void:
	_resonance_window_time = _resonance_window_duration
	if _info_label != null:
		_info_label.text = "Resonance broken. Strike now!"

func _update_resonance_cycle(delta: float) -> void:
	if _resonance_window_time <= 0.0:
		return
	_resonance_window_time = maxf(0.0, _resonance_window_time - delta)
	if _resonance_window_time > 0.0 or _resonance_shield_hits <= 0 or not alive:
		return
	# A missed damage window restores a lighter shield instead of stalling forever.
	_shield_hits_remaining = maxi(5, int(ceil(float(_resonance_shield_hits) * 0.6)))
	if _info_label != null:
		_info_label.text = "The Resonance Guard reforms: %d hits." % _shield_hits_remaining

func _spawn_minibosses(count: int, exponential_damage: bool) -> void:
	if _hazard_root == null:
		return
	var radius := 124.0
	for i in range(count):
		var miniboss := MINIBOSS_SCENE.instantiate()
		var miniboss_node := miniboss as Node2D
		if miniboss_node == null:
			continue
		var angle := TAU * float(i) / float(maxi(1, count))
		miniboss_node.global_position = global_position + Vector2.RIGHT.rotated(angle) * radius
		_hazard_root.add_child(miniboss_node)
		if miniboss_node.has_method("configure_for_miniboss"):
			miniboss_node.configure_for_miniboss(slime_tier, i if exponential_damage else 0)
		if miniboss_node.has_signal("slayer_special_defeated"):
			miniboss_node.slayer_special_defeated.connect(_on_special_minion_defeated)
		_minibosses.append(miniboss_node)

func _spawn_clones(count: int) -> void:
	if _hazard_root == null:
		return
	for i in range(count):
		var clone := MINIBOSS_SCENE.instantiate()
		var clone_node := clone as Node2D
		if clone_node == null:
			continue
		var angle := TAU * float(i) / float(maxi(1, count))
		clone_node.global_position = global_position + Vector2.RIGHT.rotated(angle) * 104.0
		_hazard_root.add_child(clone_node)
		if clone_node.has_method("configure_for_clone"):
			clone_node.configure_for_clone(slime_tier, i)
		if clone_node.has_signal("slayer_special_defeated"):
			clone_node.slayer_special_defeated.connect(_on_special_minion_defeated)
		_clones.append(clone_node)
	if _info_label != null:
		_info_label.text = "Three clones appeared."

func _spawn_beacons(count: int, fail_time: float) -> void:
	if _hazard_root == null:
		return
	_clear_beacons()
	var used_positions: Array[Vector2] = []
	for _i in range(count):
		var beacon := BLUE_CORE_SCRIPT.new()
		beacon.configure(beacon_radius)
		beacon.destroyed.connect(_on_beacon_destroyed.bind(beacon))
		_hazard_root.add_child(beacon)
		beacon.global_position = _find_valid_beacon_position(used_positions)
		used_positions.append(beacon.global_position)
		_beacons.append(beacon)
	_beacon_fail_timer.wait_time = fail_time
	_beacon_fail_timer.start()
	if _info_label != null:
		_info_label.text = "Destroy the beacons."

func _find_valid_beacon_position(existing_positions: Array[Vector2]) -> Vector2:
	var room_rect := _get_beacon_spawn_rect()
	if room_rect.size.x <= 0.0 or room_rect.size.y <= 0.0:
		room_rect = Rect2(global_position - Vector2(120.0, 120.0), Vector2(240.0, 240.0))
	for _i in range(30):
		var candidate := Vector2(
			_local_rng.randf_range(room_rect.position.x, room_rect.end.x),
			_local_rng.randf_range(room_rect.position.y, room_rect.end.y)
		)
		if not _is_valid_beacon_position(candidate, existing_positions):
			continue
		return candidate
	return room_rect.get_center()

func _is_valid_beacon_position(candidate: Vector2, existing_positions: Array[Vector2]) -> bool:
	for existing in existing_positions:
		if candidate.distance_to(existing) < BEACON_MIN_SEPARATION:
			return false
	var shape := CircleShape2D.new()
	shape.radius = beacon_radius + 6.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, candidate)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.collision_mask = 1
	var hits := get_world_2d().direct_space_state.intersect_shape(query, 8)
	return hits.is_empty()

func _get_beacon_spawn_rect() -> Rect2:
	var scene := get_tree().current_scene
	if scene == null:
		return Rect2()
	var wall_root := scene.get_node_or_null("ground/cliff/ysort/Dungeon_1_etage_x_wall") as Node2D
	if wall_root == null:
		return Rect2()
	var left_inner := -INF
	var right_inner := INF
	var top_inner := -INF
	var bottom_inner := INF
	for child in wall_root.get_children():
		if child == null or not (child is CollisionShape2D):
			continue
		var shape_node := child as CollisionShape2D
		if shape_node.disabled:
			continue
		var rect_shape := shape_node.shape as RectangleShape2D
		if rect_shape == null:
			continue
		var center := wall_root.to_global(shape_node.position)
		var half_size := rect_shape.size * 0.5
		if rect_shape.size.x >= rect_shape.size.y:
			if center.y < global_position.y:
				top_inner = maxf(top_inner, center.y + half_size.y)
			else:
				bottom_inner = minf(bottom_inner, center.y - half_size.y)
		else:
			if center.x < global_position.x:
				left_inner = maxf(left_inner, center.x + half_size.x)
			else:
				right_inner = minf(right_inner, center.x - half_size.x)
	if not is_finite(left_inner) or not is_finite(right_inner) or not is_finite(top_inner) or not is_finite(bottom_inner):
		return Rect2()
	var margin := beacon_radius + BEACON_ROOM_MARGIN
	var position := Vector2(left_inner + margin, top_inner + margin)
	var size := Vector2((right_inner - left_inner) - (margin * 2.0), (bottom_inner - top_inner) - (margin * 2.0))
	if size.x <= 0.0 or size.y <= 0.0:
		return Rect2()
	return Rect2(position, size)

func _on_beacon_destroyed(_world_position: Vector2, _attacker: Node, destroyed_beacon: Node2D) -> void:
	_beacons.erase(destroyed_beacon)
	if _beacons.is_empty() and _beacon_fail_timer != null:
		_beacon_fail_timer.stop()
		if _info_label != null:
			_info_label.text = "Beacons destroyed."

func _on_beacon_fail_timeout() -> void:
	if not _beacons.is_empty():
		_damage_player(current_max_health + 99999, true, true)

func _spawn_lasers(count: int, one_shot: bool, mixed_speed: bool, base_speed: float, damage_bonus: int) -> void:
	if _hazard_root == null:
		return
	_play_boss_aoe_sfx(1.05 if one_shot else 0.91)
	_lasers.clear()
	for i in range(count):
		var line := Line2D.new()
		line.width = 8.0 if one_shot else 6.0
		line.default_color = Color(0.42, 0.90, 1.0, 0.94) if not one_shot else Color(0.80, 1.0, 1.0, 0.96)
		line.z_index = 180
		line.visible = false
		_hazard_root.add_child(line)
		var sprite := Sprite2D.new()
		sprite.texture = BOSS_LASER_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(1.0, 0.22 if one_shot else 0.18)
		sprite.z_index = 180
		_hazard_root.add_child(sprite)
		var end_sprite := Sprite2D.new()
		end_sprite.texture = BOSS_LASER_END_TEXTURE
		end_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		end_sprite.scale = Vector2.ONE * 0.65
		end_sprite.z_index = 181
		_hazard_root.add_child(end_sprite)
		var direction_speed := base_speed + (0.22 * float(i)) if mixed_speed else base_speed
		_lasers.append({
			"line": line,
			"sprite": sprite,
			"end_sprite": end_sprite,
			"angle": TAU * float(i) / float(maxi(1, count)),
			"speed": direction_speed,
			"damage": damage_bonus,
			"one_shot": one_shot,
			"cooldown": 0.0,
		})

func _update_lasers(delta: float) -> void:
	if _lasers.is_empty():
		return
	if player == null or not is_instance_valid(player):
		return
	var player_local := to_local(player.global_position)
	for i in range(_lasers.size()):
		var laser := _lasers[i]
		var line := laser.get("line", null) as Line2D
		if line == null or not is_instance_valid(line):
			continue
		var angle := float(laser.get("angle", 0.0)) + (float(laser.get("speed", 0.5)) * delta)
		var end_point := Vector2.RIGHT.rotated(angle) * laser_length
		line.points = PackedVector2Array([global_position, global_position + end_point])
		var sprite := laser.get("sprite", null) as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.global_position = global_position + end_point * 0.5
			sprite.rotation = angle
			sprite.scale.x = laser_length / float(BOSS_LASER_TEXTURE.get_width())
		var end_sprite := laser.get("end_sprite", null) as Sprite2D
		if end_sprite != null and is_instance_valid(end_sprite):
			end_sprite.global_position = global_position + end_point
			end_sprite.rotation = angle
		var cooldown := maxf(0.0, float(laser.get("cooldown", 0.0)) - delta)
		var distance := Geometry2D.get_closest_point_to_segment(player_local, Vector2.ZERO, end_point).distance_to(player_local)
		if distance <= 16.0 and cooldown <= 0.0:
			_damage_player(int(laser.get("damage", 100)), bool(laser.get("one_shot", false)), true)
			cooldown = 0.24
		laser["angle"] = angle
		laser["cooldown"] = cooldown
		_lasers[i] = laser

func _spawn_heads(count: int, orbit_radius: float) -> void:
	_heads.clear()
	if _hazard_root == null:
		return
	for i in range(count):
		var node := Node2D.new()
		var poly := Polygon2D.new()
		poly.polygon = _make_circle_polygon(12.0, 20)
		poly.color = Color(0.16, 0.34, 0.14, 0.94)
		node.add_child(poly)
		_hazard_root.add_child(node)
		_heads.append({
			"node": node,
			"angle": TAU * float(i) / float(maxi(1, count)),
			"radius": orbit_radius,
		})

func _update_heads(delta: float) -> void:
	if _heads.is_empty():
		return
	if player == null or not is_instance_valid(player):
		return
	_head_tick_accum += delta
	for i in range(_heads.size()):
		var head := _heads[i]
		var node := head.get("node", null) as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var angle := float(head.get("angle", 0.0)) + delta * (0.9 + float(i) * 0.12)
		head["angle"] = angle
		node.global_position = global_position + Vector2.RIGHT.rotated(angle) * float(head.get("radius", 70.0))
		_heads[i] = head
	if _head_tick_accum >= 0.35:
		_head_tick_accum = 0.0
		for head in _heads:
			var node := head.get("node", null) as Node2D
			if node != null and is_instance_valid(node) and player.global_position.distance_to(node.global_position) <= 30.0:
				_damage_player(24 + (slime_tier * 4), slime_tier >= 6, false)


func _spawn_phase_circles(count: int) -> void:
	if _hazard_root == null:
		return
	_play_boss_aoe_sfx(1.10)
	_clear_phase_circles()
	for index in range(count):
		var ring := Line2D.new()
		ring.closed = true
		ring.width = 4.0
		var is_blue := index % 2 == 0
		ring.default_color = Color(0.20, 0.58, 1.0, 0.88) if is_blue else Color(1.0, 0.18, 0.14, 0.90)
		ring.visible = false
		var radius := 24.0 + float((index % 3) * 8)
		ring.points = _make_circle_polygon(radius, 32)
		var offset := Vector2.RIGHT.rotated(TAU * float(index) / float(maxi(1, count))) * (56.0 + float(index % 2) * 44.0)
		ring.global_position = player.global_position + offset if player != null and is_instance_valid(player) else global_position + offset
		_hazard_root.add_child(ring)
		var sprite := Sprite2D.new()
		sprite.texture = BOSS_CIRCLE_BLUE_TEXTURE if is_blue else BOSS_CIRCLE_RED_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.global_position = ring.global_position
		sprite.scale = Vector2.ONE * ((radius * 2.0) / float(sprite.texture.get_width()))
		sprite.z_index = 179
		_hazard_root.add_child(sprite)
		_phase_circles.append({
			"node": ring,
			"sprite": sprite,
			"radius": radius,
			"delay": 0.72 + float(index) * 0.12,
			"total": 0.72 + float(index) * 0.12,
			"blue": is_blue,
		})


func _update_phase_circles(delta: float) -> void:
	for index in range(_phase_circles.size() - 1, -1, -1):
		var circle := _phase_circles[index]
		var ring := circle.get("node", null) as Line2D
		if ring == null or not is_instance_valid(ring):
			_phase_circles.remove_at(index)
			continue
		var delay := float(circle.get("delay", 0.0)) - delta
		circle["delay"] = delay
		var total := maxf(0.01, float(circle.get("total", 1.0)))
		var pulse := 0.65 + 0.35 * sin((1.0 - delay / total) * TAU * 5.0)
		ring.modulate = Color(1.0, 1.0, 1.0, pulse)
		var sprite := circle.get("sprite", null) as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.modulate = Color(1.0, 1.0, 1.0, pulse)
		if delay <= 0.0:
			if player != null and is_instance_valid(player) and player.global_position.distance_to(ring.global_position) <= float(circle.get("radius", 28.0)):
				_damage_player(170 + (_phase * 35), true, true)
			ring.queue_free()
			if sprite != null and is_instance_valid(sprite):
				sprite.queue_free()
			_phase_circles.remove_at(index)
		else:
			_phase_circles[index] = circle


func _spawn_following_orbs(count: int) -> void:
	if _hazard_root == null:
		return
	for index in range(count):
		var orb := Node2D.new()
		var body := Polygon2D.new()
		body.polygon = _make_circle_polygon(9.0, 14)
		body.color = Color(0.38, 0.68, 1.0, 0.96) if index % 2 == 0 else Color(1.0, 0.22, 0.16, 0.96)
		orb.add_child(body)
		orb.global_position = global_position + Vector2.RIGHT.rotated(TAU * float(index) / float(maxi(1, count))) * 64.0
		_hazard_root.add_child(orb)
		_following_orbs.append({"node": orb, "life": 6.0, "speed": 112.0 + float(index * 14), "hit": false})


func _update_following_orbs(delta: float) -> void:
	for index in range(_following_orbs.size() - 1, -1, -1):
		var orb_data := _following_orbs[index]
		var orb := orb_data.get("node", null) as Node2D
		if orb == null or not is_instance_valid(orb):
			_following_orbs.remove_at(index)
			continue
		orb_data["life"] = float(orb_data.get("life", 0.0)) - delta
		if player != null and is_instance_valid(player):
			var move_direction := orb.global_position.direction_to(player.global_position)
			orb.global_position += move_direction * float(orb_data.get("speed", 110.0)) * delta
			orb.rotation += delta * 6.0
			if orb.global_position.distance_to(player.global_position) <= 16.0:
				_damage_player(190 + (_phase * 40), true, true)
				orb_data["life"] = 0.0
		if float(orb_data.get("life", 0.0)) <= 0.0:
			orb.queue_free()
			_following_orbs.remove_at(index)
		else:
			_following_orbs[index] = orb_data

func _spawn_toxic_lake() -> void:
	if _hazard_root == null:
		return
	_play_boss_aoe_sfx(0.82)
	_clear_toxic_lake()
	_toxic_poly = Polygon2D.new()
	_toxic_poly.polygon = _make_circle_polygon(toxic_lake_radius, 32)
	_toxic_poly.color = Color(0.12, 0.42, 0.18, 0.24)
	_toxic_poly.global_position = global_position
	_hazard_root.add_child(_toxic_poly)

	_toxic_ring = Line2D.new()
	_toxic_ring.width = 6.0
	_toxic_ring.default_color = Color(0.26, 0.76, 0.34, 0.72)
	_toxic_ring.closed = true
	_toxic_ring.antialiased = true
	_toxic_ring.global_position = global_position
	_toxic_ring.points = _make_circle_polygon(toxic_lake_radius, 36)
	_hazard_root.add_child(_toxic_ring)

func _update_toxic_lake(delta: float) -> void:
	if _toxic_poly == null or not is_instance_valid(_toxic_poly):
		return
	if player == null or not is_instance_valid(player):
		return
	_toxic_poly.global_position = global_position
	if _toxic_ring != null and is_instance_valid(_toxic_ring):
		_toxic_ring.global_position = global_position
	if player.global_position.distance_to(global_position) > toxic_lake_radius:
		return
	var now := Time.get_ticks_msec() / 1000.0
	player.set_meta("slime_slayer_heal_block_until", now + 10.0)
	player.set_meta("slime_slayer_weakened_until", now + 10.0)
	_toxic_tick_accum += delta
	if _toxic_tick_accum >= 1.0:
		_toxic_tick_accum = 0.0
		var max_hp := int(player.get("current_max_health"))
		var defense_value := int(player.get("current_defense"))
		var true_damage := int(ceil(float(max_hp) * 0.05)) + defense_value + 2
		_damage_player(true_damage, slime_tier >= 6, false)

func _update_player_contact_damage(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	_player_damage_tick_accum += delta
	if _player_damage_tick_accum < 0.85:
		return
	_player_damage_tick_accum = 0.0
	if global_position.distance_to(player.global_position) <= attack_range + 4.0:
		_damage_player(current_attack, false, false)

func _damage_player(base_damage: int, one_shot: bool, crit: bool) -> void:
	if player == null or not is_instance_valid(player) or not player.has_method("take_damage"):
		return
	var damage_value := maxi(1, base_damage)
	if one_shot or slime_tier >= 6:
		damage_value = int(player.get("current_max_health")) + int(player.get("current_defense")) + 99999
	var payload := {
		"source": self,
		"base_damage": damage_value,
		"crit_bonus": 1.75,
		"is_crit": crit,
		"knockback": 0.0,
		"team_tag": team_tag,
	}
	player.take_damage(payload)

func _has_alive_clones() -> bool:
	var alive_clones: Array[Node2D] = []
	for clone in _clones:
		if clone != null and is_instance_valid(clone) and clone.is_inside_tree():
			alive_clones.append(clone)
	_clones = alive_clones
	return not _clones.is_empty()

func _on_special_minion_defeated(role: String) -> void:
	if role == "clone":
		_has_alive_clones()
		if not _has_alive_clones() and _info_label != null:
			_info_label.text = "Clones destroyed."

func _player_is_weakened() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if not player.has_meta("slime_slayer_weakened_until"):
		return false
	return Time.get_ticks_msec() / 1000.0 < float(player.get_meta("slime_slayer_weakened_until"))

func _clear_beacons() -> void:
	for beacon in _beacons:
		if beacon != null and is_instance_valid(beacon):
			beacon.queue_free()
	_beacons.clear()
	if _beacon_fail_timer != null:
		_beacon_fail_timer.stop()

func _clear_phase_lasers() -> void:
	for laser in _lasers:
		var line := laser.get("line", null) as Line2D
		if line != null and is_instance_valid(line):
			line.queue_free()
		var sprite := laser.get("sprite", null) as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.queue_free()
		var end_sprite := laser.get("end_sprite", null) as Sprite2D
		if end_sprite != null and is_instance_valid(end_sprite):
			end_sprite.queue_free()
	_lasers.clear()

func _clear_heads() -> void:
	for head in _heads:
		var node := head.get("node", null) as Node2D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_heads.clear()


func _clear_phase_circles() -> void:
	for circle in _phase_circles:
		var ring := circle.get("node", null) as Node
		if ring != null and is_instance_valid(ring):
			ring.queue_free()
		var sprite := circle.get("sprite", null) as Sprite2D
		if sprite != null and is_instance_valid(sprite):
			sprite.queue_free()
	_phase_circles.clear()


func _clear_following_orbs() -> void:
	for orb_data in _following_orbs:
		var orb := orb_data.get("node", null) as Node
		if orb != null and is_instance_valid(orb):
			orb.queue_free()
	_following_orbs.clear()

func _clear_toxic_lake() -> void:
	if _toxic_poly != null and is_instance_valid(_toxic_poly):
		_toxic_poly.queue_free()
	_toxic_poly = null
	if _toxic_ring != null and is_instance_valid(_toxic_ring):
		_toxic_ring.queue_free()
	_toxic_ring = null
	_toxic_tick_accum = 0.0

func _clear_all_hazards() -> void:
	_clear_beacons()
	_clear_phase_lasers()
	_clear_heads()
	_clear_phase_circles()
	_clear_following_orbs()
	_clear_toxic_lake()
	for miniboss in _minibosses:
		if miniboss != null and is_instance_valid(miniboss):
			miniboss.queue_free()
	_minibosses.clear()
	for clone in _clones:
		if clone != null and is_instance_valid(clone):
			clone.queue_free()
	_clones.clear()
	if _hazard_root != null and is_instance_valid(_hazard_root):
		_hazard_root.queue_free()

func _start_phase3_heal_timer() -> void:
	if slime_tier < 4 or _phase3_full_heal_used:
		return
	if _phase3_heal_timer != null:
		_phase3_heal_timer.wait_time = 30.0
		_phase3_heal_timer.start()

func _on_phase3_heal_timeout() -> void:
	if not alive or _phase != 3 or _phase3_full_heal_used:
		return
	_phase3_full_heal_used = true
	current_health = current_max_health
	emit_signal("health_changed", current_health, current_max_health)
	_on_health_changed_for_bossbar(current_health, current_max_health)
	if _info_label != null:
		_info_label.text = "The boss fully restored itself."

func _make_circle_polygon(radius: float, point_count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(point_count):
		var angle := TAU * float(i) / float(point_count)
		result.append(Vector2(cos(angle), sin(angle)) * radius)
	return result
