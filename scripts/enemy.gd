extends "res://scripts/combatant.gd"

const ANCIENT_MONSTER_RING_DROP_CHANCE := 0.00005

signal storm_slime_third_jump(world_position: Vector2, lightning_radius: float)

const SLIME_NIGHT_LIGHT_RADIUS := 132.0
const SLIME_BODY_GLOW_RADIUS := 52.0
const SLIME_NIGHT_POWER_MULTIPLIER := 2.0
const SLIME_TORCH_SEARCH_RADIUS := 190.0
const SLIME_TORCH_SPEED_MULTIPLIER := 0.78
const SLIME_TORCH_DAMAGE_MULTIPLIER := 0.72
const SLIME_TORCH_QUERY_INTERVAL := 0.12
const WINDY_SLIME_ATTACK_RANGE_MULTIPLIER := 1.15
const STORM_SLIME_SPRITE_SHEET: Texture2D = preload("res://art/special slimes/generated/electro_slime.png")
const STORM_SLIME_FRAME_SIZE := Vector2(32.0, 32.0)
const STORM_SLIME_SPRITE_COLUMNS := 7

@export var attack_range: float = 24.0
@export var detection_layer_mask: int = PHYSICS_LAYERS.PLAYER
@export var stuck_frame_threshold: int = 16
@export_group("Perception")
@export_range(0.5, 8.0, 0.1) var player_memory_duration: float = 2.6
@export_range(0.5, 10.0, 0.1) var player_search_duration: float = 3.8
@export_range(16.0, 120.0, 1.0) var player_search_radius: float = 52.0
@export_group("Dash")
@export var can_dash_toward_player: bool = false
@export var dash_chance_per_second: float = 0.16
@export var dash_speed_multiplier: float = 2.2
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 2.4

@export_group("Fight Ring")
@export var ring_radius: float = 36.0
@export var ring_width: float = 8.0
@export_range(0.1, 0.9, 0.01) var safe_sector_ratio: float = 0.3333 # 1/3 green for slimes
@export var ring_black_color: Color = Color(0, 0, 0, 0.35)
@export var ring_green_color: Color = Color(0.2, 1.0, 0.2, 0.45)
@export var enforce_safe_sector_hits: bool = false
@export var show_fight_ring: bool = true
@export_group("Fight Ring Break")
@export_range(0.02, 0.50, 0.01) var ring_charge_per_player_hit: float = 0.12
@export_range(1.0, 4.0, 0.1) var ring_break_incoming_damage_multiplier: float = 2.0
@export_range(0.1, 1.0, 0.05) var ring_break_outgoing_damage_multiplier: float = 0.5

var player: Node2D = null
var player_in_attack_zone: bool = false

var _attack_timer: Timer
var _death_timer: Timer
var _detection_area: Area2D = null
var _enemy_hitbox: Area2D = null

var _last_position: Vector2
var _stuck_frames: int = 0

var _safe_sector_center: float = 0.0
var _safe_hit_consumed: bool = false
var _fight_ring_charge: float = 0.0
var _fight_ring_broken: bool = false
var _zone_rng := RandomNumberGenerator.new()
var _dash_time_left: float = 0.0
var _dash_cooldown_left: float = 0.0
var _dash_direction: Vector2 = Vector2.ZERO
var _player_strength_scaled: bool = false
var _night_light: PointLight2D
var _night_light_texture: Texture2D
var _body_glow: Sprite2D
var _body_glow_texture: Texture2D
static var _night_light_texture_cache: Dictionary = {}
static var _shared_body_glow_texture: Texture2D
static var _storm_slime_frames_cache: SpriteFrames
var _player_inside_detection: bool = false
var _remembered_player: Node2D
var _player_visible: bool = false
var _last_seen_player_position: Vector2 = Vector2.ZERO
var _last_seen_player_at: float = -INF
var _search_until: float = -INF
var _search_point: Vector2 = Vector2.ZERO
var _search_wait_until: float = -INF
var _awareness_target_valid: bool = false
var _awareness_target_position: Vector2 = Vector2.ZERO
var _awareness_focus_target: Node2D
var _cached_nearest_torch: Node2D
var _torch_query_until: float = -INF
var _storm_slime_empowered: bool = false
var _storm_slime_jump_count: int = 0
var _storm_slime_last_frame: int = -1

func _ready() -> void:
	if not is_in_group("damageable_enemy"):
		add_to_group("damageable_enemy")
	team_tag = &"enemy"
	base_max_health = 48
	base_attack = 10
	base_defense = 5
	base_speed = 52.0
	base_crit_chance = 0.05
	health_growth = 5
	attack_growth = 2
	defense_growth = 2
	speed_growth = 1.5
	crit_growth = 0.005
	xp_reward = 20
	invulnerability_duration = 0.35
	super._ready()
	current_health = current_max_health

	_zone_rng.randomize()
	_roll_safe_sector()
	_fight_ring_charge = clampf(safe_sector_ratio, 0.0, 1.0)

	if has_node("detection_area"):
		_detection_area = $detection_area
	if has_node("enemy_hitbox"):
		_enemy_hitbox = $enemy_hitbox

	_attack_timer = Timer.new()
	_attack_timer.one_shot = true
	_attack_timer.wait_time = 0.9
	add_child(_attack_timer)

	_death_timer = Timer.new()
	_death_timer.one_shot = true
	_death_timer.wait_time = 0.65
	add_child(_death_timer)
	_death_timer.timeout.connect(_on_death_timeout)

	_connect_runtime_signals()
	_validate_collision_setup()
	_last_position = global_position
	apply_player_strength_scaling()
	_setup_night_light()

func _align_slime_combat_hitboxes_to_visual_scale(visual_scale: float) -> void:
	# Craftpix slime bodies sit two pixels below the texture origin. Preserve
	# that visual centre when a special slime scales its sprite up or down.
	var centered_offset := Vector2(0.0, 2.0 * maxf(0.01, visual_scale))
	for shape_path in ["CollisionShape2D", "enemy_hitbox/CollisionShape2D"]:
		var shape_node := get_node_or_null(shape_path) as CollisionShape2D
		if shape_node != null:
			shape_node.position = centered_offset

func _physics_process(delta: float) -> void:
	_update_night_light(delta)
	_update_storm_slime_jumps()
	_dash_time_left = maxf(0.0, _dash_time_left - delta)
	_dash_cooldown_left = maxf(0.0, _dash_cooldown_left - delta)
	if not alive:
		velocity = Vector2.ZERO
		return

	if player != null and (not is_instance_valid(player) or not player.has_method("is_alive") or not player.is_alive()):
		player = null
		_player_inside_detection = false
		player_in_attack_zone = false
		_safe_hit_consumed = false
		_dash_time_left = 0.0
	var now := Time.get_ticks_msec() / 1000.0
	_update_player_awareness(now)
	var torch_target := _get_priority_torch_target()
	var active_target: Node2D = null
	var target_position := Vector2.ZERO
	var target_valid := false
	var target_can_be_attacked := false
	if torch_target != null and is_instance_valid(torch_target):
		active_target = torch_target
		target_position = torch_target.global_position
		target_valid = true
		target_can_be_attacked = true
	elif _awareness_target_valid:
		active_target = _awareness_focus_target
		target_position = _awareness_target_position
		target_valid = true
		target_can_be_attacked = _player_visible and active_target != null
	if not target_valid:
		velocity = Vector2.ZERO
		_play_idle_animation()
		move_and_slide()
		return

	var to_target: Vector2 = target_position - global_position
	var distance: float = to_target.length()
	var direction := _get_world_path_direction(target_position, active_target)
	var movement_speed := current_speed * _get_torch_speed_multiplier()
	var target_is_player := active_target == player

	var effective_attack_range := _get_effective_attack_range()
	# A committed dash must finish even after it reaches melee range. This keeps
	# timed Electro-Slime dashes readable instead of turning into a stationary hit.
	if _dash_time_left > 0.0 or distance > effective_attack_range or not target_can_be_attacked or (target_is_player and not player_in_attack_zone and distance > effective_attack_range):
		if distance <= 9.0:
			velocity = Vector2.ZERO
			_play_idle_animation()
			move_and_slide()
			return
		if _dash_time_left > 0.0 and _dash_direction != Vector2.ZERO:
			velocity = _dash_direction * movement_speed * dash_speed_multiplier
		else:
			velocity = direction * movement_speed
			_try_start_dash(direction, delta)
		_apply_stuck_recovery(direction)
		_play_walk_animation(direction)
	else:
		velocity = Vector2.ZERO
		if active_target != null:
			_try_attack_target(active_target)

	_move_npc_and_slide(active_target)

func _update_player_awareness(now: float) -> void:
	_awareness_target_valid = false
	_awareness_focus_target = null
	_player_visible = false
	if _remembered_player != null and (not is_instance_valid(_remembered_player) or (_remembered_player.has_method("is_alive") and not _remembered_player.is_alive())):
		_remembered_player = null
	if _should_ignore_player_due_to_monster_ring(player):
		_remembered_player = null
		_last_seen_player_at = -INF
		_search_until = -INF
		_search_point = Vector2.ZERO
		return
	if _player_inside_detection and player != null and is_instance_valid(player):
		_remembered_player = player
		var player_hidden := player.has_method("is_hidden_by_bracelet") and bool(player.call("is_hidden_by_bracelet"))
		if not player_hidden and _is_world_segment_clear(global_position, player.global_position, player):
			_player_visible = true
			_last_seen_player_position = player.global_position
			_last_seen_player_at = now
			_search_until = now + player_memory_duration + player_search_duration
			_search_point = _last_seen_player_position
			_search_wait_until = -INF
			_awareness_target_valid = true
			_awareness_target_position = player.global_position
			_awareness_focus_target = player
			return
	if _last_seen_player_at <= -INF:
		return
	if now <= _last_seen_player_at + player_memory_duration:
		_awareness_target_valid = true
		_awareness_target_position = _last_seen_player_position
		return
	if now <= _search_until:
		_update_search_point(now)
		_awareness_target_valid = true
		_awareness_target_position = _search_point
		return
	_last_seen_player_at = -INF
	_search_until = -INF
	_search_point = Vector2.ZERO
	if not _player_inside_detection:
		_remembered_player = null

func _update_search_point(now: float) -> void:
	if _search_point == Vector2.ZERO:
		_search_point = _last_seen_player_position
	if global_position.distance_to(_search_point) > 10.0:
		return
	if _search_wait_until <= -INF:
		_search_wait_until = now + _zone_rng.randf_range(0.35, 0.75)
		return
	if now < _search_wait_until:
		return
	_search_wait_until = -INF
	for _attempt in range(10):
		var angle := _zone_rng.randf_range(0.0, TAU)
		var radius := _zone_rng.randf_range(player_search_radius * 0.35, player_search_radius)
		var candidate := _last_seen_player_position + Vector2.RIGHT.rotated(angle) * radius
		if _is_world_point_open(candidate):
			_search_point = candidate
			return
	_search_point = _last_seen_player_position

func _notice_player_position(source: Node2D) -> void:
	if source == null or not is_instance_valid(source):
		return
	_remembered_player = source
	_last_seen_player_position = source.global_position
	_last_seen_player_at = Time.get_ticks_msec() / 1000.0
	_search_until = _last_seen_player_at + player_memory_duration + player_search_duration
	_search_point = _last_seen_player_position
	_search_wait_until = -INF

func _try_start_dash(direction: Vector2, delta: float) -> void:
	if not can_dash_toward_player:
		return
	if _dash_cooldown_left > 0.0 or _dash_time_left > 0.0:
		return
	if direction == Vector2.ZERO:
		return
	if _zone_rng.randf() > dash_chance_per_second * delta:
		return
	_dash_direction = direction.normalized()
	_dash_time_left = dash_duration
	_dash_cooldown_left = dash_cooldown

func _draw() -> void:
	if not show_fight_ring or _fight_ring_broken:
		return
	_draw_quadrant_fight_ring()

func _draw_quadrant_fight_ring() -> void:
	# Six separated filled segments: a soft graphite fill with a pale steel edge,
	# plus one vivid green active segment. It works for every enemy, not just
	# electro slimes.
	var segment_angle := TAU / 6.0
	var gap := deg_to_rad(5.0)
	var first_start := _safe_sector_center - (segment_angle * 0.5)
	for part in range(6):
		var start_angle := first_start + (segment_angle * float(part)) + (gap * 0.5)
		var end_angle := first_start + (segment_angle * float(part + 1)) - (gap * 0.5)
		var active_segment := part == 0
		_draw_ring_quarter(start_angle, end_angle, active_segment)

func _draw_ring_quarter(start_angle: float, end_angle: float, active_segment: bool) -> void:
	var outer_radius := ring_radius + (ring_width * 0.5)
	var inner_radius := maxf(1.0, ring_radius - (ring_width * 0.5))
	if active_segment:
		# Wide transparent strokes form the compact neon bloom behind the green
		# panel without hiding the sharp pixel-friendly outline.
		draw_arc(Vector2.ZERO, ring_radius, start_angle, end_angle, 28, Color(0.12, 1.0, 0.20, 0.10), ring_width + 14.0, true)
		draw_arc(Vector2.ZERO, ring_radius, start_angle, end_angle, 28, Color(0.18, 1.0, 0.26, 0.20), ring_width + 7.0, true)
	var fill_color := Color(0.14, 1.0, 0.25, 0.96) if active_segment else Color(0.12, 0.14, 0.18, 0.94)
	var outline_color := Color(0.48, 1.0, 0.58, 0.98) if active_segment else Color(0.58, 0.62, 0.72, 0.94)
	var polygon := _make_ring_quarter_polygon(inner_radius, outer_radius, start_angle, end_angle, 12)
	draw_colored_polygon(polygon, fill_color)
	var outline := polygon.duplicate()
	outline.append(polygon[0])
	draw_polyline(outline, outline_color, 1.5, true)

func _make_ring_quarter_polygon(inner_radius: float, outer_radius: float, start_angle: float, end_angle: float, segments: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments + 1):
		var progress := float(index) / float(segments)
		var angle := lerpf(start_angle, end_angle, progress)
		points.append(Vector2(cos(angle), sin(angle)) * outer_radius)
	for index in range(segments, -1, -1):
		var progress := float(index) / float(segments)
		var angle := lerpf(start_angle, end_angle, progress)
		points.append(Vector2(cos(angle), sin(angle)) * inner_radius)
	return points

func _roll_safe_sector() -> void:
	if enforce_safe_sector_hits:
		# Lock the vulnerable side to one of six readable ring segments.
		_safe_sector_center = float(_zone_rng.randi_range(0, 5)) * (TAU / 6.0)
	else:
		var delta_angle: float = deg_to_rad(_zone_rng.randf_range(30.0, 330.0))
		_safe_sector_center = wrapf(_safe_sector_center + delta_angle, 0.0, TAU)
	queue_redraw()

func set_fight_ring_visible(visible_flag: bool) -> void:
	show_fight_ring = visible_flag
	queue_redraw()

func _is_position_in_safe_sector(world_pos: Vector2) -> bool:
	if _fight_ring_broken:
		return true
	var dir: Vector2 = world_pos - global_position
	if dir.length() <= 0.001:
		return false
	var angle: float = wrapf(dir.angle(), -PI, PI)
	var center: float = wrapf(_safe_sector_center, -PI, PI)
	var delta: float = wrapf(angle - center, -PI, PI)
	var half_arc: float = TAU * (safe_sector_ratio if enforce_safe_sector_hits else _fight_ring_charge) * 0.5
	return abs(delta) <= half_arc

func take_damage(damage_info: Dictionary) -> int:
	var source: Node = damage_info.get("source", null)
	var source_is_player: bool = source != null and source.has_method("get_team") and source.get_team() == &"player"
	if source_is_player and source.has_method("provoke_monster_with_ring"):
		source.call("provoke_monster_with_ring", self)
	if enforce_safe_sector_hits and source != null and source.has_method("get_team") and source.get_team() == &"player":
		var source_2d: Node2D = source as Node2D
		if source_2d == null:
			return 0
		if _safe_hit_consumed:
			return 0
		if not _is_position_in_safe_sector(source_2d.global_position):
			return 0
		_safe_hit_consumed = true
	var adjusted_info := damage_info.duplicate(true)
	if _is_any_slime_enemy():
		var night_multiplier := _get_slime_night_power_multiplier()
		if night_multiplier > 1.01:
			var incoming_damage := _coerce_combat_int(adjusted_info.get("base_damage", 1), 1)
			adjusted_info["base_damage"] = _clamp_positive_combat_int(float(incoming_damage) / night_multiplier, 1)
	if _fight_ring_broken and source_is_player:
		var incoming_base_damage := _coerce_combat_int(adjusted_info.get("base_damage", 1), 1)
		var post_defense_damage := maxi(1, incoming_base_damage - current_defense)
		adjusted_info["base_damage"] = current_defense + _clamp_positive_combat_int(
			float(post_defense_damage) * ring_break_incoming_damage_multiplier,
			1
		)
	var dealt: int = super.take_damage(adjusted_info)
	if source_is_player and dealt > 0:
		var source_2d := source as Node2D
		if source_2d != null and is_instance_valid(source_2d):
			_notice_player_position(source_2d)
		_charge_fight_ring()
		if not _fight_ring_broken:
			# Always rotate on successful player hits while the ring is still active.
			_roll_safe_sector()
	return dealt

func _should_ignore_player_due_to_monster_ring(target: Node) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if not target.has_method("is_ancient_monster_ring_active") or not bool(target.call("is_ancient_monster_ring_active")):
		return false
	return not target.has_method("has_monster_ring_provoked") or not bool(target.call("has_monster_ring_provoked", self))

func _charge_fight_ring() -> void:
	if _fight_ring_broken:
		return
	_fight_ring_charge = clampf(_fight_ring_charge + ring_charge_per_player_hit, 0.0, 1.0)
	if _fight_ring_charge >= 0.999:
		_fight_ring_charge = 1.0
		_fight_ring_broken = true
	queue_redraw()

func is_fight_ring_broken() -> bool:
	return _fight_ring_broken

func get_fight_ring_outgoing_damage_multiplier() -> float:
	return ring_break_outgoing_damage_multiplier if _fight_ring_broken else 1.0

func get_fight_ring_adjusted_outgoing_base_damage(base_damage: int, target: Node = null) -> int:
	var safe_base_damage := _coerce_combat_int(base_damage, 1)
	if not _fight_ring_broken:
		return safe_base_damage
	var target_defense := _get_target_current_defense(target)
	var post_defense_damage := maxi(1, safe_base_damage - target_defense)
	return target_defense + _clamp_positive_combat_int(
		float(post_defense_damage) * ring_break_outgoing_damage_multiplier,
		1
	)

func _get_target_current_defense(target: Node) -> int:
	if target == null or not is_instance_valid(target):
		return 0
	for property in target.get_property_list():
		if String(property.get("name", "")) == "current_defense":
			return maxi(0, _coerce_combat_int(target.get("current_defense"), 0))
	return 0

func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 26.0, forced_crit: bool = false) -> Dictionary:
	var payload := super.make_damage_payload(target, bonus_damage, knockback_strength, forced_crit)
	payload["base_damage"] = get_fight_ring_adjusted_outgoing_base_damage(
		_coerce_combat_int(payload.get("base_damage", 1), 1),
		target
	)
	return payload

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

func _setup_night_light() -> void:
	if not _is_any_slime_enemy():
		return
	var night_palette := _get_slime_night_palette()
	var palette_key: StringName = &"magma" if _is_magma_slime() else &"slime"
	_night_light_texture = _night_light_texture_cache.get(palette_key, null) as Texture2D
	if _night_light_texture == null:
		_night_light_texture = _build_radial_light_texture(night_palette.get("texture_color", Color(0.28, 0.56, 1.0, 1.0)))
		_night_light_texture_cache[palette_key] = _night_light_texture
	_body_glow_texture = _shared_body_glow_texture
	if _body_glow_texture == null:
		_body_glow_texture = _build_body_glow_texture()
		_shared_body_glow_texture = _body_glow_texture
	if _night_light_texture == null:
		return
	_night_light = PointLight2D.new()
	_night_light.name = "SlimeNightLight"
	_night_light.texture = _night_light_texture
	_night_light.texture_scale = SLIME_NIGHT_LIGHT_RADIUS / 128.0
	_night_light.color = night_palette.get("light_color", Color(0.20, 0.72, 1.0, 1.0))
	_night_light.energy = 0.0
	_night_light.position = Vector2(0.0, -2.0)
	_night_light.shadow_enabled = false
	_night_light.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(_night_light)
	if _body_glow_texture != null:
		_body_glow = Sprite2D.new()
		_body_glow.name = "SlimeBodyGlow"
		_body_glow.texture = _body_glow_texture
		_body_glow.centered = true
		_body_glow.position = Vector2(0.0, -1.0)
		_body_glow.z_index = -1
		_body_glow.modulate = night_palette.get("body_color", Color(0.30, 0.88, 1.0, 0.0))
		_body_glow.scale = Vector2.ONE * (SLIME_BODY_GLOW_RADIUS / 48.0)
		var glow_material := CanvasItemMaterial.new()
		glow_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_body_glow.material = glow_material
		add_child(_body_glow)

func _build_radial_light_texture(base_color: Color) -> Texture2D:
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	var max_dist := center.x
	for y in range(size):
		for x in range(size):
			var dist := Vector2(float(x), float(y)).distance_to(center) / max_dist
			if dist >= 1.0:
				continue
			var alpha := pow(1.0 - dist, 2.6)
			image.set_pixel(x, y, Color(base_color.r, base_color.g, base_color.b, alpha))
	return ImageTexture.create_from_image(image)

func _build_body_glow_texture() -> Texture2D:
	var size := 96
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(float(size - 1) * 0.5, float(size - 1) * 0.5)
	for y in range(size):
		for x in range(size):
			var px := Vector2(float(x), float(y))
			var nx := (px.x - center.x) / 34.0
			var ny := (px.y - center.y) / 25.0
			var body_shape := (nx * nx) + (ny * ny)
			if body_shape > 1.0:
				continue
			var rim := clampf(1.0 - body_shape, 0.0, 1.0)
			var alpha := pow(rim, 1.25) * 0.92
			var color := Color(
				lerpf(0.30, 0.08, 1.0 - rim),
				lerpf(0.98, 0.58, 1.0 - rim),
				1.0,
				alpha
			)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)

func _update_night_light(delta: float) -> void:
	var target_energy := 0.0
	var target_glow_alpha := 0.0
	var target_glow_scale := SLIME_BODY_GLOW_RADIUS / 48.0
	var night_palette := _get_slime_night_palette()
	if alive:
		var night := global.get_active_night_factor()
		var torch_suppression := _get_torch_suppression_factor()
		var time_now := Time.get_ticks_msec() / 1000.0
		var flicker := 0.92 + (0.18 * sin(time_now * 4.8 + (global_position.x * 0.03)))
		target_energy = night * flicker * 2.25 * (1.0 - torch_suppression)
		target_glow_alpha = night * (0.48 + 0.18 * flicker) * (1.0 - torch_suppression)
		target_glow_scale *= 0.94 + (0.10 * flicker)
	if _night_light != null and is_instance_valid(_night_light):
		_night_light.color = night_palette.get("light_color", Color(0.20, 0.72, 1.0, 1.0))
		_night_light.energy = move_toward(_night_light.energy, target_energy, delta * 5.4)
		_night_light.enabled = _night_light.energy > 0.02
	if _body_glow != null and is_instance_valid(_body_glow):
		var body_color: Color = night_palette.get("body_color", Color(0.30, 0.88, 1.0, 0.0))
		_body_glow.modulate.r = body_color.r
		_body_glow.modulate.g = body_color.g
		_body_glow.modulate.b = body_color.b
		_body_glow.modulate.a = move_toward(_body_glow.modulate.a, target_glow_alpha, delta * 4.6)
		_body_glow.scale = _body_glow.scale.lerp(Vector2.ONE * target_glow_scale, clampf(delta * 5.0, 0.0, 1.0))
		_body_glow.visible = _body_glow.modulate.a > 0.02

func get_night_glow_points() -> Array[Dictionary]:
	if not alive or not _is_any_slime_enemy():
		return []
	var torch_suppression := _get_torch_suppression_factor()
	if torch_suppression >= 0.45:
		return []
	return [{
		"world_position": global_position + Vector2(0.0, -2.0),
		"radius_px": lerpf(16.0, 7.0, torch_suppression),
	}]

func _get_slime_night_power_multiplier() -> float:
	if not _is_any_slime_enemy():
		return 1.0
	var night_factor := clampf(global.get_active_night_factor(), 0.0, 1.0)
	var night_multiplier := lerpf(1.0, SLIME_NIGHT_POWER_MULTIPLIER, smoothstep(0.08, 0.92, night_factor))
	return lerpf(night_multiplier, 1.0, _get_torch_suppression_factor())

func _get_slime_night_palette() -> Dictionary:
	if _is_magma_slime():
		return {
			"texture_color": Color(1.0, 0.28, 0.10, 1.0),
			"light_color": Color(1.0, 0.22, 0.10, 1.0),
			"body_color": Color(1.0, 0.34, 0.14, 0.0),
		}
	return {
		"texture_color": Color(0.28, 0.56, 1.0, 1.0),
		"light_color": Color(0.20, 0.72, 1.0, 1.0),
		"body_color": Color(0.30, 0.88, 1.0, 0.0),
	}

func _is_magma_slime() -> bool:
	if has_method("get") and str(get("summon_kind")) == "magma_special":
		return true
	var node_name := name.to_lower()
	if node_name.find("magma") != -1:
		return true
	var script_ref: Script = get_script() as Script
	if script_ref == null:
		return false
	var script_path := String(script_ref.resource_path).to_lower()
	return script_path.find("magma") != -1

func _get_priority_torch_target() -> Node2D:
	if not _is_any_slime_enemy():
		return null
	var effective_attack_range := _get_effective_attack_range()
	var max_distance := maxf(SLIME_TORCH_SEARCH_RADIUS, effective_attack_range * 4.0)
	var nearest_torch := _get_nearest_active_torch(max_distance)
	if nearest_torch == null:
		return null
	var suppression := _get_torch_effect_from(nearest_torch)
	if suppression <= 0.08 and global_position.distance_to(nearest_torch.global_position) > effective_attack_range * 2.4:
		return null
	return nearest_torch

func _get_nearest_active_torch(max_distance: float) -> Node2D:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _torch_query_until:
		if _cached_nearest_torch != null and is_instance_valid(_cached_nearest_torch):
			if _cached_nearest_torch.has_method("is_torch_alive") and not bool(_cached_nearest_torch.call("is_torch_alive")):
				_torch_query_until = -INF
			elif global_position.distance_squared_to(_cached_nearest_torch.global_position) <= max_distance * max_distance:
				return _cached_nearest_torch
			else:
				_torch_query_until = -INF
		else:
			return null
	var nearest: Node2D = null
	var nearest_distance_squared := max_distance * max_distance
	for torch_variant in get_tree().get_nodes_in_group("placed_torch"):
		var torch_node := torch_variant as Node2D
		if torch_node == null or not is_instance_valid(torch_node):
			continue
		if torch_node.has_method("is_torch_alive") and not bool(torch_node.call("is_torch_alive")):
			continue
		var distance_squared := global_position.distance_squared_to(torch_node.global_position)
		if distance_squared < nearest_distance_squared:
			nearest_distance_squared = distance_squared
			nearest = torch_node
	_cached_nearest_torch = nearest
	_torch_query_until = now + SLIME_TORCH_QUERY_INTERVAL
	return nearest

func _get_torch_effect_from(torch_node: Node2D) -> float:
	if torch_node == null or not is_instance_valid(torch_node):
		return 0.0
	if not torch_node.has_method("get_torch_effect_strength_at"):
		return 0.0
	return clampf(float(torch_node.call("get_torch_effect_strength_at", global_position)), 0.0, 1.0)

func _get_torch_suppression_factor() -> float:
	var nearest_torch := _get_nearest_active_torch(SLIME_TORCH_SEARCH_RADIUS)
	return _get_torch_effect_from(nearest_torch)

func _get_torch_speed_multiplier() -> float:
	return lerpf(1.0, SLIME_TORCH_SPEED_MULTIPLIER, _get_torch_suppression_factor())

func _get_torch_damage_multiplier() -> float:
	return lerpf(1.0, SLIME_TORCH_DAMAGE_MULTIPLIER, _get_torch_suppression_factor())

func _get_effective_attack_range() -> float:
	if _is_any_slime_enemy() and String(global.get_current_world_weather_state().get("type", "")) == global.WEATHER_WINDY:
		return attack_range * WINDY_SLIME_ATTACK_RANGE_MULTIPLIER
	return attack_range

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

func _on_detection_area_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if body.has_method("get_team") and body.get_team() == &"player":
		player = body
		_remembered_player = body
		_player_inside_detection = true
	elif body.name.to_lower().find("player") != -1:
		player = body
		_remembered_player = body
		_player_inside_detection = true

func _on_detection_area_body_exited(body: Node2D) -> void:
	if body == player:
		player = null
		_player_inside_detection = false
		player_in_attack_zone = false
		_safe_hit_consumed = false

func _on_enemy_hitbox_body_entered(body: Node2D) -> void:
	if body == null:
		return
	if player != null and body == player:
		player_in_attack_zone = true
	elif body.has_method("get_team") and body.get_team() == &"player":
		player = body
		_remembered_player = body
		_player_inside_detection = true
		player_in_attack_zone = true

func _on_enemy_hitbox_body_exited(body: Node2D) -> void:
	if body == player:
		player_in_attack_zone = false

func perform_base_attack() -> void:
	var torch_target := _get_priority_torch_target()
	if torch_target != null and is_instance_valid(torch_target):
		if global_position.distance_to(torch_target.global_position) <= _get_effective_attack_range():
			_try_attack_target(torch_target)
		return
	if player == null or not is_instance_valid(player):
		return
	if not player_in_attack_zone and global_position.distance_to(player.global_position) > _get_effective_attack_range():
		return
	_try_attack_target(player)

func _try_attack() -> void:
	perform_base_attack()

func _get_anim_sprite() -> AnimatedSprite2D:
	return get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D

func _try_attack_target(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target == player and _should_ignore_player_due_to_monster_ring(target):
		return
	if target.has_method("is_hidden_by_bracelet") and bool(target.call("is_hidden_by_bracelet")):
		return
	if not _attack_timer.is_stopped():
		return

	var sprite := _get_anim_sprite()
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"attack"):
		sprite.play(&"attack")

	if target.has_method("take_torch_damage"):
		var torch_damage := maxi(1, int(round(float(current_attack) * 0.60 * _get_torch_damage_multiplier())))
		target.call("take_torch_damage", torch_damage)
		_attack_timer.start()
		return
	if not target.has_method("take_damage"):
		return

	var payload := make_damage_payload(target, 0, 0.0)
	if _is_any_slime_enemy():
		var night_multiplier := _get_slime_night_power_multiplier()
		if night_multiplier > 1.01:
			payload["base_damage"] = maxi(1, int(round(float(payload.get("base_damage", 1)) * night_multiplier)))
		payload["base_damage"] = maxi(1, int(round(float(payload.get("base_damage", 1)) * _get_torch_damage_multiplier())))
	target.take_damage(payload)
	_attack_timer.start()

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
		velocity = _get_stuck_recovery_velocity(direction, current_speed)
		_stuck_frames = 0

func _play_idle_animation() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(&"Idle"):
		sprite.play(&"Idle")

func _play_walk_animation(direction: Vector2) -> void:
	var sprite := _get_anim_sprite()
	if sprite == null or sprite.sprite_frames == null:
		return
	if abs(direction.x) > abs(direction.y):
		if sprite.sprite_frames.has_animation(&"walk_side"):
			sprite.play(&"walk_side")
		sprite.flip_h = direction.x > 0
	else:
		if direction.y < 0:
			if sprite.sprite_frames.has_animation(&"walk_back"):
				sprite.play(&"walk_back")
		elif sprite.sprite_frames.has_animation(&"walk_front"):
			sprite.play(&"walk_front")

func enemy() -> void:
	pass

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
	multiplier += float(combat_score) * 0.00025
	return clampf(multiplier, 1.0, 4.0)

func apply_player_strength_scaling(force: bool = false) -> void:
	if _player_strength_scaled and not force:
		return
	var multiplier := _get_player_strength_multiplier()
	if multiplier <= 1.001:
		_player_strength_scaled = true
		return
	base_max_health = maxi(1, int(round(float(base_max_health) * lerpf(1.0, multiplier, 0.28))))
	base_attack = maxi(1, int(round(float(base_attack) * lerpf(1.0, multiplier, 0.42))))
	base_defense = maxi(0, int(round(float(base_defense) * lerpf(1.0, multiplier, 0.35))))
	base_speed = maxf(24.0, base_speed * lerpf(1.0, multiplier, 0.18))
	_recalculate_stats(false)
	current_health = current_max_health
	_update_healthbar(false)
	_player_strength_scaled = true

func _is_any_slime_enemy() -> bool:
	var script_path: String = ""
	var script_ref: Script = get_script() as Script
	if script_ref != null:
		script_path = String(script_ref.resource_path).to_lower()
	if script_path.ends_with("/enemy.gd"):
		return true
	return script_path.find("slime") != -1 or name.to_lower().find("slime") != -1

func activate_storm_slime() -> void:
	if _storm_slime_empowered or not _is_any_slime_enemy() or not alive:
		return
	_storm_slime_empowered = true
	_storm_slime_jump_count = 0
	_storm_slime_last_frame = -1
	_apply_storm_slime_sprite_sheet()
	scale *= 1.35
	set_meta("storm_slime_empowered", true)

func _apply_storm_slime_sprite_sheet() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	if _storm_slime_frames_cache == null:
		_storm_slime_frames_cache = _build_storm_slime_sprite_frames()
	sprite.sprite_frames = _storm_slime_frames_cache
	# The supplied sheet uses 32 px cells, while the regular slime art uses
	# 64 px cells. Keep the lightning variant equally readable in combat.
	sprite.scale = Vector2(2.0, 2.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.flip_h = false
	sprite.play(&"Idle")
	_align_slime_combat_hitboxes_to_visual_scale(2.0)

static func _build_storm_slime_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	_add_storm_slime_animation(frames, &"Idle", 0, 0, 4, 7.0, true)
	_add_storm_slime_animation(frames, &"walk_front", 1, 0, 4, 9.0, true)
	_add_storm_slime_animation(frames, &"walk_side", 2, 0, 4, 9.0, true)
	_add_storm_slime_animation(frames, &"walk_back", 3, 0, 4, 9.0, true)
	_add_storm_slime_animation(frames, &"attack", 8, 0, 7, 11.0, false)
	_add_storm_slime_animation(frames, &"death", 11, 0, 7, 10.0, false)
	return frames

static func _add_storm_slime_animation(frames: SpriteFrames, animation_name: StringName, row: int, first_column: int, frame_count: int, speed: float, loop: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, loop)
	for column in range(first_column, first_column + frame_count):
		var atlas_frame := AtlasTexture.new()
		atlas_frame.atlas = STORM_SLIME_SPRITE_SHEET
		atlas_frame.region = Rect2(
			Vector2(float(column % STORM_SLIME_SPRITE_COLUMNS), float(row)) * STORM_SLIME_FRAME_SIZE,
			STORM_SLIME_FRAME_SIZE
		)
		frames.add_frame(animation_name, atlas_frame)

func _update_storm_slime_jumps() -> void:
	if not _storm_slime_empowered or not alive:
		return
	var sprite := _get_anim_sprite()
	if sprite == null or not sprite.is_playing():
		return
	var current_frame := sprite.frame
	if current_frame == 0 and _storm_slime_last_frame > 0:
		_storm_slime_jump_count += 1
		if _storm_slime_jump_count % 3 == 0:
			storm_slime_third_jump.emit(global_position, ring_radius * maxf(absf(scale.x), absf(scale.y)))
	_storm_slime_last_frame = current_frame

func _is_normal_slime_enemy() -> bool:
	var script_ref: Script = get_script() as Script
	if script_ref == null:
		return false
	return String(script_ref.resource_path).to_lower().ends_with("/enemy.gd")

func _try_grant_slime_accessory_drop(killer: Node) -> void:
	if killer == null or not killer.has_method("add_inventory_loot"):
		return
	if not _is_any_slime_enemy():
		return
	var summon_roll := _zone_rng.randf()
	if _is_normal_slime_enemy():
		if summon_roll <= 0.0001:
			killer.call("add_inventory_loot", "slime_summon_ring", 1)
	else:
		if summon_roll <= 0.00001:
			killer.call("add_inventory_loot", "slime_summon_ring", 1)
	var drop_roll := _zone_rng.randf()
	if drop_roll <= 0.035:
		killer.call("add_inventory_loot", "slime_charm", 1)
	elif drop_roll <= 0.060:
		killer.call("add_inventory_loot", "gel_ring", 1)
	elif drop_roll <= 0.075:
		killer.call("add_inventory_loot", "ooze_amulet", 1)

func _try_grant_ancient_monster_ring_drop(killer: Node) -> void:
	if killer == null or not killer.has_method("add_inventory_loot"):
		return
	if killer.has_method("has_ancient_monster_ring") and bool(killer.call("has_ancient_monster_ring")):
		return
	if _zone_rng.randf() <= ANCIENT_MONSTER_RING_DROP_CHANCE:
		killer.call("add_inventory_loot", "ancient_monster_ring", 1)

func _on_died(killer: Node) -> void:
	if team_tag == &"enemy" and killer != null and killer.has_method("get_team") and killer.get_team() == &"player":
		global.tutorial_slime_killed = true
		if _is_normal_slime_enemy() and killer.has_method("register_normal_slime_kill"):
			killer.call("register_normal_slime_kill", 1)
		if bool(get_meta("rift_enemy", false)) and killer.has_method("register_rift_enemy_kill"):
			killer.call("register_rift_enemy_kill", self)
		_try_grant_ancient_monster_ring_drop(killer)
		_try_grant_slime_accessory_drop(killer)
	velocity = Vector2.ZERO
	# No dead enemy needs a physics tick. Besides avoiding needless pathfinding,
	# this prevents iOS from inspecting a body while its death callback removes it.
	set_physics_process(false)
	var sprite := _get_anim_sprite()
	if sprite != null and sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"death"):
		sprite.play(&"death")
		_death_timer.start()
	else:
		queue_free()

func _on_take_damage_cooldown_timeout() -> void:
	# Backward-compatible scene signal; base invulnerability timer is authoritative.
	can_take_damage = true

func _on_death_timeout() -> void:
	queue_free()
