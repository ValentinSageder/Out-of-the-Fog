extends Node2D

## Builds a pixel shoreline and fades animated water lines toward the coast.
const ORIGINAL_WATER: Texture2D = preload("res://art/fishing/Water.png")
const BETTER_WATER: Texture2D = preload("res://art/fishing/Waterbetter.png")
const CAUSTIC_SHEET: Texture2D = preload("res://art/fishing/water_caustics_smooth_sheet.png")
const CAUSTIC_SHADER: Shader = preload("res://shaders/water_caustics_coast.gdshader")
const TILE_SIZE := 16
const COAST_FADE_PIXELS := 96

var _water_layers: Array[TileMapLayer] = []
var _shore_sprite: Sprite2D
var _caustic_sprite: Sprite2D
var _edge_pixel_count := 0

func _init() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func configure(water_layers: Array[TileMapLayer]) -> void:
	_water_layers = water_layers
	if _caustic_sprite == null:
		_caustic_sprite = Sprite2D.new()
		_caustic_sprite.name = "WaterCaustics"
		_caustic_sprite.centered = false
		_caustic_sprite.z_index = -1
		# Smoothly interpolate only the fade mask; the animation sheet stays pixel-sharp.
		_caustic_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var material := ShaderMaterial.new()
		material.shader = CAUSTIC_SHADER
		material.set_shader_parameter("caustic_sheet", CAUSTIC_SHEET)
		_caustic_sprite.material = material
		add_child(_caustic_sprite)
	if _shore_sprite == null:
		_shore_sprite = Sprite2D.new()
		_shore_sprite.name = "PixelShoreline"
		_shore_sprite.centered = false
		_shore_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_shore_sprite)
	rebuild()

func get_edge_pixel_count() -> int:
	return _edge_pixel_count

func rebuild() -> void:
	_edge_pixel_count = 0
	if _water_layers.is_empty() or _shore_sprite == null or _caustic_sprite == null:
		return
	var bounds := Rect2i()
	var has_bounds := false
	for layer in _water_layers:
		if not is_instance_valid(layer) or layer.get_used_cells().is_empty():
			continue
		bounds = bounds.merge(layer.get_used_rect()) if has_bounds else layer.get_used_rect()
		has_bounds = true
	if not has_bounds:
		_shore_sprite.texture = null
		_caustic_sprite.texture = null
		return
	var width := bounds.size.x * TILE_SIZE
	var height := bounds.size.y * TILE_SIZE
	var mask := PackedByteArray()
	mask.resize(width * height)
	mask.fill(0)
	var draw_layers: Array[TileMapLayer] = _water_layers.duplicate()
	draw_layers.sort_custom(func(a: TileMapLayer, b: TileMapLayer) -> bool: return a.get_index() < b.get_index())
	for layer in draw_layers:
		if not is_instance_valid(layer):
			continue
		var sheet := BETTER_WATER.get_image() if layer.name == "water_better" else ORIGINAL_WATER.get_image()
		for cell in layer.get_used_cells():
			if layer.get_cell_source_id(cell) < 0:
				continue
			var atlas := layer.get_cell_atlas_coords(cell)
			if atlas.y < 0 or atlas.y > 3:
				continue
			var image_x := (cell.x - bounds.position.x) * TILE_SIZE
			var image_y := (cell.y - bounds.position.y) * TILE_SIZE
			for py in range(TILE_SIZE):
				for px in range(TILE_SIZE):
					var color := sheet.get_pixel(atlas.x * TILE_SIZE + px, atlas.y * TILE_SIZE + py)
					mask[(image_y + py) * width + image_x + px] = 1 if _is_water_color(color) else 0
	var shore_image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	shore_image.fill(Color.TRANSPARENT)
	var distance := PackedByteArray()
	distance.resize(width * height)
	distance.fill(255)
	var frontier := PackedInt32Array()
	for y in range(height):
		for x in range(width):
			var index := y * width + x
			if mask[index] == 0:
				continue
			if (x > 0 and mask[index - 1] != 0) and (x + 1 < width and mask[index + 1] != 0) and (y > 0 and mask[index - width] != 0) and (y + 1 < height and mask[index + width] != 0):
				continue
			_edge_pixel_count += 1
			distance[index] = 0
			frontier.append(index)
			var foam := (x * 7 + y * 11) % 5 < 3
			shore_image.set_pixel(x, y, Color(0.53, 0.88, 0.95, 0.52) if foam else Color(0.02, 0.13, 0.24, 0.53))
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx: int = x + offset.x
				var ny: int = y + offset.y
				if nx >= 0 and ny >= 0 and nx < width and ny < height and mask[ny * width + nx] != 0 and shore_image.get_pixel(nx, ny).a < 0.01:
					shore_image.set_pixel(nx, ny, Color(0.12, 0.36, 0.55, 0.21))
	# Grow an inward distance field from the real water outline. Caustic lines
	# fade before the coast, while the existing pixel foam remains on top.
	var head := 0
	while head < frontier.size():
		var index := frontier[head]
		head += 1
		var depth := int(distance[index])
		if depth >= COAST_FADE_PIXELS:
			continue
		var x := index % width
		var y := index / width
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var nx: int = x + offset.x
			var ny: int = y + offset.y
			if nx < 0 or ny < 0 or nx >= width or ny >= height:
				continue
			var neighbor := ny * width + nx
			if mask[neighbor] != 0 and distance[neighbor] > depth + 1:
				distance[neighbor] = depth + 1
				frontier.append(neighbor)
	var caustic_mask := Image.create(width, height, false, Image.FORMAT_RGBA8)
	caustic_mask.fill(Color.TRANSPARENT)
	for y in range(height):
		for x in range(width):
			var index := y * width + x
			if mask[index] == 0:
				continue
			var fade := clampf((float(distance[index]) - 1.0) / float(COAST_FADE_PIXELS - 1), 0.0, 1.0)
			fade = fade * fade * (3.0 - 2.0 * fade)
			caustic_mask.set_pixel(x, y, Color(1.0, 1.0, 1.0, fade))
	_shore_sprite.texture = ImageTexture.create_from_image(shore_image)
	_caustic_sprite.texture = ImageTexture.create_from_image(caustic_mask)
	(_caustic_sprite.material as ShaderMaterial).set_shader_parameter("mask_size_px", Vector2(width, height))
	var reference := draw_layers[0]
	var top_left := to_local(reference.to_global(reference.map_to_local(bounds.position)) - Vector2.ONE * (TILE_SIZE * 0.5))
	_shore_sprite.position = top_left
	_caustic_sprite.position = top_left

func _is_water_color(color: Color) -> bool:
	return color.b > 0.35 and color.b > color.g * 1.3 and color.b > color.r * 1.3
