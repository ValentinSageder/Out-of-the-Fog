extends Node2D

const IDLE_SHEET := preload("res://art/spirits/class_spirits.png")
const SALTO_SHEET := preload("res://art/spirits/class_spirits_salto.png")

const SPIRIT_NAMES := {
	"berserk": "Ember Wraith",
	"healer": "Verdant Grace",
	"mage": "Astral Echo",
	"tank": "Aegis Soul",
}

const SPIRIT_ROWS := {
	"berserk": 0,
	"healer": 1,
	"mage": 2,
	"tank": 3,
}

const IDLE_FRAME_COUNT := 4
const SALTO_FRAME_COUNT := 8
const IDLE_FPS := 6.0
const DEFAULT_SALTO_DURATION := 0.34
const SPIRIT_SCALE := 0.21
const SALTO_TRAVEL_DISTANCE := 7.0
const SALTO_JUMP_HEIGHT := 9.0

var spirit_class: String = "berserk"
var _time: float = 0.0
var _frame_index: int = -1
var _anchor := Vector2(25.0, -27.0)
var _sprite: Sprite2D
var _salto_active: bool = false
var _salto_elapsed: float = 0.0
var _salto_duration: float = DEFAULT_SALTO_DURATION
var _salto_direction := Vector2.RIGHT
var _salto_rotation_direction: float = 1.0
var _hud_mode: bool = false


func configure(class_id: String) -> void:
	spirit_class = class_id.to_lower()
	if not SPIRIT_ROWS.has(spirit_class):
		spirit_class = "berserk"
	name = String(SPIRIT_NAMES.get(spirit_class, "Class Spirit"))
	_frame_index = -1
	if _salto_active:
		_apply_salto_frame(clampf(_salto_elapsed / _salto_duration, 0.0, 1.0))
	else:
		_apply_sprite_frame(true)


func set_hud_mode(enabled: bool, anchor: Vector2 = Vector2(28.0, 34.0)) -> void:
	_hud_mode = enabled
	_anchor = anchor
	if is_inside_tree():
		z_index = 2 if _hud_mode else 20
		position = _anchor


func _ready() -> void:
	z_index = 2 if _hud_mode else 20
	position = _anchor
	add_to_group("class_spirit")

	_sprite = Sprite2D.new()
	_sprite.name = "PixelArt"
	_sprite.texture = IDLE_SHEET
	_sprite.hframes = IDLE_FRAME_COUNT
	_sprite.vframes = SPIRIT_ROWS.size()
	_sprite.scale = Vector2.ONE * SPIRIT_SCALE
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_apply_sprite_frame(true)


func _process(delta: float) -> void:
	_time += delta
	if _salto_active:
		_process_salto(delta)
		return

	# Whole-pixel bobbing keeps the companion crisp while the flame frames animate.
	var pixel_drift := Vector2(
		round(sin(_time * 1.35) * 2.0),
		round(sin(_time * 2.05) * 3.0)
	)
	position = _anchor + pixel_drift
	rotation = 0.0
	_apply_sprite_frame()


func play_attack_salto(duration: float = DEFAULT_SALTO_DURATION, direction := Vector2.RIGHT) -> void:
	_salto_active = true
	_salto_elapsed = 0.0
	_salto_duration = maxf(0.18, duration)
	_salto_direction = direction.normalized() if direction.length_squared() > 0.01 else Vector2.RIGHT
	_salto_rotation_direction = -1.0 if _salto_direction.x < -0.1 else 1.0
	_frame_index = -1
	if _sprite == null:
		return
	_sprite.texture = SALTO_SHEET
	_sprite.hframes = SALTO_FRAME_COUNT
	_sprite.vframes = SPIRIT_ROWS.size()
	_sprite.rotation = 0.0
	_apply_salto_frame(0.0)


func get_spirit_name() -> String:
	return String(SPIRIT_NAMES.get(spirit_class, "Class Spirit"))


func _apply_sprite_frame(force_update: bool = false) -> void:
	if _sprite == null:
		return
	var next_frame := int(floor(_time * IDLE_FPS)) % IDLE_FRAME_COUNT
	if not force_update and next_frame == _frame_index:
		return
	_frame_index = next_frame
	_sprite.frame_coords = Vector2i(
		_frame_index,
		int(SPIRIT_ROWS.get(spirit_class, 0))
	)


func _process_salto(delta: float) -> void:
	_salto_elapsed += delta
	var progress := clampf(_salto_elapsed / _salto_duration, 0.0, 1.0)
	var arc := sin(progress * PI)
	var travel := _salto_direction * (arc * SALTO_TRAVEL_DISTANCE)
	var jump := Vector2.UP * (arc * SALTO_JUMP_HEIGHT)
	position = (_anchor + travel + jump).round()
	if _sprite != null:
		_sprite.rotation = progress * TAU * _salto_rotation_direction
		_apply_salto_frame(progress)
	if progress >= 1.0:
		_finish_salto()


func _apply_salto_frame(progress: float) -> void:
	if _sprite == null:
		return
	var next_frame := mini(int(floor(progress * float(SALTO_FRAME_COUNT))), SALTO_FRAME_COUNT - 1)
	if next_frame == _frame_index:
		return
	_frame_index = next_frame
	_sprite.frame_coords = Vector2i(
		_frame_index,
		int(SPIRIT_ROWS.get(spirit_class, 0))
	)


func _finish_salto() -> void:
	_salto_active = false
	_salto_elapsed = 0.0
	_frame_index = -1
	position = _anchor
	if _sprite == null:
		return
	_sprite.rotation = 0.0
	_sprite.texture = IDLE_SHEET
	_sprite.hframes = IDLE_FRAME_COUNT
	_sprite.vframes = SPIRIT_ROWS.size()
	_apply_sprite_frame(true)
