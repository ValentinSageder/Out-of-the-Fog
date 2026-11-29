extends SceneTree

## Rebuild the editable first-stage palette without changing the supplied PNG.
func _init() -> void:
	var sheet := load("res://art/tilesets/wheat_tile.png") as Texture2D
	if sheet == null:
		quit(1)
		return
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(16, 16)
	tiles.add_physics_layer()
	tiles.set_physics_layer_collision_layer(0, 1)
	tiles.set_physics_layer_collision_mask(0, 0)
	for terrain_name in ["Feld", "Erhoehtes Beet"]:
		var index := tiles.get_terrain_sets_count()
		tiles.add_terrain_set()
		tiles.set_terrain_set_mode(index, TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
		tiles.add_terrain(index)
		tiles.set_terrain_name(index, 0, terrain_name)
		tiles.set_terrain_color(index, 0, Color("9e653c") if index == 0 else Color("729147"))
	var initial_texture := AtlasTexture.new()
	initial_texture.atlas = sheet
	initial_texture.region = Rect2(0, 0, 80, 112)
	var atlas := TileSetAtlasSource.new()
	atlas.resource_name = "Weizen - Anfangsstufe"
	atlas.texture = initial_texture
	atlas.texture_region_size = Vector2i(16, 16)
	tiles.add_source(atlas, 0)
	var pixels := sheet.get_image()
	for y in range(7):
		for x in range(5):
			var coord := Vector2i(x, y)
			if pixels.get_region(Rect2i(coord * 16, Vector2i(16, 16))).is_invisible():
				continue
			atlas.create_tile(coord)
			var data := atlas.get_tile_data(coord, 0)
			if y < 3 and x < 3:
				_set_terrain(data, 0, coord)
			elif x >= 1 and x <= 3 and y >= 3 and y <= 5:
				_set_terrain(data, 1, coord - Vector2i(1, 3))
			if y >= 3 and coord != Vector2i(2, 4):
				_set_bank_collision(data, coord)
	if ResourceSaver.save(tiles, "res://art/tilesets/wheat_tileset.tres") != OK:
		quit(1)
		return
	print("WHEAT_TILESET_BUILT: %d tiles" % atlas.get_tiles_count())
	quit()

func _set_terrain(data: TileData, terrain_set: int, local: Vector2i) -> void:
	data.terrain_set = terrain_set
	data.terrain = 0
	var neighbors := {
		TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER: Vector2i(-1, -1),
		TileSet.CELL_NEIGHBOR_TOP_SIDE: Vector2i(0, -1),
		TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER: Vector2i(1, -1),
		TileSet.CELL_NEIGHBOR_RIGHT_SIDE: Vector2i(1, 0),
		TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER: Vector2i(1, 1),
		TileSet.CELL_NEIGHBOR_BOTTOM_SIDE: Vector2i(0, 1),
		TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER: Vector2i(-1, 1),
		TileSet.CELL_NEIGHBOR_LEFT_SIDE: Vector2i(-1, 0),
	}
	for bit in neighbors:
		var adjacent: Vector2i = local + neighbors[bit]
		data.set_terrain_peering_bit(bit, 0 if Rect2i(0, 0, 3, 3).has_point(adjacent) else -1)

func _set_bank_collision(data: TileData, coord: Vector2i) -> void:
	var rects: Array[Rect2] = []
	if coord.x == 0:
		rects.append(Rect2(-6, -6, 10, 14))
	elif coord.y == 6:
		rects.append(Rect2(-8, -5, 16, 10))
	else:
		if coord.y == 3:
			rects.append(Rect2(-8, -3, 16, 6))
		if coord.y == 5:
			rects.append(Rect2(-8, 0, 16, 8))
		if coord.x == 1:
			rects.append(Rect2(-8, -8 if coord.y != 3 else -3, 6, 16 if coord.y != 3 else 11))
		if coord.x == 3:
			rects.append(Rect2(2, -8 if coord.y != 3 else -3, 6, 16 if coord.y != 3 else 11))
	data.set_collision_polygons_count(0, rects.size())
	for index in range(rects.size()):
		var rect := rects[index]
		data.set_collision_polygon_points(0, index, PackedVector2Array([
			rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)
		]))
