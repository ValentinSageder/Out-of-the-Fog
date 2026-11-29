extends "res://scripts/enemy.gd"

const RICH_SLIME_SPRITE_SHEET: Texture2D = preload("res://art/special slimes/generated/rich_slime.png")
const RICH_SLIME_FRAME_SIZE := Vector2(32.0, 32.0)
const RICH_SLIME_SPRITE_COLUMNS := 7
const BASE_RICH_SLIME_HEALTH := 260
const BASE_RICH_SLIME_ATTACK := 20
const BASE_RICH_SLIME_XP := 75
const BASE_COIN_REWARD := 120
const COINS_PER_DUNGEON_FLOOR := 35
const MAX_COIN_REWARD := 2500

static var _rich_sprite_frames: SpriteFrames

var _coin_reward: int = BASE_COIN_REWARD
var _coin_reward_claimed: bool = false
var _rich_label: Label

func _ready() -> void:
	super._ready()
	base_max_health = BASE_RICH_SLIME_HEALTH
	base_attack = BASE_RICH_SLIME_ATTACK
	xp_reward = BASE_RICH_SLIME_XP
	health_growth = 0
	attack_growth = 0
	can_dash_toward_player = true
	dash_chance_per_second = 0.14
	dash_speed_multiplier = 1.8
	dash_duration = 0.13
	dash_cooldown = 3.0
	ring_radius = 42.0
	ring_width = 9.0
	ring_green_color = Color(1.0, 0.83, 0.18, 0.56)
	ring_black_color = Color(0.22, 0.16, 0.03, 0.46)
	_apply_rich_slime_visuals()
	_coin_reward = _get_rich_coin_reward()
	set_meta("rich_slime", true)
	_recalculate_stats(false)
	apply_player_strength_scaling(true)
	current_health = current_max_health
	_update_healthbar(false)
	_setup_rich_label()

func _apply_rich_slime_visuals() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	if _rich_sprite_frames == null:
		_rich_sprite_frames = _build_rich_sprite_frames()
	sprite.sprite_frames = _rich_sprite_frames
	sprite.scale = Vector2(2.0, 2.0)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate = Color(1.35, 1.12, 0.52, 1.0)
	sprite.play(&"Idle")
	_align_slime_combat_hitboxes_to_visual_scale(2.0)

static func _build_rich_sprite_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	_add_rich_animation(frames, &"Idle", 0, 0, 4, 7.0, true)
	_add_rich_animation(frames, &"walk_front", 1, 0, 4, 9.0, true)
	_add_rich_animation(frames, &"walk_side", 2, 0, 4, 9.0, true)
	_add_rich_animation(frames, &"walk_back", 3, 0, 4, 9.0, true)
	_add_rich_animation(frames, &"attack", 8, 0, 7, 11.0, false)
	_add_rich_animation(frames, &"death", 11, 0, 7, 10.0, false)
	return frames

static func _add_rich_animation(frames: SpriteFrames, animation_name: StringName, row: int, first_column: int, frame_count: int, speed: float, loop: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, loop)
	for column in range(first_column, first_column + frame_count):
		var atlas_frame := AtlasTexture.new()
		atlas_frame.atlas = RICH_SLIME_SPRITE_SHEET
		atlas_frame.region = Rect2(
			Vector2(float(column % RICH_SLIME_SPRITE_COLUMNS), float(row)) * RICH_SLIME_FRAME_SIZE,
			RICH_SLIME_FRAME_SIZE
		)
		frames.add_frame(animation_name, atlas_frame)

func _get_rich_coin_reward() -> int:
	var floor_value := maxi(1, int(global.dungeon1_etage_floor))
	return mini(MAX_COIN_REWARD, BASE_COIN_REWARD + ((floor_value - 1) * COINS_PER_DUNGEON_FLOOR))

func _setup_rich_label() -> void:
	_rich_label = Label.new()
	_rich_label.text = "RICH"
	_rich_label.position = Vector2(-21.0, -40.0)
	_rich_label.add_theme_font_size_override("font_size", 13)
	_rich_label.add_theme_constant_override("outline_size", 3)
	_rich_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.20, 1.0))
	_rich_label.add_theme_color_override("font_outline_color", Color(0.20, 0.12, 0.02, 1.0))
	_rich_label.z_index = 20
	add_child(_rich_label)

func _on_died(killer: Node) -> void:
	super._on_died(killer)
	if _rich_label != null:
		_rich_label.visible = false
	_grant_rich_coin_reward(killer)

func _grant_rich_coin_reward(killer: Node) -> void:
	if _coin_reward_claimed:
		return
	var recipient := killer
	if (recipient == null or not is_instance_valid(recipient) or not recipient.has_method("add_coins")) and killer != null and is_instance_valid(killer) and killer.has_method("get_summon_owner"):
		var owner: Variant = killer.call("get_summon_owner")
		if owner is Node and is_instance_valid(owner) and owner.has_method("add_coins"):
			recipient = owner as Node
	if recipient == null or not is_instance_valid(recipient) or not recipient.has_method("add_coins"):
		return
	_coin_reward_claimed = true
	recipient.call("add_coins", _coin_reward)
	global.queue_tutorial_text("RICH SLIME defeated — +%d coins" % _coin_reward)
