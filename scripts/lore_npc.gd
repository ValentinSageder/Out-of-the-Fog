extends Node2D

const INTERACTION_DISTANCE := 92.0
const DEFAULT_GAMERTAG := "Necron"
const SPRITE_SHEET_SIZE := 1254.0
const SPRITE_CELL_SIZE := SPRITE_SHEET_SIZE / 4.0
# The player uses a 48px world sprite.  These generated portraits have 313.5px
# cells, so this keeps their on-map body at the same readable size.
const PLAYER_SIZED_SPRITE_SCALE := 48.0 / SPRITE_CELL_SIZE
const KAMAN_SHEET := preload("res://art/LoreNPC/generated/kaman_sprite_sheet.png")
const STAHLHAMMER_SHEET := preload("res://art/LoreNPC/generated/stahlhammer_sprite_sheet.png")
const SADAN_SHEET := preload("res://art/LoreNPC/generated/sadan_sprite_sheet.png")
const LORE_DIALOGUE_UI_ATLAS := preload("res://art/LoreNPC/generated/lore_dialogue_pixel_ui_atlas.png")
const LORE_UI_GRID_SIZE := Vector2i(3, 2)
# The generated divider spans the first two atlas cells, so it needs its own
# region instead of being treated as a square grid tile.  Cropping the
# transparent gutter also keeps the seal readable at dialogue scale.
const LORE_DIVIDER_REGION := Rect2(36, 650, 544, 254)
const LORE_QUEST_SEAL_REGION := Rect2(658, 620, 254, 376)

const PROFILES := {
	"kaman": {
		"name": "Käman",
		"title": "Lumi's First Guide",
		"asks_name": true,
		"accent": Color(0.30, 0.70, 0.42, 1.0),
		"robe": Color(0.12, 0.26, 0.18, 1.0),
		"lore": "I served Lumi before the Pass of Eternal Fog swallowed her light. I was there when a nameless wanderer woke beside the Sword of Forgetting, and I guided his first steps toward the mastery of Strength.",
		"quest_id": "kaman_first_strength",
		"quest_title": "The First Mastery",
		"quest_text": "Taro's shadow is stirring the green slimes. Defeat 5 slimes and prove that the road of Strength still remembers Necron.",
		"quest_type": "slime_kills",
		"quest_target": 5,
		"reward_xp": 90,
		"reward_coins": 35,
		"can_defend": false,
		"completion": "Strength is more than force—it is the will to stand again. Lumi would remember that courage.",
	},
	"stahlhammer": {
		"name": "Stahlhammer",
		"title": "Smith of the Living Armor",
		"asks_name": false,
		"accent": Color(0.88, 0.55, 0.22, 1.0),
		"robe": Color(0.30, 0.20, 0.13, 1.0),
		"lore": "I forged the armor that grew stronger at Necron's side. Steel alone could never survive Taro's road, traveler; the Golden Light needed a metal that could remember every battle.",
		"quest_id": "stahlhammer_living_armor",
		"quest_title": "Memory in the Metal",
		"quest_text": "Bring me 4 Dungeon Slime Gel. I can temper it into a living bond worthy of the armor I once made for Necron.",
		"quest_type": "item",
		"quest_item": "dungeon_slime_gel",
		"quest_item_name": "Dungeon Slime Gel",
		"quest_target": 4,
		"reward_xp": 240,
		"reward_coins": 120,
		"can_defend": true,
		"completion": "The gel holds. The old craft is not dead yet, traveler. Carry this memory toward Eisenwacht.",
	},
	"sadan": {
		"name": "Sadan",
		"title": "Elementalist of the Foggy",
		"asks_name": true,
		"accent": Color(0.36, 0.68, 0.95, 1.0),
		"robe": Color(0.12, 0.18, 0.34, 1.0),
		"lore": "I lived in the Foggy when its storms still answered to elemental law. Then Taro's corruption taught the fog to hunger, and seven deaths barred Necron's road to the castle.",
		"quest_id": "sadan_rift_spark",
		"quest_title": "The Foggy's Fourfold Spark",
		"quest_text": "Bring me 1 Dungeon Slime Core. Its heart can anchor earth, water, flame, and wind against the living fog.",
		"quest_type": "item",
		"quest_item": "dungeon_slime_core",
		"quest_item_name": "Dungeon Slime Core",
		"quest_target": 1,
		"reward_xp": 600,
		"reward_coins": 300,
		"can_defend": true,
		"completion": "The four sparks answer again. Your name will travel farther than the fog can reach.",
	},
}

@export_enum("kaman", "stahlhammer", "sadan") var profile_id: String = "kaman"

var _profile: Dictionary = {}
var _player: Node2D
var _volklore_guidance: String = ""
var _dialogue_layer: CanvasLayer
var _dialogue_panel: PanelContainer
var _speaker_label: Label
var _body_label: Label
var _objective_label: Label
var _dialogue_crest: TextureRect
var _dialogue_divider: TextureRect
var _quest_seal: TextureRect
var _primary_button: Button
var _secondary_button: Button
var _world_name_label: Label
var _prompt_label: Label
var _marker_label: Label
var _tracker_layer: CanvasLayer
var _tracker_panel: PanelContainer
var _tracker_label: Label
var _sprite: AnimatedSprite2D
var _facing: StringName = &"front"
var _attack_cooldown := 0.0
var _talking := false
var _home_global_position := Vector2.ZERO
var _wander_phase := 0.0
var _dialogue_open := false
var _player_physics_was_processing := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_profile = (PROFILES.get(profile_id, PROFILES["kaman"]) as Dictionary).duplicate(true)
	_home_global_position = global_position
	_wander_phase = float(get_instance_id() % 1000) * 0.37
	add_to_group("lore_npc")
	_setup_sprite()
	_build_world_labels()
	_build_quest_tracker()
	_build_dialogue_ui()
	queue_redraw()
	call_deferred("_resolve_player")

func _exit_tree() -> void:
	if _dialogue_open:
		_close_dialogue()

func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_resolve_player()
	if _prompt_label != null:
		_prompt_label.visible = false
	_update_marker()
	_update_quest_tracker()
	_update_sprite_state(_delta)

func _input(event: InputEvent) -> void:
	if event == null:
		return
	if _dialogue_open:
		if event is InputEventKey:
			var dialogue_key := event as InputEventKey
			if dialogue_key.pressed and not dialogue_key.echo:
				if dialogue_key.keycode == KEY_E:
					_activate_primary_dialogue_option()
					get_viewport().set_input_as_handled()
				elif dialogue_key.keycode == KEY_F:
					_activate_secondary_dialogue_option()
					get_viewport().set_input_as_handled()
		return
	if not _is_player_nearby():
		return
	if _player.has_method("_can_accept_world_input") and not bool(_player.call("_can_accept_world_input")):
		return
	var interact := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		interact = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		interact = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	if interact:
		_open_dialogue()
		get_viewport().set_input_as_handled()

func _draw() -> void:
	if _sprite != null:
		return
	var accent := _profile.get("accent", Color(0.4, 0.8, 0.5, 1.0)) as Color
	var robe := _profile.get("robe", Color(0.15, 0.24, 0.18, 1.0)) as Color
	# Compact pixel-art silhouette so every lore keeper reads clearly at world scale.
	draw_circle(Vector2(0, 13), 11.0, Color(0.0, 0.0, 0.0, 0.30))
	draw_rect(Rect2(-9, -7, 18, 22), robe, true)
	draw_rect(Rect2(-7, -17, 14, 12), accent.darkened(0.20), true)
	draw_rect(Rect2(-5, -14, 10, 8), Color(0.78, 0.62, 0.47, 1.0), true)
	draw_rect(Rect2(-3, -11, 2, 2), accent.lightened(0.30), true)
	draw_rect(Rect2(2, -11, 2, 2), accent.lightened(0.30), true)
	draw_rect(Rect2(-11, -4, 3, 15), accent.darkened(0.35), true)
	draw_rect(Rect2(8, -4, 3, 15), accent.darkened(0.35), true)
	draw_rect(Rect2(-7, 15, 5, 3), Color(0.08, 0.07, 0.06, 1.0), true)
	draw_rect(Rect2(2, 15, 5, 3), Color(0.08, 0.07, 0.06, 1.0), true)

func _setup_sprite() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "AnimatedSprite2D"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * PLAYER_SIZED_SPRITE_SCALE
	_sprite.position = Vector2(0.0, -14.0)
	_sprite.sprite_frames = _build_sprite_frames(_get_sprite_sheet())
	_sprite.animation = &"idle_front"
	_sprite.play()
	add_child(_sprite)

func _get_sprite_sheet() -> Texture2D:
	match profile_id:
		"stahlhammer":
			return STAHLHAMMER_SHEET
		"sadan":
			return SADAN_SHEET
		_:
			return KAMAN_SHEET

func _build_sprite_frames(sheet: Texture2D) -> SpriteFrames:
	var frames := SpriteFrames.new()
	var directions: Array[StringName] = [&"front", &"left", &"right", &"back"]
	for column in range(4):
		var direction := directions[column]
		_add_sheet_animation(frames, &"idle_" + direction, sheet, [Vector2i(column, 0)], 2.0, true)
		_add_sheet_animation(frames, &"walk_" + direction, sheet, [Vector2i(column, 0), Vector2i(column, 1)], 5.0, true)
		_add_sheet_animation(frames, &"talk_" + direction, sheet, [Vector2i(column, 0), Vector2i(column, 2), Vector2i(column, 0)], 4.0, true)
		_add_sheet_animation(frames, &"attack_" + direction, sheet, [Vector2i(column, 0), Vector2i(column, 3), Vector2i(column, 0)], 7.0, false)
	return frames

func _add_sheet_animation(frames: SpriteFrames, animation_name: StringName, sheet: Texture2D, cells: Array[Vector2i], speed: float, loop: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, speed)
	frames.set_animation_loop(animation_name, loop)
	for cell in cells:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2(cell) * SPRITE_CELL_SIZE, Vector2.ONE * SPRITE_CELL_SIZE)
		frames.add_frame(animation_name, atlas)

func _update_sprite_state(delta: float) -> void:
	if _sprite == null:
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if _dialogue_open:
		_talking = true
		_face_toward(_player.global_position if _player != null else global_position)
		_play_animation(&"talk_" + _facing)
		return
	_talking = false
	var enemy := _get_nearby_enemy()
	if enemy != null:
		_face_toward(enemy.global_position)
		if bool(_profile.get("can_defend", false)) and _attack_cooldown <= 0.0:
			_attack_cooldown = 1.25
			_play_animation(&"attack_" + _facing)
			return
	if _sprite.animation.begins_with("attack_") and _sprite.is_playing():
		return
	if _is_player_nearby():
		_face_toward(_player.global_position)
		_play_animation(&"idle_" + _facing)
		return
	var target_position := _home_global_position + Vector2(sin((Time.get_ticks_msec() / 1000.0) + _wander_phase) * 14.0, cos((Time.get_ticks_msec() / 1000.0) * 0.75 + _wander_phase) * 6.0)
	if global_position.distance_to(target_position) > 1.5:
		_face_toward(target_position)
		global_position = global_position.move_toward(target_position, 12.0 * delta)
		_play_animation(&"walk_" + _facing)
	else:
		_play_animation(&"idle_" + _facing)

func _face_toward(target_position: Vector2) -> void:
	var direction := target_position - global_position
	if absf(direction.x) > absf(direction.y):
		_facing = &"right" if direction.x > 0.0 else &"left"
	else:
		_facing = &"front" if direction.y > 0.0 else &"back"

func _get_nearby_enemy() -> Node2D:
	var nearest: Node2D
	var nearest_distance_sq := 150.0 * 150.0
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node == null or not is_instance_valid(node) or not (node is Node2D):
			continue
		var enemy := node as Node2D
		if not enemy.is_inside_tree() or enemy == _player:
			continue
		var distance_sq := global_position.distance_squared_to(enemy.global_position)
		if distance_sq < nearest_distance_sq:
			nearest = enemy
			nearest_distance_sq = distance_sq
	return nearest

func _play_animation(animation_name: StringName) -> void:
	if _sprite.animation == animation_name and _sprite.is_playing():
		return
	_sprite.play(animation_name)

func _build_world_labels() -> void:
	_world_name_label = Label.new()
	_world_name_label.position = Vector2(-85, -58)
	_world_name_label.size = Vector2(170, 22)
	_world_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_world_name_label.text = String(_profile.get("name", "Lore Keeper"))
	_world_name_label.add_theme_font_size_override("font_size", 11)
	_world_name_label.add_theme_color_override("font_color", Color(0.96, 0.90, 0.70, 1.0))
	_world_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_world_name_label.add_theme_constant_override("shadow_offset_x", 1)
	_world_name_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_world_name_label)


func _build_dialogue_ui() -> void:
	_dialogue_layer = CanvasLayer.new()
	_dialogue_layer.layer = 380
	_dialogue_layer.visible = false
	_dialogue_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_dialogue_layer)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.015, 0.025, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_dialogue_layer.add_child(shade)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.anchor_left = 0.5
	_dialogue_panel.anchor_right = 0.5
	_dialogue_panel.anchor_top = 1.0
	_dialogue_panel.anchor_bottom = 1.0
	_dialogue_layer.add_child(_dialogue_panel)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.045, 0.055, 0.98)
	panel_style.border_color = _profile.get("accent", Color(0.5, 0.7, 0.5, 1.0)) as Color
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(8)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	panel_style.shadow_size = 10
	_dialogue_panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	_dialogue_panel.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var speaker_row := HBoxContainer.new()
	speaker_row.custom_minimum_size = Vector2(0, 64)
	speaker_row.add_theme_constant_override("separation", 13)
	root.add_child(speaker_row)
	_dialogue_crest = TextureRect.new()
	_dialogue_crest.texture = _lore_ui_texture(_crest_cell_for_profile())
	_dialogue_crest.custom_minimum_size = Vector2(58, 58)
	_dialogue_crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dialogue_crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dialogue_crest.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dialogue_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speaker_row.add_child(_dialogue_crest)
	var speaker_copy := VBoxContainer.new()
	speaker_copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker_copy.alignment = BoxContainer.ALIGNMENT_CENTER
	speaker_row.add_child(speaker_copy)
	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 22)
	_speaker_label.add_theme_color_override("font_color", _profile.get("accent", Color.WHITE) as Color)
	speaker_copy.add_child(_speaker_label)
	var chronicle_label := Label.new()
	chronicle_label.text = "CHRONICLE KEEPER"
	chronicle_label.add_theme_font_size_override("font_size", 10)
	chronicle_label.add_theme_color_override("font_color", Color(0.72, 0.72, 0.64, 1.0))
	speaker_copy.add_child(chronicle_label)

	_dialogue_divider = TextureRect.new()
	_dialogue_divider.texture = _lore_ui_region_texture(LORE_DIVIDER_REGION)
	_dialogue_divider.custom_minimum_size = Vector2(330, 36)
	_dialogue_divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dialogue_divider.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dialogue_divider.stretch_mode = TextureRect.STRETCH_SCALE
	_dialogue_divider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dialogue_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_dialogue_divider)

	var dialogue_scroll := ScrollContainer.new()
	dialogue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dialogue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	dialogue_scroll.custom_minimum_size = Vector2(0, 172)
	dialogue_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(dialogue_scroll)
	var dialogue_content := VBoxContainer.new()
	dialogue_content.custom_minimum_size = Vector2(620, 0)
	dialogue_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dialogue_content.add_theme_constant_override("separation", 12)
	dialogue_scroll.add_child(dialogue_content)

	_body_label = Label.new()
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 15)
	_body_label.add_theme_color_override("font_color", Color(0.94, 0.94, 0.90, 1.0))
	dialogue_content.add_child(_body_label)

	var objective_row := HBoxContainer.new()
	objective_row.add_theme_constant_override("separation", 10)
	dialogue_content.add_child(objective_row)
	_quest_seal = TextureRect.new()
	_quest_seal.texture = _lore_ui_region_texture(LORE_QUEST_SEAL_REGION)
	_quest_seal.custom_minimum_size = Vector2(42, 52)
	_quest_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quest_seal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_quest_seal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quest_seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_row.add_child(_quest_seal)
	_objective_label = Label.new()
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objective_label.add_theme_font_size_override("font_size", 13)
	_objective_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 1.0))
	objective_row.add_child(_objective_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	root.add_child(buttons)
	_secondary_button = Button.new()
	_secondary_button.custom_minimum_size = Vector2(135, 38)
	_secondary_button.text = "Leave"
	_secondary_button.pressed.connect(_close_dialogue)
	buttons.add_child(_secondary_button)
	_primary_button = Button.new()
	_primary_button.custom_minimum_size = Vector2(190, 38)
	buttons.add_child(_primary_button)
	_layout_dialogue_panel()

func _crest_cell_for_profile() -> Vector2i:
	match profile_id:
		"stahlhammer":
			return Vector2i(1, 0)
		"sadan":
			return Vector2i(2, 0)
		_:
			return Vector2i(0, 0)

func _lore_ui_texture(cell: Vector2i) -> AtlasTexture:
	var cell_size := Vector2(
		float(LORE_DIALOGUE_UI_ATLAS.get_width()) / float(LORE_UI_GRID_SIZE.x),
		float(LORE_DIALOGUE_UI_ATLAS.get_height()) / float(LORE_UI_GRID_SIZE.y)
	)
	var atlas := AtlasTexture.new()
	atlas.atlas = LORE_DIALOGUE_UI_ATLAS
	atlas.region = Rect2(Vector2(cell) * cell_size, cell_size)
	atlas.filter_clip = true
	return atlas

func _lore_ui_region_texture(region: Rect2) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = LORE_DIALOGUE_UI_ATLAS
	atlas.region = region
	atlas.filter_clip = true
	return atlas

func _layout_dialogue_panel() -> void:
	if _dialogue_panel == null or get_viewport() == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_width := clampf(viewport_size.x * 0.60, 600.0, 820.0)
	var panel_height := clampf(viewport_size.y * 0.58, 360.0, 520.0)
	var bottom_margin := clampf(viewport_size.y * 0.028, 18.0, 34.0)
	_dialogue_panel.offset_left = -panel_width * 0.5
	_dialogue_panel.offset_right = panel_width * 0.5
	_dialogue_panel.offset_top = -panel_height - bottom_margin
	_dialogue_panel.offset_bottom = -bottom_margin

func _build_quest_tracker() -> void:
	_tracker_layer = CanvasLayer.new()
	_tracker_layer.layer = 72
	add_child(_tracker_layer)
	_tracker_panel = PanelContainer.new()
	_tracker_panel.anchor_left = 0.5
	_tracker_panel.anchor_right = 0.5
	_tracker_panel.offset_left = -280
	_tracker_panel.offset_right = 280
	_tracker_panel.offset_top = 58
	_tracker_panel.offset_bottom = 112
	_tracker_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker_panel.visible = false
	_tracker_layer.add_child(_tracker_panel)
	var tracker_style := StyleBoxFlat.new()
	tracker_style.bg_color = Color(0.025, 0.035, 0.045, 0.90)
	tracker_style.border_color = (_profile.get("accent", Color.WHITE) as Color).darkened(0.18)
	tracker_style.set_border_width_all(2)
	tracker_style.set_corner_radius_all(6)
	_tracker_panel.add_theme_stylebox_override("panel", tracker_style)
	var tracker_margin := MarginContainer.new()
	tracker_margin.add_theme_constant_override("margin_left", 14)
	tracker_margin.add_theme_constant_override("margin_right", 14)
	tracker_margin.add_theme_constant_override("margin_top", 7)
	tracker_margin.add_theme_constant_override("margin_bottom", 7)
	_tracker_panel.add_child(tracker_margin)
	_tracker_label = Label.new()
	_tracker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tracker_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tracker_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_label.add_theme_font_size_override("font_size", 12)
	_tracker_label.add_theme_color_override("font_color", Color(0.95, 0.91, 0.78, 1.0))
	tracker_margin.add_child(_tracker_label)

func _resolve_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty() and players[0] is Node2D:
		_player = players[0] as Node2D

func _is_player_nearby() -> bool:
	return _player != null and is_instance_valid(_player) and global_position.distance_squared_to(_player.global_position) <= INTERACTION_DISTANCE * INTERACTION_DISTANCE

func _open_dialogue() -> void:
	if _dialogue_open or _player == null:
		return
	if _player.has_method("_can_accept_world_input") and not bool(_player.call("_can_accept_world_input")):
		return
	var state := _get_state()
	if not bool(state.get("met", false)):
		state["met"] = true
		_set_state(state)
	if _player.has_method("_unlock_volklore_quests_from_friendly_npc"):
		var result: Variant = _player.call("_unlock_volklore_quests_from_friendly_npc", String(_profile.get("name", "a friendly NPC")))
		_volklore_guidance = String(result)
	_dialogue_open = true
	_player_physics_was_processing = _player.is_physics_processing()
	_player.set_physics_process(false)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_layout_dialogue_panel()
	_dialogue_layer.visible = true
	_render_dialogue()

func _close_dialogue() -> void:
	if not _dialogue_open:
		return
	_dialogue_open = false
	if _dialogue_layer != null:
		_dialogue_layer.visible = false
	if _player != null and is_instance_valid(_player):
		_player.set_physics_process(_player_physics_was_processing)
	get_tree().paused = false
	if _player != null and is_instance_valid(_player) and _player.has_method("_refresh_mouse_mode"):
		_player.call("_refresh_mouse_mode")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _render_dialogue() -> void:
	_disconnect_primary_button()
	var state := _get_state()
	var npc_name := String(_profile.get("name", "Lore Keeper"))
	_speaker_label.text = "%s  —  %s" % [npc_name, String(_profile.get("title", ""))]
	_set_secondary_button_text("Leave")

	if bool(_profile.get("asks_name", false)) and not bool(state.get("learned_name", false)):
		_body_label.text = "%s\n\nYou carry yourself like someone followed by a forgotten story, traveler. Tell me—what name do you carry beyond this valley?" % String(_profile.get("lore", ""))
		_objective_label.text = _with_volklore_guidance("This NPC will remember your gamertag.")
		_set_primary_button_text("I am %s" % _gamertag())
		_primary_button.pressed.connect(_reveal_name)
		return

	var address := _address(state)
	if bool(state.get("completed", false)):
		_body_label.text = "%s\n\n%s\n\n%s" % [_completion_greeting(address), String(_profile.get("completion", "")), _lore_afterword()]
		_objective_label.text = _with_volklore_guidance("Lore quest completed\nReceived: +%d XP  •  +%d coins" % [
			int(_profile.get("reward_xp", 0)),
			int(_profile.get("reward_coins", 0)),
		])
		_set_primary_button_text("Until we meet again")
		_primary_button.pressed.connect(_close_dialogue)
		return

	if not bool(state.get("accepted", false)):
		_body_label.text = "%s\n\n%s, I have a task tied to that old history." % [String(_profile.get("lore", "")), _capitalize_address(address)]
		_objective_label.text = _with_volklore_guidance("%s\n%s\nReward: %d XP and %d coins" % [
			String(_profile.get("quest_title", "Lore Quest")),
			String(_profile.get("quest_text", "")),
			int(_profile.get("reward_xp", 0)),
			int(_profile.get("reward_coins", 0)),
		])
		_set_primary_button_text("Accept quest")
		_primary_button.pressed.connect(_accept_quest)
		_set_secondary_button_text("Not yet")
		return

	var progress := _quest_progress(state)
	var target := int(_profile.get("quest_target", 1))
	if progress >= target:
		_body_label.text = "%s, you have brought back what the old story asked of you. Let us finish this page." % _capitalize_address(address)
		_objective_label.text = _with_volklore_guidance("%s\nReady to complete: %d / %d\nReward: %d XP and %d coins" % [String(_profile.get("quest_title", "Lore Quest")), progress, target, int(_profile.get("reward_xp", 0)), int(_profile.get("reward_coins", 0))])
		_set_primary_button_text("Complete quest")
		_primary_button.pressed.connect(_complete_quest)
	else:
		_body_label.text = "%s, the old memory is still waiting. Return when the task is done." % _capitalize_address(address)
		_objective_label.text = _with_volklore_guidance("%s\n%s\nProgress: %d / %d" % [String(_profile.get("quest_title", "Lore Quest")), String(_profile.get("quest_text", "")), progress, target])
		_set_primary_button_text("I will return")
		_primary_button.pressed.connect(_close_dialogue)

func _set_primary_button_text(label: String) -> void:
	_primary_button.text = "[E] %s" % label

func _with_volklore_guidance(text: String) -> String:
	if _volklore_guidance.is_empty():
		return text
	return "%s\n\nVolklore: %s" % [text, _volklore_guidance]

func _set_secondary_button_text(label: String) -> void:
	_secondary_button.text = "[F] %s" % label

func _activate_primary_dialogue_option() -> void:
	if _primary_button != null and not _primary_button.disabled:
		_primary_button.pressed.emit()

func _activate_secondary_dialogue_option() -> void:
	if _secondary_button != null and not _secondary_button.disabled:
		_secondary_button.pressed.emit()

func _disconnect_primary_button() -> void:
	for connection in _primary_button.pressed.get_connections():
		_primary_button.pressed.disconnect(connection.callable)

func _reveal_name() -> void:
	var state := _get_state()
	state["learned_name"] = true
	state["met"] = true
	_set_state(state)
	_render_dialogue()

func _accept_quest() -> void:
	var state := _get_state()
	state["accepted"] = true
	state["met"] = true
	if String(_profile.get("quest_type", "")) == "slime_kills":
		state["start_value"] = _player_counter("normal_slime_kill_count")
	_set_state(state)
	_render_dialogue()

func _complete_quest() -> void:
	var state := _get_state()
	var target := int(_profile.get("quest_target", 1))
	if _quest_progress(state) < target:
		_render_dialogue()
		return
	if String(_profile.get("quest_type", "")) == "item":
		var item_id := String(_profile.get("quest_item", ""))
		var removed := int(_player.call("_remove_inventory_loot", item_id, target)) if _player.has_method("_remove_inventory_loot") else 0
		if removed < target:
			_render_dialogue()
			return
	state["completed"] = true
	state["accepted"] = true
	_set_state(state)
	if _player.has_method("add_xp"):
		_player.call("add_xp", int(_profile.get("reward_xp", 0)))
	if _player.has_method("add_coins"):
		_player.call("add_coins", int(_profile.get("reward_coins", 0)))
	_render_dialogue()

func _quest_progress(state: Dictionary) -> int:
	var target := int(_profile.get("quest_target", 1))
	match String(_profile.get("quest_type", "")):
		"slime_kills":
			return clampi(_player_counter("normal_slime_kill_count") - int(state.get("start_value", 0)), 0, target)
		"item":
			if _player != null and _player.has_method("_get_inventory_item_count"):
				return clampi(int(_player.call("_get_inventory_item_count", String(_profile.get("quest_item", "")))), 0, target)
	return 0

func _player_counter(property_name: String) -> int:
	if _player == null or not is_instance_valid(_player):
		return 0
	var value: Variant = _player.get(property_name)
	return int(value) if value != null else 0

func _update_marker() -> void:
	# Friendly NPCs intentionally show only their name above their head.
	return

func _update_quest_tracker() -> void:
	if _tracker_panel == null or _tracker_label == null:
		return
	var state := _get_state()
	var accepted := bool(state.get("accepted", false))
	var completed := bool(state.get("completed", false))
	_tracker_panel.visible = accepted and not completed and not _dialogue_open
	if not _tracker_panel.visible:
		return
	var progress := _quest_progress(state)
	var target := int(_profile.get("quest_target", 1))
	var return_text := "  •  Return to %s" % String(_profile.get("name", "the lore keeper")) if progress >= target else ""
	_tracker_label.text = "LORE QUEST — %s\n%s: %d / %d%s" % [
		String(_profile.get("quest_title", "Lore Quest")),
		String(_profile.get("quest_item_name", "Slimes defeated")) if String(_profile.get("quest_type", "")) == "item" else "Slimes defeated",
		progress,
		target,
		return_text,
	]

func _get_state() -> Dictionary:
	var quest_id := String(_profile.get("quest_id", profile_id))
	var value: Variant = global.lore_npc_states.get(quest_id, {})
	return (value as Dictionary).duplicate(true) if value is Dictionary else {}

func _set_state(state: Dictionary) -> void:
	var quest_id := String(_profile.get("quest_id", profile_id))
	global.lore_npc_states[quest_id] = state.duplicate(true)
	global.save_to_disk()
	_update_marker()

func _gamertag() -> String:
	var cleaned := String(global.gamertag).strip_edges()
	return cleaned if not cleaned.is_empty() else DEFAULT_GAMERTAG

func _address(state: Dictionary) -> String:
	if bool(_profile.get("asks_name", false)) and bool(state.get("learned_name", false)):
		return _gamertag()
	return "traveler"

func _capitalize_address(address: String) -> String:
	return address.capitalize() if address == "traveler" else address

func _completion_greeting(address: String) -> String:
	return "Well done, traveler." if address == "traveler" else "Well done, %s." % address

func _lore_afterword() -> String:
	match profile_id:
		"kaman":
			return "The Sword of Forgetting may steal a past, but it cannot choose the future."
		"stahlhammer":
			return "If the Golden Light rises again, its armor will be ready."
		"sadan":
			return "Remember: the fog is alive, but so are the elements beneath it."
	return "The chronicle remembers."
