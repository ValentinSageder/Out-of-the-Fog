extends Area2D

## Gail's forest tutorial body and her optional Fog Valley encounter body.
const TALK_DISTANCE := 74.0
const CAVE_COLLAPSE_LEVEL := 3
const FOLLOW_DISTANCE := 30.0
const FOLLOW_SPEED := 58.0
const RETURN_TO_SPAWN_DISTANCE := 520.0
const AURA_RANGE := 104.0
const AURA_COOLDOWN := 1.65
const GAIL_SHEET: Texture2D = preload("res://art/LoreNPC/generated/gail_hooded_bluesword_sheet.png")
const GAIL_FRAME_SIZE := Vector2(160.0, 160.0)
const HEAL_POTIONS_TEXTURE := preload("res://art/mystic_woods_free_2/sprites/objects/Heal-Potions.png")
const TARO_SWORD_TEXTURE := preload("res://art/mystic_woods_free_2/sprites/characters/Taro_sword.png")
const SMALL_HEAL_POTION_REGION := Rect2(18, 28, 8, 15)
const TARO_SWORD_REGION := Rect2(11, 151, 24, 37)

var _player: Node2D
var _hint: Label
var _collapse_started := false
var _rescue_running := false
var _aura_cooldown_left := 0.0
var _aura_flash := 0.0
var _turn_pause_left := 0.0
@export var fog_valley_encounter := false

var _gail_sprite: AnimatedSprite2D
var _spawn_position := Vector2.ZERO
var _wander_target := Vector2.ZERO
var _next_wander_target_at := 0.0
var _facing_direction := "down"

func _ready() -> void:
	add_to_group("friendly_npc")
	_spawn_position = global_position
	queue_redraw()
	_hint = Label.new()
	_hint.position = Vector2(-50, -62)
	_hint.size = Vector2(100, 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.text = "Gail"
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", Color(0.93, 0.88, 0.68, 1.0))
	add_child(_hint)
	_setup_gail_sprite()
	if not fog_valley_encounter:
		call_deferred("_begin_rescue_when_ready")

func _setup_gail_sprite() -> void:
	var frames := SpriteFrames.new()
	var animation_tiles := {
		# Rows 0-3 are Gail's front, right, back and left walk cycles.
		&"walk_down": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)],
		&"walk_right": [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)],
		&"walk_up": [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
		&"walk_left": [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3)],
		# The fifth row contains Gail's supplied blue-sword action. It has the
		# same transparent padding as the movement frames, so no neighbouring
		# frame can leak into the animation.
		&"sword_right": [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4)],
		&"sword_left": [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4)],
		&"sword_up": [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4)],
		&"sword_down": [Vector2i(0, 4), Vector2i(1, 4), Vector2i(2, 4)],
	}
	for animation_name in animation_tiles:
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, 7.0 if String(animation_name).begins_with("walk") else 12.0)
		frames.set_animation_loop(animation_name, String(animation_name).begins_with("walk"))
		for tile_coords: Vector2i in animation_tiles[animation_name]:
			frames.add_frame(animation_name, _gail_tile(tile_coords.x, tile_coords.y))
	var sprite := AnimatedSprite2D.new()
	sprite.name = "GailSprite"
	sprite.sprite_frames = frames
	sprite.animation = &"walk_down"
	# Gail now uses the supplied hooded blue-sword sprite sheet directly. A 160px
	# source frame is reduced to the same visual height as the 48px world actors.
	# Keep Gail deliberately compact beside the 48px player: about half of her
	# previous in-world size, while the padded source frames stay readable.
	sprite.position = Vector2(0, -8)
	sprite.scale = Vector2(0.17, 0.17)
	sprite.z_index = 4
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play()
	sprite.pause()
	_gail_sprite = sprite

func _gail_tile(tile_x: int, tile_y: int) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = GAIL_SHEET
	tile.region = Rect2(Vector2(tile_x, tile_y) * GAIL_FRAME_SIZE, GAIL_FRAME_SIZE)
	tile.filter_clip = true
	return tile

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_find_player()
		return
	if fog_valley_encounter:
		_hint.visible = _player.global_position.distance_to(global_position) <= TALK_DISTANCE
		return
	if global.gail_tutorial_stage == 1 and global.tutorial_slime_killed:
		global.gail_tutorial_stage = 2
		global.queue_tutorial_text("Gail: Good. Open the Book of Necron and choose Skill Tree. Your spirit grows with every level.")
	elif global.gail_tutorial_stage == 2 and _player.has_method("_get_inventory_item_count") and int(_player.call("_get_inventory_item_count", "deer_meat")) > 0:
		global.gail_tutorial_stage = 3
		global.queue_tutorial_text("Gail: Deer meat—well hunted. Open Inventory to inspect, use and equip what you carry.")
	elif global.gail_tutorial_stage == 3 and int(_player.get("level")) >= CAVE_COLLAPSE_LEVEL:
		global.gail_tutorial_stage = 4
		global.queue_tutorial_text("Gail: The third mark of strength is yours. Follow me—there is something beneath these woods.")
	_update_follow_player(delta)
	_update_aura(delta)
	_hint.visible = _player.global_position.distance_to(global_position) <= TALK_DISTANCE

func _update_follow_player(delta: float) -> void:
	if not global.gail_intro_complete or _rescue_running or _collapse_started:
		return
	# Gail stays close, but chooses a new little position around the player from
	# time to time so she feels like a companion rather than an attached marker.
	var desired_position := _spawn_position
	if _player.global_position.distance_to(_spawn_position) <= RETURN_TO_SPAWN_DISTANCE:
		var now := Time.get_ticks_msec() / 1000.0
		if now >= _next_wander_target_at or _wander_target.distance_to(_player.global_position) > 96.0:
			var angle := randf_range(0.0, TAU)
			_wander_target = _player.global_position + Vector2.RIGHT.rotated(angle) * randf_range(18.0, 42.0)
			_next_wander_target_at = now + randf_range(0.8, 1.9)
		desired_position = _wander_target
	if global_position.distance_to(desired_position) <= FOLLOW_DISTANCE:
		_set_gail_animation(false)
		return
	var movement := desired_position - global_position
	if _turn_pause_left > 0.0:
		_turn_pause_left = maxf(0.0, _turn_pause_left - delta)
		_set_gail_animation(false)
		return
	_set_gail_animation(true, movement)
	global_position = global_position.move_toward(desired_position, FOLLOW_SPEED * maxf(delta, 0.0))
	if randf() < delta * 0.16:
		_turn_pause_left = 0.28

func _update_aura(delta: float) -> void:
	_aura_cooldown_left = maxf(0.0, _aura_cooldown_left - delta)
	_aura_flash = maxf(0.0, _aura_flash - delta * 1.9)
	if _gail_sprite != null and is_instance_valid(_gail_sprite):
		_gail_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.72, 0.85, 1.0, 1.0), _aura_flash * 0.45)
	if _aura_cooldown_left > 0.0 or not global.gail_intro_complete or _rescue_running or _collapse_started:
		return
	var target := _nearest_slime_in_aura()
	if target == null:
		return
	_aura_cooldown_left = AURA_COOLDOWN
	_aura_flash = 1.0
	_turn_pause_left = 0.42
	_facing_direction = _direction_name_for(target.global_position - global_position)
	_play_gail_throw_animation()
	# Gail's aura is deliberately overwhelming for regular slimes; using Gail
	# as the player-team source still awards normal kills and loot correctly.
	target.call("take_damage", {"source": self, "base_damage": 999999, "is_crit": true})
	queue_redraw()

func _nearest_slime_in_aura() -> Node2D:
	var nearest: Node2D
	var nearest_distance := AURA_RANGE
	for candidate in get_tree().get_nodes_in_group("damageable_enemy"):
		if not (candidate is Node2D) or not is_instance_valid(candidate):
			continue
		if not candidate.has_method("_is_any_slime_enemy") or not bool(candidate.call("_is_any_slime_enemy")):
			continue
		var enemy := candidate as Node2D
		var distance := global_position.distance_to(enemy.global_position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest

func get_team() -> StringName:
	return &"player"

func _set_gail_animation(walking: bool, movement: Vector2 = Vector2.ZERO) -> void:
	if _gail_sprite == null or not is_instance_valid(_gail_sprite):
		return
	if movement.length_squared() > 0.001:
		_facing_direction = _direction_name_for(movement)
	var target := StringName("walk_%s" % _facing_direction)
	_gail_sprite.flip_h = false
	if _gail_sprite.animation != target:
		_gail_sprite.play(target)
	if walking:
		if not _gail_sprite.is_playing():
			_gail_sprite.play(target)
	else:
		_gail_sprite.pause()
		_gail_sprite.frame = 0

func _direction_name_for(movement: Vector2) -> String:
	if absf(movement.x) > absf(movement.y):
		return "right" if movement.x > 0.0 else "left"
	return "down" if movement.y > 0.0 else "up"

func _input(event: InputEvent) -> void:
	if event == null or _collapse_started or _player == null or not is_instance_valid(_player):
		return
	if _player.global_position.distance_to(global_position) > TALK_DISTANCE:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_talk()
		get_viewport().set_input_as_handled()

func _talk() -> void:
	if fog_valley_encounter:
		global.queue_tutorial_text("Gail: The Fog Valley hides the old mountain road. My blade, Deepforge, was smithed in the depths beneath those peaks.")
		return
	match global.gail_tutorial_stage:
		2:
			global.queue_tutorial_text("Gail: Seek a deer among the old trees. Its meat will sustain you; then let the Inventory show what your hands now carry.")
		3:
			global.queue_tutorial_text("Gail: Keep to the path, young wanderer. When the third mark of strength is yours, return to me.")
		4:
			_begin_collapse()

func _begin_rescue_when_ready() -> void:
	if global.gail_intro_complete or global.gail_tutorial_stage > 0:
		return
	for _attempt in range(12):
		_find_player()
		if _player != null and is_instance_valid(_player):
			_play_rescue_cutscene()
			return
		await get_tree().process_frame

func _play_rescue_cutscene() -> void:
	if _rescue_running or _player == null:
		return
	_rescue_running = true
	_hint.visible = false
	var player_physics_enabled := _player.is_physics_processing()
	_player.set_physics_process(false)
	_player.set("velocity", Vector2.ZERO)
	_player.rotation = PI * 0.5
	var approach := _player.global_position + Vector2(34, 12)
	var walk := create_tween()
	walk.tween_property(self, "global_position", approach, 0.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await walk.finished
	_play_gail_throw_animation()
	await get_tree().create_timer(0.14).timeout
	_throw_healing_potion()
	await get_tree().create_timer(0.56).timeout
	_set_gail_animation(false)
	_player.rotation = 0.0
	_player.set_physics_process(player_physics_enabled)
	global.gail_intro_complete = true
	global.gail_tutorial_stage = 1
	if _player.has_method("add_inventory_loot"):
		_player.call("add_inventory_loot", "small_heal_potion", 1, false)
		_player.call("add_inventory_loot", "taro_sword", 1, false)
	_play_starter_weapon_presentation()
	global.queue_tutorial_text("Gail: Awake, wayfarer. The boughs kept your secret, yet the forest would not keep you forever.")
	global.queue_tutorial_text("Gail: I am Gail. Take this blade—not for glory, but that you may see another dawn. Strike when danger closes upon you.")
	global.queue_tutorial_text("Gail: Learn also the swift step of the dash. Ancient artefacts remember such courage, and sometimes answer it.")
	global.queue_tutorial_text("Gail: Bring down a few slimes, then return. The Book of Necron shall show you how a spirit is shaped.")
	_rescue_running = false

func _throw_healing_potion() -> void:
	var potion := _make_pixel_sprite(HEAL_POTIONS_TEXTURE, SMALL_HEAL_POTION_REGION)
	potion.name = "GailHealingPotion"
	potion.global_position = global_position + Vector2(0, -16)
	potion.scale = Vector2(1.35, 1.35)
	get_tree().current_scene.add_child(potion)
	var target := _player.global_position + Vector2(0, -4)
	var throw_tween := potion.create_tween()
	throw_tween.tween_property(potion, "global_position", target, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	throw_tween.parallel().tween_property(potion, "rotation", TAU * 1.5, 0.42)
	throw_tween.tween_property(potion, "scale", Vector2(2.2, 2.2), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	throw_tween.parallel().tween_property(potion, "modulate:a", 0.0, 0.18)
	throw_tween.tween_callback(potion.queue_free)

func _begin_collapse() -> void:
	_collapse_started = true
	global.queue_tutorial_text("Gail: The ground is breaking—watch out!")
	await get_tree().create_timer(0.75).timeout
	_shake_camera_once()
	await get_tree().create_timer(0.38).timeout
	global.queue_scene_spawn_marker(global.UNDERGROUND_SCENE, "CaveWakeSpawn")
	global.transition_with_loading(global.UNDERGROUND_SCENE, "Falling into the fog", 0.35, 0.55)

func _shake_camera_once() -> void:
	var camera := _player.get_node_or_null("forrest_camera2") as Camera2D
	if camera == null:
		return
	var origin := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", origin + Vector2(12, -8), 0.06)
	tween.tween_property(camera, "offset", origin + Vector2(-10, 7), 0.07)
	tween.tween_property(camera, "offset", origin, 0.12)

func _play_starter_weapon_presentation() -> void:
	# The find moment uses the actual pixel-art weapon sprite, so it matches the
	# inventory item instead of drawing a temporary vector sword silhouette.
	var gift := _make_pixel_sprite(TARO_SWORD_TEXTURE, TARO_SWORD_REGION)
	gift.name = "GailStarterWeaponPresentation"
	gift.global_position = _player.global_position + Vector2(0, -10)
	get_tree().current_scene.add_child(gift)
	var label := Label.new()
	label.text = "Starter Weapon"
	label.position = Vector2(-52, -62)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.58, 1.0))
	gift.add_child(label)
	var tween := gift.create_tween()
	tween.tween_property(gift, "global_position:y", gift.global_position.y - 30.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(gift, "scale", Vector2(1.35, 1.35), 0.16)
	tween.tween_property(gift, "modulate:a", 0.0, 0.42).set_delay(0.45)
	tween.tween_callback(gift.queue_free)

func _play_gail_throw_animation() -> void:
	if _gail_sprite == null or not is_instance_valid(_gail_sprite):
		return
	var target := StringName("sword_%s" % _facing_direction)
	var frames := _gail_sprite.sprite_frames
	if frames != null and frames.has_animation(target):
		_gail_sprite.flip_h = _facing_direction == "left"
		_gail_sprite.play(target)

func _make_pixel_sprite(texture: Texture2D, region: Rect2) -> Sprite2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = region
	atlas.filter_clip = true
	var sprite := Sprite2D.new()
	sprite.texture = atlas
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite

func _find_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		_player = players[0] as Node2D

func _draw() -> void:
	pass
