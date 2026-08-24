extends Node

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")

const ACTIVE_TILEMAPS := [
	"res://scenes/World/ground.tscn",
	"res://scenes/World/cliff.tscn",
	"res://scenes/World/ysort.tscn",
]

const MANUAL_COLLISION_TILEMAPS := [
	"res://scenes/World/dungeon_ground.tscn",
	"res://scenes/World/dungeon_cliff.tscn",
	"res://scenes/World/dungeon_ysort.tscn",
]

const MANUAL_WALL_SCENES := [
	"res://scenes/World/path_1.tscn",
	"res://scenes/World/forrest.tscn",
	"res://scenes/dungeon_1.tscn",
	"res://scenes/dungeon_1_etage_x.tscn",
]

func _ready() -> void:
	var cliff_collision_tiles := 0
	for scene_path in ACTIVE_TILEMAPS:
		var tilemap := _instantiate_tilemap(scene_path)
		var tile_set := tilemap.tile_set
		assert(tile_set.get_physics_layers_count() > 0, "%s has no map physics layer" % scene_path)
		assert(tile_set.get_physics_layer_collision_layer(0) == PHYSICS_LAYERS.WORLD, "%s is not on WORLD" % scene_path)
		var collision_tiles := _count_used_collision_tiles(tilemap)
		if not scene_path.ends_with("ysort.tscn"):
			collision_tiles = _validate_full_tile_collisions(tilemap, scene_path)
		else:
			_validate_compact_object_footprints(tilemap, scene_path)
		if collision_tiles > 0:
			assert(tile_set.get_physics_layer_collision_mask(0) == PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER, "%s does not collide with all moving bodies" % scene_path)
		if scene_path.ends_with("cliff.tscn"):
			cliff_collision_tiles = collision_tiles
		tilemap.free()
	assert(cliff_collision_tiles > 0, "Cliff TileMap has no mountain blockers")

	for scene_path in MANUAL_COLLISION_TILEMAPS:
		var tilemap := _instantiate_tilemap(scene_path)
		var tile_set := tilemap.tile_set
		assert(_count_collision_tiles(tile_set) == 0, "%s duplicates the manual dungeon walls" % scene_path)
		if tile_set.get_physics_layers_count() > 0:
			assert(tile_set.get_physics_layer_collision_layer(0) == 0, "%s still has an active TileMap collision layer" % scene_path)
			assert(tile_set.get_physics_layer_collision_mask(0) == 0, "%s still has an active TileMap collision mask" % scene_path)
		tilemap.free()

	for scene_path in MANUAL_WALL_SCENES:
		_validate_manual_walls(scene_path)
	print("COLLISION_CONTRACT_SMOKE_TEST_OK")
	get_tree().quit(0)

func _instantiate_tilemap(scene_path: String) -> TileMapLayer:
	var packed := load(scene_path) as PackedScene
	assert(packed != null, "Could not load %s" % scene_path)
	var tilemap := packed.instantiate() as TileMapLayer
	assert(tilemap != null and tilemap.tile_set != null, "%s is not a valid TileMapLayer" % scene_path)
	return tilemap

func _validate_full_tile_collisions(tilemap: TileMapLayer, scene_path: String) -> int:
	var tile_set := tilemap.tile_set
	var collision_tiles := 0
	var validated_tiles: Dictionary = {}
	for cell in tilemap.get_used_cells():
		var source_id := tilemap.get_cell_source_id(cell)
		var atlas_coords := tilemap.get_cell_atlas_coords(cell)
		var alternative := tilemap.get_cell_alternative_tile(cell)
		var tile_key := "%d:%d:%d:%d" % [source_id, atlas_coords.x, atlas_coords.y, alternative]
		if validated_tiles.has(tile_key):
			continue
		validated_tiles[tile_key] = true
		var source := tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null:
			continue
		var half_size := Vector2(source.texture_region_size) * 0.5
		var tile_data := source.get_tile_data(atlas_coords, alternative)
		if tile_data == null:
			continue
		var polygon_count := tile_data.get_collision_polygons_count(0)
		if polygon_count == 0:
			continue
		collision_tiles += 1
		assert(polygon_count == 1, "%s contains overlapping collision polygons" % scene_path)
		var points := tile_data.get_collision_polygon_points(0, 0)
		assert(points.size() == 4, "%s contains a snag-prone map polygon at source %d (%s) tile %s: %s" % [scene_path, source_id, source.texture.resource_path, atlas_coords, points])
		for point in points:
			assert(absf(absf(point.x) - half_size.x) < 0.01, "%s has a partial tile collision" % scene_path)
			assert(absf(absf(point.y) - half_size.y) < 0.01, "%s has a partial tile collision" % scene_path)
	return collision_tiles

func _count_used_collision_tiles(tilemap: TileMapLayer) -> int:
	var count := 0
	for cell in tilemap.get_used_cells():
		var tile_data := tilemap.get_cell_tile_data(cell)
		if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
			count += 1
	return count

func _count_collision_tiles(tile_set: TileSet) -> int:
	var count := 0
	for source_index in range(tile_set.get_source_count()):
		var source := tile_set.get_source(tile_set.get_source_id(source_index)) as TileSetAtlasSource
		if source == null:
			continue
		for tile_index in range(source.get_tiles_count()):
			var tile_data := source.get_tile_data(source.get_tile_id(tile_index), 0)
			if tile_data != null and tile_data.get_collision_polygons_count(0) > 0:
				count += 1
	return count

func _validate_compact_object_footprints(tilemap: TileMapLayer, scene_path: String) -> void:
	var validated_tiles: Dictionary = {}
	var object_tiles := 0
	for cell in tilemap.get_used_cells():
		var source_id := tilemap.get_cell_source_id(cell)
		var source := tilemap.tile_set.get_source(source_id) as TileSetAtlasSource
		if source == null or source.texture == null or not source.texture.resource_path.ends_with("objects.png"):
			continue
		var atlas_coords := tilemap.get_cell_atlas_coords(cell)
		var alternative := tilemap.get_cell_alternative_tile(cell)
		var tile_key := "%d:%d:%d:%d" % [source_id, atlas_coords.x, atlas_coords.y, alternative]
		if validated_tiles.has(tile_key):
			continue
		validated_tiles[tile_key] = true
		object_tiles += 1
		var tile_data := source.get_tile_data(atlas_coords, alternative)
		assert(tile_data != null and tile_data.get_collision_polygons_count(0) == 1, "%s object tile %s must have one footprint collider" % [scene_path, atlas_coords])
		var points := tile_data.get_collision_polygon_points(0, 0)
		assert(points.size() == 4, "%s object tile %s must use a rectangular footprint" % [scene_path, atlas_coords])
		var region_size := Vector2(source.texture_region_size * source.get_tile_size_in_atlas(atlas_coords))
		var min_x := INF
		var max_x := -INF
		var min_y := INF
		var max_y := -INF
		for point in points:
			min_x = minf(min_x, point.x)
			max_x = maxf(max_x, point.x)
			min_y = minf(min_y, point.y)
			max_y = maxf(max_y, point.y)
		var expected_bottom_inset := clampf(roundf(region_size.y * 0.10), 3.0, 7.0)
		assert(max_x - min_x <= 20.01, "%s object tile %s blocks too wide a passage" % [scene_path, atlas_coords])
		assert(min_y > -(region_size.y * 0.5), "%s object tile %s footprint is above the object base" % [scene_path, atlas_coords])
		assert(max_y <= (region_size.y * 0.5) - expected_bottom_inset + 0.01, "%s object tile %s footprint sits too low" % [scene_path, atlas_coords])
	assert(object_tiles > 0, "%s has no checked foreground objects" % scene_path)

func _validate_manual_walls(scene_path: String) -> void:
	var packed := load(scene_path) as PackedScene
	assert(packed != null, "Could not load %s" % scene_path)
	var root := packed.instantiate()
	var walls := root.find_children("*", "StaticBody2D", true, false)
	assert(not walls.is_empty(), "%s has no manual map walls" % scene_path)
	for wall_node in walls:
		var wall := wall_node as StaticBody2D
		assert(wall.collision_layer == PHYSICS_LAYERS.WORLD, "%s wall is not on WORLD" % scene_path)
		assert(wall.collision_mask == PHYSICS_LAYERS.ACTORS | PHYSICS_LAYERS.PLAYER, "%s wall ignores a moving body type" % scene_path)
	root.free()
