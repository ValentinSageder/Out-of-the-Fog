extends SceneTree

const SCENES := [
	"res://scenes/World/ground.tscn",
	"res://scenes/World/cliff.tscn",
	"res://scenes/World/ysort.tscn",
]

const MANUAL_COLLISION_TILE_SCENES := [
	"res://scenes/World/dungeon_ground.tscn",
	"res://scenes/World/dungeon_cliff.tscn",
	"res://scenes/World/dungeon_ysort.tscn",
]

const TARGET_TEXTURE_MARKERS_BROWN := [
	"/plains.png",
]

const TARGET_TEXTURE_MARKERS_DUNGEON := [
	"/walls_floor.png",
]

const TARGET_TEXTURE_MARKERS_OBJECTS := [
	"/objects.png",
]

const ALPHA_THRESHOLD := 0.33
const MIN_SOLID_PIXELS := 3
const OBJECT_FOOTPRINT_BOTTOM_INSET_RATIO := 0.10
const OBJECT_FOOTPRINT_BOTTOM_INSET_MIN := 3.0
const OBJECT_FOOTPRINT_BOTTOM_INSET_MAX := 7.0
const WORLD_LAYER := 1
const DYNAMIC_BODY_MASK := 2 | 4

func _init() -> void:
	if "--object-footprints-only" in OS.get_cmdline_user_args():
		var object_changes := _update_object_footprints("res://scenes/World/ysort.tscn")
		print("Updated ", object_changes, " foreground object collision shapes")
		quit(0)
		return

	var total_tiles_changed := 0
	for scene_path in SCENES:
		var scene_kind := _detect_scene_kind(scene_path)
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
		var scene_changed := 1 if _configure_world_physics(tile_set) else 0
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
			var action := _resolve_mode_action(scene_kind, mode)
			if action == "skip":
				continue
			var image := atlas.texture.get_image()
			if image == null:
				continue
			scene_changed += _apply_mode_to_atlas(atlas, image, mode, action)

		if scene_changed > 0:
			var repacked := PackedScene.new()
			var pack_err := repacked.pack(root)
			if pack_err != OK:
				push_warning("Pack failed for %s (err %d)" % [scene_path, pack_err])
				root.free()
				continue
			var save_err := ResourceSaver.save(repacked, scene_path)
			if save_err != OK:
				push_warning("Save failed for %s (err %d)" % [scene_path, save_err])
				root.free()
				continue
		total_tiles_changed += scene_changed
		print("Updated ", scene_changed, " tiles in ", scene_path)
		root.free()

	total_tiles_changed += _clear_manual_collision_tilesets()
	print("Total updated tiles: ", total_tiles_changed)
	quit(0)

func _update_object_footprints(scene_path: String) -> int:
	var packed_scene := load(scene_path) as PackedScene
	if packed_scene == null:
		push_warning("Could not load object scene: %s" % scene_path)
		return 0
	var root := packed_scene.instantiate() as TileMapLayer
	if root == null or root.tile_set == null:
		push_warning("Invalid object TileMapLayer: %s" % scene_path)
		return 0
	var changed := 0
	for i in range(root.tile_set.get_source_count()):
		var source := root.tile_set.get_source(root.tile_set.get_source_id(i)) as TileSetAtlasSource
		if source == null or source.texture == null:
			continue
		if _detect_mode(String(source.texture.resource_path).to_lower()) != "object":
			continue
		changed += _apply_object_footprints(source)
	if changed > 0:
		var repacked := PackedScene.new()
		if repacked.pack(root) != OK or ResourceSaver.save(repacked, scene_path) != OK:
			push_warning("Could not save object collision scene: %s" % scene_path)
			changed = 0
	root.free()
	return changed

func _clear_manual_collision_tilesets() -> int:
	var total_cleared := 0
	for scene_path: String in MANUAL_COLLISION_TILE_SCENES:
		var packed_scene := load(scene_path) as PackedScene
		if packed_scene == null:
			push_warning("Could not load manual-collision scene: %s" % scene_path)
			continue
		var root := packed_scene.instantiate() as TileMapLayer
		if root == null or root.tile_set == null:
			push_warning("Invalid manual-collision TileMapLayer: %s" % scene_path)
			continue
		var tile_set := root.tile_set
		for source_index in range(tile_set.get_source_count()):
			var source := tile_set.get_source(tile_set.get_source_id(source_index))
			if not (source is TileSetAtlasSource):
				continue
			var atlas := source as TileSetAtlasSource
			for tile_index in range(atlas.get_tiles_count()):
				var coords := atlas.get_tile_id(tile_index)
				var tile_data := atlas.get_tile_data(coords, 0)
				if tile_data == null or tile_data.get_collision_polygons_count(0) == 0:
					continue
				tile_data.set_collision_polygons_count(0, 0)
				total_cleared += 1
		if tile_set.get_physics_layers_count() > 0:
			tile_set.set_physics_layer_collision_layer(0, 0)
			tile_set.set_physics_layer_collision_mask(0, 0)
		var repacked := PackedScene.new()
		if repacked.pack(root) != OK or ResourceSaver.save(repacked, scene_path) != OK:
			push_warning("Could not save cleaned manual-collision scene: %s" % scene_path)
		root.free()
		print("Cleared inactive TileMap collisions in ", scene_path)
	return total_cleared

func _detect_scene_kind(scene_path: String) -> String:
	var file_name := scene_path.get_file().to_lower()
	if file_name == "ground.tscn":
		return "ground"
	if file_name == "cliff.tscn":
		return "cliff"
	if file_name == "ysort.tscn":
		return "ysort"
	return ""

func _detect_mode(texture_path: String) -> String:
	for marker in TARGET_TEXTURE_MARKERS_BROWN:
		if texture_path.find(marker) != -1:
			return "brown"
	for marker in TARGET_TEXTURE_MARKERS_DUNGEON:
		if texture_path.find(marker) != -1:
			return "dungeon"
	for marker in TARGET_TEXTURE_MARKERS_OBJECTS:
		if texture_path.find(marker) != -1:
			return "object"
	return ""

func _resolve_mode_action(scene_kind: String, mode: String) -> String:
	if scene_kind == "ground" and mode == "brown":
		return "clear"
	if scene_kind == "ysort" and mode == "object":
		return "footprint"
	if scene_kind == "ysort":
		return "skip"
	return "generate"

func _apply_mode_to_atlas(atlas: TileSetAtlasSource, image: Image, mode: String, action: String) -> int:
	if action == "footprint":
		return _apply_object_footprints(atlas)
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
			if action == "clear":
				# Ground tiles must stay fully walkable.
				td.set_collision_polygons_count(0, 0)
				changed += 1
				continue
			var tile_origin := margin + Vector2i(
				x * (tile_size.x + sep.x),
				y * (tile_size.y + sep.y)
			)
			var mask := _build_mask(image, tile_origin, tile_size, mode)
			if _has_meaningful_blocker(mask):
				# A single tile-sized polygon gives continuous, snag-free map walls.
				td.set_collision_polygons_count(0, 1)
				td.set_collision_polygon_points(0, 0, _full_tile_polygon(tile_size))
				td.set_collision_polygon_one_way(0, 0, false)
			else:
				td.set_collision_polygons_count(0, 0)
			changed += 1
	return changed

func _apply_object_footprints(atlas: TileSetAtlasSource) -> int:
	var changed := 0
	for tile_index in range(atlas.get_tiles_count()):
		var coords := atlas.get_tile_id(tile_index)
		var tile_data := atlas.get_tile_data(coords, 0)
		if tile_data == null:
			continue
		var size_in_atlas := atlas.get_tile_size_in_atlas(coords)
		var region_size := Vector2(atlas.texture_region_size * size_in_atlas)
		if region_size.x <= 0.0 or region_size.y <= 0.0:
			continue
		var footprint_width := clampf(roundf(region_size.x * 0.42), 6.0, 20.0)
		var footprint_height := clampf(roundf(region_size.y * 0.14), 4.0, 9.0)
		var bottom_inset := clampf(
			roundf(region_size.y * OBJECT_FOOTPRINT_BOTTOM_INSET_RATIO),
			OBJECT_FOOTPRINT_BOTTOM_INSET_MIN,
			OBJECT_FOOTPRINT_BOTTOM_INSET_MAX
		)
		var center_y := (region_size.y * 0.5) - (footprint_height * 0.5) - bottom_inset
		tile_data.set_collision_polygons_count(0, 1)
		tile_data.set_collision_polygon_points(0, 0, _rectangle_polygon(Vector2(footprint_width, footprint_height), Vector2(0.0, center_y)))
		tile_data.set_collision_polygon_one_way(0, 0, false)
		changed += 1
	return changed

func _configure_world_physics(tile_set: TileSet) -> bool:
	var changed := false
	if tile_set.get_physics_layers_count() == 0:
		tile_set.add_physics_layer()
		changed = true
	if tile_set.get_physics_layer_collision_layer(0) != WORLD_LAYER:
		tile_set.set_physics_layer_collision_layer(0, WORLD_LAYER)
		changed = true
	if tile_set.get_physics_layer_collision_mask(0) != DYNAMIC_BODY_MASK:
		tile_set.set_physics_layer_collision_mask(0, DYNAMIC_BODY_MASK)
		changed = true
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

func _has_meaningful_blocker(mask: Array) -> bool:
	var solid_pixels := 0
	for row: Array in mask:
		for solid: bool in row:
			if solid:
				solid_pixels += 1
				if solid_pixels >= MIN_SOLID_PIXELS:
					return true
	return false

func _full_tile_polygon(tile_size: Vector2i) -> PackedVector2Array:
	var half_w := float(tile_size.x) * 0.5
	var half_h := float(tile_size.y) * 0.5
	return PackedVector2Array([
		Vector2(-half_w, -half_h),
		Vector2(half_w, -half_h),
		Vector2(half_w, half_h),
		Vector2(-half_w, half_h),
	])

func _rectangle_polygon(size: Vector2, center: Vector2) -> PackedVector2Array:
	var half_size := size * 0.5
	return PackedVector2Array([
		center + Vector2(-half_size.x, -half_size.y),
		center + Vector2(half_size.x, -half_size.y),
		center + Vector2(half_size.x, half_size.y),
		center + Vector2(-half_size.x, half_size.y),
	])
