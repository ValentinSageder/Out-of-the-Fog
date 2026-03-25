extends SceneTree

const TILE_SIZE := Vector2i(16, 16)
const TILESET_OUTPUT := "res://art/tilesets/world_shared_tileset.tres"
const SCENES_TO_UPDATE := [
	"res://scenes/World/ground.tscn",
	"res://scenes/World/cliff.tscn",
	"res://scenes/World/ysort.tscn",
]

const EXTRA_TEXTURES := [
	"res://art/mystic_woods_free_2/sprites/tilesets/decor_16x16.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/fences.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/floors/carpet.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/floors/flooring.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/floors/wooden.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/walls/wooden_door.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/walls/wooden_door_b.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water-sheet.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water1.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water2.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water3.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water4.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water5.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water6.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water_decorations.png",
	"res://art/mystic_woods_free_2/sprites/tilesets/water_lillies.png",
	"res://art/craftpix-net-668008-free-bridges-top-down-pixel-art-asset-pack/PNG_n_Tiled/Bridges.png",
	"res://art/craftpix-net-695666-free-undead-tileset-top-down-pixel-art/PNG/Ground_rocks.png",
	"res://art/craftpix-net-695666-free-undead-tileset-top-down-pixel-art/PNG/Water_coasts.png",
	"res://art/craftpix-net-695666-free-undead-tileset-top-down-pixel-art/PNG/water_detilazation.png",
	"res://art/craftpix-net-695666-free-undead-tileset-top-down-pixel-art/PNG/water_detilazation_v2.png",
	"res://art/craftpix-net-169442-free-2d-top-down-pixel-dungeon-asset-pack/PNG/walls_floor.png",
	"res://art/craftpix-net-169442-free-2d-top-down-pixel-dungeon-asset-pack/PNG/Water_coasts_animation.png",
]

func _init() -> void:
	var base_scene := load("res://scenes/World/ysort.tscn") as PackedScene
	if base_scene == null:
		push_error("Failed to load base scene")
		quit(1)
		return

	var base_root := base_scene.instantiate()
	var base_tile_layer := base_root as TileMapLayer
	if base_tile_layer == null:
		push_error("Base scene root is not TileMapLayer")
		quit(1)
		return

	var shared_tileset := base_tile_layer.tile_set.duplicate(true) as TileSet
	if shared_tileset == null:
		push_error("Failed to duplicate base TileSet")
		quit(1)
		return

	var existing_textures := {}
	var max_source_id := -1
	for i in shared_tileset.get_source_count():
		var source_id := shared_tileset.get_source_id(i)
		max_source_id = maxi(max_source_id, source_id)
		var source := shared_tileset.get_source(source_id)
		if source is TileSetAtlasSource:
			var texture_path := (source as TileSetAtlasSource).texture.resource_path
			if texture_path != "":
				existing_textures[texture_path] = true

	var next_source_id := max_source_id + 1
	for texture_path in EXTRA_TEXTURES:
		if existing_textures.has(texture_path):
			continue

		var texture := load(texture_path) as Texture2D
		if texture == null:
			push_warning("Skipping missing texture: %s" % texture_path)
			continue

		var columns := texture.get_width() / TILE_SIZE.x
		var rows := texture.get_height() / TILE_SIZE.y
		if columns <= 0 or rows <= 0:
			push_warning("Skipping invalid tile texture size: %s" % texture_path)
			continue

		var atlas := TileSetAtlasSource.new()
		atlas.texture = texture
		atlas.texture_region_size = TILE_SIZE

		for y in rows:
			for x in columns:
				atlas.create_tile(Vector2i(x, y))

		shared_tileset.add_source(atlas, next_source_id)
		existing_textures[texture_path] = true
		next_source_id += 1

	var output_dir := TILESET_OUTPUT.get_base_dir()
	if not DirAccess.dir_exists_absolute(output_dir):
		var dir_result := DirAccess.make_dir_recursive_absolute(output_dir)
		if dir_result != OK:
			push_error("Failed to create output dir: %s" % output_dir)
			quit(1)
			return

	var save_result := ResourceSaver.save(shared_tileset, TILESET_OUTPUT)
	if save_result != OK:
		push_error("Failed to save shared TileSet: %s" % TILESET_OUTPUT)
		quit(1)
		return

	for scene_path in SCENES_TO_UPDATE:
		var scene := load(scene_path) as PackedScene
		if scene == null:
			push_warning("Skipping scene (load failed): %s" % scene_path)
			continue

		var root := scene.instantiate()
		var tile_layer := root as TileMapLayer
		if tile_layer == null:
			push_warning("Skipping scene (root is not TileMapLayer): %s" % scene_path)
			continue

		tile_layer.tile_set = shared_tileset

		var packed := PackedScene.new()
		var pack_result := packed.pack(root)
		if pack_result != OK:
			push_warning("Skipping scene (pack failed): %s" % scene_path)
			continue

		var scene_save_result := ResourceSaver.save(packed, scene_path)
		if scene_save_result != OK:
			push_warning("Failed to save scene: %s" % scene_path)

	print("Shared TileSet created and assigned to ground/cliff/ysort")
	quit(0)
