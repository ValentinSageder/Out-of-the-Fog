extends SceneTree

const WATER := preload("res://scenes/World/original_water.tscn")
const HOTSPOTS := preload("res://scripts/fishing_hotspots.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var water := WATER.instantiate() as TileMapLayer
	water.animation_enabled = false
	root.add_child(water)
	for y in range(16):
		for x in range(16):
			water.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
	var hotspots := HOTSPOTS.new() as Node2D
	root.add_child(hotspots)
	var layers: Array[TileMapLayer] = [water]
	hotspots.call("configure", layers)
	var positions: Array[Vector2] = hotspots.call("get_active_positions")
	assert(positions.size() == 1, "A small pond must have one whirlpool hotspot")
	for position in positions:
		var cell := water.local_to_map(water.to_local(position))
		assert(water.get_cell_source_id(cell) >= 0, "Hotspot spawned away from painted water")
		for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			assert(water.get_cell_source_id(cell + direction) >= 0, "Hotspot spawned on the shore")
		assert(bool(hotspots.call("is_hotspot_at", position)), "Hotspot cannot be detected at its center")
	var current: Vector2 = hotspots.call("apply_whirlpool_current", positions[0] + Vector2(20.0, 0.0), Vector2.ZERO, 1.0)
	assert(current.x < 0.0 and current.y < 0.0, "Whirlpool did not pull and spin the boat")
	var horizon_current: Vector2 = hotspots.call("apply_whirlpool_current", positions[0] + Vector2(84.0, 0.0), Vector2.ZERO, 1.0)
	assert(horizon_current.length() > 0.0, "Expanded event horizon does not affect the boat")
	var bobber := positions[0] + Vector2(84.0, 0.0)
	var first_step: Vector2 = hotspots.call("advance_bobber_in_whirlpool", bobber, 0.1)
	var early_turn := absf((first_step - positions[0]).angle())
	for step in range(70):
		bobber = hotspots.call("advance_bobber_in_whirlpool", bobber, 0.1)
	var next_step: Vector2 = hotspots.call("advance_bobber_in_whirlpool", bobber, 0.1)
	var late_turn := absf((next_step - positions[0]).angle_to(bobber - positions[0]))
	assert(bobber.distance_to(positions[0]) < 24.0, "Bobber was not drawn toward the whirlpool eye")
	assert(late_turn > early_turn, "Bobber orbit did not accelerate near the eye")
	assert(hotspots.call("advance_bobber_in_whirlpool", positions[0] + Vector2(110.0, 0.0), 1.0) == positions[0] + Vector2(110.0, 0.0), "Whirlpool pulled a bobber beyond the event horizon")
	assert((hotspots.get_node("PixelWaterVortex") as ColorRect).material is ShaderMaterial, "Whirlpool pixel shader is missing")
	assert(not bool(hotspots.call("is_hotspot_at", Vector2(-1000, -1000))), "Hotspot reaches dry land")
	assert(not bool(hotspots.call("place_hotspot_at", Vector2(-1000, -1000))), "Manual hotspot accepted dry land")
	assert(bool(hotspots.call("place_hotspot_at", Vector2(88, 88))), "Manual hotspot rejected painted water")
	assert(bool(hotspots.call("is_hotspot_at", Vector2(88, 88))), "Manual hotspot cannot be detected")
	assert((hotspots.call("get_active_positions") as Array).size() == 1, "Manual placement duplicated a hotspot in a small pond")
	water.clear()
	hotspots.call("refresh_hotspots")
	assert((hotspots.call("get_active_positions") as Array).is_empty(), "Removed water kept old hotspots")
	var better_water := load("res://scenes/World/better_water.tscn").instantiate() as TileMapLayer
	better_water.animation_enabled = false
	root.add_child(better_water)
	for y in range(16):
		for x in range(16):
			better_water.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
	layers.append(better_water)
	hotspots.call("configure", layers)
	assert((hotspots.call("get_active_positions") as Array).size() == 1, "Waterbetter did not spawn one hotspot")
	print("FISHING_HOTSPOTS_TEST_OK: painted water, one whirlpool, current and refresh")
	quit(0)
