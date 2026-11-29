extends SceneTree

const WATER := preload("res://scenes/World/animated_water.tscn")
var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var use_original := "--original-water" in OS.get_cmdline_user_args()
	var use_better := "--better-water" in OS.get_cmdline_user_args()
	var scene_path := "res://scenes/World/better_water.tscn" if use_better else "res://scenes/World/original_water.tscn"
	var scene := load(scene_path) as PackedScene if use_original or use_better else WATER
	var layer := scene.instantiate() as TileMapLayer
	layer.animation_enabled = false
	layer.set_cell(Vector2i.ZERO, 0, Vector2i(1, 1))
	layer.set_cell(Vector2i(3, 0), 0, Vector2i(1, 4))
	layer.set_cell(Vector2i(6, 0), 0, Vector2i(2, 5))
	var editor_tiles := layer.tile_set
	_check(editor_tiles.tile_size == Vector2i(16, 16), "Water palette must use a 16x16 grid")
	root.add_child(layer)
	_check(editor_tiles.get_source_count() == 1, "Editor must show only frame one")
	_check(layer.tile_set.get_source_count() == 3, "Missing water animation frames")
	var sheet_path := "res://art/fishing/Waterbetter.png" if use_better else ("res://art/fishing/Water.png" if use_original else "res://art/tilesets/water_tile_polished.png")
	var source_texture := (editor_tiles.get_source(0) as TileSetAtlasSource).texture as AtlasTexture
	_check(source_texture.atlas.resource_path == sheet_path, "Water palette uses the wrong source image")
	var sheet := source_texture.atlas.get_image()
	var collision_mask := 16 if use_original or use_better else 1
	var first := sheet.get_region(Rect2i(16, 16, 16, 16)).get_data()
	for frame in range(3):
		await physics_frame
		await physics_frame
		_check(layer.get_cell_source_id(Vector2i.ZERO) == frame, "Wrong frame on painted water")
		_check(layer.get_cell_atlas_coords(Vector2i.ZERO) == Vector2i(1, 1), "Tile layout changed")
		var source := layer.tile_set.get_source(frame) as TileSetAtlasSource
		_check((source.texture as AtlasTexture).region.position.x == frame * 96, "Wrong atlas frame")
		if frame > 0:
			_check(sheet.get_region(Rect2i(frame * 96 + 16, 16, 16, 16)).get_data() != first, "Water animation image unchanged")
		var space := layer.get_world_2d().direct_space_state
		var water := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(8, -8), Vector2(8, 24), collision_mask))
		var edge := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(56, -8), Vector2(56, 24), collision_mask))
		var centre := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(104, -8), Vector2(104, 24), collision_mask))
		_check(not water.is_empty() and not edge.is_empty() and centre.is_empty(), "Water/shore collision wrong")
		layer.advance_animation(0.4)
	_check(layer.get_cell_source_id(Vector2i.ZERO) == 0, "Three-frame loop failed")
	_check(editor_tiles.get_source_count() == 1, "Animation mutated editor palette")
	layer.queue_free()
	await process_frame
	if failures == 0:
		print("WATER_ANIMATION_TEST_OK: three frames, terrain positions, collision and editor isolation")
	quit(1 if failures else 0)
