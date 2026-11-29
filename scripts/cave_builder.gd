extends Node2D

## Underground is an intentionally blank map workspace.  Paint the ground,
## cliff and ysort TileMapLayers with the supplied cave atlas in the editor.
const PLAYER_SCENE := preload("res://scenes/player.tscn")
const CAVE_BOSS_ARENA_SCRIPT := preload("res://scripts/cave_boss_arena.gd")
const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const SCENE_TRANSITION_SCRIPT := preload("res://scripts/scene_transition.gd")
const CAVE_TILE_SIZE := Vector2(16.0, 16.0)
const FOG_ESCAPE_ATLAS := preload("res://art/Cutscenes/generated/fog_escape_atlas.png")
const CUTSCENE_FRAME_SIZE := Vector2(128.0, 128.0)

var _player: CharacterBody2D
var _boss_arena: Node2D
var _foggy_valley_teleporter: Area2D
var _teleporter_busy := false

func _ready() -> void:
	_setup_terrain_collision()
	_spawn_player()
	_setup_boss_arena()
	_setup_foggy_valley_teleporter()
	call_deferred("_show_arrival")

func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.name = "player"
	_player.position = (get_node_or_null("CaveWakeSpawn") as Node2D).position
	var ysort := get_node_or_null("ysort") as Node
	(ysort if ysort != null else self).add_child(_player)
	var camera := Camera2D.new()
	camera.name = "CaveCamera"
	camera.zoom = Vector2(2.25, 2.25)
	camera.limit_left = -120
	camera.limit_top = -80
	camera.limit_right = 1100
	camera.limit_bottom = 640
	_player.add_child(camera)

func _show_arrival() -> void:
	await get_tree().create_timer(0.5).timeout
	global.queue_tutorial_text("You wake beneath the forest. The underground lies silent around you.")

func _setup_boss_arena() -> void:
	var cliff := get_node_or_null("cliff") as TileMapLayer
	var boss := get_node_or_null("ysort/SlimeKing") as Node2D
	var trigger := get_node_or_null("BossRoomTrigger") as Area2D
	var gate_anchor := get_node_or_null("BossGateAnchor") as Marker2D
	if _player == null or cliff == null or boss == null or trigger == null or gate_anchor == null:
		return
	# The trigger is gameplay-only: it detects players but never blocks them.
	trigger.collision_layer = 0
	trigger.collision_mask = PHYSICS_LAYERS.PLAYER
	trigger.monitoring = true
	_boss_arena = Node2D.new()
	_boss_arena.name = "SlimeKingArenaController"
	_boss_arena.set_script(CAVE_BOSS_ARENA_SCRIPT)
	add_child(_boss_arena)
	_boss_arena.call("configure", _player, cliff, boss, trigger, gate_anchor)

func _setup_foggy_valley_teleporter() -> void:
	var marker := get_node_or_null("ExitToFoggyCoastMarker") as Marker2D
	if marker == null:
		return
	_foggy_valley_teleporter = Area2D.new()
	# This is intentionally invisible: stepping into the carved exit starts the cutscene.
	_foggy_valley_teleporter.name = "FoggyValleyExit"
	_foggy_valley_teleporter.global_position = marker.global_position
	_foggy_valley_teleporter.collision_layer = 0
	_foggy_valley_teleporter.collision_mask = PHYSICS_LAYERS.PLAYER
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 28.0
	shape.shape = circle
	_foggy_valley_teleporter.add_child(shape)
	add_child(_foggy_valley_teleporter)
	_foggy_valley_teleporter.body_entered.connect(_on_foggy_valley_teleporter_entered)

func _on_foggy_valley_teleporter_entered(body: Node2D) -> void:
	if _teleporter_busy or body != _player:
		return
	if not bool(global.get("rimuru_phase3_defeated")):
		global.queue_tutorial_text("The way out is sealed by the Slime King.")
		return
	if not _player.has_method("has_bracelet_of_devastation_equipped") or not bool(_player.call("has_bracelet_of_devastation_equipped")):
		global.queue_tutorial_text("Equip the Bracelet of Devastation in Accessories before leaving the cave.")
		return
	_teleporter_busy = true
	global.queue_tutorial_text("The Bracelet answers. The fog closes around you.")
	await _play_fog_escape_cutscene()
	var transition := SCENE_TRANSITION_SCRIPT.new()
	get_tree().root.add_child(transition)
	if transition.has_method("start"):
		transition.start("res://scenes/World/World.tscn")
	else:
		get_tree().change_scene_to_file.call_deferred("res://scenes/World/World.tscn")

func _play_fog_escape_cutscene() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("apply_taro_night_stun"):
		_player.call("apply_taro_night_stun", 3.0)
	var cutscene := CanvasLayer.new()
	cutscene.name = "FogEscapeCutscene"
	cutscene.layer = 250
	add_child(cutscene)
	await get_tree().process_frame
	var viewport_size := get_viewport().get_visible_rect().size
	# First cut all view of the cave. The fog sequence begins only after the
	# screen has reached black, then the darkness recedes into rolling mist.
	var black := ColorRect.new()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.0, 0.0, 0.0, 0.0)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutscene.add_child(black)
	# The animated wisps carry the pixel detail, while this layer guarantees that
	# the final frame is true full-screen fog rather than transparent gaps.
	var fog_fill := ColorRect.new()
	fog_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_fill.color = Color(0.47, 0.64, 0.69, 0.0)
	fog_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutscene.add_child(fog_fill)
	var fog := Sprite2D.new()
	fog.name = "FogFrames"
	fog.centered = true
	fog.position = viewport_size * 0.5
	fog.scale = Vector2(viewport_size.x / CUTSCENE_FRAME_SIZE.x, viewport_size.y / CUTSCENE_FRAME_SIZE.y)
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cutscene.add_child(fog)
	var fade_to_black := create_tween()
	fade_to_black.tween_property(black, "color:a", 1.0, 0.32)
	await fade_to_black.finished
	await get_tree().create_timer(0.12).timeout
	var reveal_animation := create_tween()
	reveal_animation.tween_property(black, "color:a", 0.10, 0.20)
	await reveal_animation.finished
	for frame_index in range(8):
		fog.texture = _cutscene_atlas_frame(FOG_ESCAPE_ATLAS, frame_index)
		# 0% to 100% opaque: the last fog frame covers every pixel of the view.
		fog_fill.color.a = float(frame_index + 1) / 8.0
		await get_tree().create_timer(0.23).timeout
	await get_tree().create_timer(0.18).timeout
	cutscene.queue_free()

func _cutscene_atlas_frame(atlas_texture: Texture2D, frame_index: int) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = atlas_texture
	frame.region = Rect2(float(clampi(frame_index, 0, 7)) * CUTSCENE_FRAME_SIZE.x, 0.0, CUTSCENE_FRAME_SIZE.x, CUTSCENE_FRAME_SIZE.y)
	frame.filter_clip = true
	return frame

func _setup_terrain_collision() -> void:
	# The hand-drawn CollisionPolygon2D in the old scene was self-intersecting and
	# sat below a Node2D, so Godot could not use it as world collision.  Every
	# painted cliff cell now becomes a reliable, merged StaticBody2D wall instead.
	var legacy_polygon := get_node_or_null("underground collision") as CollisionPolygon2D
	if legacy_polygon != null:
		legacy_polygon.queue_free()
	var cliff := get_node_or_null("cliff") as TileMapLayer
	if cliff == null:
		return
	var wall_body := StaticBody2D.new()
	wall_body.name = "UndergroundTerrainCollision"
	wall_body.collision_layer = PHYSICS_LAYERS.WORLD
	wall_body.collision_mask = PHYSICS_LAYERS.PLAYER | PHYSICS_LAYERS.ACTORS
	add_child(wall_body)

	var occupied: Dictionary = {}
	for cell in cliff.get_used_cells():
		occupied[cell] = true
	var rows: Dictionary = {}
	for cell in occupied:
		if not rows.has(cell.y):
			rows[cell.y] = []
		rows[cell.y].append(cell.x)
	for y_value in rows:
		var xs: Array = rows[y_value]
		xs.sort()
		var start_x := int(xs[0])
		var previous_x := start_x
		for index in range(1, xs.size() + 1):
			var current_x := int(xs[index]) if index < xs.size() else previous_x + 2
			if current_x == previous_x + 1:
				previous_x = current_x
				continue
			_add_wall_segment(wall_body, cliff, start_x, previous_x, int(y_value))
			start_x = current_x
			previous_x = current_x

func _add_wall_segment(body: StaticBody2D, tilemap: TileMapLayer, start_x: int, end_x: int, y_value: int) -> void:
	var middle_cell := Vector2i(int((start_x + end_x) / 2), y_value)
	var world_center := tilemap.to_global(tilemap.map_to_local(middle_cell))
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(float(end_x - start_x + 1) * CAVE_TILE_SIZE.x, CAVE_TILE_SIZE.y)
	shape.shape = rectangle
	shape.global_position = world_center
	body.add_child(shape)
