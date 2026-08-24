extends Node2D

## Controls the Slime King's cave encounter.  Move BossRoomTrigger and
## BossGateAnchor in underground.tscn while building the cave map.

const ATLAS_TEXTURE := preload("res://art/Cave/tiles/underground_cave_16x16_atlas.png")
const TILE_SIZE := Vector2i(16, 16)
const TILE_SOURCE_ID := 0
const CRACK_TILE := Vector2i(3, 2)
const COLLAPSE_FRAMES := [
	Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2),
	Vector2i(4, 0), Vector2i(4, 2), Vector2i(4, 0),
]
const GATE_TILE_COUNT := 5
const ARENA_HALF_SIZE := Vector2(176.0, 120.0)
const MAX_ACTIVE_CRACKS := 22

var _player: CharacterBody2D
var _cliff: TileMapLayer
var _boss_root: Node2D
var _trigger: Area2D
var _gate_anchor: Marker2D
var _encounter_started := false
var _gate_closed := false
var _crack_timer: Timer
var _rng := RandomNumberGenerator.new()
var _crack_cells: Array[Vector2i] = []
var _crack_bodies: Dictionary = {}
var _gate_body: StaticBody2D
var _gate_original_cells: Dictionary = {}

func configure(player: CharacterBody2D, cliff: TileMapLayer, boss_root: Node2D, trigger: Area2D, gate_anchor: Marker2D) -> void:
	_player = player
	_cliff = cliff
	_boss_root = boss_root
	_trigger = trigger
	_gate_anchor = gate_anchor
	_rng.randomize()
	if _trigger != null:
		_trigger.body_entered.connect(_on_boss_room_entered)
	_setup_crack_timer()

func _setup_crack_timer() -> void:
	_crack_timer = Timer.new()
	_crack_timer.name = "SlimeKingCrackTimer"
	_crack_timer.one_shot = false
	_crack_timer.wait_time = 2.8
	add_child(_crack_timer)
	_crack_timer.timeout.connect(_spawn_crack_wave)

func _on_boss_room_entered(body: Node2D) -> void:
	if _encounter_started or body != _player:
		return
	# A defeated arena remains open forever, even if the scene is revisited.
	if bool(global.get("rimuru_phase3_defeated")):
		return
	_encounter_started = true
	global.queue_tutorial_text("The Slime King seals the way behind you. The cave itself turns against you.")
	_close_gate()
	_crack_timer.start()

func _close_gate() -> void:
	if _gate_closed or _gate_anchor == null or _cliff == null:
		return
	_gate_closed = true
	for i in range(GATE_TILE_COUNT):
		_play_gate_collapse(i)
	await get_tree().create_timer(0.78).timeout
	if not is_instance_valid(self):
		return
	for i in range(GATE_TILE_COUNT):
		# The seal is a vertical wall across the side passage, never a horizontal
		# line in the arena.  This prevents the player from slipping past it.
		var world_position := _gate_anchor.global_position + Vector2(0.0, (i - (GATE_TILE_COUNT - 1) * 0.5) * TILE_SIZE.y)
		_remember_gate_cell(world_position)
		_set_cliff_tile(world_position, CRACK_TILE)
	_create_gate_collision()

func _play_gate_collapse(index: int) -> void:
	var collapse := AnimatedSprite2D.new()
	collapse.name = "EntranceCollapse%02d" % index
	collapse.sprite_frames = _make_collapse_frames()
	collapse.animation = &"collapse"
	collapse.centered = true
	collapse.z_index = 4
	collapse.global_position = _gate_anchor.global_position + Vector2(0.0, (index - (GATE_TILE_COUNT - 1) * 0.5) * TILE_SIZE.y)
	add_child(collapse)
	collapse.play()
	var lifetime := 7.0 / 10.0
	var cleanup := create_tween()
	cleanup.tween_interval(lifetime)
	cleanup.tween_callback(collapse.queue_free)

func _make_collapse_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"collapse")
	frames.set_animation_speed(&"collapse", 10.0)
	frames.set_animation_loop(&"collapse", false)
	for coordinate in COLLAPSE_FRAMES:
		var frame := AtlasTexture.new()
		frame.atlas = ATLAS_TEXTURE
		frame.region = Rect2(Vector2(coordinate * TILE_SIZE), Vector2(TILE_SIZE))
		frames.add_frame(&"collapse", frame)
	return frames

func _create_gate_collision() -> void:
	_gate_body = StaticBody2D.new()
	_gate_body.name = "CollapsedEntranceCollision"
	_gate_body.global_position = _gate_anchor.global_position
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(TILE_SIZE.x, GATE_TILE_COUNT * TILE_SIZE.y)
	shape.shape = rectangle
	_gate_body.add_child(shape)
	add_child(_gate_body)

func _spawn_crack_wave() -> void:
	if _gate_closed and (bool(global.get("rimuru_phase3_defeated")) or not _boss_is_alive()):
		_open_gate()
	if not _encounter_started or not _boss_is_alive() or _cliff == null:
		if _crack_timer != null:
			_crack_timer.stop()
		return
	var crack_count := _rng.randi_range(2, 4)
	for index in range(crack_count):
		var force_player_cell := index == 0 and _rng.randf() < 0.28
		_spawn_crack(_pick_crack_cell(force_player_cell))

func _pick_crack_cell(force_player_cell: bool) -> Vector2i:
	if force_player_cell and _player != null:
		return _cliff.local_to_map(_cliff.to_local(_player.global_position))
	var center := _boss_root.global_position if _boss_root != null else Vector2.ZERO
	for attempt in range(24):
		var candidate_world := center + Vector2(
			_rng.randf_range(-ARENA_HALF_SIZE.x, ARENA_HALF_SIZE.x),
			_rng.randf_range(-ARENA_HALF_SIZE.y, ARENA_HALF_SIZE.y)
		)
		var candidate := _cliff.local_to_map(_cliff.to_local(candidate_world))
		if not _crack_cells.has(candidate) and _cliff.get_cell_source_id(candidate) == -1:
			return candidate
	return _cliff.local_to_map(_cliff.to_local(center))

func _spawn_crack(cell: Vector2i) -> void:
	if _crack_cells.has(cell):
		return
	while _crack_cells.size() >= MAX_ACTIVE_CRACKS:
		_remove_crack(_crack_cells.pop_front())
	_crack_cells.append(cell)
	_cliff.set_cell(cell, TILE_SOURCE_ID, CRACK_TILE)
	var world_position := _cliff.to_global(_cliff.map_to_local(cell))
	var body := StaticBody2D.new()
	body.name = "SlimeKingCrack_%d_%d" % [cell.x, cell.y]
	body.global_position = world_position
	body.set_meta("cave_crack_cell", cell)
	var collision := CollisionShape2D.new()
	var collision_shape := RectangleShape2D.new()
	collision_shape.size = Vector2(TILE_SIZE) * 0.9
	collision.shape = collision_shape
	body.add_child(collision)
	add_child(body)
	_crack_bodies[cell] = body
	if _player != null and _cliff.local_to_map(_cliff.to_local(_player.global_position)) == cell:
		_eject_player_from_crack(cell)

func _eject_player_from_crack(cell: Vector2i) -> void:
	if _player == null:
		return
	var safe_cell := _find_nearest_safe_cell(cell)
	_player.global_position = _cliff.to_global(_cliff.map_to_local(safe_cell))
	if _player.has_method("apply_taro_night_stun"):
		_player.call("apply_taro_night_stun", 0.5)

func _find_nearest_safe_cell(origin: Vector2i) -> Vector2i:
	for radius in range(1, 16):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				if abs(x) != radius and abs(y) != radius:
					continue
				var candidate := origin + Vector2i(x, y)
				if not _crack_cells.has(candidate) and _cliff.get_cell_source_id(candidate) == -1:
					return candidate
	return origin + Vector2i.DOWN

func _set_cliff_tile(world_position: Vector2, atlas_coordinate: Vector2i) -> void:
	var cell := _cliff.local_to_map(_cliff.to_local(world_position))
	_cliff.set_cell(cell, TILE_SOURCE_ID, atlas_coordinate)

func _remember_gate_cell(world_position: Vector2) -> void:
	var cell := _cliff.local_to_map(_cliff.to_local(world_position))
	if _gate_original_cells.has(cell):
		return
	_gate_original_cells[cell] = {
		"source": _cliff.get_cell_source_id(cell),
		"atlas": _cliff.get_cell_atlas_coords(cell),
		"alternative": _cliff.get_cell_alternative_tile(cell),
	}

func _open_gate() -> void:
	if not _gate_closed:
		return
	_gate_closed = false
	if _gate_body != null and is_instance_valid(_gate_body):
		_gate_body.queue_free()
	_gate_body = null
	if _cliff != null:
		for cell_variant in _gate_original_cells:
			var cell := cell_variant as Vector2i
			var original: Dictionary = _gate_original_cells[cell]
			var source_id := int(original.get("source", -1))
			if source_id < 0:
				_cliff.erase_cell(cell)
			else:
				_cliff.set_cell(cell, source_id, original.get("atlas", Vector2i.ZERO) as Vector2i, int(original.get("alternative", 0)))
	_gate_original_cells.clear()
	global.queue_tutorial_text("The Slime King's seal crumbles. The cave exit is open.")

func _remove_crack(cell: Vector2i) -> void:
	_cliff.erase_cell(cell)
	var body := _crack_bodies.get(cell) as StaticBody2D
	if body != null and is_instance_valid(body):
		body.queue_free()
	_crack_bodies.erase(cell)

func _boss_is_alive() -> bool:
	if _boss_root == null or not is_instance_valid(_boss_root):
		return false
	var boss := _boss_root.get_node_or_null("Rimuru")
	if boss == null:
		boss = _boss_root
	return not boss.has_method("is_alive") or bool(boss.call("is_alive"))
