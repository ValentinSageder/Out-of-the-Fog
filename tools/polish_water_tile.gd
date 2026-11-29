extends SceneTree

## Recolor only blue water pixels. Terrain, tile positions and alpha stay exact.
const BASE := Color("17669e")
const DEEP := Color("185789")
const LIGHT := Color("2679ac")
const RIPPLE := Color("79baca")
const EDGE := Color("2c80b1")

func _init() -> void:
	var original := Image.load_from_file("res://art/tilesets/water_tile.png")
	var result := original.duplicate() as Image
	for y in range(128):
		for x in range(288):
			var c := original.get_pixel(x, y)
			if c.a < 0.99 or c.b < 0.75 or c.b <= c.r * 1.7 or c.b <= c.g * 1.4:
				continue
			var frame := x / 96
			var local_x := x % 96
			var color := BASE
			if c.g > 0.20:
				color = EDGE
			else:
				var patch := posmod(int(local_x / 5) * 23 + int(y / 3) * 41 + int(local_x / 13) * 17, 101)
				if patch <= 6:
					color = DEEP
				elif patch >= 95:
					color = LIGHT
				var glint := posmod(int(local_x / 3) * 13 + y * 37 + frame * 23, 113)
				if glint == 0 and y > 3 and y < 43:
					color = RIPPLE
			result.set_pixel(x, y, color)
	for y in range(512):
		for x in range(512):
			var before := original.get_pixel(x, y)
			var after := result.get_pixel(x, y)
			assert(before.a == after.a)
			if x >= 288 or y >= 128 or before.b < 0.75 or before.b <= before.r * 1.7 or before.b <= before.g * 1.4:
				assert(before == after)
	assert(result.save_png("res://art/tilesets/water_tile_polished.png") == OK)
	print("WATER_POLISHED_OK: 512x512, three aligned frames, land and alpha unchanged")
	quit()
