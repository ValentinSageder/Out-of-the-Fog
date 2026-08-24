extends Node2D

const LIGHT_TEXTURE_SIZE := 256
const DUNGEON_TORCH_HEALTH_MULTIPLIER := 6.0
const DUNGEON_TORCH_DAMAGE_IMMUNITY_DURATION := 10.0
const TORCH_TIER_CONFIGS := {
	"small": {
		"animation": &"small_torch",
		"light_radius": 96.0,
		"reveal_radius": 42.0,
		"duration": 30.0,
		"health": 50,
		"damage_reduction": 0.0,
	},
	"medium": {
		"animation": &"medium_torch",
		"light_radius": 132.0,
		"reveal_radius": 68.0,
		"duration": 45.0,
		"health": 80,
		"damage_reduction": 0.18,
	},
	"medium_big": {
		"animation": &"medium_big_torch",
		"light_radius": 170.0,
		"reveal_radius": 96.0,
		"duration": 60.0,
		"health": 110,
		"damage_reduction": 0.33,
	},
	"big": {
		"animation": &"big_torch",
		"light_radius": 214.0,
		"reveal_radius": 128.0,
		"duration": 75.0,
		"health": 140,
		"damage_reduction": 0.48,
	},
	"dungeon": {
		"animation": &"big_torch",
		"light_radius": 428.0,
		"reveal_radius": 256.0,
		"duration": 75.0,
		"health": 140,
		"damage_reduction": 0.48,
	},
}

var torch_tier: String = "small"
var max_health: int = 50
var current_health: int = 50
var burn_duration: float = 30.0
var reveal_radius_px: float = 42.0
var light_radius_px: float = 96.0
var damage_reduction: float = 0.0

var _age: float = 0.0
var _alive: bool = true
var _rng := RandomNumberGenerator.new()
var _sprite: AnimatedSprite2D
var _light: PointLight2D
var _light_texture: Texture2D
var _damage_immune_until: float = -1.0

func _ready() -> void:
	_rng.randomize()
	if not is_in_group("placed_torch"):
		add_to_group("placed_torch")
	_sprite = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	_apply_tier_config(torch_tier)
	_setup_light()
	set_process(true)

func _process(delta: float) -> void:
	if not _alive:
		return
	_age += delta
	if _age >= burn_duration:
		_destroy_torch()
		return
	_update_light(delta)

func configure_torch(tier_id: String) -> void:
	var normalized_tier := tier_id.to_lower()
	if not TORCH_TIER_CONFIGS.has(normalized_tier):
		normalized_tier = "small"
	torch_tier = normalized_tier
	_damage_immune_until = -1.0
	if torch_tier == "dungeon":
		_damage_immune_until = (Time.get_ticks_msec() / 1000.0) + DUNGEON_TORCH_DAMAGE_IMMUNITY_DURATION
	_apply_tier_config(torch_tier)
	if _light == null or not is_instance_valid(_light):
		_setup_light()
	else:
		_light.texture_scale = light_radius_px / 128.0
	_update_light(0.0)

func is_torch_alive() -> bool:
	return _alive

func get_torch_effect_radius() -> float:
	return reveal_radius_px

func get_torch_damage_reduction() -> float:
	return damage_reduction

func get_torch_effect_strength_at(world_position: Vector2) -> float:
	if not _alive:
		return 0.0
	var distance := global_position.distance_to(world_position)
	var outer_radius := reveal_radius_px
	if distance >= outer_radius:
		return 0.0
	var normalized := 1.0 - (distance / maxf(outer_radius, 0.001))
	return clampf(pow(normalized, 0.72), 0.0, 1.0)

func get_night_glow_points() -> Array[Dictionary]:
	if not _alive:
		return []
	return [{
		"world_position": global_position + Vector2(0.0, -16.0),
		"radius_px": reveal_radius_px,
	}]

func take_torch_damage(amount: int = 1) -> int:
	if not _alive:
		return 0
	if _damage_immune_until > 0.0 and (Time.get_ticks_msec() / 1000.0) < _damage_immune_until:
		return 0
	var applied_damage := maxi(1, amount)
	current_health = maxi(0, current_health - applied_damage)
	if current_health <= 0:
		_destroy_torch()
	return applied_damage

func _apply_tier_config(tier_id: String) -> void:
	var config: Dictionary = TORCH_TIER_CONFIGS.get(tier_id, TORCH_TIER_CONFIGS["small"]) as Dictionary
	torch_tier = tier_id
	max_health = int(round(float(config.get("health", 50)) * _get_torch_health_multiplier()))
	current_health = min(maxi(current_health, 1), max_health) if _age > 0.0 else max_health
	burn_duration = float(config.get("duration", 30.0))
	reveal_radius_px = float(config.get("reveal_radius", 42.0))
	light_radius_px = float(config.get("light_radius", 96.0))
	damage_reduction = float(config.get("damage_reduction", 0.0))
	if _sprite != null and is_instance_valid(_sprite):
		var animation_name := StringName(config.get("animation", &"small_torch"))
		if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(animation_name):
			_sprite.play(animation_name)

func _get_torch_health_multiplier() -> float:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return 1.0
	var scene_path := String(scene_root.scene_file_path).to_lower()
	if scene_path.find("dungeon") != -1:
		return DUNGEON_TORCH_HEALTH_MULTIPLIER
	return 1.0

func _setup_light() -> void:
	_light_texture = _build_light_texture()
	if _light_texture == null:
		return
	if _light != null and is_instance_valid(_light):
		_light.queue_free()
	_light = PointLight2D.new()
	_light.name = "TorchLight"
	_light.texture = _light_texture
	_light.texture_scale = light_radius_px / 128.0
	_light.position = Vector2(0.0, -14.0)
	_light.color = Color(1.0, 0.56, 0.18, 1.0)
	_light.energy = 0.0
	_light.blend_mode = Light2D.BLEND_MODE_ADD
	_light.shadow_enabled = false
	add_child(_light)

func _update_light(delta: float) -> void:
	if _light == null or not is_instance_valid(_light):
		return
	var night_factor := clampf(global.get_active_night_factor(), 0.0, 1.0)
	var burn_ratio := 1.0 - clampf(_age / maxf(burn_duration, 0.001), 0.0, 1.0)
	var time_now := Time.get_ticks_msec() / 1000.0
	var flicker := 0.92 + (0.15 * sin((time_now * 7.8) + (_rng.randf() * TAU)))
	var target_energy := (0.62 + (night_factor * 1.55)) * flicker * (0.72 + (burn_ratio * 0.28))
	_light.energy = move_toward(_light.energy, target_energy, maxf(delta, 0.016) * 7.0)
	_light.enabled = _light.energy > 0.02
	_light.color = Color(1.0, 0.56 + (0.08 * burn_ratio), 0.18, 1.0)

func _build_light_texture() -> Texture2D:
	var image := Image.create(LIGHT_TEXTURE_SIZE, LIGHT_TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center := Vector2(float(LIGHT_TEXTURE_SIZE - 1) * 0.5, float(LIGHT_TEXTURE_SIZE - 1) * 0.5)
	var max_distance := center.x
	for y in range(LIGHT_TEXTURE_SIZE):
		for x in range(LIGHT_TEXTURE_SIZE):
			var distance := Vector2(float(x), float(y)).distance_to(center) / max_distance
			if distance >= 1.0:
				continue
			var alpha := pow(1.0 - distance, 2.4)
			image.set_pixel(x, y, Color(1.0, 0.66, 0.22, alpha))
	return ImageTexture.create_from_image(image)

func _destroy_torch() -> void:
	if not _alive:
		return
	_alive = false
	if _light != null and is_instance_valid(_light):
		_light.enabled = false
	queue_free()
