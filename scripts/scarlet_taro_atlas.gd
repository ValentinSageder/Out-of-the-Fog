extends RefCounted

## Shared source regions for the generated 5x4 Scarlet Taro pixel-art atlas.

const TEXTURE: Texture2D = preload("res://art/Taro/generated/scarlet_taro_effects_atlas.png")
const CELL_SIZE := Vector2(128.0, 128.0)

static func texture_at(column: int, row: int) -> AtlasTexture:
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = TEXTURE
	atlas_texture.region = Rect2(Vector2(float(column), float(row)) * CELL_SIZE, CELL_SIZE)
	return atlas_texture

static func configure_pixel_sprite(sprite: Sprite2D, column: int, row: int) -> void:
	sprite.texture = texture_at(column, row)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
