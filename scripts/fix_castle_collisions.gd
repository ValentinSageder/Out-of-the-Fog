extends SceneTree

const SCENES := [
	"res://scenes/World/ground.tscn",
	"res://scenes/World/cliff.tscn",
	"res://scenes/World/ysort.tscn",
]

const TARGET_TEXTURE_MARKERS := [
	"/sprites/tilesets/walls/walls.png",
	"/sprites/tilesets/walls/wooden_door.png",
	"/sprites/tilesets/walls/wooden_door_b.png",
	"Castle-Pixel-Tileset-for-Defense-Game",
]

var TILE_COLLISION := PackedVector2Array([
	Vector2(-8, -8),
	Vector2(8, -8),
	Vector2(8, 8),
	Vector2(-8, 8),
])

func _init() -> void:
	var total_tiles_updated := 0

	for scene_path in SCENES:
		var packed_scene := load(scene_path) as PackedScene
		if packed_scene == null:
			push_warning("Could not load: %s" % scene_path)
			continue

		var root := packed_scene.instantiate() as TileMapLayer
		if root == null:
			push_warning("Scene root is not TileMapLayer: %s" % scene_path)
			continue

		var tile_set := root.tile_set
		if tile_set == null:
			push_warning("No TileSet in: %s" % scene_path)
			continue

		var scene_tiles_updated := 0
		for i in tile_set.get_source_count():
			var source_id := tile_set.get_source_id(i)
			var source := tile_set.get_source(source_id)
			if source == null or not (source is TileSetAtlasSource):
				continue

			var atlas := source as TileSetAtlasSource
			if atlas.texture == null:
				continue

			var texture_path := atlas.texture.resource_path
			if not _is_target_texture(texture_path):
				continue

			var region_size := atlas.texture_region_size
			if region_size.x <= 0 or region_size.y <= 0:
				continue

			var columns := atlas.texture.get_width() / region_size.x
			var rows := atlas.texture.get_height() / region_size.y
			for y in rows:
				for x in columns:
					var coords := Vector2i(x, y)
					if not atlas.has_tile(coords):
						continue
					var td := atlas.get_tile_data(coords, 0)
					if td == null:
						continue

					td.set_collision_polygons_count(0, 1)
					td.set_collision_polygon_points(0, 0, TILE_COLLISION)
					td.set_collision_polygon_one_way(0, 0, false)
					scene_tiles_updated += 1

		if scene_tiles_updated > 0:
			var repacked := PackedScene.new()
			var pack_result := repacked.pack(root)
			if pack_result != OK:
				push_warning("Pack failed: %s" % scene_path)
				continue
			var save_result := ResourceSaver.save(repacked, scene_path)
			if save_result != OK:
				push_warning("Save failed: %s" % scene_path)
				continue

		total_tiles_updated += scene_tiles_updated
		print("Updated ", scene_tiles_updated, " wall/door tiles in ", scene_path)

	print("Total updated tiles: ", total_tiles_updated)
	quit(0)

func _is_target_texture(path: String) -> bool:
	for marker in TARGET_TEXTURE_MARKERS:
		if path.find(marker) != -1:
			return true
	return false
