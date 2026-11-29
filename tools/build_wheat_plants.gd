extends SceneTree

const SOURCE := "res://art/tilesets/wheat_plants_spritecook_source.png"
const PALETTE := [Color("30301d"), Color("4d6530"), Color("789442"), Color("b9c866"), Color("91612d"), Color("c99643"), Color("e3bc60"), Color("f7df96")]

func _init() -> void:
	var raw := Image.load_from_file(SOURCE)
	assert(raw.get_size() == Vector2i(87, 82))
	var regions := [Rect2i(13, 18, 20, 17), Rect2i(49, 6, 27, 30), Rect2i(3, 43, 34, 31), Rect2i(47, 39, 33, 35)]
	var sizes := [Vector2i(7, 5), Vector2i(11, 9), Vector2i(13, 12), Vector2i(13, 14)]
	var sheet := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	for stage in range(4):
		var plant := raw.get_region(regions[stage])
		for y in range(plant.get_height()):
			for x in range(plant.get_width()):
				var c := plant.get_pixel(x, y)
				var green := c.g > 0.28 and c.g > c.r * 1.12 and c.g > c.b * 1.65
				var gold := c.r > 0.63 and c.g > 0.42 and c.r > c.b * 1.45
				var brown := c.r > 0.40 and c.r > c.g * 1.24 and c.g > 0.20 and c.r > c.b * 2.0
				var outline := c.r < 0.23 and c.g < 0.28 and c.b < 0.16
				if c.a < 0.9 or not (green or gold or brown or outline):
					plant.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					var nearest: Color = PALETTE[0]
					var distance := INF
					for p: Color in PALETTE:
						var d := Vector3(c.r-p.r, c.g-p.g, c.b-p.b).length_squared()
						if d < distance:
							distance = d
							nearest = p
					plant.set_pixel(x, y, nearest)
		var used := plant.get_used_rect()
		plant = plant.get_region(used)
		plant.resize(sizes[stage].x, sizes[stage].y, Image.INTERPOLATE_NEAREST)
		sheet.blit_rect(plant, Rect2i(Vector2i.ZERO, plant.get_size()), Vector2i(stage * 16 + (16 - plant.get_width()) / 2, 15 - plant.get_height()))
	# Keep the cleaned AI proposal; final sprites are pixel-retouched below.
	sheet.save_png("res://art/tilesets/wheat_plants_cleaned_reference.png")
	sheet.fill(Color(0, 0, 0, 0))
	for stage in range(4):
		_refine_plant(sheet, stage)
	assert(sheet.save_png("res://art/tilesets/wheat_plants_16.png") == OK)
	var preview := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	preview.fill(Color("253c33"))
	preview.blend_rect(sheet, Rect2i(0, 0, 64, 16), Vector2i.ZERO)
	preview.resize(768, 192, Image.INTERPOLATE_NEAREST)
	assert(preview.save_png("res://art/tilesets/wheat_plants_preview.png") == OK)
	var original := Image.load_from_file("res://art/tilesets/wheat_tile.png")
	_compose_atlas(original, sheet)
	print("WHEAT_PLANTS_READY: four 16x16 cells, eight colors, binary alpha")
	quit()

## Pixel retouch from SpriteCook's three-stalk silhouette. Explicit kernels
## and connected stems avoid losing detail when reducing the AI proposal.
func _refine_plant(sheet: Image, stage: int) -> void:
	var offset := stage * 16
	var stalks := [Vector2i(3, 4), Vector2i(8, 1), Vector2i(12, 5)]
	for index in range(3):
		var stalk: Vector2i = stalks[index]
		var x := offset + stalk.x
		var top := stalk.y
		if stage == 0:
			top = 11 if index != 1 else 9
		elif stage == 1:
			top = 7 if index != 1 else 5
		elif stage == 2:
			top += 2
		for y in range(top, 15):
			sheet.set_pixel(x, y, PALETTE[5] if stage == 3 else PALETTE[1])
		if stage < 2:
			sheet.set_pixel(x, top, PALETTE[3])
			sheet.set_pixel(x, top + 1, PALETTE[2])
			var leaf_y := mini(13, top + 3)
			sheet.set_pixel(x - 1, leaf_y - 1, PALETTE[2])
			sheet.set_pixel(x - 1, leaf_y, PALETTE[1])
			sheet.set_pixel(x + 1, leaf_y + 1, PALETTE[2])
		else:
			var light: Color = PALETTE[7] if stage == 3 else PALETTE[3]
			var mid: Color = PALETTE[6] if stage == 3 else PALETTE[2]
			sheet.set_pixel(x, top, light)
			for row in range(1, 5):
				var side := -1 if row % 2 == 1 else 1
				sheet.set_pixel(x, top + row, light if row % 2 else mid)
				sheet.set_pixel(x + side, top + row, mid)
			sheet.set_pixel(x - 1, 12, PALETTE[1])
			sheet.set_pixel(x + 1, 11, PALETTE[2] if stage == 2 else PALETTE[5])
		sheet.set_pixel(x, 15, PALETTE[0])

func _is_soil(c: Color) -> bool:
	return c.a > 0.9 and c.r > 0.13 and c.r > c.g * 1.12 and c.r > c.b * 1.3

func _compose_atlas(original: Image, plants: Image) -> void:
	var atlas := original.duplicate() as Image
	var base := original.get_region(Rect2i(0, 0, 80, 112))
	for stage in range(1, 5):
		atlas.blit_rect(base, Rect2i(0, 0, 80, 112), Vector2i(stage * 80, 0))
		for tile_y in range(7):
			for tile_x in range(5):
				for stem_x in [3, 8, 12]:
					var root_y := -1
					for y in range(15, 4, -1):
						if _is_soil(base.get_pixel(tile_x * 16 + stem_x, tile_y * 16 + y)):
							root_y = y
							break
					if root_y < 0:
						continue
					var stalk := plants.get_region(Rect2i((stage - 1) * 16 + stem_x - 1, 0, 3, 16))
					var used := stalk.get_used_rect()
					var height := mini(used.size.y, root_y + 1)
					var top := root_y - height + 1
					for y in range(height):
						# Short banks shorten the lower stem, never the ear.
						var source_y := used.position.y + y
						if y == height - 1:
							source_y = 15
						for x in range(3):
							var c := stalk.get_pixel(x, source_y)
							if c.a > 0.9:
								atlas.set_pixel(stage * 80 + tile_x * 16 + stem_x - 1 + x, tile_y * 16 + top + y, c)
	assert(atlas.get_region(Rect2i(0, 0, 80, 112)).get_data() == base.get_data())
	assert(atlas.get_region(Rect2i(400, 0, 112, 512)).get_data() == original.get_region(Rect2i(400, 0, 112, 512)).get_data())
	assert(atlas.get_region(Rect2i(0, 112, 512, 400)).get_data() == original.get_region(Rect2i(0, 112, 512, 400)).get_data())
	assert(atlas.save_png("res://art/tilesets/wheat_tile_spritecook.png") == OK)
	var preview := Image.create(400, 112, false, Image.FORMAT_RGBA8)
	preview.fill(Color("253c33"))
	preview.blend_rect(atlas, Rect2i(0, 0, 400, 112), Vector2i.ZERO)
	preview.resize(1200, 336, Image.INTERPOLATE_NEAREST)
	assert(preview.save_png("res://art/tilesets/wheat_spritecook_preview.png") == OK)
