extends SceneTree

const SCENES := [
	"res://scenes/World/ground.tscn",
	"res://scenes/World/cliff.tscn",
	"res://scenes/World/ysort.tscn",
]

const TARGET_TEXTURE_MARKERS_BROWN := [
	"/plains.png",
]

const TARGET_TEXTURE_MARKERS_DUNGEON := [
	"/walls_floor.png",
]

const ALPHA_THRESHOLD := 0.33
const MAX_RECTS_PER_TILE := 8

func _init() -> void:
	var total_tiles_changed := 0
	for scene_path in SCENES:
		var packed_scene := load(scene_path) as PackedScene
		if packed_scene == null:
			push_warning("Could not load scene: %s" % scene_path)
			continue
		var root := packed_scene.instantiate() as TileMapLayer
		if root == null:
			push_warning("Root is not TileMapLayer: %s" % scene_path)
			continue
		var tile_set := root.tile_set
		if tile_set == null:
			push_warning("No TileSet in scene: %s" % scene_path)
			continue

		var scene_changed := 0
		for i in range(tile_set.get_source_count()):
			var source_id := tile_set.get_source_id(i)
			var source := tile_set.get_source(source_id)
			if source == null or not (source is TileSetAtlasSource):
				continue
			var atlas := source as TileSetAtlasSource
			if atlas.texture == null:
				continue
			var tex_path := String(atlas.texture.resource_path).to_lower()
			var mode := _detect_mode(tex_path)
			if mode == "":
				continue
			var image := atlas.texture.get_image()
			if image == null:
				continue
			scene_changed += _apply_mode_to_atlas(atlas, image, mode)

		if scene_changed > 0:
			var repacked := PackedScene.new()
			var pack_err := repacked.pack(root)
			if pack_err != OK:
				push_warning("Pack failed for %s (err %d)" % [scene_path, pack_err])
				continue
			var save_err := ResourceSaver.save(repacked, scene_path)
			if save_err != OK:
				push_warning("Save failed for %s (err %d)" % [scene_path, save_err])
				continue
		total_tiles_changed += scene_changed
		print("Updated ", scene_changed, " tiles in ", scene_path)

	print("Total updated tiles: ", total_tiles_changed)
	quit(0)

func _detect_mode(texture_path: String) -> String:
	for marker in TARGET_TEXTURE_MARKERS_BROWN:
		if texture_path.find(marker) != -1:
			return "brown"
	for marker in TARGET_TEXTURE_MARKERS_DUNGEON:
		if texture_path.find(marker) != -1:
			return "dungeon"
	return ""

func _apply_mode_to_atlas(atlas: TileSetAtlasSource, image: Image, mode: String) -> int:
	var changed := 0
	var tile_size := atlas.texture_region_size
	if tile_size.x <= 0 or tile_size.y <= 0:
		return 0
	var margin := atlas.margins
	var sep := atlas.separation
	var columns := int(image.get_width() / tile_size.x)
	var rows := int(image.get_height() / tile_size.y)
	for y in range(rows):
		for x in range(columns):
			var coords := Vector2i(x, y)
			if not atlas.has_tile(coords):
				continue
			var td := atlas.get_tile_data(coords, 0)
			if td == null:
				continue
			if mode == "brown":
				# Paths/ground must stay walkable: no collision on plains tiles.
				td.set_collision_polygons_count(0, 0)
				changed += 1
				continue
			var tile_origin := margin + Vector2i(
				x * (tile_size.x + sep.x),
				y * (tile_size.y + sep.y)
			)
			var mask := _build_mask(image, tile_origin, tile_size, mode)
			var rects := _mask_to_rects(mask, tile_size)
			if rects.size() > MAX_RECTS_PER_TILE:
				rects.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return (a.size.x * a.size.y) > (b.size.x * b.size.y))
				rects = rects.slice(0, MAX_RECTS_PER_TILE)
			td.set_collision_polygons_count(0, rects.size())
			for idx in range(rects.size()):
				td.set_collision_polygon_points(0, idx, _rect_to_polygon(rects[idx], tile_size))
				td.set_collision_polygon_one_way(0, idx, false)
			changed += 1
	return changed

func _build_mask(image: Image, tile_origin: Vector2i, tile_size: Vector2i, mode: String) -> Array:
	var mask: Array = []
	for py in range(tile_size.y):
		var row: Array = []
		for px in range(tile_size.x):
			var p := tile_origin + Vector2i(px, py)
			if p.x < 0 or p.y < 0 or p.x >= image.get_width() or p.y >= image.get_height():
				row.append(false)
				continue
			var c := image.get_pixel(p.x, p.y)
			if mode == "brown":
				row.append(_is_brown_blocker(c))
			else:
				row.append(_is_dungeon_blocker(c, py, tile_size.y))
		mask.append(row)
	return mask

func _is_brown_blocker(c: Color) -> bool:
	if c.a < ALPHA_THRESHOLD:
		return false
	# Brown earth/cliff parts should block movement.
	return c.r > 0.22 and c.g > 0.12 and c.b < c.g and c.r > (c.g * 1.05)

func _is_dungeon_blocker(c: Color, local_y: int, tile_h: int) -> bool:
	if c.a < ALPHA_THRESHOLD:
		return false
	var lum: float = (0.2126 * c.r) + (0.7152 * c.g) + (0.0722 * c.b)
	var is_dark_brick: bool = lum < 0.42
	var is_top_edge: bool = local_y <= maxi(2, int(float(tile_h) * 0.28))
	# Only keep compact collision on visible edge/brick regions.
	return is_dark_brick or is_top_edge

func _mask_to_rects(mask: Array, tile_size: Vector2i) -> Array[Rect2i]:
	var h := tile_size.y
	var w := tile_size.x
	var used: Array = []
	for y in range(h):
		var row: Array = []
		for x in range(w):
			row.append(false)
		used.append(row)
	var rects: Array[Rect2i] = []
	for y in range(h):
		for x in range(w):
			if used[y][x] or not mask[y][x]:
				continue
			var rw := 0
			while (x + rw) < w and mask[y][x + rw] and not used[y][x + rw]:
				rw += 1
			var rh := 1
			var can_grow := true
			while can_grow and (y + rh) < h:
				for tx in range(x, x + rw):
					if not mask[y + rh][tx] or used[y + rh][tx]:
						can_grow = false
						break
				if can_grow:
					rh += 1
			for yy in range(y, y + rh):
				for xx in range(x, x + rw):
					used[yy][xx] = true
			if rw * rh >= 2:
				rects.append(Rect2i(x, y, rw, rh))
	return rects

func _rect_to_polygon(rect: Rect2i, tile_size: Vector2i) -> PackedVector2Array:
	var half_w := float(tile_size.x) * 0.5
	var half_h := float(tile_size.y) * 0.5
	var x0 := float(rect.position.x) - half_w
	var y0 := float(rect.position.y) - half_h
	var x1 := float(rect.position.x + rect.size.x) - half_w
	var y1 := float(rect.position.y + rect.size.y) - half_h
	return PackedVector2Array([
		Vector2(x0, y0),
		Vector2(x1, y0),
		Vector2(x1, y1),
		Vector2(x0, y1),
	])
