extends Control

const GAME_SCENE_PATH := "res://scenes/World/World.tscn"
const DEFAULT_PORT := 24567
const NAME_MIN_LEN := 3
const NAME_MAX_LEN := 16
const CLASS_IDS := ["berserk", "healer", "mage", "tank"]
const CLASS_LABELS := {
	"berserk": "Berserk (Easy)",
	"mage": "Mage (Medium)",
	"tank": "Tank (Hard)",
	"healer": "Healer (Hard)",
}
const WEBSOCKET_SCHEME := "ws://"
const SECURE_WEBSOCKET_SCHEME := "wss://"
const PUBLIC_LOBBY_REFRESH_SECONDS := 12.0
const START_MENU_BG_IMAGE_PATH := "res://art/ui/generated/dungeon_menu_morning_forest.png"
const LANGUAGE_SETTINGS_PATH := "user://language.cfg"
const BUTTON_RIPPLE_SCRIPT := preload("res://scripts/button_ripple.gd")
const MAGIC_TITLE_FONT := preload("res://art/fonts/EagleLake-Regular.ttf")
const INTRO_FOG_SHADER := preload("res://shaders/intro_fog.gdshader")
const INTRO_LOGO_FRAMES := [
	preload("res://art/ui/generated/opening_logo_frames/frame_00.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_01.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_02.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_03.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_04.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_05.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_06.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_07.png"),
	preload("res://art/ui/generated/opening_logo_frames/frame_08.png"),
]
const MENU_COPY := {
	"en": {
		"title": "Out of the Fog",
		"name_label": "GAMERTAG",
		"name_placeholder": "player_name",
		"start_game": "›  START GAME",
		"start_tooltip": "Enter the realm with this hero.",
		"new_game": "NEW GAME",
		"new_game_tooltip": "Reset all saved adventure progress.",
		"language_button": "DEUTSCH / [ENGLISH]",
		"language_tooltip": "Current language: English. Click to switch to German.",
		"invalid_name": "Invalid Gamertag. Use 3-16 chars: A-Z, 0-9, _",
		"new_game_created": "New game created. Choose a Gamertag to continue.",
		"multiplayer_removed": "Multiplayer removed. Use Start Game.",
	},
	"de": {
		"title": "Aus dem Nebel heraus",
		"name_label": "SPIELERNAME",
		"name_placeholder": "spielername",
		"start_game": "›  SPIEL STARTEN",
		"start_tooltip": "Betritt das Reich mit diesem Helden.",
		"new_game": "NEUES SPIEL",
		"new_game_tooltip": "Setzt den gesamten Abenteuerfortschritt zurück.",
		"language_button": "[DEUTSCH] / ENGLISH",
		"language_tooltip": "Aktuelle Sprache: Deutsch. Klicken, um zu Englisch zu wechseln.",
		"invalid_name": "Ungültiger Spielername. Nutze 3–16 Zeichen: A–Z, 0–9, _",
		"new_game_created": "Neues Spiel erstellt. Wähle einen Spielernamen, um fortzufahren.",
		"multiplayer_removed": "Mehrspieler wurde entfernt. Nutze Spiel starten.",
	},
}

var _name_input: LineEdit
var _title_label: Label
var _name_label: Label
var _play_button: Button
var _new_game_button: Button
var _language_button: Button
var _class_select: OptionButton
var _server_name_input: LineEdit
var _public_host_input: LineEdit
var _directory_url_input: LineEdit
var _status_label: Label
var _lobby_list: ItemList
var _address_input: LineEdit
var _host_btn: Button
var _join_btn: Button
var _multiplayer_note_label: Label
var _host_info_label: Label
var _directory_status_label: Label
var _refresh_public_button: Button
var _directory_fetch_request: HTTPRequest
var _directory_resolve_request: HTTPRequest
var _directory_refresh_timer: Timer
var _public_lobbies: Array[Dictionary] = []
var _pending_public_join_id := ""
var _language_code := "en"
var _status_message_key := ""
var _rain_intro: Control

func _ready() -> void:
	_load_language_preference()
	_build_ui()
	_fill_from_profile()
	_play_rain_intro()

func _play_rain_intro() -> void:
	# A short shader-driven fog reveal gives the title screen a calm opening
	# without delaying input once the menu is revealed.
	_rain_intro = Control.new()
	_rain_intro.name = "RainIntro"
	_rain_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	_rain_intro.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_rain_intro)

	var darkness := ColorRect.new()
	darkness.set_anchors_preset(Control.PRESET_FULL_RECT)
	darkness.color = Color(0.012, 0.022, 0.05, 0.88)
	darkness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_intro.add_child(darkness)
	var fog_layer := ColorRect.new()
	fog_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog_layer.color = Color.WHITE
	fog_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fog_material := ShaderMaterial.new()
	fog_material.shader = INTRO_FOG_SHADER
	fog_layer.material = fog_material
	_rain_intro.add_child(fog_layer)
	var viewport_size := get_viewport_rect().size
	if viewport_size.x < 1.0 or viewport_size.y < 1.0:
		viewport_size = Vector2(1920.0, 1080.0)
	var logo_frames := SpriteFrames.new()
	logo_frames.set_animation_speed(&"default", 10.0)
	logo_frames.set_animation_loop(&"default", false)
	for logo_frame in INTRO_LOGO_FRAMES:
		logo_frames.add_frame(&"default", logo_frame)
	var animated_logo := AnimatedSprite2D.new()
	animated_logo.sprite_frames = logo_frames
	animated_logo.animation = &"default"
	animated_logo.position = viewport_size * 0.5 + Vector2(0.0, -74.0)
	animated_logo.scale = Vector2(3.2, 3.2)
	animated_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animated_logo.play()
	animated_logo.z_index = 1
	_rain_intro.add_child(animated_logo)
	var intro_label := Label.new()
	intro_label.set_anchors_preset(Control.PRESET_CENTER)
	intro_label.offset_left = -220.0
	intro_label.offset_right = 220.0
	intro_label.offset_top = 38.0
	intro_label.offset_bottom = 98.0
	intro_label.text = "THE FOG STIRS"
	intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_label.add_theme_font_override("font", MAGIC_TITLE_FONT)
	intro_label.add_theme_font_size_override("font_size", 30)
	intro_label.add_theme_color_override("font_color", Color(0.78, 0.88, 0.96, 0.78))
	intro_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_intro.add_child(intro_label)
	await get_tree().create_timer(1.65).timeout
	if _rain_intro == null or not is_instance_valid(_rain_intro):
		return
	var fade := _rain_intro.create_tween()
	fade.tween_property(_rain_intro, "modulate:a", 0.0, 0.48)
	fade.tween_callback(_rain_intro.queue_free)

func _build_ui() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_PASS

	var bg_texture := load(START_MENU_BG_IMAGE_PATH) as Texture2D
	if bg_texture != null:
		var bg_image := TextureRect.new()
		bg_image.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_image.texture = bg_texture
		bg_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_image)

	var global_tint := ColorRect.new()
	global_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	global_tint.color = Color(0.015, 0.02, 0.04, 0.12)
	global_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(global_tint)

	var pixel_font := SystemFont.new()
	pixel_font.font_names = PackedStringArray(["monospace"])
	pixel_font.font_weight = 600

	# Open composition like the reference: no card, just a restrained left column.
	var root := VBoxContainer.new()
	root.anchor_left = 0.085
	root.anchor_right = 0.44
	root.anchor_top = 0.18
	root.anchor_bottom = 0.78
	root.add_theme_constant_override("separation", 12)
	add_child(root)

	_title_label = Label.new()
	_title_label.name = "Title"
	_title_label.add_theme_font_override("font", MAGIC_TITLE_FONT)
	_title_label.add_theme_font_size_override("font_size", 45)
	_title_label.add_theme_color_override("font_color", Color(0.84, 0.85, 0.81, 1.0))
	_title_label.add_theme_color_override("font_outline_color", Color(0.015, 0.02, 0.04, 0.92))
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.82))
	_title_label.add_theme_constant_override("outline_size", 4)
	_title_label.add_theme_constant_override("shadow_offset_x", 4)
	_title_label.add_theme_constant_override("shadow_offset_y", 5)
	root.add_child(_title_label)

	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	field_style.border_color = Color(0.22, 0.27, 0.31, 0.72)
	field_style.border_width_bottom = 1
	field_style.content_margin_left = 2.0
	field_style.content_margin_right = 10.0
	field_style.content_margin_top = 7.0
	field_style.content_margin_bottom = 7.0

	var field_focus_style := StyleBoxFlat.new()
	field_focus_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	field_focus_style.border_color = Color(0.31, 0.74, 0.22, 1.0)
	field_focus_style.border_width_bottom = 2
	field_focus_style.content_margin_left = 2.0
	field_focus_style.content_margin_right = 10.0
	field_focus_style.content_margin_top = 7.0
	field_focus_style.content_margin_bottom = 6.0

	_name_label = Label.new()
	_name_label.name = "NameLabel"
	_name_label.add_theme_font_override("font", pixel_font)
	_name_label.add_theme_font_size_override("font_size", 11)
	_name_label.add_theme_color_override("font_color", Color(0.61, 0.64, 0.65, 1.0))
	root.add_child(_name_label)

	_name_input = LineEdit.new()
	_name_input.name = "NameInput"
	_name_input.custom_minimum_size = Vector2(0.0, 38.0)
	_name_input.max_length = NAME_MAX_LEN
	_name_input.caret_blink = true
	_name_input.add_theme_stylebox_override("normal", field_style)
	_name_input.add_theme_stylebox_override("focus", field_focus_style)
	_name_input.add_theme_font_override("font", pixel_font)
	_name_input.add_theme_font_size_override("font_size", 13)
	_name_input.add_theme_color_override("font_color", Color(0.78, 0.80, 0.79, 1.0))
	_name_input.add_theme_color_override("font_placeholder_color", Color(0.31, 0.36, 0.39, 0.9))
	_name_input.add_theme_color_override("caret_color", Color(0.31, 0.74, 0.22, 1.0))
	_name_input.text_submitted.connect(_on_name_submitted)
	root.add_child(_name_input)

	var menu_normal := StyleBoxEmpty.new()
	menu_normal.content_margin_left = 0.0
	var menu_hover := StyleBoxFlat.new()
	menu_hover.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	menu_hover.border_color = Color(0.31, 0.74, 0.22, 0.92)
	menu_hover.border_width_left = 2
	menu_hover.content_margin_left = 8.0
	var menu_pressed := StyleBoxFlat.new()
	menu_pressed.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	menu_pressed.border_color = Color(0.22, 0.54, 0.16, 1.0)
	menu_pressed.border_width_left = 2
	menu_pressed.content_margin_left = 8.0

	_play_button = Button.new()
	_play_button.name = "StartGameButton"
	_play_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_play_button.custom_minimum_size = Vector2(0.0, 40.0)
	_play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_play_button.add_theme_stylebox_override("normal", menu_normal)
	_play_button.add_theme_stylebox_override("hover", menu_hover)
	_play_button.add_theme_stylebox_override("pressed", menu_pressed)
	_play_button.add_theme_stylebox_override("focus", menu_hover)
	_play_button.add_theme_font_override("font", MAGIC_TITLE_FONT)
	_play_button.add_theme_font_size_override("font_size", 17)
	_play_button.add_theme_color_override("font_color", Color(0.31, 0.74, 0.22, 1.0))
	_play_button.add_theme_color_override("font_hover_color", Color(0.49, 0.92, 0.36, 1.0))
	_play_button.add_theme_color_override("font_focus_color", Color(0.49, 0.92, 0.36, 1.0))
	_play_button.add_theme_color_override("font_pressed_color", Color(0.67, 0.96, 0.54, 1.0))
	_install_main_menu_button_ripple(_play_button)
	_play_button.pressed.connect(_on_start_offline_pressed)
	root.add_child(_play_button)

	_new_game_button = Button.new()
	_new_game_button.name = "NewGameButton"
	_new_game_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_new_game_button.custom_minimum_size = Vector2(0.0, 34.0)
	_new_game_button.add_theme_stylebox_override("normal", menu_normal)
	_new_game_button.add_theme_stylebox_override("hover", menu_hover)
	_new_game_button.add_theme_stylebox_override("pressed", menu_pressed)
	_new_game_button.add_theme_stylebox_override("focus", menu_hover)
	_new_game_button.add_theme_font_override("font", MAGIC_TITLE_FONT)
	_new_game_button.add_theme_font_size_override("font_size", 16)
	_new_game_button.add_theme_color_override("font_color", Color(0.51, 0.54, 0.56, 1.0))
	_new_game_button.add_theme_color_override("font_hover_color", Color(0.72, 0.78, 0.72, 1.0))
	_new_game_button.add_theme_color_override("font_focus_color", Color(0.72, 0.78, 0.72, 1.0))
	_install_main_menu_button_ripple(_new_game_button)
	_new_game_button.pressed.connect(_on_new_game_pressed)
	root.add_child(_new_game_button)

	_multiplayer_note_label = Label.new()
	_multiplayer_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_multiplayer_note_label.text = ""
	_multiplayer_note_label.visible = false

	_host_info_label = Label.new()
	_host_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_info_label.text = ""
	_host_info_label.visible = false

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_override("font", pixel_font)
	_status_label.add_theme_font_size_override("font_size", 10)
	_status_label.add_theme_color_override("font_color", Color(0.78, 0.63, 0.31, 1.0))
	_status_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_status_label.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(_status_label)

	_build_language_button(pixel_font)
	_apply_language()

	root.modulate.a = 0.0
	create_tween().tween_property(root, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_play_button.grab_focus()

func _build_language_button(pixel_font: Font) -> void:
	var normal_style := StyleBoxFlat.new()
	normal_style.bg_color = Color(0.015, 0.025, 0.04, 0.72)
	normal_style.border_color = Color(0.38, 0.43, 0.44, 0.78)
	normal_style.set_border_width_all(1)
	normal_style.set_corner_radius_all(3)
	normal_style.content_margin_left = 12.0
	normal_style.content_margin_right = 12.0

	var hover_style := normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.025, 0.05, 0.055, 0.88)
	hover_style.border_color = Color(0.31, 0.74, 0.22, 1.0)

	_language_button = Button.new()
	_language_button.name = "LanguageButton"
	_language_button.anchor_left = 0.76
	_language_button.anchor_right = 0.95
	_language_button.anchor_top = 0.055
	_language_button.anchor_bottom = 0.11
	_language_button.custom_minimum_size = Vector2(220.0, 38.0)
	_language_button.add_theme_stylebox_override("normal", normal_style)
	_language_button.add_theme_stylebox_override("hover", hover_style)
	_language_button.add_theme_stylebox_override("pressed", hover_style)
	_language_button.add_theme_stylebox_override("focus", hover_style)
	_language_button.add_theme_font_override("font", pixel_font)
	_language_button.add_theme_font_size_override("font_size", 13)
	_language_button.add_theme_color_override("font_color", Color(0.72, 0.75, 0.73, 1.0))
	_language_button.add_theme_color_override("font_hover_color", Color(0.49, 0.92, 0.36, 1.0))
	_language_button.add_theme_color_override("font_focus_color", Color(0.49, 0.92, 0.36, 1.0))
	_language_button.pressed.connect(_on_language_pressed)
	add_child(_language_button)

func _load_language_preference() -> void:
	var default_language := "de" if TranslationServer.get_locale().to_lower().begins_with("de") else "en"
	var config := ConfigFile.new()
	if config.load(LANGUAGE_SETTINGS_PATH) == OK:
		var saved_language := String(config.get_value("display", "language", default_language)).to_lower()
		_language_code = saved_language if MENU_COPY.has(saved_language) else default_language
	else:
		_language_code = default_language
	TranslationServer.set_locale(_language_code)

func _save_language_preference() -> void:
	var config := ConfigFile.new()
	config.set_value("display", "language", _language_code)
	config.save(LANGUAGE_SETTINGS_PATH)

func _menu_text(key: String) -> String:
	var language_copy := MENU_COPY.get(_language_code, MENU_COPY["en"]) as Dictionary
	return String(language_copy.get(key, key))

func _apply_language() -> void:
	if _title_label != null:
		_title_label.text = _menu_text("title")
		_title_label.add_theme_font_size_override("font_size", 39 if _language_code == "de" else 45)
	if _name_label != null:
		_name_label.text = _menu_text("name_label")
	if _name_input != null:
		_name_input.placeholder_text = _menu_text("name_placeholder")
	if _play_button != null:
		_play_button.text = _menu_text("start_game")
		_play_button.tooltip_text = _menu_text("start_tooltip")
	if _new_game_button != null:
		_new_game_button.text = _menu_text("new_game")
		_new_game_button.tooltip_text = _menu_text("new_game_tooltip")
	if _language_button != null:
		_language_button.text = _menu_text("language_button")
		_language_button.tooltip_text = _menu_text("language_tooltip")
	if _status_label != null and not _status_message_key.is_empty():
		_status_label.text = _menu_text(_status_message_key)

func _set_language(language_code: String, persist := true) -> void:
	var normalized := language_code.to_lower()
	if not MENU_COPY.has(normalized):
		return
	_language_code = normalized
	TranslationServer.set_locale(_language_code)
	_apply_language()
	if persist:
		_save_language_preference()

func _on_language_pressed() -> void:
	_set_language("de" if _language_code == "en" else "en")

func _set_localized_status(message_key: String) -> void:
	_status_message_key = message_key
	if _status_label != null:
		_status_label.text = "" if message_key.is_empty() else _menu_text(message_key)

func _on_name_submitted(_submitted_text: String) -> void:
	_on_start_offline_pressed()

func _install_main_menu_button_ripple(button: Button) -> void:
	if button == null:
		return
	button.clip_contents = true
	var ripple_overlay := BUTTON_RIPPLE_SCRIPT.new() as Control
	button.add_child(ripple_overlay)
	button.set_meta("ripple_overlay", ripple_overlay)
	button.set_meta("ripple_last_mouse_press_ms", 0)
	button.gui_input.connect(_on_main_menu_button_gui_input.bind(button))
	button.pressed.connect(_on_main_menu_button_pressed.bind(button))

func _trigger_main_menu_button_ripple(button: Button, local_pos: Vector2) -> void:
	if button == null:
		return
	var overlay_variant: Variant = button.get_meta("ripple_overlay", null)
	if overlay_variant == null or not (overlay_variant is Control):
		return
	var overlay := overlay_variant as Control
	if overlay != null and overlay.has_method("trigger_ripple"):
		overlay.call("trigger_ripple", local_pos)

func _on_main_menu_button_gui_input(event: InputEvent, button: Button) -> void:
	if button == null:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			button.set_meta("ripple_last_mouse_press_ms", Time.get_ticks_msec())
			_trigger_main_menu_button_ripple(button, mouse_event.position)

func _on_main_menu_button_pressed(button: Button) -> void:
	if button == null:
		return
	var last_press_ms := int(button.get_meta("ripple_last_mouse_press_ms", 0))
	if Time.get_ticks_msec() - last_press_ms <= 120:
		return
	_trigger_main_menu_button_ripple(button, button.size * 0.5)

func _setup_directory_requests() -> void:
	_directory_fetch_request = HTTPRequest.new()
	add_child(_directory_fetch_request)
	_directory_fetch_request.request_completed.connect(_on_directory_fetch_completed)

	_directory_resolve_request = HTTPRequest.new()
	add_child(_directory_resolve_request)
	_directory_resolve_request.request_completed.connect(_on_directory_resolve_completed)

	_directory_refresh_timer = Timer.new()
	_directory_refresh_timer.one_shot = false
	_directory_refresh_timer.wait_time = PUBLIC_LOBBY_REFRESH_SECONDS
	_directory_refresh_timer.timeout.connect(_on_directory_refresh_timeout)
	add_child(_directory_refresh_timer)
	_directory_refresh_timer.start()

func _fill_from_profile() -> void:
	_name_input.text = global.gamertag
	if _class_select != null:
		var idx := CLASS_IDS.find(global.class_id)
		_class_select.select(idx if idx >= 0 else 0)
	if _server_name_input != null:
		_server_name_input.text = _default_server_name()
	if _directory_url_input != null:
		_directory_url_input.text = global.lobby_directory_url_override

func _refresh_lobby_list() -> void:
	if _lobby_list == null:
		return
	_lobby_list.clear()
	var public_count := 0
	for lobby in _public_lobbies:
		var display_name := String(lobby.get("display_name", "Public Lobby"))
		var host_name := String(lobby.get("host_name", "Unknown Host"))
		var player_count := int(lobby.get("player_count", 1))
		var item_text := "%s  | Host: %s  | Players: %d" % [display_name, host_name, player_count]
		var item_index := _lobby_list.item_count
		_lobby_list.add_item(item_text)
		_lobby_list.set_item_metadata(item_index, {
			"kind": "public",
			"id": String(lobby.get("id", "")),
			"display_name": display_name,
		})
		_lobby_list.set_item_tooltip_enabled(item_index, true)
		_lobby_list.set_item_tooltip(item_index, "Public lobby listing. Join address is hidden.")
		public_count += 1

	var merged: Array[String] = []
	var on_web := OS.has_feature("web")
	for addr in global.recent_lobbies:
		var text := String(addr).strip_edges()
		if on_web and (text.begins_with("127.") or text.begins_with("localhost")):
			continue
		if not text.is_empty() and not merged.has(text):
			merged.append(text)
	if not on_web and not merged.has("127.0.0.1:%d" % DEFAULT_PORT):
		merged.insert(0, "127.0.0.1:%d" % DEFAULT_PORT)
	if public_count > 0 and not merged.is_empty():
		var divider_index := _lobby_list.item_count
		_lobby_list.add_item("Direct Join History")
		_lobby_list.set_item_disabled(divider_index, true)
	for addr in merged:
		var item_index := _lobby_list.item_count
		_lobby_list.add_item(addr)
		_lobby_list.set_item_metadata(item_index, {
			"kind": "direct",
			"entry": addr,
		})

func _refresh_multiplayer_actions() -> void:
	var on_web := OS.has_feature("web")
	if _host_btn != null:
		_host_btn.text = "Join Lobby" if on_web else "Host Lobby"
		_host_btn.disabled = false
		_host_btn.tooltip_text = "Join a public lobby from the list below or enter a direct address." if on_web else ""
	if _join_btn != null:
		_join_btn.visible = not on_web
		_join_btn.tooltip_text = "Join a public lobby from the list below or enter a direct address." if on_web else "Join a public or direct lobby."
	if _multiplayer_note_label != null:
		if on_web:
			_multiplayer_note_label.text = "Web build: play offline instantly, or join a public server from this website. Hosting from the browser is not available with the current WebSocket setup and still needs a relay/WebRTC backend."
		else:
			_multiplayer_note_label.text = "Desktop build: play offline, host lobbies for web and desktop players worldwide, or join an existing public lobby."
	if _host_info_label != null:
		if on_web:
			_host_info_label.text = "Offline mode works without a lobby. Public servers appear above by name only, with the real join address hidden from the list."
		else:
			var candidates := _get_host_candidate_addresses()
			if candidates.is_empty():
				_host_info_label.text = "Hosting binds to all network interfaces. To appear in the public server list, enter a public IP or domain above, set the same Server Directory URL as the website, and forward TCP port %d." % DEFAULT_PORT
			else:
				var examples: Array[String] = []
				for candidate in candidates:
					examples.append("ws://%s:%d" % [candidate, DEFAULT_PORT])
				_host_info_label.text = "LAN host reachable on: %s\nFor the public server list, enter your public IP or domain above and use the same Server Directory URL as the website. Players will only see your server name, not the address." % [", ".join(examples)]

func _get_host_candidate_addresses() -> Array[String]:
	var results: Array[String] = []
	for raw_address in IP.get_local_addresses():
		var address := String(raw_address).strip_edges()
		if address.is_empty():
			continue
		if address.find(":") != -1:
			continue
		if address.begins_with("127.") or address == "0.0.0.0":
			continue
		if not results.has(address):
			results.append(address)
	return results

func _default_join_scheme() -> String:
	if OS.has_feature("web"):
		var protocol := String(JavaScriptBridge.eval("window.location.protocol", true))
		if protocol == "https:":
			return SECURE_WEBSOCKET_SCHEME
	return WEBSOCKET_SCHEME

func _default_server_name() -> String:
	var cleaned: String = _name_input.text.strip_edges() if _name_input != null else String(global.gamertag)
	if cleaned.is_empty():
		cleaned = global.gamertag
	if cleaned.is_empty():
		cleaned = "Player"
	return "%s's Lobby" % cleaned

func _make_host_join_url() -> String:
	var raw_public_target := _public_host_input.text.strip_edges() if _public_host_input != null else ""
	if not raw_public_target.is_empty():
		return _normalize_lobby_target(raw_public_target)
	var host_candidates := _get_host_candidate_addresses()
	if host_candidates.is_empty():
		return "ws://127.0.0.1:%d" % DEFAULT_PORT
	return "ws://%s:%d" % [host_candidates[0], DEFAULT_PORT]

func _make_public_server_name() -> String:
	var cleaned := _server_name_input.text.strip_edges() if _server_name_input != null else ""
	if cleaned.is_empty():
		return _default_server_name()
	return cleaned.left(40)

func _update_directory_status(message: String) -> void:
	if _directory_status_label != null:
		_directory_status_label.text = message

func _refresh_public_lobbies() -> void:
	if DisplayServer.get_name() == "headless":
		_update_directory_status("Public server list is skipped in headless validation.")
		return
	var base_url: String = String(global.get_lobby_directory_url())
	if base_url.is_empty():
		_public_lobbies.clear()
		_refresh_lobby_list()
		_update_directory_status("Public server directory is disabled for this launch.")
		return
	if _directory_fetch_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var err := _directory_fetch_request.request(base_url.trim_suffix("/") + "/api/lobbies")
	if err != OK:
		_update_directory_status("Could not refresh public server list.")

func _on_refresh_public_pressed() -> void:
	_refresh_public_lobbies()

func _on_directory_refresh_timeout() -> void:
	_refresh_public_lobbies()

func _on_directory_fetch_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code < 200 or response_code >= 300:
		_public_lobbies.clear()
		_refresh_lobby_list()
		_update_directory_status("Public server list unavailable right now. Check the Server Directory URL and make sure the website/API is online.")
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not (json.data is Dictionary):
		_public_lobbies.clear()
		_refresh_lobby_list()
		_update_directory_status("Public server list returned invalid data.")
		return
	var data := json.data as Dictionary
	_public_lobbies.clear()
	var entries_variant: Variant = data.get("lobbies", [])
	if entries_variant is Array:
		for entry in entries_variant:
			if entry is Dictionary:
				_public_lobbies.append((entry as Dictionary).duplicate(true))
	_refresh_lobby_list()
	if _public_lobbies.is_empty():
		_update_directory_status("No public servers are hosting right now.")
	else:
		_update_directory_status("%d public server(s) online. IP addresses stay hidden in the list." % _public_lobbies.size())

func _resolve_public_lobby_and_join(lobby_id: String) -> void:
	if lobby_id.is_empty():
		_status_label.text = "This public lobby is missing a join target."
		return
	if _directory_resolve_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_status_label.text = "Already resolving another public server."
		return
	_pending_public_join_id = lobby_id
	_status_label.text = "Resolving public server..."
	var base_url: String = String(global.get_lobby_directory_url())
	var err := _directory_resolve_request.request(base_url.trim_suffix("/") + "/api/lobbies/%s" % lobby_id)
	if err != OK:
		_pending_public_join_id = ""
		_status_label.text = "Failed to resolve this public server."

func _on_directory_resolve_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if response_code < 200 or response_code >= 300:
		_pending_public_join_id = ""
		_status_label.text = "This public server is no longer available."
		_refresh_public_lobbies()
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not (json.data is Dictionary):
		_pending_public_join_id = ""
		_status_label.text = "This public server returned invalid data."
		return
	var data := json.data as Dictionary
	var join_url := String(data.get("join_url", ""))
	_pending_public_join_id = ""
	if join_url.is_empty():
		_status_label.text = "This public server has no join address."
		return
	_connect_to_lobby_target(join_url, "")

func _connect_to_lobby_target(target_url: String, recent_entry: String) -> void:
	global.stop_public_lobby_advertisement()
	var peer := WebSocketMultiplayerPeer.new()
	var err := peer.create_client(target_url)
	if err != OK:
		_status_label.text = "Failed to connect to %s." % target_url
		return
	multiplayer.set_multiplayer_peer(peer)
	if not recent_entry.is_empty():
		global.add_recent_lobby(recent_entry)
	_status_label.text = "Connecting to %s" % target_url
	_enter_game()

func _normalize_lobby_target(raw_entry: String) -> String:
	var cleaned := raw_entry.strip_edges()
	if cleaned.is_empty():
		return ""
	if cleaned.begins_with(WEBSOCKET_SCHEME) or cleaned.begins_with(SECURE_WEBSOCKET_SCHEME):
		return cleaned
	if cleaned.begins_with("http://"):
		return WEBSOCKET_SCHEME + cleaned.trim_prefix("http://")
	if cleaned.begins_with("https://"):
		return SECURE_WEBSOCKET_SCHEME + cleaned.trim_prefix("https://")
	if cleaned.find("://") != -1:
		return ""
	return _default_join_scheme() + cleaned

func _can_use_as_direct_lobby_entry(raw_entry: String) -> bool:
	var cleaned := raw_entry.strip_edges()
	if cleaned.is_empty():
		return false
	var lowered := cleaned.to_lower()
	if lowered.begins_with("http://") or lowered.begins_with("https://"):
		return false
	if lowered.find("/api/") != -1:
		return false
	return not _normalize_lobby_target(cleaned).is_empty()

func _selected_class_id() -> String:
	if _class_select == null:
		return global.class_id
	var index := clampi(_class_select.selected, 0, CLASS_IDS.size() - 1)
	return CLASS_IDS[index]

func _validate_name(name_text: String) -> bool:
	var cleaned := name_text.strip_edges()
	if cleaned.length() < NAME_MIN_LEN or cleaned.length() > NAME_MAX_LEN:
		return false
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_]+$")
	return regex.search(cleaned) != null

func _apply_profile_or_error() -> bool:
	var name_text := _name_input.text.strip_edges()
	if not _validate_name(name_text):
		_set_localized_status("invalid_name")
		return false
	global.set_profile(name_text, _selected_class_id())
	if _directory_url_input != null:
		global.set_lobby_directory_url_override(_directory_url_input.text)
	_set_localized_status("")
	return true

func _enter_game() -> void:
	global.dungeon1_etage_floor = 1
	var loading_text := "Welt wird geladen" if _language_code == "de" else "Loading world"
	if not global.begin_threaded_loading(loading_text):
		return
	var request_error := ResourceLoader.load_threaded_request(GAME_SCENE_PATH)
	if request_error != OK:
		global.cancel_threaded_loading()
		push_error("Could not start loading the world scene (%s)." % request_error)
		return
	var load_status := ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH)
	while load_status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		load_status = ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH)
	if load_status != ResourceLoader.THREAD_LOAD_LOADED:
		global.cancel_threaded_loading()
		push_error("World scene loading failed (status %s)." % load_status)
		return
	var packed_world := ResourceLoader.load_threaded_get(GAME_SCENE_PATH) as PackedScene
	if packed_world == null:
		global.cancel_threaded_loading()
		push_error("World scene did not load as a PackedScene.")
		return
	var change_error := get_tree().change_scene_to_packed(packed_world)
	if change_error != OK:
		global.cancel_threaded_loading()
		push_error("Could not open the world scene (%s)." % change_error)

func _on_start_offline_pressed() -> void:
	if not _apply_profile_or_error():
		return
	global.stop_public_lobby_advertisement()
	multiplayer.set_multiplayer_peer(null)
	_enter_game()

func _on_new_game_pressed() -> void:
	global.stop_public_lobby_advertisement()
	multiplayer.set_multiplayer_peer(null)
	global.reset_all_progress()
	_fill_from_profile()
	_set_localized_status("new_game_created")

func _on_host_pressed() -> void:
	_set_localized_status("multiplayer_removed")

func _on_add_lobby_pressed() -> void:
	if _address_input == null:
		return
	var entry := _address_input.text.strip_edges()
	if entry.is_empty():
		return
	global.add_recent_lobby(entry)
	_address_input.text = ""
	_refresh_lobby_list()

func _select_first_playable_lobby() -> bool:
	if _lobby_list == null:
		return false
	for item_index in _lobby_list.item_count:
		if _lobby_list.is_item_disabled(item_index):
			continue
		var metadata: Variant = _lobby_list.get_item_metadata(item_index)
		if metadata is Dictionary and not String((metadata as Dictionary).get("kind", "")).is_empty():
			_lobby_list.select(item_index)
			_lobby_list.ensure_current_is_visible()
			return true
	return false

func _on_lobby_item_activated(_item_index: int) -> void:
	_set_localized_status("multiplayer_removed")

func _on_join_pressed() -> void:
	_set_localized_status("multiplayer_removed")
