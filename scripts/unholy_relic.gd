extends "res://scripts/combatant.gd"

## The Aseprite file uses one-based frame numbers in its editor:
## body 1-5, death 6-17, summon 18-23 (hold 23), destruction 24-32.
const SHEET: Texture2D = preload("res://art/Bosses/unholy_relic_side.png")
const FRAME_SIZE := Vector2(32.0, 32.0)
const SWORD_FIRST_FRAME := 17
const SWORD_HOLD_FRAME := 22
const SWORD_LAST_FRAME := 31
const SWORD_FRAME_DURATION := 0.06
const SWORD_DESTROY_FRAME_DURATION := 0.085
const SWORD_CAST_INTERVAL := 0.4
const SWORD_BLADE_ROTATION_OFFSET := PI * 0.75
const SLOW_SPIN_START_REVOLUTIONS_PER_SECOND := 0.10
const SWORD_PROJECTILE_SPEED := 185.0
const SWORD_PROJECTILE_LIFETIME := 6.0
const SWORD_PROJECTILE_HIT_RADIUS := 14.0
const HOMING_SWORD_SECONDS := 9.0
const HOMING_SWORD_SPEED := 145.0
const HOMING_SWORD_TURN_RADIANS_PER_SECOND := 1.35
const MAX_FLYING_SWORDS := 40
const BARRAGE_INTERVAL := 0.1
const BARRAGE_BULLETS_PER_EYE := 11
const BARRAGE_SPEED := 185.0
const BARRAGE_LIFETIME := 2.5
const BARRAGE_HIT_RADIUS := 12.0
const MAX_BARRAGE_BULLETS := 2400
const GAP_TURN_SPEED := 0.30
const SAFE_GAP_HALF_ANGLE := 0.26
const MAX_COMBO_HITS := 20
const COMBO_SLOW_START_HIT := 10
const COMBO_SLOW_SECONDS := 4.0
const EYE_OFFSETS: Array[Vector2] = [
	Vector2(-8.0, -6.0), Vector2(8.0, -6.0),
	Vector2(-8.0, 6.0), Vector2(8.0, 6.0),
]

enum Phase { FAST_SPIN, SLOW_SPIN, EXPOSED, DEAD }

@export_group("Unholy Relic Cycle")
@export_range(0.8, 5.0, 0.1) var fast_spin_seconds := 2.2
@export_range(0.8, 5.0, 0.1) var slow_spin_seconds := 2.4
@export_range(9.0, 12.0, 0.1) var exposed_seconds := 9.0
@export_range(0.35, 1.5, 0.05) var sword_hit_interval := 0.48

@onready var _body: AnimatedSprite2D = $AnimatedSprite2D
@onready var _swords_root: Node2D = $Swords

var _phase: Phase = Phase.FAST_SPIN
var _phase_elapsed := 0.0
var _sword_frames: Array[AtlasTexture] = []
var _swords: Array[Sprite2D] = []
var _sword_cast_elapsed := 0.0
var _flying_swords: Array[Dictionary] = []
var _player: Node2D
var _next_player_lookup_at := 0.0
var _next_sword_hit_at := 0.0
var _successful_sword_hits := 0
var _barrage_positions: Array[Vector2] = []
var _barrage_directions: Array[Vector2] = []
var _barrage_ages: Array[float] = []
var _barrage_elapsed := 0.0
var _barrage_emit_elapsed := 0.0
var _gap_base_angle := 0.0
var _gap_aimed := false
var _barrage_visual: MultiMeshInstance2D
var _barrage_mesh: MultiMesh


func _ready() -> void:
	name = "Unholy Relic"
	team_tag = &"enemy"
	base_max_health = 25000
	base_attack = 20
	base_defense = 9
	base_speed = 78.0
	base_crit_chance = 0.0
	health_growth = 0
	attack_growth = 0
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	xp_reward = 750
	invulnerability_duration = 0.18
	knockback_resistance = 1.0
	if not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	add_to_group("miniboss")
	super._ready()
	_body.animation_finished.connect(_on_body_animation_finished)
	current_health = current_max_health
	_update_healthbar(false)
	_build_sword_frames()
	_build_swords()
	_build_barrage_visuals()
	_body.play(&"spin")
	_body.speed_scale = 1.2
	_phase = Phase.FAST_SPIN
	_phase_elapsed = 0.0


func _build_sword_frames() -> void:
	for frame_index in range(SWORD_FIRST_FRAME, SWORD_LAST_FRAME + 1):
		var frame_texture := AtlasTexture.new()
		frame_texture.atlas = SHEET
		frame_texture.region = Rect2(float(frame_index) * FRAME_SIZE.x, 0.0, FRAME_SIZE.x, FRAME_SIZE.y)
		_sword_frames.append(frame_texture)


func _build_swords() -> void:
	for eye_offset in EYE_OFFSETS:
		var sword := Sprite2D.new()
		sword.name = "EyeSword%d" % _swords.size()
		sword.texture = _sword_frames[0]
		sword.position = eye_offset
		sword.rotation = eye_offset.angle() + SWORD_BLADE_ROTATION_OFFSET
		sword.scale = Vector2.ONE * 0.52
		sword.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sword.visible = false
		_swords_root.add_child(sword)
		_swords.append(sword)


func _build_barrage_visuals() -> void:
	var source_image := SHEET.get_image()
	var sword_image := source_image.get_region(Rect2i(
		SWORD_HOLD_FRAME * int(FRAME_SIZE.x), 0, int(FRAME_SIZE.x), int(FRAME_SIZE.y)
	))
	var sword_texture := ImageTexture.create_from_image(sword_image)
	var quad := QuadMesh.new()
	quad.size = Vector2(10.0, 10.0)
	_barrage_mesh = MultiMesh.new()
	_barrage_mesh.transform_format = MultiMesh.TRANSFORM_2D
	_barrage_mesh.mesh = quad
	_barrage_mesh.instance_count = MAX_BARRAGE_BULLETS
	_barrage_mesh.visible_instance_count = 0
	_barrage_visual = MultiMeshInstance2D.new()
	_barrage_visual.name = "SwordBarrage"
	_barrage_visual.multimesh = _barrage_mesh
	_barrage_visual.texture = sword_texture
	_barrage_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_barrage_visual.z_index = 1
	add_child(_barrage_visual)


func _physics_process(delta: float) -> void:
	_phase_elapsed += delta
	_find_player()
	_update_barrage(delta)
	_update_flying_swords(delta)
	if _phase == Phase.DEAD:
		return
	if not alive:
		return
	match _phase:
		Phase.FAST_SPIN:
			_rotate_visuals(TAU * 2.35 * delta)
			_update_sword_summons(delta)
			if _phase_elapsed >= fast_spin_seconds:
				_set_phase(Phase.SLOW_SPIN)
		Phase.SLOW_SPIN:
			var progress := clampf(_phase_elapsed / slow_spin_seconds, 0.0, 1.0)
			_rotate_visuals(TAU * SLOW_SPIN_START_REVOLUTIONS_PER_SECOND * pow(1.0 - progress, 2.0) * delta)
			_update_sword_summons(delta)
			if _phase_elapsed >= slow_spin_seconds:
				_set_phase(Phase.EXPOSED)
		Phase.EXPOSED:
			if _phase_elapsed >= exposed_seconds:
				_set_phase(Phase.FAST_SPIN)
	_update_relic_movement()


func _rotate_visuals(amount: float) -> void:
	_body.rotation += amount
	_swords_root.rotation += amount


func _update_relic_movement() -> void:
	velocity = Vector2.ZERO
	if _phase == Phase.EXPOSED:
		move_and_slide()
		return
	_find_player()
	if _player == null or not is_instance_valid(_player) or (_player.has_method("is_alive") and not bool(_player.call("is_alive"))):
		move_and_slide()
		return
	if global_position.distance_to(_player.global_position) > 64.0:
		var movement_scale := 0.32 if _phase == Phase.SLOW_SPIN else 1.0
		velocity = _get_world_path_direction(_player.global_position, _player) * current_speed * movement_scale
	_move_npc_and_slide(_player)


func _set_phase(next_phase: Phase) -> void:
	_phase = next_phase
	_phase_elapsed = 0.0
	match _phase:
		Phase.FAST_SPIN:
			_destroy_homing_swords()
			_body.play(&"spin")
			_body.speed_scale = 1.2
			_body.modulate = Color.WHITE
			_sword_cast_elapsed = 0.0
			_barrage_elapsed = 0.0
			_barrage_emit_elapsed = 0.0
			_gap_aimed = false
			for sword in _swords:
				sword.visible = false
		Phase.SLOW_SPIN:
			_body.speed_scale = 0.18
		Phase.EXPOSED:
			_body.stop()
			_body.frame = 0
			_body.modulate = Color(1.0, 0.72, 0.56, 1.0)
			for sword in _swords:
				sword.visible = false
			for sword in _swords:
				_launch_flying_sword(sword)
			_start_sword_homing()
			_clear_barrage()


func _update_barrage(delta: float) -> void:
	if _phase != Phase.FAST_SPIN and _phase != Phase.SLOW_SPIN:
		return
	if not alive:
		return
	if not _gap_aimed:
		_find_player()
		if _player != null and is_instance_valid(_player):
			_gap_base_angle = (_player.global_position - global_position).angle()
			_gap_aimed = true
	_barrage_elapsed += delta
	_move_barrage_bullets(delta)
	_barrage_emit_elapsed += delta
	while _barrage_emit_elapsed >= BARRAGE_INTERVAL:
		_barrage_emit_elapsed -= BARRAGE_INTERVAL
		_emit_barrage_wave()
	_refresh_barrage_visual()


func _gap_angle_at_radius(radius: float) -> float:
	return _gap_base_angle + GAP_TURN_SPEED * (_barrage_elapsed - radius / BARRAGE_SPEED)


func _emit_barrage_wave() -> void:
	var safe_angle := _gap_angle_at_radius(10.0)
	for sword in _swords:
		var origin := sword.global_position
		var outward_angle := (origin - global_position).angle()
		for lane in range(BARRAGE_BULLETS_PER_EYE):
			var spread := (float(lane) / float(BARRAGE_BULLETS_PER_EYE - 1) - 0.5) * PI * 0.92
			var angle := outward_angle + spread
			var safe_offset := wrapf(angle - safe_angle, -PI, PI)
			if absf(safe_offset) < SAFE_GAP_HALF_ANGLE:
				angle = safe_angle + signf(safe_offset if not is_zero_approx(safe_offset) else 1.0) * SAFE_GAP_HALF_ANGLE
			if _barrage_positions.size() >= MAX_BARRAGE_BULLETS:
				return
			var direction := Vector2.RIGHT.rotated(angle)
			_barrage_positions.append(origin + direction * 6.0)
			_barrage_directions.append(direction)
			_barrage_ages.append(0.0)


func _move_barrage_bullets(delta: float) -> void:
	for index in range(_barrage_positions.size() - 1, -1, -1):
		var start := _barrage_positions[index]
		var destination := start + _barrage_directions[index] * BARRAGE_SPEED * delta
		var age := _barrage_ages[index] + delta
		if _player != null and is_instance_valid(_player):
			var closest := Geometry2D.get_closest_point_to_segment(_player.global_position, start, destination)
			if closest.distance_to(_player.global_position) <= BARRAGE_HIT_RADIUS:
				if _deal_sword_damage(false):
					_remove_barrage_bullet(index)
					continue
		if age >= BARRAGE_LIFETIME:
			_remove_barrage_bullet(index)
		else:
			_barrage_positions[index] = destination
			_barrage_ages[index] = age


func _remove_barrage_bullet(index: int) -> void:
	var last := _barrage_positions.size() - 1
	if index != last:
		_barrage_positions[index] = _barrage_positions[last]
		_barrage_directions[index] = _barrage_directions[last]
		_barrage_ages[index] = _barrage_ages[last]
	_barrage_positions.pop_back()
	_barrage_directions.pop_back()
	_barrage_ages.pop_back()


func _refresh_barrage_visual() -> void:
	for index in range(_barrage_positions.size()):
		var direction := _barrage_directions[index]
		var local_position := _barrage_visual.to_local(_barrage_positions[index])
		_barrage_mesh.set_instance_transform_2d(index, Transform2D(direction.angle() + SWORD_BLADE_ROTATION_OFFSET, local_position))
	_barrage_mesh.visible_instance_count = _barrage_positions.size()


func _clear_barrage() -> void:
	_barrage_positions.clear()
	_barrage_directions.clear()
	_barrage_ages.clear()
	_barrage_mesh.visible_instance_count = 0


func _update_sword_summons(delta: float) -> void:
	_sword_cast_elapsed += delta
	while _sword_cast_elapsed >= SWORD_CAST_INTERVAL:
		for sword in _swords:
			_launch_flying_sword(sword)
		_sword_cast_elapsed -= SWORD_CAST_INTERVAL
	var frame_index := SWORD_FIRST_FRAME + mini(
		int(_sword_cast_elapsed / SWORD_FRAME_DURATION), SWORD_HOLD_FRAME - SWORD_FIRST_FRAME
	)
	for sword in _swords:
		sword.texture = _sword_frames[frame_index - SWORD_FIRST_FRAME]
		sword.visible = true


func _launch_flying_sword(sword: Sprite2D) -> void:
	if _flying_swords.size() >= MAX_FLYING_SWORDS:
		var oldest: Dictionary = _flying_swords.pop_front()
		var old_node := oldest.get("node") as Sprite2D
		if old_node != null and is_instance_valid(old_node):
			old_node.queue_free()
	var origin := sword.global_position
	var direction := (origin - global_position).normalized()
	var projectile := Sprite2D.new()
	projectile.name = "FlyingSword"
	projectile.texture = _sword_frames[SWORD_HOLD_FRAME - SWORD_FIRST_FRAME]
	projectile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	projectile.scale = Vector2.ONE * 0.88
	projectile.rotation = direction.angle() + SWORD_BLADE_ROTATION_OFFSET
	add_child(projectile)
	projectile.global_position = origin + direction * 6.0
	_flying_swords.append({"node": projectile, "direction": direction, "age": 0.0, "destroy_elapsed": -1.0, "homing": false})


func _start_sword_homing() -> void:
	for index in range(_flying_swords.size()):
		var entry := _flying_swords[index]
		if float(entry.get("destroy_elapsed", -1.0)) >= 0.0:
			continue
		entry["homing"] = true
		entry["age"] = 0.0
		_flying_swords[index] = entry


func _update_flying_swords(delta: float) -> void:
	_find_player()
	for index in range(_flying_swords.size() - 1, -1, -1):
		var entry := _flying_swords[index]
		var projectile := entry.get("node") as Sprite2D
		if projectile == null or not is_instance_valid(projectile):
			_flying_swords.remove_at(index)
			continue
		var destroy_elapsed := float(entry.get("destroy_elapsed", -1.0))
		if destroy_elapsed >= 0.0:
			destroy_elapsed += delta
			var destruction_frame := SWORD_HOLD_FRAME + 1 + int(destroy_elapsed / SWORD_DESTROY_FRAME_DURATION)
			if destruction_frame > SWORD_LAST_FRAME:
				projectile.queue_free()
				_flying_swords.remove_at(index)
				continue
			projectile.texture = _sword_frames[destruction_frame - SWORD_FIRST_FRAME]
			entry["destroy_elapsed"] = destroy_elapsed
			_flying_swords[index] = entry
			continue
		var start := projectile.global_position
		var direction := entry.get("direction", Vector2.RIGHT) as Vector2
		var is_homing := bool(entry.get("homing", false))
		if is_homing and _player != null and is_instance_valid(_player):
			var desired := (_player.global_position - start).angle()
			var angle_change := wrapf(desired - direction.angle(), -PI, PI)
			var max_turn := HOMING_SWORD_TURN_RADIANS_PER_SECOND * delta
			direction = direction.rotated(clampf(angle_change, -max_turn, max_turn))
			entry["direction"] = direction
			projectile.rotation = direction.angle() + SWORD_BLADE_ROTATION_OFFSET
		var speed := HOMING_SWORD_SPEED if is_homing else SWORD_PROJECTILE_SPEED
		var destination := start + direction * speed * delta
		var wall_hit := {}
		var travel_end := destination
		if not is_homing:
			var wall_query := PhysicsRayQueryParameters2D.create(start, destination, 1)
			wall_hit = get_world_2d().direct_space_state.intersect_ray(wall_query)
			travel_end = wall_hit.get("position", destination)
		projectile.global_position = travel_end
		entry["age"] = float(entry.get("age", 0.0)) + delta
		if _player != null and is_instance_valid(_player) and Geometry2D.get_closest_point_to_segment(_player.global_position, start, travel_end).distance_to(_player.global_position) <= SWORD_PROJECTILE_HIT_RADIUS:
			if _deal_sword_damage(true):
				entry["destroy_elapsed"] = 0.0
		if not wall_hit.is_empty() or float(entry["age"]) >= (HOMING_SWORD_SECONDS if is_homing else SWORD_PROJECTILE_LIFETIME):
			entry["destroy_elapsed"] = 0.0
		_flying_swords[index] = entry


func _destroy_flying_swords() -> void:
	for index in range(_flying_swords.size()):
		var entry := _flying_swords[index]
		entry["destroy_elapsed"] = 0.0
		_flying_swords[index] = entry


func _destroy_homing_swords() -> void:
	for index in range(_flying_swords.size()):
		var entry := _flying_swords[index]
		if bool(entry.get("homing", false)):
			entry["destroy_elapsed"] = 0.0
			_flying_swords[index] = entry


func _find_player() -> void:
	if _player != null and is_instance_valid(_player):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_player_lookup_at:
		return
	_next_player_lookup_at = now + 0.4
	_player = get_tree().get_first_node_in_group("player") as Node2D


func _deal_sword_damage(is_large_sword: bool = false) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_sword_hit_at:
		return false
	if _player == null or not is_instance_valid(_player) or not _player.has_method("take_damage"):
		return false
	if _player.has_method("is_alive") and not bool(_player.call("is_alive")):
		return false
	var next_hit := mini(_successful_sword_hits + 1, MAX_COMBO_HITS)
	var player_max_health := maxi(1, int(_player.get("current_max_health")))
	var payload := {
		"source": self,
		"base_damage": get_combo_damage_for_hit(next_hit, is_large_sword, player_max_health),
		"is_crit": false,
		"knockback": 9.0 if is_large_sword else 3.0,
		"team_tag": team_tag,
		"redirect_defense_scale": 0.0,
		"relic_sword_size": "large" if is_large_sword else "small",
	}
	var dealt := int(_player.call("take_damage", payload))
	_next_sword_hit_at = now + (sword_hit_interval if dealt > 0 else 0.12)
	if dealt > 0:
		_successful_sword_hits = next_hit
		if next_hit >= COMBO_SLOW_START_HIT and _player.has_method("apply_unholy_relic_slow"):
			_player.call("apply_unholy_relic_slow", COMBO_SLOW_SECONDS)
	return dealt > 0


func get_combo_damage_for_hit(hit_number: int, is_large_sword: bool = false, player_max_health: int = 100) -> int:
	var capped_hit := clampi(hit_number, 1, MAX_COMBO_HITS)
	var health_ratio := 0.005 * float(capped_hit)
	if is_large_sword:
		health_ratio = 0.10 + 0.10 * float(capped_hit - 1) / float(MAX_COMBO_HITS - 1)
	return maxi(1, int(round(float(maxi(1, player_max_health)) * health_ratio)))


func get_successful_sword_hits() -> int:
	return _successful_sword_hits


func is_exposed() -> bool:
	return _phase == Phase.EXPOSED and alive


func take_damage(damage_info: Dictionary) -> int:
	if not is_exposed():
		return 0
	return super.take_damage(damage_info)


func _on_died(killer: Node) -> void:
	if bool(get_meta("rift_enemy", false)) and killer != null and is_instance_valid(killer) and killer.has_method("register_rift_enemy_kill"):
		killer.call("register_rift_enemy_kill", self)
	_phase = Phase.DEAD
	_phase_elapsed = 0.0
	_destroy_flying_swords()
	_clear_barrage()
	for sword in _swords:
		sword.visible = false
	_body.stop()
	_body.rotation = 0.0
	_body.modulate = Color.WHITE
	_body.speed_scale = 1.0
	_body.play(&"death")
	var healthbar := get_node_or_null("healthbar") as CanvasItem
	if healthbar != null:
		healthbar.hide()
	var boss_name := get_node_or_null("BossName") as CanvasItem
	if boss_name != null:
		boss_name.hide()
	collision_layer = 0
	collision_mask = 0
	var hitbox := get_node_or_null("enemy_hitbox") as Area2D
	if hitbox != null:
		hitbox.monitoring = false
		hitbox.monitorable = false


func _on_body_animation_finished() -> void:
	if _phase == Phase.DEAD and _body.animation == &"death":
		queue_free()
