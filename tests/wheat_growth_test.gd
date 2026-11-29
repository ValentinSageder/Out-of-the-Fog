extends SceneTree

var layer_scene: PackedScene = preload("res://scenes/World/growing_wheat.tscn")
var failures: int = 0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		layer_scene = load(args[0]) as PackedScene
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		push_error(message)
		failures += 1

func _run() -> void:
	var layer := layer_scene.instantiate() as TileMapLayer
	layer.growth_enabled = false
	layer.seconds_per_stage = 1.0
	var other := layer_scene.instantiate() as TileMapLayer
	other.growth_enabled = false
	var shared := layer.tile_set
	_check(shared.get_source_count() == 1, "Editor palette must only offer stage one")
	layer.set_cell(Vector2i.ZERO, 0, Vector2i(1, 1))
	layer.set_cell(Vector2i(3, 0), 0, Vector2i(2, 5))
	layer.set_cell(Vector2i(6, 0), 0, Vector2i(2, 4))
	root.add_child(layer)
	root.add_child(other)
	for stage in range(5):
		await physics_frame
		await physics_frame
		_check(layer.get_cell_source_id(Vector2i.ZERO) == stage, "Incorrect growth stage")
		var source := layer.tile_set.get_source(stage) as TileSetAtlasSource
		_check(source.texture.region.position.x == stage * 80, "Wrong growth image")
		var space := layer.get_world_2d().direct_space_state
		var flat := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(8, -8), Vector2(8, 24), 1))
		var bank := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(56, -8), Vector2(56, 24), 1))
		var centre := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(104, -8), Vector2(104, 24), 1))
		_check(flat.is_empty() and centre.is_empty(), "Flat ground / raised centre must remain walkable")
		_check(not bank.is_empty(), "Raised bank must collide at every stage")
		layer.advance_growth(1.0)
	layer.advance_growth(900.0)
	_check(layer.get_cell_source_id(Vector2i.ZERO) == 4, "Mature crop must not loop")
	_check(shared.get_source_count() == 1 and other.tile_set != layer.tile_set, "Growth mutated shared resource")
	layer.restart_growth(Vector2i.ZERO)
	layer.advance_growth(0.4)
	_check(layer.get_cell_source_id(Vector2i.ZERO) == 0, "Replant clock failed")
	layer.advance_growth(0.6)
	_check(layer.get_cell_source_id(Vector2i.ZERO) == 1, "Accumulated growth failed")
	var terrain_cells: Array[Vector2i] = []
	for y in range(3):
		for x in range(5):
			terrain_cells.append(Vector2i(x, y + 5))
	other.set_cells_terrain_connect(terrain_cells, 0, 0)
	_check(other.get_cell_atlas_coords(Vector2i(0, 5)) == Vector2i(0, 0), "Terrain top-left corner incorrect")
	_check(other.get_cell_atlas_coords(Vector2i(2, 6)) == Vector2i(1, 1), "Terrain centre incorrect")
	other.set_cells_terrain_connect(terrain_cells, 1, 0)
	_check(other.get_cell_atlas_coords(Vector2i(0, 5)) == Vector2i(1, 3), "Raised terrain corner incorrect")
	layer.growth_enabled = true
	root.process_mode = Node.PROCESS_MODE_PAUSABLE
	layer.restart_growth(Vector2i.ZERO)
	paused = true
	await create_timer(1.1, true).timeout
	_check(layer.get_cell_source_id(Vector2i.ZERO) == 0, "Growth must pause with gameplay")
	paused = false
	layer.queue_free()
	other.queue_free()
	await process_frame
	if failures == 0:
		print("WHEAT_GROWTH_TEST_OK: growth, maturity, reset, isolation, terrain, pause, physics at all stages")
	quit(1 if failures else 0)
