extends Node2D

## Pixel-art circle/beam animation shared by Rimuru's red hazards and blue core.

const ATLAS: Texture2D = preload("res://art/Rimuru/generated/boss_room_circle_lasers.png")
const CELL_SIZE := Vector2(128.0, 128.0)
const BEAM_FLASH_DURATION := 0.48
const BEAM_FULL_HEIGHT := 176.0
const BEAM_FADE_HEIGHT := 96.0
const BEAM_STRIP_REGION := Rect2(48.0, 16.0, 32.0, 16.0)
const BEAM_STRIP_SCALE := 0.66
const MAX_BEAM_SEGMENTS := 20

var _blue := false
var _sprite: Sprite2D
var _beam_segments: Array[Sprite2D] = []
var _red_beam_strip: AtlasTexture
var _blue_beam_strip: AtlasTexture
var _time_progress := 1.0
var _detonated := false
var _beam_intensity := 0.0

func configure(is_blue: bool) -> void:
	_blue = is_blue
	if is_inside_tree():
		_refresh_frame()

func set_hazard_timing(age: float, telegraph_time: float, lifetime: float) -> void:
	_detonated = age >= telegraph_time
	_time_progress = clampf(1.0 - age / maxf(0.01, lifetime), 0.0, 1.0)
	# The original beam is baked into a 128 px atlas cell and ends at the cell's
	# top edge. Keep the rune in the atlas and render the rising strike separately.
	_beam_intensity = clampf(1.0 - maxf(0.0, age - telegraph_time) / BEAM_FLASH_DURATION, 0.0, 1.0) if _detonated else 0.0
	_refresh_frame()

func set_blue_time_progress(progress: float) -> void:
	_time_progress = clampf(progress, 0.0, 1.0)
	_detonated = _time_progress <= 0.16
	_beam_intensity = clampf(_time_progress / 0.16, 0.0, 1.0) if _detonated else 0.0
	_refresh_frame()

func _ready() -> void:
	z_as_relative = false
	z_index = 430
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.scale = Vector2(0.66, 0.66)
	add_child(_sprite)
	for _index in range(MAX_BEAM_SEGMENTS):
		_beam_segments.append(_make_beam_segment())
	_refresh_frame()

func _make_beam_segment() -> Sprite2D:
	var segment := Sprite2D.new()
	segment.centered = true
	segment.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	segment.scale = Vector2.ONE * BEAM_STRIP_SCALE
	segment.show_behind_parent = true
	segment.z_index = -1
	segment.visible = false
	add_child(segment)
	return segment

func _refresh_frame() -> void:
	if _sprite == null:
		return
	# Frames 2 and 3 contain beams which are cropped by the texture atlas.
	# Frames 0 and 1 are the clean ground runes; the beam is drawn separately.
	var frame := 0 if _time_progress > 0.74 else 1
	var atlas := AtlasTexture.new()
	atlas.atlas = ATLAS
	atlas.region = Rect2(Vector2(float(frame) * CELL_SIZE.x, 128.0 if _blue else 0.0), CELL_SIZE)
	_sprite.texture = atlas
	_sprite.position.y = -4.0
	_sprite.modulate.a = 0.82 + (1.0 - _time_progress) * 0.18
	_update_beam()

func _update_beam() -> void:
	if _beam_segments.is_empty():
		return
	var is_visible := _beam_intensity > 0.01
	if not is_visible:
		for segment in _beam_segments:
			segment.visible = false
		return

	var height := lerpf(BEAM_FADE_HEIGHT, BEAM_FULL_HEIGHT, _beam_intensity)
	var stride := BEAM_STRIP_REGION.size.y * BEAM_STRIP_SCALE - 0.6
	var active_segments := mini(MAX_BEAM_SEGMENTS, ceili(height / stride))
	var strip_texture := _beam_strip_texture()
	for index in range(_beam_segments.size()):
		var segment := _beam_segments[index]
		segment.visible = index < active_segments
		if not segment.visible:
			continue
		segment.texture = strip_texture
		segment.position = Vector2(0.0, -14.0 - float(index) * stride)
		segment.modulate = Color(1.0, 1.0, 1.0, _beam_intensity)

func _beam_strip_texture() -> AtlasTexture:
	var cached := _blue_beam_strip if _blue else _red_beam_strip
	if cached != null:
		return cached
	var strip := AtlasTexture.new()
	strip.atlas = ATLAS
	strip.region = Rect2(
		Vector2(384.0, 128.0 if _blue else 0.0) + BEAM_STRIP_REGION.position,
		BEAM_STRIP_REGION.size
	)
	strip.filter_clip = true
	if _blue:
		_blue_beam_strip = strip
	else:
		_red_beam_strip = strip
	return strip
