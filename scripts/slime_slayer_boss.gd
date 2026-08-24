extends "res://scripts/enemy.gd"

const BLUE_CORE_SCRIPT := preload("res://scripts/rimuru_blue_core.gd")
const MINIBOSS_SCENE := preload("res://scenes/Enemies/slime_slayer_miniboss.tscn")

signal encounter_finished(victory: bool, tier: int)

@export var beacon_radius: float = 28.0
@export var laser_length: float = 220.0
@export var toxic_lake_radius: float = 118.0

const BEACON_ROOM_MARGIN := 54.0
const BEACON_MIN_SEPARATION := 84.0

var slime_tier: int = 1
var _phase: int = 1
var _phase2_triggered: bool = false
var _phase3_triggered: bool = false
var _shield_hits_remaining: int = 0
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

func _apply_tier_setup() -> void:
	var hp_value := 100000 * int(pow(2.0, float(slime_tier - 1)))
	base_max_health = hp_value
	base_attack = 54 + (slime_tier * 12)
	base_defense = 12 + (slime_tier * 4)
	base_speed = 78.0 + float(slime_tier * 3)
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
	_update_toxic_lake(delta)
	_update_player_contact_damage(delta)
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
			_info_label.text = "Shield broken."
		return 1
	if source_is_player and _has_alive_clones():
		return 0
	var adjusted_info := damage_info.duplicate(true)
	if source_is_player and _player_is_weakened():
		adjusted_info["base_damage"] = _scale_combat_int(_coerce_combat_int(adjusted_info.get("base_damage", 1), 1), 0.55, 1)
	if source_is_player:
		var damage_blocked := _cap_player_damage_to_single_phase(adjusted_info)
		if damage_blocked:
			return 0
	var dealt := super.take_damage(adjusted_info)
	if dealt > 0:
		_update_phase_triggers()
	return dealt

func _cap_player_damage_to_single_phase(damage_info: Dictionary) -> bool:
	var phase_floor_health := _get_current_phase_health_floor()
	if phase_floor_health <= 0:
		return false
	var max_allowed_damage := current_health - phase_floor_health
	if max_allowed_damage <= 0:
		return true
	var original_base_damage := _coerce_combat_int(damage_info.get("base_damage", 1), 1)
	var is_crit := bool(damage_info.get("is_crit", false))
	var crit_bonus := float(damage_info.get("crit_bonus", 1.5))
	if _predict_incoming_damage(original_base_damage, is_crit, crit_bonus) <= max_allowed_damage:
		return false
	var low := 1
	var high := original_base_damage
	var best_base_damage := 1
	while low <= high:
		var mid := (low + high) / 2
		var predicted := _predict_incoming_damage(mid, is_crit, crit_bonus)
		if predicted <= max_allowed_damage:
			best_base_damage = mid
			low = mid + 1
		else:
			high = mid - 1
	damage_info["base_damage"] = best_base_damage
	return false

func _predict_incoming_damage(base_damage: int, is_crit: bool, crit_bonus: float) -> int:
	var mitigated := maxi(1, base_damage - current_defense)
	if is_crit:
		mitigated = _scale_combat_int(mitigated, crit_bonus, 1)
	return mitigated

func _get_current_phase_health_floor() -> int:
	match _phase:
		1:
			return int(current_max_health * 0.75)
		2:
			return int(current_max_health * 0.50)
		_:
			return 0

func _try_attack() -> void:
	if player == null or (not player_in_attack_zone and global_position.distance_to(player.global_position) > attack_range):
		return
	if _attack_timer == null or not _attack_timer.is_stopped():
		return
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
	var text := "SLIME SLAYER T%d  PHASE %d/3" % [slime_tier, _phase]
	if _shield_hits_remaining > 0:
		text += "  |  %d HITS LEFT" % _shield_hits_remaining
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
	if by_group != null and by_group is Node2D:
		player = by_group as Node2D

func _update_phase_triggers() -> void:
	if not _phase2_triggered and current_health <= int(current_max_health * 0.75):
		_phase2_triggered = true
		_phase = 2
		_apply_phase_package(2, false)
		_awaken_lore_player(2)
	if not _phase3_triggered and current_health <= int(current_max_health * 0.50):
		_phase3_triggered = true
		_phase = 3
		_apply_phase_package(3, false)
		_awaken_lore_player(3)
	_on_health_changed_for_bossbar(current_health, current_max_health)

func _awaken_lore_player(phase_value: int) -> void:
	_resolve_player_reference()
	if player != null and is_instance_valid(player) and player.has_method("activate_lore_awakening"):
		player.call("activate_lore_awakening", "Slime Slayer", phase_value)

func _apply_phase_package(phase_value: int, initial_setup: bool) -> void:
	_clear_phase_lasers()
	_clear_heads()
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

func _start_hit_phase(hit_count: int) -> void:
	_shield_hits_remaining = maxi(0, hit_count)
	if _info_label != null and _shield_hits_remaining > 0:
		_info_label.text = "Break the shield: %d hits." % _shield_hits_remaining

func _spawn_minibosses(count: int, exponential_damage: bool) -> void:
	if _hazard_root == null:
		return
	var radius := 124.0
	for i in range(count):
		var miniboss := MINIBOSS_SCENE.instantiate()
		if miniboss == null or not (miniboss is Node2D):
			continue
		var angle := TAU * float(i) / float(maxi(1, count))
		(miniboss as Node2D).global_position = global_position + Vector2.RIGHT.rotated(angle) * radius
		_hazard_root.add_child(miniboss)
		if miniboss.has_method("configure_for_miniboss"):
			miniboss.configure_for_miniboss(slime_tier, i if exponential_damage else 0)
		if miniboss.has_signal("slayer_special_defeated"):
			miniboss.slayer_special_defeated.connect(_on_special_minion_defeated)
		_minibosses.append(miniboss)

func _spawn_clones(count: int) -> void:
	if _hazard_root == null:
		return
	for i in range(count):
		var clone := MINIBOSS_SCENE.instantiate()
		if clone == null or not (clone is Node2D):
			continue
		var angle := TAU * float(i) / float(maxi(1, count))
		(clone as Node2D).global_position = global_position + Vector2.RIGHT.rotated(angle) * 104.0
		_hazard_root.add_child(clone)
		if clone.has_method("configure_for_clone"):
			clone.configure_for_clone(slime_tier, i)
		if clone.has_signal("slayer_special_defeated"):
			clone.slayer_special_defeated.connect(_on_special_minion_defeated)
		_clones.append(clone)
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
	_lasers.clear()
	for i in range(count):
		var line := Line2D.new()
		line.width = 8.0 if one_shot else 6.0
		line.default_color = Color(0.42, 0.90, 1.0, 0.94) if not one_shot else Color(0.80, 1.0, 1.0, 0.96)
		line.z_index = 180
		_hazard_root.add_child(line)
		var direction_speed := base_speed + (0.22 * float(i)) if mixed_speed else base_speed
		_lasers.append({
			"line": line,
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

func _spawn_toxic_lake() -> void:
	if _hazard_root == null:
		return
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
	_lasers.clear()

func _clear_heads() -> void:
	for head in _heads:
		var node := head.get("node", null) as Node2D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_heads.clear()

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
