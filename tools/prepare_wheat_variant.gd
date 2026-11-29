extends SceneTree

## Fit generated crop pixels into the exact original tile masks. Terrain and
## alpha come from the original stage-zero templates, never from generation.
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		quit(1)
		return
	var generated := Image.load_from_file(args[0])
	var original := Image.load_from_file("res://art/tilesets/wheat_tile.png")
	var result := original.duplicate() as Image
	var starts := [0, 196, 393, 588, 784, 980]
	for stage in range(1, 5):
		var upper := generated.get_region(Rect2i(starts[stage], 0, starts[stage + 1] - starts[stage], 120))
		upper.resize(80, 48, Image.INTERPOLATE_NEAREST)
		var lower := generated.get_region(Rect2i(starts[stage], 122, starts[stage + 1] - starts[stage], 150))
		lower.resize(80, 64, Image.INTERPOLATE_NEAREST)
		for y in range(112):
			for x in range(80):
				var base := original.get_pixel(x, y)
				var crop := upper.get_pixel(x, y) if y < 48 else lower.get_pixel(x, y - 48)
				# Restrict vegetation to the cultivated soil or raised earth.
				var earth := base.a > 0.9 and base.r > base.g * 1.12 and base.r > base.b * 1.30
				var grain := crop.a > 0.9 and crop.g > crop.b * 1.35 and crop.r > crop.b * 1.40 and crop.g > 0.30 and crop.r > 0.32 and crop.g > crop.r * 0.62
				var shoot := crop.a > 0.9 and crop.g > crop.r * 1.15 and crop.g > crop.b * 1.45 and crop.g > 0.34
				var output := base
				if earth and (grain or (stage < 4 and shoot)):
					output = crop
					output.a = base.a
				result.set_pixel(stage * 80 + x, y, output)
	# Original artwork remains available; this sibling is ready for the same
	# 16-pixel grid and five 80-pixel growth regions.
	assert(result.get_size() == Vector2i(512, 512))
	for y in range(512):
		for x in range(512):
			if x < 80 or x >= 400 or y >= 112:
				assert(result.get_pixel(x, y) == original.get_pixel(x, y))
			else:
				var base := original.get_pixel(x % 80, y)
				assert(result.get_pixel(x, y).a == base.a)
				if not (base.a > 0.9 and base.r > base.g * 1.12 and base.r > base.b * 1.30):
					assert(result.get_pixel(x, y) == base)
	var target := "res://art/tilesets/wheat_tile_grain_v2.png"
	if result.save_png(target) != OK:
		quit(1)
		return
	print("WHEAT_VARIANT_READY: 512x512, 16x16 grid, original terrain mask")
	quit()
