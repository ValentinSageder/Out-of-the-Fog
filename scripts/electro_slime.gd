extends "res://scripts/enemy.gd"

## Dungeon Electro Slime: while its shell is active, player attacks only work
## from the bright green arc.  Filling that arc breaks the shell and starts a
## deliberate, telegraphed dash cycle rather than random movement spikes.

const ELECTRO_SLIME_SPRITE_SHEET: Texture2D = preload("res://art/special slimes/generated/electro_slime_new.png")
const ELECTRO_SLIME_FRAME_SIZE := Vector2(32.0, 32.0)
const ELECTRO_FRONT_START := 0
const ELECTRO_FRONT_FRAME_COUNT := 7
const ELECTRO_SIDE_START := 7
const ELECTRO_SIDE_FRAME_COUNT := 8
const ELECTRO_BACK_START := 15
const ELECTRO_BACK_FRAME_COUNT := 7
const ELECTRO_DEATH_START := 22
const ELECTRO_DEATH_FRAME_COUNT := 6
const ELECTRO_PULSE_RADIUS := 70.0
const ELECTRO_PULSE_WARNING := 0.7
const ELECTRO_PULSE_COOLDOWN := 3.2
const ELECTRO_PULSE_STUN := 0.8

const SHELL_DASH_INTERVAL := 15.0
const SHELL_DASH_DURATION := 0.42
const SHELL_DASH_SPEED_MULTIPLIER := 3.35
const SHELL_DASH_DAMAGE_MULTIPLIER := 1.30

var _shell_broken: bool = false
var _next_shell_dash_at: float = -1.0
var _shell_status_label: Label
var _electro_pulse_cooldown := 1.0
var _electro_pulse_warning := 0.0
var _electro_pulse_flash := 0.0
static var _electro_sprite_frames: SpriteFrames

func _ready() -> void:
	# Set these before the base setup so its ring is already configured when it
	# first appears on screen.
	enforce_safe_sector_hits = true
	show_fight_ring = true
	# One of six clear ring segments is the only vulnerable side.
	safe_sector_ratio = 1.0 / 6.0
	ring_charge_per_player_hit = 0.17
	ring_break_incoming_damage_multiplier = 1.0
	ring_break_outgoing_damage_multiplier = 1.0
	can_dash_toward_player = false
	super._ready()
	base_max_health = 104
	base_attack = 14
	base_defense = 7
	base_speed = 58.0
	xp_reward = 28
	attack_range = 27.0
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	_update_healthbar(false)
	activate_storm_slime()
	_apply_electro_sprite_sheet()
	set_meta("electro_slime", true)
	_setup_shell_status_label()
	_update_shell_status_label()

func _apply_electro_sprite_sheet() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	if _electro_sprite_frames == null:
		_electro_sprite_frames = _build_electro_sprite_frames()
	sprite.sprite_frames = _electro_sprite_frames
	sprite.scale = Vector2(2.0, 2.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.flip_h = false
	sprite.play(&"Idle")
	_align_slime_combat_hitboxes_to_visual_scale(2.0)

static func _build_electro_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	_add_electro_animation(frames, &"Idle", 10.0, true, ELECTRO_FRONT_START, ELECTRO_FRONT_FRAME_COUNT)
	_add_electro_animation(frames, &"walk_front", 10.0, true, ELECTRO_FRONT_START, ELECTRO_FRONT_FRAME_COUNT)
	_add_electro_animation(frames, &"walk_side", 10.0, true, ELECTRO_SIDE_START, ELECTRO_SIDE_FRAME_COUNT)
	_add_electro_animation(frames, &"walk_back", 10.0, true, ELECTRO_BACK_START, ELECTRO_BACK_FRAME_COUNT)
	# This sheet has no separate attack poses; keep combat on the front-facing run.
	_add_electro_animation(frames, &"attack", 12.0, false, ELECTRO_FRONT_START, ELECTRO_FRONT_FRAME_COUNT)
	# The six final frames are one continuous death effect, including its last spark.
	_add_electro_animation(frames, &"death", 10.0, false, ELECTRO_DEATH_START, ELECTRO_DEATH_FRAME_COUNT)
	return frames

static func _add_electro_animation(frames: SpriteFrames, animation_name: StringName, speed: float, loop: bool, first_frame: int, frame_count: int) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, loop)
	for frame_offset in range(frame_count):
		var atlas_frame := AtlasTexture.new()
		atlas_frame.atlas = ELECTRO_SLIME_SPRITE_SHEET
		atlas_frame.region = Rect2(
			Vector2(float(first_frame + frame_offset), 0.0) * ELECTRO_SLIME_FRAME_SIZE,
			ELECTRO_SLIME_FRAME_SIZE
		)
		atlas_frame.filter_clip = true
		frames.add_frame(animation_name, atlas_frame)

func _play_idle_animation() -> void:
	super._play_idle_animation()
	var sprite := _get_anim_sprite()
	if sprite != null:
		sprite.flip_h = false

func _play_walk_animation(direction: Vector2) -> void:
	super._play_walk_animation(direction)
	if absf(direction.x) <= absf(direction.y):
		var sprite := _get_anim_sprite()
		if sprite != null:
			sprite.flip_h = false

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not alive:
		return
	_update_electro_pulse(delta)
	if not _shell_broken:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now >= _next_shell_dash_at:
		_start_shell_dash(now)
	_update_shell_status_label()

func _update_electro_pulse(delta: float) -> void:
	_electro_pulse_cooldown = maxf(0.0, _electro_pulse_cooldown - delta)
	_electro_pulse_flash = maxf(0.0, _electro_pulse_flash - delta)
	var target := _get_electro_pulse_target()
	if target == null or global_position.distance_squared_to(target.global_position) > ELECTRO_PULSE_RADIUS * ELECTRO_PULSE_RADIUS:
		if _electro_pulse_warning > 0.0:
			_electro_pulse_warning = 0.0
			queue_redraw()
		return
	if _electro_pulse_warning > 0.0:
		_electro_pulse_warning -= delta
		if _electro_pulse_warning <= 0.0:
			_deal_electro_pulse(target)
			_electro_pulse_cooldown = ELECTRO_PULSE_COOLDOWN
			_electro_pulse_flash = 0.18
		queue_redraw()
	elif _electro_pulse_cooldown <= 0.0:
		_electro_pulse_warning = ELECTRO_PULSE_WARNING
		queue_redraw()
	elif _electro_pulse_flash > 0.0:
		queue_redraw()

func _get_electro_pulse_target() -> Node2D:
	if player != null and is_instance_valid(player) and player.is_inside_tree() and (not player.has_method("is_alive") or player.is_alive()):
		return player
	var candidate := get_tree().get_first_node_in_group("player") as Node2D
	if candidate != null and is_instance_valid(candidate) and (not candidate.has_method("is_alive") or candidate.is_alive()):
		return candidate
	return null

func _deal_electro_pulse(target: Node2D) -> void:
	if target == null or not is_instance_valid(target) or global_position.distance_squared_to(target.global_position) > ELECTRO_PULSE_RADIUS * ELECTRO_PULSE_RADIUS:
		return
	var damage := maxi(1, int(round(float(current_attack) * 0.8)))
	if target.has_method("apply_weather_lightning_hit"):
		target.apply_weather_lightning_hit(damage, self, 24.0, ELECTRO_PULSE_STUN, false)
	elif target.has_method("take_damage"):
		var payload := make_damage_payload(target, 0, 24.0)
		payload["base_damage"] = damage
		payload["damage_type"] = &"electric"
		target.take_damage(payload)
		if target.has_method("apply_combat_stun"):
			target.apply_combat_stun(ELECTRO_PULSE_STUN)

func _draw() -> void:
	super._draw()
	if _electro_pulse_warning > 0.0:
		var progress := 1.0 - _electro_pulse_warning / ELECTRO_PULSE_WARNING
		draw_arc(Vector2.ZERO, ELECTRO_PULSE_RADIUS, 0.0, TAU, 64, Color(1.0, 0.94, 0.20, 0.45 + progress * 0.5), 2.0 + progress * 2.0, true)
	elif _electro_pulse_flash > 0.0:
		draw_arc(Vector2.ZERO, ELECTRO_PULSE_RADIUS, 0.0, TAU, 64, Color(0.5, 0.95, 1.0, _electro_pulse_flash / 0.18), 5.0, true)

func take_damage(damage_info: Dictionary) -> int:
	var source: Node = damage_info.get("source", null)
	var source_is_player: bool = source != null and source.has_method("get_team") and source.get_team() == &"player"
	# The base enemy limits safe hits to one contact. Reset it only once its
	# normal invulnerability window has ended, so every swing still respects the
	# green arc and the shell cannot be deleted by multi-hit attacks.
	if source_is_player and can_take_damage:
		_safe_hit_consumed = false
	var was_shell_broken := _fight_ring_broken
	var dealt := super.take_damage(damage_info)
	if not was_shell_broken and _fight_ring_broken:
		_break_shell()
	return dealt

func _break_shell() -> void:
	if _shell_broken:
		return
	_shell_broken = true
	show_fight_ring = false
	queue_redraw()
	_next_shell_dash_at = (Time.get_ticks_msec() / 1000.0) + SHELL_DASH_INTERVAL
	_update_shell_status_label()

func _start_shell_dash(now: float) -> void:
	var target := player
	if target == null or not is_instance_valid(target):
		for candidate in get_tree().get_nodes_in_group("player"):
			target = candidate as Node2D
			if target != null and is_instance_valid(target):
				break
	if target == null or not is_instance_valid(target):
		_next_shell_dash_at = now + 1.0
		return
	var direction := target.global_position - global_position
	if direction.length_squared() <= 0.001:
		direction = Vector2.DOWN
	_dash_direction = direction.normalized()
	_dash_time_left = SHELL_DASH_DURATION
	_dash_cooldown_left = 0.0
	dash_speed_multiplier = SHELL_DASH_SPEED_MULTIPLIER
	_next_shell_dash_at = now + SHELL_DASH_INTERVAL

func _try_attack_target(target: Node2D) -> void:
	var was_dashing := _shell_broken and _dash_time_left > 0.0
	if was_dashing and target != null and target.has_method("take_damage") and _attack_timer != null and _attack_timer.is_stopped():
		var payload := make_damage_payload(target, 0, 28.0)
		payload["base_damage"] = maxi(1, int(round(float(payload.get("base_damage", 1)) * SHELL_DASH_DAMAGE_MULTIPLIER)))
		target.take_damage(payload)
		_attack_timer.start()
		return
	super._try_attack_target(target)

func _setup_shell_status_label() -> void:
	_shell_status_label = Label.new()
	_shell_status_label.z_index = 300
	_shell_status_label.position = Vector2(-52.0, -(ring_radius + 31.0))
	_shell_status_label.size = Vector2(104.0, 26.0)
	_shell_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shell_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_shell_status_label.add_theme_font_size_override("font_size", 10)
	_shell_status_label.add_theme_constant_override("outline_size", 3)
	_shell_status_label.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.08, 1.0))
	add_child(_shell_status_label)

func _update_shell_status_label() -> void:
	if _shell_status_label == null:
		return
	if not alive:
		_shell_status_label.visible = false
		return
	_shell_status_label.visible = true
	if not _shell_broken:
		_shell_status_label.text = "SHELL: HIT GREEN"
		_shell_status_label.modulate = Color(0.48, 1.0, 0.56, 1.0)
		return
	var remaining := maxi(0, int(ceili(_next_shell_dash_at - (Time.get_ticks_msec() / 1000.0))))
	_shell_status_label.text = "DASH IN %ds" % remaining
	_shell_status_label.modulate = Color(0.42, 0.82, 1.0, 1.0)
