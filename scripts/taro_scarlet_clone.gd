extends Node2D

## Non-damageable illusion used by Scarlet Taro's first phase.
## Lightning reveals every illusion as a black silhouette for a moment.

var _player: Node2D
var _boss: Node2D
var _orbit_angle := 0.0
var _attack_cooldown := 0.0
var _black_flash := 0.0
var _sprite: AnimatedSprite2D
var _scarlet_sprite: Sprite2D
const SCARLET_ATLAS := preload("res://scripts/scarlet_taro_atlas.gd")

func configure(player: Node2D, boss: Node2D, frames: SpriteFrames, start_angle: float) -> void:
	_player = player
	_boss = boss
	_orbit_angle = start_angle
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	_sprite.animation = &"front_idle"
	_sprite.position = Vector2(0.0, -9.0)
	_sprite.visible = false
	add_child(_sprite)
	_scarlet_sprite = Sprite2D.new()
	SCARLET_ATLAS.configure_pixel_sprite(_scarlet_sprite, 0, 0)
	_scarlet_sprite.position = Vector2(0.0, -9.0)
	_scarlet_sprite.scale = Vector2(0.52, 0.52)
	_scarlet_sprite.modulate.a = 0.90
	add_child(_scarlet_sprite)
	if is_inside_tree():
		_sprite.play()

func _ready() -> void:
	name = "ScarletTaroIllusion"
	add_to_group("scarlet_taro_illusions")
	z_index = 7
	if _sprite != null:
		_sprite.play()

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _boss == null or not is_instance_valid(_boss):
		queue_free()
		return
	_orbit_angle += delta * 0.72
	var desired := _player.global_position + Vector2.RIGHT.rotated(_orbit_angle) * 70.0
	global_position = global_position.move_toward(desired, delta * 116.0)
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if global_position.distance_to(_player.global_position) <= 31.0 and _attack_cooldown <= 0.0:
		_attack_cooldown = 1.15
		if _player.has_method("take_damage"):
			_player.call("take_damage", {"source": _boss, "base_damage": 12, "crit_bonus": 0.0, "team_tag": &"enemy"})
		if _sprite != null and _sprite.sprite_frames.has_animation(&"front_attack"):
			_sprite.play(&"front_attack")
	if _sprite != null:
		_black_flash = maxf(0.0, _black_flash - delta)
	if _scarlet_sprite != null:
		_scarlet_sprite.texture = SCARLET_ATLAS.texture_at(3, 3) if _black_flash > 0.0 else SCARLET_ATLAS.texture_at(0, 0)
		_scarlet_sprite.position.y = -9.0 + sin(_orbit_angle * 4.0) * 1.0

func reveal_by_lightning() -> void:
	_black_flash = 0.42
