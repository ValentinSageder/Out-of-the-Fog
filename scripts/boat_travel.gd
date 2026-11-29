extends Node2D

## Keeps boat movement and fishing tied to painted water cells in the World map.
const FISHER_SCENE := preload("res://scenes/fishing_character.tscn")
const BOBBER_SCENE := preload("res://scenes/fishing_bobber.tscn")
const FISHING_LOOT := preload("res://scripts/fishing_loot.gd")
const FISHING_PROGRESSION := preload("res://scripts/fishing_progression.gd")
const FISH_APPROACH_SHEET := preload("res://art/fishing/fish_approach.png")
const FISHING_BAIT := preload("res://scripts/fishing_bait.gd")
const WATER_GRASS_RADIUS := 15.0
const WATER_GRASS_BOUNCE_SPEED := 135.0
const WATER_GRASS_BOUNCE_COOLDOWN := 0.28
const BOAT_ATTACK_RANGE := 54.0
const BOAT_ATTACK_COOLDOWN := 0.48
const CAST_FLIGHT_SECONDS := 0.72
const FISH_APPROACH_SECONDS := 0.95

var _player: CharacterBody2D
var _water_layers: Array[TileMapLayer] = []
var _hotspots: Node2D
var _fisher: FishingCharacter
var _fishing_level_label: Label
var _bobber: FishingBobber
var _is_boating := false
var _last_facing := -1
var _last_flip := false
var _rng := RandomNumberGenerator.new()
var _bite_active := false
var _bite_approaching := false
var _approach_sprite: AnimatedSprite2D
var _approach_start := Vector2.ZERO
var _approach_tween: Tween
var _casting_windup := false
var _is_reeling := false
var _cast_token := 0
var _cast_target := Vector2.ZERO
var _cast_origin := Vector2.ZERO
var _cast_line_progress := 0.0
var _outbound_tween: Tween
var _reel_tween: Tween
var _cast_hotspot := false
var _cast_bait: Dictionary = {}
var _cast_whirlpool_bonus: Dictionary = {}
var _last_catch_id := ""
var _last_grass_bounce_at := -1.0
var _next_boat_attack_at := 0.0

func _init() -> void:
	process_priority = -10
	z_index = 4
	_rng.randomize()

func configure(player: Node2D, water_layers: Array[TileMapLayer], hotspots: Node2D = null) -> void:
	_player = player as CharacterBody2D
	_water_layers = water_layers
	_hotspots = hotspots
	if _player == null or _water_layers.is_empty():
		return
	_fisher = FISHER_SCENE.instantiate() as FishingCharacter
	_fisher.name = "BoatFisher"
	_player.add_child(_fisher)
	_fisher.hide()
	_fishing_level_label = Label.new()
	_fishing_level_label.name = "FishingLevelLabel"
	_fishing_level_label.position = Vector2(-34.0, -43.0)
	_fishing_level_label.add_theme_font_size_override("font_size", 8)
	_fishing_level_label.add_theme_color_override("font_color", Color(0.89, 0.96, 1.0))
	_fishing_level_label.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16))
	_fishing_level_label.add_theme_constant_override("outline_size", 2)
	_fishing_level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fisher.add_child(_fishing_level_label)
	_update_fishing_level_label()

func _physics_process(_delta: float) -> void:
	if _player == null or _water_layers.is_empty() or not is_instance_valid(_player):
		return
	var direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var near_water := _is_water_near(_player.global_position)
	var approaching_water := direction.length_squared() > 0.01 and _is_water_at(_player.global_position + direction.normalized() * 16.0)
	var should_boat := near_water or approaching_water
	if should_boat != _is_boating:
		_set_boating(should_boat)
	if _is_boating:
		_update_fisher(direction)

func _process(delta: float) -> void:
	if _bobber != null and is_instance_valid(_bobber):
		if not _bobber.is_casting() and not _is_reeling and _hotspots != null and is_instance_valid(_hotspots):
			var drifted: Vector2 = _hotspots.call("advance_bobber_in_whirlpool", _bobber.global_position, delta)
			if _is_water_at(drifted):
				_bobber.global_position = drifted
				_cast_target = drifted
				if not _cast_hotspot and bool(_hotspots.call("is_hotspot_at", drifted)):
					_cast_hotspot = true
					_hotspots.call("highlight_at", drifted)
		queue_redraw()
	if _is_boating:
		_update_fishing_level_label()

func _update_fishing_level_label() -> void:
	if _fishing_level_label == null or _player == null:
		return
	var level := int(_player.get("fishing_level"))
	var text_value := "ANGEL Lv.%d MAX" % level if level >= FISHING_PROGRESSION.MAX_LEVEL else "ANGEL Lv.%d %d/%d XP" % [level, int(_player.get("fishing_xp")), FISHING_PROGRESSION.xp_required(level)]
	if _player.has_method("get_active_fishing_bait_id"):
		var bait_id := String(_player.call("get_active_fishing_bait_id"))
		if not bait_id.is_empty():
			text_value += " | %s" % String(FISHING_BAIT.get_data(bait_id).get("name", "Köder"))
	if _fishing_level_label.text != text_value:
		_fishing_level_label.text = text_value

func _draw() -> void:
	var points := _get_render_line_points()
	if points.size() < 2:
		return
	draw_polyline(points, Color(0.01, 0.015, 0.025, 0.95), 1.2, true)

func _get_line_points() -> PackedVector2Array:
	if _bobber == null or not is_instance_valid(_bobber) or _player == null or not is_instance_valid(_player):
		return PackedVector2Array()
	return PackedVector2Array([to_local(_player.global_position + Vector2(0.0, -10.0)), to_local(_bobber.global_position)])

func _get_render_line_points() -> PackedVector2Array:
	var endpoints := _get_line_points()
	if endpoints.size() != 2:
		return endpoints
	var start := endpoints[0]
	var finish := endpoints[1]
	var chord := finish - start
	if chord.length_squared() < 1.0:
		return endpoints
	var curve := PackedVector2Array()
	var cast_flight := _bobber.is_casting() and not _is_reeling
	var side := Vector2.UP if absf(chord.x) >= absf(chord.y) else (Vector2.RIGHT if chord.y < 0.0 else Vector2.LEFT)
	var whip := minf(17.0, chord.length() * 0.27) * sin(_cast_line_progress * PI) if cast_flight else 0.0
	var sag := 0.0 if cast_flight else minf(3.0, chord.length() * 0.045)
	var control_a := start + chord * 0.22 + side * whip * 0.65 + Vector2.DOWN * sag
	var control_b := start + chord * 0.72 + side * whip + Vector2.DOWN * sag
	for step in range(17):
		var t := float(step) / 16.0
		curve.append(start.bezier_interpolate(control_a, control_b, finish, t))
	return curve

func _is_water_at(world_position: Vector2) -> bool:
	for layer in _water_layers:
		if not is_instance_valid(layer):
			continue
		var cell := layer.local_to_map(layer.to_local(world_position))
		if layer.get_cell_source_id(cell) < 0:
			continue
		var atlas := layer.get_cell_atlas_coords(cell)
		if atlas.y >= 0 and atlas.y <= 3:
			return true
	return false

func _is_water_near(world_position: Vector2) -> bool:
	for offset in [Vector2.ZERO, Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
		if _is_water_at(world_position + offset):
			return true
	return false

func apply_water_grass_bounce(position: Vector2, movement_velocity: Vector2, delta: float) -> Vector2:
	if not _is_boating or movement_velocity.length_squared() < 1.0:
		return movement_velocity
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_grass_bounce_at < WATER_GRASS_BOUNCE_COOLDOWN:
		return movement_velocity
	var next_position := position + movement_velocity * delta
	for layer in _water_layers:
		if not is_instance_valid(layer):
			continue
		var map_cell := layer.local_to_map(layer.to_local(next_position))
		for y in range(map_cell.y - 2, map_cell.y + 2):
			for x in range(map_cell.x - 2, map_cell.x + 2):
				var anchor := Vector2i(x, y)
				if not _is_water_grass_anchor(layer, anchor):
					continue
				var center := layer.to_global(layer.map_to_local(anchor)) + Vector2(8.0, 8.0)
				var away := next_position - center
				if away.length_squared() > WATER_GRASS_RADIUS * WATER_GRASS_RADIUS:
					continue
				var normal := away.normalized() if away.length_squared() > 0.01 else -movement_velocity.normalized()
				if movement_velocity.dot(normal) >= -1.0:
					continue
				_last_grass_bounce_at = now
				if _fisher != null and is_instance_valid(_fisher):
					_fisher.play_water_grass_bump(normal)
				return movement_velocity.bounce(normal).normalized() * maxf(WATER_GRASS_BOUNCE_SPEED, movement_velocity.length())
	return movement_velocity

func apply_hotspot_current(position: Vector2, movement_velocity: Vector2, delta: float) -> Vector2:
	if not _is_boating or _hotspots == null or not is_instance_valid(_hotspots):
		return movement_velocity
	return _hotspots.call("apply_whirlpool_current", position, movement_velocity, delta)

func get_hotspot_stamina_drain_at(position: Vector2) -> float:
	if not _is_boating or _hotspots == null or not is_instance_valid(_hotspots):
		return 0.0
	return float(_hotspots.call("get_stamina_drain_at", position))

func _is_water_grass_anchor(layer: TileMapLayer, anchor: Vector2i) -> bool:
	return layer.get_cell_atlas_coords(anchor) == Vector2i(4, 0) \
		and layer.get_cell_atlas_coords(anchor + Vector2i.RIGHT) == Vector2i(5, 0) \
		and layer.get_cell_atlas_coords(anchor + Vector2i.DOWN) == Vector2i(4, 1) \
		and layer.get_cell_atlas_coords(anchor + Vector2i.ONE) == Vector2i(5, 1)

func _set_boating(active: bool) -> void:
	_is_boating = active
	_player.call("set_boat_mode", active, self)
	_fisher.visible = active
	var land_sprite := _player.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if land_sprite != null:
		land_sprite.visible = not active
	if not active:
		_last_facing = -1
		_cancel_cast()

func _update_fisher(direction: Vector2) -> void:
	var facing := FishingCharacter.Facing.FRONT
	var flip := false
	if absf(direction.x) > absf(direction.y):
		facing = FishingCharacter.Facing.SIDE
		flip = direction.x < 0.0
	elif direction.y < 0.0:
		facing = FishingCharacter.Facing.BACK
	if direction.length_squared() <= 0.01:
		match String(_player.get("current_dir")):
			"left":
				facing = FishingCharacter.Facing.SIDE
				flip = true
			"right":
				facing = FishingCharacter.Facing.SIDE
			"up": facing = FishingCharacter.Facing.BACK
	if facing != _last_facing or flip != _last_flip:
		_fisher.set_facing(facing, flip)
		_last_facing = facing
		_last_flip = flip
	_fisher.play_fishing_motion(direction.length_squared() > 0.01)

func cast_line() -> void:
	if not _is_boating or _player == null:
		return
	if _is_reeling:
		return
	if _bite_active:
		_reel_in()
		return
	if _bobber != null:
		_retract_line()
		return
	if _try_attack_fished_enemy():
		return
	if _casting_windup:
		_cancel_cast()
		return
	var direction := Vector2.DOWN
	match String(_player.get("current_dir")):
		"left": direction = Vector2.LEFT
		"right": direction = Vector2.RIGHT
		"up": direction = Vector2.UP
	var target := _player.global_position + direction * 74.0
	if not _is_water_at(target):
		_show_feedback("Zu weit vom Wasser", Color(0.8, 0.9, 1.0))
		return
	_cast_target = target
	_cast_hotspot = _hotspots != null and is_instance_valid(_hotspots) and bool(_hotspots.call("is_hotspot_at", target))
	_cast_token += 1
	var token := _cast_token
	_casting_windup = true
	await _fisher.play_cast_motion()
	_casting_windup = false
	if token != _cast_token or not _is_boating or not _is_water_at(target):
		return
	_bobber = BOBBER_SCENE.instantiate() as FishingBobber
	_bobber.bobber_scale = Vector2.ONE
	add_child(_bobber)
	_cast_origin = _player.global_position + direction * 12.0
	_cast_line_progress = 0.0
	_bobber.global_position = _cast_origin
	_bobber.cast()
	if _cast_hotspot:
		_hotspots.call("highlight_at", target)
		_show_feedback("HOTSPOT! +10% Schatz", Color(1.0, 0.87, 0.34))
	_outbound_tween = create_tween()
	_outbound_tween.tween_method(_set_cast_arc_progress, 0.0, 1.0, CAST_FLIGHT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(CAST_FLIGHT_SECONDS + 0.02).timeout
	if token != _cast_token or not is_instance_valid(_bobber):
		return
	_bobber.land()
	_cast_bait = _player.call("consume_fishing_bait_for_cast") if _player.has_method("consume_fishing_bait_for_cast") else {}
	_cast_whirlpool_bonus = _hotspots.call("get_fishing_bonus_at", _player.global_position, _cast_target) if _hotspots != null and is_instance_valid(_hotspots) else {}
	if not _cast_bait.is_empty():
		_show_feedback("Köder: %s" % String(_cast_bait["name"]), Color(0.87, 0.96, 0.58))
	if not _cast_whirlpool_bonus.is_empty():
		_show_feedback("CARYPTIS! +Schatz +XP", Color(0.48, 0.94, 1.0))
	var fishing_level := int(_player.get("fishing_level"))
	await get_tree().create_timer(FISHING_PROGRESSION.bite_wait_seconds(_rng, fishing_level, _cast_hotspot, float(_cast_bait.get("wait_multiplier", 1.0)) * float(_cast_whirlpool_bonus.get("wait_multiplier", 1.0)))).timeout
	if token != _cast_token or not _is_boating or not is_instance_valid(_bobber) or not _is_water_at(_cast_target):
		return
	_begin_bite()

func _set_cast_arc_progress(progress: float) -> void:
	if not is_instance_valid(_bobber):
		return
	_cast_line_progress = clampf(progress, 0.0, 1.0)
	_bobber.global_position = _cast_origin.lerp(_cast_target, progress) + Vector2.UP * (sin(progress * PI) * 18.0)

func _begin_bite() -> void:
	if _bobber == null or not _is_boating or not _is_water_at(_cast_target) or _bite_active or _bite_approaching:
		return
	_bite_approaching = true
	var token := _cast_token
	_approach_start = _choose_fish_approach_start(_bobber.global_position)
	_approach_sprite = AnimatedSprite2D.new()
	_approach_sprite.name = "ApproachingFish"
	_approach_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_approach_sprite.z_index = 5
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"swim")
	frames.set_animation_speed(&"swim", 8.0)
	frames.set_animation_loop(&"swim", true)
	for frame_index in range(4):
		var frame := AtlasTexture.new()
		frame.atlas = FISH_APPROACH_SHEET
		frame.region = Rect2(frame_index * 32, 0, 32, 32)
		frames.add_frame(&"swim", frame)
	_approach_sprite.sprite_frames = frames
	add_child(_approach_sprite)
	_approach_sprite.global_position = _approach_start
	_approach_sprite.play(&"swim")
	_approach_tween = create_tween()
	_approach_tween.tween_method(_advance_fish_approach, 0.0, 1.0, FISH_APPROACH_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await _approach_tween.finished
	if token != _cast_token or not _is_boating or not is_instance_valid(_bobber):
		return
	_clear_fish_approach()
	_bite_active = true
	_bobber.trigger_catch()
	_show_feedback("CATCH! EINZIEHEN", Color(1.0, 0.91, 0.35), 2.2)
	await get_tree().create_timer(2.3).timeout
	if token == _cast_token and _bite_active:
		_show_feedback("Entwischt!", Color(0.72, 0.80, 1.0))
		_bite_active = false
		if is_instance_valid(_bobber):
			_bobber.end_bite()

func _choose_fish_approach_start(center: Vector2) -> Vector2:
	var angle := _rng.randf_range(-PI, PI)
	for radius in [70.0, 54.0, 38.0, 24.0]:
		for step in range(8):
			var point: Vector2 = center + Vector2.from_angle(angle + float(step) * TAU / 8.0) * float(radius)
			if _is_water_at(point) and _is_water_at(center.lerp(point, 0.5)):
				return point
	return center + Vector2.from_angle(angle) * 24.0

func _advance_fish_approach(progress: float) -> void:
	if _approach_sprite == null or not is_instance_valid(_approach_sprite) or _bobber == null or not is_instance_valid(_bobber):
		return
	var center := _bobber.global_position
	var wobble := Vector2.from_angle((_approach_start - center).angle() + PI * 0.5) * sin(progress * PI * 3.0) * 3.0 * (1.0 - progress)
	_approach_sprite.global_position = _approach_start.lerp(center, progress) + wobble
	_approach_sprite.modulate.a = minf(1.0, progress * 5.0) * minf(1.0, (1.0 - progress) * 7.0)

func _clear_fish_approach() -> void:
	_bite_approaching = false
	if _approach_tween != null and _approach_tween.is_running():
		_approach_tween.kill()
	_approach_tween = null
	if _approach_sprite != null and is_instance_valid(_approach_sprite):
		_approach_sprite.queue_free()
	_approach_sprite = null

func _reel_in() -> void:
	_bite_active = false
	if _player == null or not _is_water_at(_cast_target):
		_cancel_cast()
		return
	var fishing_level := int(_player.get("fishing_level"))
	var whirlpool_bonus: Dictionary = _hotspots.call("get_fishing_bonus_at", _player.global_position, _cast_target) if _hotspots != null and is_instance_valid(_hotspots) else {}
	var sea_creature := FISHING_PROGRESSION.roll_sea_creature(_rng, fishing_level, _cast_hotspot, float(_cast_bait.get("sea_creature_bonus", 0.0)) + float(whirlpool_bonus.get("sea_creature_bonus", 0.0)))
	if not sea_creature.is_empty() and _spawn_sea_creature(sea_creature):
		_last_catch_id = ""
		_player.call("record_fishing_enemy", sea_creature, float(_cast_bait.get("xp_multiplier", 1.0)) * float(whirlpool_bonus.get("xp_multiplier", 1.0)))
		_show_feedback("%s aus der Tiefe!" % String(sea_creature["name"]), Color(1.0, 0.46, 0.4))
		_retract_line()
		return
	var better_water := _is_better_water_at(_cast_target)
	var catch_data := FISHING_LOOT.roll(_rng, int(_player.get("fishing_successful_catches")), int(_player.get("fishing_treasure_misses")), int(_player.get("fishing_legendary_misses")), better_water, _cast_hotspot, float(_cast_bait.get("treasure_bonus", 0.0)) + float(whirlpool_bonus.get("treasure_bonus", 0.0)), float(_cast_bait.get("legendary_weight_multiplier", 1.0)) * float(whirlpool_bonus.get("legendary_multiplier", 1.0)))
	var item_id := String(catch_data["id"])
	if _player.call("record_fishing_catch", item_id, float(_cast_bait.get("xp_multiplier", 1.0)) * float(whirlpool_bonus.get("xp_multiplier", 1.0))):
		_last_catch_id = item_id
		_show_catch_preview(item_id, catch_data)
	_retract_line()

func _spawn_sea_creature(creature_data: Dictionary) -> bool:
	var scene := load(String(creature_data.get("scene", ""))) as PackedScene
	var parent := _player.get_parent() as Node2D
	if scene == null or parent == null:
		return false
	var enemy := scene.instantiate() as Node2D
	if enemy == null:
		return false
	parent.add_child(enemy)
	enemy.global_position = _cast_target
	enemy.set_meta(&"fished_sea_creature", true)
	return true

func _try_attack_fished_enemy() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var closest: Node2D
	var closest_distance := BOAT_ATTACK_RANGE * BOAT_ATTACK_RANGE
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		var enemy := node as Node2D
		if enemy == null or not enemy.has_meta(&"fished_sea_creature") or not is_instance_valid(enemy):
			continue
		if enemy.has_method("is_alive") and not enemy.is_alive():
			continue
		var distance := _player.global_position.distance_squared_to(enemy.global_position)
		if distance < closest_distance:
			closest = enemy
			closest_distance = distance
	if closest == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now < _next_boat_attack_at:
		return true
	_next_boat_attack_at = now + BOAT_ATTACK_COOLDOWN
	var payload: Dictionary = _player.call("make_damage_payload", closest, 0, 26.0)
	_player.call("_apply_healer_attack_damage_bonus", payload)
	_player.call("_apply_damage_payload_with_ferocity_and_get_dealt", closest, payload)
	_player.call("_play_sword_slash_sound")
	_fisher.play_cast_motion()
	return true

func attack_fished_enemy() -> bool:
	return _try_attack_fished_enemy()

func _retract_line() -> void:
	if _bobber == null or not is_instance_valid(_bobber) or _is_reeling:
		return
	_is_reeling = true
	_bite_active = false
	_clear_fish_approach()
	_cast_token += 1
	var token := _cast_token
	if _outbound_tween != null and _outbound_tween.is_running():
		_outbound_tween.kill()
	_outbound_tween = null
	_reel_tween = create_tween()
	_reel_tween.tween_property(_bobber, "global_position", _player.global_position + Vector2(0.0, -10.0), 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.25).timeout
	if token == _cast_token:
		_cancel_cast()

func _show_catch_preview(item_id: String, catch_data: Dictionary) -> void:
	var preview := Node2D.new()
	preview.z_index = 22
	add_child(preview)
	preview.global_position = _cast_target + Vector2(0, -18)
	var icon := Sprite2D.new()
	icon.texture = FISHING_LOOT.get_icon(item_id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.scale = Vector2(0.45, 0.45)
	preview.add_child(icon)
	var name_label := Label.new()
	name_label.text = String(catch_data["name"])
	name_label.position = Vector2(9, -6)
	name_label.add_theme_font_size_override("font_size", 8)
	name_label.add_theme_color_override("font_color", FISHING_LOOT.get_rarity_color(int(catch_data["tier"])))
	name_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.06, 0.95))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 1)
	preview.add_child(name_label)
	var tween := create_tween()
	tween.tween_property(preview, "position:y", preview.position.y - 12.0, 1.4)
	tween.parallel().tween_property(preview, "modulate:a", 0.0, 1.4)
	tween.tween_callback(preview.queue_free)

func _is_better_water_at(world_position: Vector2) -> bool:
	for layer in _water_layers:
		if not is_instance_valid(layer) or layer.name != "water_better":
			continue
		var cell := layer.local_to_map(layer.to_local(world_position))
		return layer.get_cell_source_id(cell) >= 0 and layer.get_cell_atlas_coords(cell).y <= 3
	return false

func _cancel_cast() -> void:
	_cast_token += 1
	_bite_active = false
	_clear_fish_approach()
	_casting_windup = false
	_is_reeling = false
	_cast_line_progress = 0.0
	_cast_hotspot = false
	_cast_bait = {}
	_cast_whirlpool_bonus = {}
	if _outbound_tween != null and _outbound_tween.is_running():
		_outbound_tween.kill()
	_outbound_tween = null
	if _reel_tween != null and _reel_tween.is_running():
		_reel_tween.kill()
	_reel_tween = null
	if _bobber != null and is_instance_valid(_bobber):
		_bobber.queue_free()
	_bobber = null
	queue_redraw()

func _show_feedback(message: String, color: Color, duration: float = 1.2) -> void:
	var label := Label.new()
	label.text = message
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.09, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_font_size_override("font_size", 10)
	label.z_index = 20
	add_child(label)
	label.global_position = (_bobber.global_position if _bobber != null else _cast_target) + Vector2(-35, -26)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 12.0, duration)
	tween.parallel().tween_property(label, "modulate:a", 0.0, duration)
	tween.tween_callback(label.queue_free)
