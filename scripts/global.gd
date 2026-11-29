extends Node

signal achievement_unlocked(achievement_id: String)
signal achievement_progress_changed

const ACHIEVEMENT_CATALOG := preload("res://scripts/achievement_catalog.gd")
const MUSHROOM_CATALOG := preload("res://scripts/mushroom_catalog.gd")
const ACHIEVEMENT_UI_SCRIPT := preload("res://scripts/achievement_ui.gd")

const SAVE_PATH := "user://savegame.json"
const DEFAULT_CLASS_ID := "berserk"
const VALID_CLASSES := ["berserk", "healer", "mage", "tank"]
const PLAYER_DESIGN_CLASSIC := "classic"
const PLAYER_DESIGN_LORE := "lore"
const DEFAULT_PLAYER_DESIGN := PLAYER_DESIGN_CLASSIC
const VALID_PLAYER_DESIGNS := [PLAYER_DESIGN_CLASSIC, PLAYER_DESIGN_LORE]
const DEFAULT_LOBBY_DIRECTORY_URL := "http://127.0.0.1:8787"
const LOBBY_DIRECTORY_HEARTBEAT_SECONDS := 15.0
const DEFAULT_LOCAL_LOBBY_ENTRY := "127.0.0.1:24567"
const WARP_SCENE_WORLD := "res://scenes/World/World.tscn"
const WARP_SCENE_DUNGEON_1 := "res://scenes/dungeon_1.tscn"
const WARP_SCENE_DUNGEON_1_ETAGE_X := "res://scenes/dungeon_1_etage_x.tscn"
const WARP_SCENE_RIFT_PATH_2 := "res://scenes/World/rift_(path_2).tscn"
const UNDERGROUND_SCENE := "res://scenes/World/underground.tscn"
const WARP_SCENE_FARMLANDS := "res://scenes/World/farmlands.tscn"
const DAY_CYCLE_MODE_AUTO := "auto"
const DAY_CYCLE_MODE_DAY := "day"
const DAY_CYCLE_MODE_NIGHT := "night"
const WORLD_DAY_CYCLE_DURATION_SECONDS := 20.0 * 60.0
const WORLD_DAY_CYCLE_START_RATIO := 0.18
const WORLD_DAY_FULL_LIGHT_END_RATIO := 0.25
const WORLD_DAY_TO_EVENING_END_RATIO := 0.3125
const WORLD_EVENING_END_RATIO := 0.4375
const WORLD_EVENING_TO_NIGHT_END_RATIO := 0.50
const WORLD_FULL_DARK_END_RATIO := 0.75
const WORLD_NIGHT_TO_MORNING_END_RATIO := 0.8125
const WORLD_MORNING_END_RATIO := 0.9375
const WEATHER_CLEAR := "clear"
const WEATHER_FOG := "fog"
const WEATHER_HEATWAVE := "heatwave"
const WEATHER_RAIN := "rain"
const WEATHER_THUNDERSTORM := "thunderstorm"
const WEATHER_WINDY := "windy"
const LEGACY_WEATHER_TORNADO := "tornado"
const VALID_WEATHER_OVERRIDES := [WEATHER_CLEAR, WEATHER_FOG, WEATHER_HEATWAVE, WEATHER_RAIN, WEATHER_THUNDERSTORM, WEATHER_WINDY]
const GAME_DIFFICULTY_EASY := "easy"
const GAME_DIFFICULTY_MEDIUM := "medium"
const GAME_DIFFICULTY_HARD := "hard"
const RIFT_REQUIRED_DUNGEON_FLOOR := 50
const RIFT_RUN_DURATION_SECONDS := 10 * 60
const RIFT_REENTRY_COOLDOWN_SECONDS := 30 * 60
const RIFT_REENTRY_BUY_COSTS := [50, 500, 5000]
const RIFT_DEBUG_GAMERTAG := "ValiWahlfish"
const DUNGEON_REBIRTH_FLOOR := 60
const FREE_DUNGEON_WARP_STARTING_MAX_FLOOR := 60
const FOGGY_VALLEY_NAME := "Foggy Valley"
const FOGGY_COAST_NAME := "Foggy Coast"
const FOGGY_FARMLANDS_NAME := "Foggy Farmlands"
const FOGGY_REALM_NAME := "the Foggy"
const FAST_TRAVEL_FX_SCRIPT := preload("res://scripts/fast_travel_fx.gd")
const TRANSITION_LOAD_SYMBOLS := preload("res://art/ui/load_symbol.png")
const TRANSITION_LOAD_SYMBOL_FRAME_SIZE := Vector2(32.0, 32.0)
const TRANSITION_LOAD_SYMBOL_FRAME_COUNT := 4
const VALID_DAY_CYCLE_MODES := [
	DAY_CYCLE_MODE_AUTO,
	DAY_CYCLE_MODE_DAY,
	DAY_CYCLE_MODE_NIGHT,
]
const VALID_GAME_DIFFICULTIES := [
	GAME_DIFFICULTY_EASY,
	GAME_DIFFICULTY_MEDIUM,
	GAME_DIFFICULTY_HARD,
]
const SOCIAL_RANKS: Array[Dictionary] = [
	{"name": "Outsider", "xp": 0},
	{"name": "Neutral", "xp": 1000},
	{"name": "Friendly", "xp": 5000},
	{"name": "Very Friendly", "xp": 12000},
	{"name": "Knightly", "xp": 50000},
	{"name": "Legendary", "xp": 100000},
	{"name": "Godly", "xp": 10000000},
	{"name": "King of all Kings", "xp": 100000000},
]
const UI_CLICK_SOUND_PATHS: Array[String] = [
	"res://music/button-click.mp3",
	"res://music/button_click.mp3",
	"res://music/ButtonClick.mp3"
]
const ACHIEVEMENT_UNLOCK_SOUND := preload("res://music/sfx/achievement_unlocked.wav")
const WARP_BLOCKED_SCENES := {
	"res://scenes/World/rimuru_trial.tscn": true,
	"res://scenes/World/rimuru.tscn": true,
}
const WARP_SCENES: Array[Dictionary] = [
	{
		"id": "dungeon_1",
		"name": "Dungeon 1 Entrance",
		"path": WARP_SCENE_DUNGEON_1,
		"min_level": 1,
		"needs_rimuru_phase3": false,
	},
]

var player_current_attack = false
var player_state: Dictionary = {}
var unlocked_achievements: Dictionary = {}
var achievement_mushroom_counts: Dictionary = {}
var rimuru_phase3_defeated: bool = false
var rimuru_trial_completed: bool = false
var in_rimuru_trial: bool = false
var tutorial_intro_shown: bool = false
var tutorial_level4_shown: bool = false
var tutorial_rimuru_shown: bool = false
var tutorial_path1_shown: bool = false
var tutorial_slime_killed: bool = false
var tutorial_electro_slime_shown: bool = false
var tutorial_electro_slime_pending: bool = false
var tutorial_core_mechanics_shown: bool = false
## Separate migration flag so players who already saw the old one-line intro
## receive the screenshot walkthrough once after this update.
var tutorial_screenshot_intro_shown: bool = false
var tutorial_boss_phases_shown: bool = false
var tutorial_boss_phases_pending: bool = false
var environment_tutorial_shown: bool = false
var tutorial_mobile_controls_shown: bool = false
var gail_tutorial_stage: int = 0
var gail_intro_complete: bool = false
var cave_lantern_lit: bool = false
var cave_slime_king_defeated: bool = false
var great_fog_defeated: bool = false
var tutorial_queue: Array[String] = []
var pending_respawn_death_prompt: bool = false
var coins: int = 0
var taro_highest_defeated_level: int = 0
var taro_active_quest_level: int = 0
var slime_slayer_highest_defeated_tier: int = 0
var slime_slayer_active_tier: int = 0
var slime_slayer_in_progress: bool = false
var slime_slayer_pending_spawn: bool = false
var gamertag: String = ""
var special_gamertag_unlocked: bool = false
var lore_npc_states: Dictionary = {}
var town_states: Dictionary = {}
var class_id: String = DEFAULT_CLASS_ID
var player_design_mode: String = DEFAULT_PLAYER_DESIGN
var player_redesign_migration_complete: bool = false
var player_sprite_sheet_redesign_complete: bool = false
var day_cycle_mode: String = DAY_CYCLE_MODE_AUTO
var weather_override: String = ""
var game_difficulty: String = GAME_DIFFICULTY_EASY
var social_xp: int = 0
var world_night_factor: float = 0.0
var world_day_cycle_elapsed_seconds: float = WORLD_DAY_CYCLE_DURATION_SECONDS * WORLD_DAY_CYCLE_START_RATIO
var world_daylight_factor: float = 1.0
var world_dawn_factor: float = 0.0
var world_dusk_factor: float = 0.0
var profile_setup_complete: bool = false
var recent_lobbies: Array[String] = [DEFAULT_LOCAL_LOBBY_ENTRY]
var lobby_directory_url_override: String = ""
var visited_scene_paths: Array[String] = []
var dungeon1_etage_floor: int = 1
var dungeon1_highest_etage_floor: int = 1
var dungeon_rebirth_count: int = 0
var dungeon_rebirth_ready: bool = false
var floor60_slayer_active: bool = false
var rift_session_end_unix: int = 0
var rift_time_remaining_seconds: float = float(RIFT_RUN_DURATION_SECONDS)
var rift_session_active: bool = false
var rift_reentry_cooldown_end_unix: int = 0
var rift_paid_entry_count: int = 0
var rift_boss_defeated_mask: int = 0
var rift_weather_rolled: bool = false
var rift_weather_storm: bool = false
var pending_scene_spawn_path: String = ""
var pending_scene_spawn_marker: String = ""
var total_play_time_seconds: int = 0
var _music_player: AudioStreamPlayer
var _current_music_path: String = ""
var _music_base_volume_db: float = -12.0
var _pending_background_music_path: String = ""
var _pending_background_music_stream: AudioStream
var _background_music_transition_active: bool = false
var _ui_click_player: AudioStreamPlayer
var _ui_click_stream: AudioStream
var _last_ui_click_time_sec: float = -10.0
var _achievement_sound_player: AudioStreamPlayer
var _encounter_music_player: AudioStreamPlayer
var _encounter_music_path: String = ""
var _encounter_music_request_key: String = ""
var _encounter_music_target_volume_db: float = -7.0
var _encounter_music_duck_db: float = 7.5
var _encounter_music_mix_target: float = 0.0
var _encounter_music_mix_current: float = 0.0
var _clear_encounter_music_when_silent: bool = false
var _encounter_music_transition_active: bool = false
var _menu_music_player: AudioStreamPlayer
var _menu_music_path: String = ""
var _menu_music_request_key: String = ""
var _menu_music_volume_db: float = -20.0
var _menu_music_duck_db: float = 9.0
var _pending_menu_music_path: String = ""
var _pending_menu_music_stream: AudioStream
var _menu_music_tween: Tween
var _music_tween: Tween
var _special_sound_duck_until_sec: float = 0.0
var _special_sound_duck_db: float = 10.0
var _transition_layer: CanvasLayer
var _fast_travel_in_progress := false
var _transition_rect: ColorRect
var _transition_label: Label
var _transition_symbol: TextureRect
var _transition_symbol_frames: Array[AtlasTexture] = []
var _transition_timer: Timer
var _transition_clear_timer: Timer
var _transition_dots_timer: Timer
var _transition_in_progress: bool = false
var _pending_music_fade_in: bool = false
var _transition_base_text: String = "Loading"
var _transition_dot_count: int = 0


enum SceneType {
	WORLD
}

var current_scene = SceneType.WORLD
var transition_scene = false
var _lobby_directory_request: HTTPRequest
var _lobby_directory_timer: Timer
var _lobby_directory_mode := ""
var _advertised_lobby_id := ""
var _advertised_lobby_token := ""
var _advertised_lobby_name := ""
var _advertised_lobby_join_url := ""


var game_first_loadin = true

func _ready() -> void:
	_configure_desktop_window()
	_setup_lobby_directory()
	_setup_transition_overlay()
	_setup_ui_audio()
	load_from_disk()
	var achievement_ui := ACHIEVEMENT_UI_SCRIPT.new()
	achievement_ui.name = "AchievementUI"
	add_child(achievement_ui)
	_update_world_day_cycle(0.0)

func _process(delta: float) -> void:
	_update_encounter_music_mix(delta)
	if _special_sound_duck_until_sec > 0.0 and Time.get_ticks_msec() / 1000.0 >= _special_sound_duck_until_sec:
		_special_sound_duck_until_sec = 0.0
		_apply_music_mix_now()
	_update_world_day_cycle(delta)
	if rift_session_active and rift_time_remaining_seconds > 0.0 and not is_rift_debug_mode():
		rift_time_remaining_seconds = maxf(0.0, rift_time_remaining_seconds - delta)
		rift_session_end_unix = _get_unix_time_sec() + ceili(rift_time_remaining_seconds)
		if rift_time_remaining_seconds <= 0.0:
			rift_session_active = false
			rift_session_end_unix = 0

func _input(event: InputEvent) -> void:
	if event == null:
		return
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var toggle_fullscreen := key_event.pressed and not key_event.echo and (
			key_event.keycode == KEY_F11
			or (key_event.alt_pressed and key_event.keycode in [KEY_ENTER, KEY_KP_ENTER])
		)
		if toggle_fullscreen and not OS.has_feature("mobile"):
			_toggle_desktop_fullscreen()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			_maybe_play_ui_click_for_mouse()
		return
	if event.is_action_pressed("ui_accept"):
		_maybe_play_ui_click_for_accept()

func _configure_desktop_window() -> void:
	if OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_min_size(Vector2i(960, 540))

func _toggle_desktop_fullscreen() -> void:
	var fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN
	)

func _setup_lobby_directory() -> void:
	_lobby_directory_request = HTTPRequest.new()
	add_child(_lobby_directory_request)
	_lobby_directory_request.request_completed.connect(_on_lobby_directory_request_completed)

	_lobby_directory_timer = Timer.new()
	_lobby_directory_timer.one_shot = false
	_lobby_directory_timer.wait_time = LOBBY_DIRECTORY_HEARTBEAT_SECONDS
	_lobby_directory_timer.timeout.connect(_on_lobby_directory_heartbeat_timeout)
	add_child(_lobby_directory_timer)

func _setup_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "SceneTransitionLayer"
	_transition_layer.layer = 200
	add_child(_transition_layer)

	_transition_rect = ColorRect.new()
	_transition_rect.anchor_right = 1.0
	_transition_rect.anchor_bottom = 1.0
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_transition_rect.color = Color(0.02, 0.03, 0.05, 0.0)
	_transition_rect.visible = false
	_transition_layer.add_child(_transition_rect)

	_transition_label = Label.new()
	_transition_label.anchor_left = 0.5
	_transition_label.anchor_right = 0.5
	_transition_label.anchor_top = 0.5
	_transition_label.anchor_bottom = 0.5
	_transition_label.offset_left = -180.0
	_transition_label.offset_right = 180.0
	_transition_label.offset_top = -22.0
	_transition_label.offset_bottom = 22.0
	_transition_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_transition_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_transition_label.add_theme_font_size_override("font_size", 22)
	_transition_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, 0.0))
	_transition_label.text = "Loading"
	_transition_rect.add_child(_transition_label)

	_transition_symbol = TextureRect.new()
	_transition_symbol.anchor_left = 0.5
	_transition_symbol.anchor_right = 0.5
	_transition_symbol.anchor_top = 0.5
	_transition_symbol.anchor_bottom = 0.5
	_transition_symbol.offset_left = -32.0
	_transition_symbol.offset_right = 32.0
	_transition_symbol.offset_top = 34.0
	_transition_symbol.offset_bottom = 98.0
	_transition_symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_transition_symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_transition_symbol.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_transition_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_symbol.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_transition_rect.add_child(_transition_symbol)
	for frame_index in range(TRANSITION_LOAD_SYMBOL_FRAME_COUNT):
		var frame := AtlasTexture.new()
		frame.atlas = TRANSITION_LOAD_SYMBOLS
		frame.region = Rect2(Vector2(float(frame_index) * TRANSITION_LOAD_SYMBOL_FRAME_SIZE.x, 0.0), TRANSITION_LOAD_SYMBOL_FRAME_SIZE)
		_transition_symbol_frames.append(frame)
	_set_transition_symbol_frame(0)

	_transition_timer = Timer.new()
	_transition_timer.one_shot = true
	_transition_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_transition_timer)

	_transition_clear_timer = Timer.new()
	_transition_clear_timer.one_shot = true
	_transition_clear_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_transition_clear_timer.timeout.connect(_clear_transition_overlay)
	add_child(_transition_clear_timer)

	_transition_dots_timer = Timer.new()
	_transition_dots_timer.one_shot = false
	_transition_dots_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_transition_dots_timer.wait_time = 0.28
	_transition_dots_timer.timeout.connect(_advance_transition_dots)
	add_child(_transition_dots_timer)

func _setup_ui_audio() -> void:
	var click_path := _resolve_audio_stream_path(UI_CLICK_SOUND_PATHS)
	_ui_click_stream = load(click_path) as AudioStream if not click_path.is_empty() else null
	_ui_click_player = AudioStreamPlayer.new()
	_ui_click_player.name = "UIClickPlayer"
	_ui_click_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui_click_player.stream = _ui_click_stream
	# Keep UI feedback clearly audible over dungeon music without overwhelming it.
	_ui_click_player.volume_db = -5.0
	add_child(_ui_click_player)
	_achievement_sound_player = AudioStreamPlayer.new()
	_achievement_sound_player.name = "AchievementUnlockSound"
	_achievement_sound_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_achievement_sound_player.stream = ACHIEVEMENT_UNLOCK_SOUND
	_achievement_sound_player.volume_db = -3.0
	_achievement_sound_player.max_polyphony = 2
	add_child(_achievement_sound_player)
	var tree := get_tree()
	if tree != null:
		if not tree.node_added.is_connected(_on_tree_node_added):
			tree.node_added.connect(_on_tree_node_added)
		_register_button_clicks_recursive(tree.root)

func _register_button_clicks_recursive(node: Node) -> void:
	if node == null:
		return
	_register_button_click(node)
	for child in node.get_children():
		_register_button_clicks_recursive(child)

func _on_tree_node_added(node: Node) -> void:
	_register_button_click(node)

func _register_button_click(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node == self or node == _ui_click_player:
		return
	if node is BaseButton:
		var button := node as BaseButton
		var click_callable := Callable(self, "play_ui_click")
		if not button.pressed.is_connected(click_callable):
			button.pressed.connect(click_callable)
	if node is OptionButton:
		var option_button := node as OptionButton
		var item_callable := Callable(self, "_on_option_button_item_selected")
		if not option_button.item_selected.is_connected(item_callable):
			option_button.item_selected.connect(item_callable)

func _on_option_button_item_selected(_index: int) -> void:
	play_ui_click()

func play_ui_click() -> void:
	if _ui_click_player == null or not is_instance_valid(_ui_click_player):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if (now - _last_ui_click_time_sec) < 0.06:
		return
	if _ui_click_stream == null:
		var click_path := _resolve_audio_stream_path(UI_CLICK_SOUND_PATHS)
		_ui_click_stream = load(click_path) as AudioStream if not click_path.is_empty() else null
		_ui_click_player.stream = _ui_click_stream
	if _ui_click_player.stream == null:
		return
	_last_ui_click_time_sec = now
	_ui_click_player.stop()
	_ui_click_player.play()

func _maybe_play_ui_click_for_mouse() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var hovered := viewport.gui_get_hovered_control()
	if not _is_clickable_ui_control(hovered):
		return
	play_ui_click()

func _maybe_play_ui_click_for_accept() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var focus_owner := viewport.gui_get_focus_owner()
	if not _is_clickable_ui_control(focus_owner):
		return
	play_ui_click()

func _is_clickable_ui_control(control: Control) -> bool:
	if control == null or not is_instance_valid(control):
		return false
	if not control.is_visible_in_tree():
		return false
	if control == _transition_rect:
		return false
	if control is BaseButton:
		return true
	if control is OptionButton:
		return true
	if control is LineEdit:
		return true
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	return control.focus_mode != Control.FOCUS_NONE

func reset_all_progress() -> void:
	stop_public_lobby_advertisement()
	player_current_attack = false
	player_state = {}
	unlocked_achievements.clear()
	achievement_mushroom_counts.clear()
	achievement_progress_changed.emit()
	rimuru_phase3_defeated = false
	rimuru_trial_completed = false
	in_rimuru_trial = false
	tutorial_intro_shown = false
	tutorial_level4_shown = false
	tutorial_rimuru_shown = false
	tutorial_path1_shown = false
	tutorial_slime_killed = false
	tutorial_electro_slime_shown = false
	tutorial_electro_slime_pending = false
	tutorial_core_mechanics_shown = false
	tutorial_screenshot_intro_shown = false
	tutorial_boss_phases_shown = false
	tutorial_boss_phases_pending = false
	environment_tutorial_shown = false
	tutorial_mobile_controls_shown = false
	gail_tutorial_stage = 0
	gail_intro_complete = false
	cave_lantern_lit = false
	cave_slime_king_defeated = false
	great_fog_defeated = false
	tutorial_queue.clear()
	pending_respawn_death_prompt = false
	coins = 0
	taro_highest_defeated_level = 0
	taro_active_quest_level = 0
	slime_slayer_highest_defeated_tier = 0
	slime_slayer_active_tier = 0
	slime_slayer_in_progress = false
	slime_slayer_pending_spawn = false
	gamertag = ""
	lore_npc_states.clear()
	town_states.clear()
	class_id = DEFAULT_CLASS_ID
	player_design_mode = DEFAULT_PLAYER_DESIGN
	player_redesign_migration_complete = true
	player_sprite_sheet_redesign_complete = true
	weather_override = ""
	game_difficulty = GAME_DIFFICULTY_EASY
	social_xp = 0
	profile_setup_complete = false
	recent_lobbies.clear()
	recent_lobbies.append(DEFAULT_LOCAL_LOBBY_ENTRY)
	lobby_directory_url_override = ""
	visited_scene_paths.clear()
	dungeon1_etage_floor = 1
	dungeon1_highest_etage_floor = 1
	dungeon_rebirth_count = 0
	dungeon_rebirth_ready = false
	floor60_slayer_active = false
	rift_session_end_unix = 0
	rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
	rift_session_active = false
	rift_reentry_cooldown_end_unix = 0
	rift_paid_entry_count = 0
	rift_boss_defeated_mask = 0
	rift_weather_rolled = false
	rift_weather_storm = false
	total_play_time_seconds = 0
	current_scene = SceneType.WORLD
	transition_scene = false
	game_first_loadin = true
	save_to_disk()

func finish_changescenes() -> void:
	if transition_scene == true:
		transition_scene = false
		current_scene = SceneType.WORLD

func save_player_state(state: Dictionary) -> void:
	player_state = state.duplicate(true)
	save_to_disk()

func load_player_state() -> Dictionary:
	return player_state.duplicate(true)

func _sanitize_class(input_class: String) -> String:
	var lowered := input_class.to_lower()
	return lowered if VALID_CLASSES.has(lowered) else DEFAULT_CLASS_ID

func sanitize_day_cycle_mode(mode: String) -> String:
	var lowered := mode.to_lower()
	return lowered if VALID_DAY_CYCLE_MODES.has(lowered) else DAY_CYCLE_MODE_AUTO

func sanitize_weather_override(weather_type: String) -> String:
	var lowered := weather_type.to_lower().strip_edges()
	# Existing saves used the old Tornado weather. Keep them playable, but migrate
	# them into the visual-free Windy weather as soon as they are loaded.
	if lowered == LEGACY_WEATHER_TORNADO:
		lowered = WEATHER_WINDY
	return lowered if VALID_WEATHER_OVERRIDES.has(lowered) else ""

func set_weather_override(weather_type: String, should_save: bool = true) -> void:
	weather_override = sanitize_weather_override(weather_type)
	if should_save:
		save_to_disk()

func sanitize_game_difficulty(mode: String) -> String:
	var lowered := mode.to_lower()
	return lowered if VALID_GAME_DIFFICULTIES.has(lowered) else ""

func has_selected_difficulty() -> bool:
	return not game_difficulty.is_empty()

func set_game_difficulty(mode: String, should_save: bool = true) -> void:
	game_difficulty = sanitize_game_difficulty(mode)
	if should_save:
		save_to_disk()

func get_enemy_health_multiplier() -> float:
	var rebirth_multiplier := pow(1.45, float(dungeon_rebirth_count))
	match game_difficulty:
		GAME_DIFFICULTY_MEDIUM:
			return 1.12 * rebirth_multiplier
		GAME_DIFFICULTY_HARD:
			return 1.42 * rebirth_multiplier
		_:
			return rebirth_multiplier

func get_enemy_attack_multiplier() -> float:
	var rebirth_multiplier := pow(1.28, float(dungeon_rebirth_count))
	match game_difficulty:
		GAME_DIFFICULTY_MEDIUM:
			return 1.16 * rebirth_multiplier
		GAME_DIFFICULTY_HARD:
			return 1.58 * rebirth_multiplier
		_:
			return rebirth_multiplier

func get_enemy_defense_multiplier() -> float:
	var rebirth_multiplier := pow(1.18, float(dungeon_rebirth_count))
	match game_difficulty:
		GAME_DIFFICULTY_MEDIUM:
			return 1.10 * rebirth_multiplier
		GAME_DIFFICULTY_HARD:
			return 1.32 * rebirth_multiplier
		_:
			return rebirth_multiplier

func get_enemy_speed_multiplier() -> float:
	var rebirth_multiplier := pow(1.035, float(dungeon_rebirth_count))
	match game_difficulty:
		GAME_DIFFICULTY_MEDIUM:
			return 1.04 * rebirth_multiplier
		GAME_DIFFICULTY_HARD:
			return 1.10 * rebirth_multiplier
		_:
			return rebirth_multiplier

func get_social_rank_index() -> int:
	var best_index := 0
	for i in range(SOCIAL_RANKS.size()):
		var rank_entry := SOCIAL_RANKS[i]
		if social_xp >= int(rank_entry.get("xp", 0)):
			best_index = i
	return best_index

func get_social_rank_name() -> String:
	return String(SOCIAL_RANKS[get_social_rank_index()].get("name", "Outsider"))

func get_next_social_rank_xp() -> int:
	var rank_index := get_social_rank_index()
	if rank_index >= SOCIAL_RANKS.size() - 1:
		return -1
	return int(SOCIAL_RANKS[rank_index + 1].get("xp", -1))

func add_social_xp(amount: int, should_save: bool = true) -> void:
	if amount <= 0:
		return
	social_xp = maxi(0, social_xp + amount)
	if should_save:
		save_to_disk()

func get_social_trade_discount_multiplier() -> float:
	match get_social_rank_index():
		7:
			return 0.70
		6:
			return 0.78
		5:
			return 0.85
		4:
			return 0.90
		3:
			return 0.94
		2:
			return 0.97
		1:
			return 0.99
		_:
			return 1.0

func get_social_sell_bonus_multiplier() -> float:
	match get_social_rank_index():
		7:
			return 1.35
		6:
			return 1.26
		5:
			return 1.18
		4:
			return 1.12
		3:
			return 1.08
		2:
			return 1.05
		1:
			return 1.02
		_:
			return 1.0

func set_world_night_factor(value: float) -> void:
	world_night_factor = clampf(value, 0.0, 1.0)

func get_active_night_factor() -> float:
	if not is_environment_cycle_unlocked():
		return 0.0
	match day_cycle_mode:
		DAY_CYCLE_MODE_DAY:
			return 0.0
		DAY_CYCLE_MODE_NIGHT:
			return 1.0
		_:
			return clampf(world_night_factor, 0.0, 1.0)

func _update_world_day_cycle(delta: float) -> void:
	if not is_environment_cycle_unlocked():
		world_daylight_factor = 1.0
		world_night_factor = 0.0
		world_dawn_factor = 0.0
		world_dusk_factor = 0.0
		return
	if day_cycle_mode == DAY_CYCLE_MODE_AUTO:
		world_day_cycle_elapsed_seconds = fposmod(
			world_day_cycle_elapsed_seconds + maxf(delta, 0.0),
			WORLD_DAY_CYCLE_DURATION_SECONDS
		)
	var state := get_current_world_day_cycle_state()
	world_daylight_factor = float(state.get("daylight", 1.0))
	world_night_factor = float(state.get("night", 0.0))
	world_dawn_factor = float(state.get("dawn", 0.0))
	world_dusk_factor = float(state.get("dusk", 0.0))

func get_current_world_day_cycle_state() -> Dictionary:
	if not is_environment_cycle_unlocked():
		return {"daylight": 1.0, "night": 0.0, "dawn": 0.0, "dusk": 0.0}
	match day_cycle_mode:
		DAY_CYCLE_MODE_DAY:
			return {"daylight": 1.0, "night": 0.0, "dawn": 0.0, "dusk": 0.0}
		DAY_CYCLE_MODE_NIGHT:
			return {"daylight": 0.0, "night": 1.0, "dawn": 0.0, "dusk": 0.0}
		_:
			return get_world_day_cycle_state(world_day_cycle_elapsed_seconds)

func get_world_clock_hour() -> float:
	if not is_environment_cycle_unlocked():
		return 12.0
	match day_cycle_mode:
		DAY_CYCLE_MODE_DAY:
			return 12.0
		DAY_CYCLE_MODE_NIGHT:
			return 0.0
		_:
			var phase := fposmod(world_day_cycle_elapsed_seconds, WORLD_DAY_CYCLE_DURATION_SECONDS) / WORLD_DAY_CYCLE_DURATION_SECONDS
			return fposmod(10.0 + phase * 24.0, 24.0)

func get_current_world_weather_state() -> Dictionary:
	if not is_environment_cycle_unlocked():
		return _get_weather_override_state(WEATHER_CLEAR)
	if not weather_override.is_empty():
		return _get_weather_override_state(weather_override)
	var phase := fposmod(world_day_cycle_elapsed_seconds, WORLD_DAY_CYCLE_DURATION_SECONDS) / WORLD_DAY_CYCLE_DURATION_SECONDS
	var dawn_fog := _weather_window(phase, 0.07, 0.15, 0.24)
	var heatwave := _weather_window(phase, 0.22, 0.31, 0.41)
	var rain_front := _weather_window(phase, 0.36, 0.44, 0.54)
	var thunderstorm := _weather_window(phase, 0.49, 0.58, 0.68)
	var windy := _weather_window(phase, 0.63, 0.69, 0.76)
	var night_fog := _weather_window(phase, 0.76, 0.85, 0.95)
	var mist := clampf(maxf(dawn_fog, night_fog) + rain_front * 0.18 + thunderstorm * 0.14, 0.0, 1.0)
	# Wind is its own weather state: a breezy day should not spawn rain.
	var rain := clampf(rain_front * 0.86 + thunderstorm, 0.0, 1.0)
	var storm := thunderstorm
	var wind := clampf(0.14 + rain_front * 0.28 + thunderstorm * 0.54 + windy * 0.84 + heatwave * 0.10, 0.0, 1.0)
	var cloud := clampf(maxf(mist * 0.72, rain_front * 0.86) + thunderstorm * 0.24 + windy * 0.12, 0.0, 1.0)
	var weather_type := WEATHER_CLEAR
	var dominant_weight := 0.12
	var candidates: Array[Dictionary] = [
		{"type": WEATHER_FOG, "weight": maxf(dawn_fog, night_fog)},
		{"type": WEATHER_HEATWAVE, "weight": heatwave},
		{"type": WEATHER_RAIN, "weight": rain_front},
		{"type": WEATHER_THUNDERSTORM, "weight": thunderstorm},
		{"type": WEATHER_WINDY, "weight": windy},
	]
	for candidate in candidates:
		var weight := float(candidate.get("weight", 0.0))
		if weight > dominant_weight:
			dominant_weight = weight
			weather_type = String(candidate.get("type", WEATHER_CLEAR))
	var weather_intensity := dominant_weight
	if weather_type == WEATHER_CLEAR:
		weather_intensity = clampf(1.0 - maxf(cloud, heatwave * 0.55), 0.0, 1.0)
	return {
		"type": weather_type,
		"intensity": clampf(weather_intensity, 0.0, 1.0),
		"clear": clampf(1.0 - maxf(cloud, heatwave * 0.42), 0.0, 1.0),
		"cloud": cloud,
		"mist": mist,
		"rain": rain,
		"wind": wind,
		"storm": storm,
		"lightning": thunderstorm,
		"heat": heatwave,
		"windy": windy,
	}

func is_environment_cycle_unlocked() -> bool:
	return dungeon_rebirth_count >= 1

func _get_weather_override_state(weather_type: String) -> Dictionary:
	match weather_type:
		WEATHER_FOG:
			return {"type": WEATHER_FOG, "intensity": 1.0, "clear": 0.30, "cloud": 0.62, "mist": 0.96, "rain": 0.0, "wind": 0.10, "storm": 0.0, "lightning": 0.0, "heat": 0.0, "windy": 0.0}
		WEATHER_HEATWAVE:
			return {"type": WEATHER_HEATWAVE, "intensity": 1.0, "clear": 0.86, "cloud": 0.08, "mist": 0.0, "rain": 0.0, "wind": 0.18, "storm": 0.0, "lightning": 0.0, "heat": 1.0, "windy": 0.0}
		WEATHER_RAIN:
			return {"type": WEATHER_RAIN, "intensity": 1.0, "clear": 0.16, "cloud": 0.86, "mist": 0.24, "rain": 0.86, "wind": 0.38, "storm": 0.0, "lightning": 0.0, "heat": 0.0, "windy": 0.0}
		WEATHER_THUNDERSTORM:
			return {"type": WEATHER_THUNDERSTORM, "intensity": 1.0, "clear": 0.0, "cloud": 1.0, "mist": 0.38, "rain": 1.0, "wind": 0.78, "storm": 1.0, "lightning": 0.84, "heat": 0.0, "windy": 0.0}
		WEATHER_WINDY:
			return {"type": WEATHER_WINDY, "intensity": 1.0, "clear": 0.58, "cloud": 0.30, "mist": 0.08, "rain": 0.0, "wind": 1.0, "storm": 0.0, "lightning": 0.0, "heat": 0.0, "windy": 1.0}
		_:
			return {"type": WEATHER_CLEAR, "intensity": 1.0, "clear": 1.0, "cloud": 0.0, "mist": 0.0, "rain": 0.0, "wind": 0.08, "storm": 0.0, "lightning": 0.0, "heat": 0.0, "windy": 0.0}

func _weather_window(phase: float, rise_start: float, peak: float, fall_end: float) -> float:
	if phase <= rise_start or phase >= fall_end:
		return 0.0
	if phase <= peak:
		return smoothstep(rise_start, peak, phase)
	return 1.0 - smoothstep(peak, fall_end, phase)

func get_world_day_cycle_state(elapsed_seconds: float, cycle_duration: float = WORLD_DAY_CYCLE_DURATION_SECONDS) -> Dictionary:
	var safe_duration := maxf(cycle_duration, 1.0)
	var phase := fposmod(elapsed_seconds, safe_duration) / safe_duration
	var daylight := 1.0
	var night := 0.0
	var dawn := 0.0
	var dusk := 0.0
	if phase < WORLD_DAY_FULL_LIGHT_END_RATIO:
		pass
	elif phase < WORLD_DAY_TO_EVENING_END_RATIO:
		var t := inverse_lerp(WORLD_DAY_FULL_LIGHT_END_RATIO, WORLD_DAY_TO_EVENING_END_RATIO, phase)
		var blend := smoothstep(0.0, 1.0, t)
		daylight = lerpf(1.0, 0.5, blend)
		dusk = blend
	elif phase < WORLD_EVENING_END_RATIO:
		daylight = 0.5
		dusk = 1.0
	elif phase < WORLD_EVENING_TO_NIGHT_END_RATIO:
		var t := inverse_lerp(WORLD_EVENING_END_RATIO, WORLD_EVENING_TO_NIGHT_END_RATIO, phase)
		var blend := smoothstep(0.0, 1.0, t)
		daylight = lerpf(0.5, 0.0, blend)
		night = blend
		dusk = 1.0 - blend
	elif phase < WORLD_FULL_DARK_END_RATIO:
		daylight = 0.0
		night = 1.0
	elif phase < WORLD_NIGHT_TO_MORNING_END_RATIO:
		var t := inverse_lerp(WORLD_FULL_DARK_END_RATIO, WORLD_NIGHT_TO_MORNING_END_RATIO, phase)
		var blend := smoothstep(0.0, 1.0, t)
		daylight = lerpf(0.0, 0.5, blend)
		night = 1.0 - blend
		dawn = blend
	elif phase < WORLD_MORNING_END_RATIO:
		daylight = 0.5
		dawn = 1.0
	else:
		var t := inverse_lerp(WORLD_MORNING_END_RATIO, 1.0, phase)
		var blend := smoothstep(0.0, 1.0, t)
		daylight = lerpf(0.5, 1.0, blend)
		dawn = 1.0 - blend
	return {
		"daylight": daylight,
		"night": night,
		"dawn": dawn,
		"dusk": dusk,
	}

func _serialize_state() -> Dictionary:
	return {
		"player_state": player_state,
		"unlocked_achievements": unlocked_achievements,
		"achievement_mushroom_counts": achievement_mushroom_counts,
		"rimuru_phase3_defeated": rimuru_phase3_defeated,
		"rimuru_trial_completed": rimuru_trial_completed,
		"in_rimuru_trial": in_rimuru_trial,
		"tutorial_intro_shown": tutorial_intro_shown,
		"tutorial_level4_shown": tutorial_level4_shown,
		"tutorial_rimuru_shown": tutorial_rimuru_shown,
		"tutorial_path1_shown": tutorial_path1_shown,
		"tutorial_slime_killed": tutorial_slime_killed,
		"tutorial_electro_slime_shown": tutorial_electro_slime_shown,
		"tutorial_core_mechanics_shown": tutorial_core_mechanics_shown,
		"tutorial_screenshot_intro_shown": tutorial_screenshot_intro_shown,
		"tutorial_boss_phases_shown": tutorial_boss_phases_shown,
		"environment_tutorial_shown": environment_tutorial_shown,
		"tutorial_mobile_controls_shown": tutorial_mobile_controls_shown,
		"gail_tutorial_stage": gail_tutorial_stage,
		"gail_intro_complete": gail_intro_complete,
		"cave_lantern_lit": cave_lantern_lit,
		"cave_slime_king_defeated": cave_slime_king_defeated,
		"great_fog_defeated": great_fog_defeated,
		"pending_respawn_death_prompt": pending_respawn_death_prompt,
		"coins": coins,
		"taro_highest_defeated_level": taro_highest_defeated_level,
		"taro_active_quest_level": taro_active_quest_level,
		"slime_slayer_highest_defeated_tier": slime_slayer_highest_defeated_tier,
		"slime_slayer_active_tier": slime_slayer_active_tier,
		"slime_slayer_in_progress": slime_slayer_in_progress,
		"slime_slayer_pending_spawn": slime_slayer_pending_spawn,
		"gamertag": gamertag,
		"special_gamertag_unlocked": special_gamertag_unlocked,
		"lore_npc_states": lore_npc_states,
		"town_states": town_states,
		"class_id": class_id,
		"player_design_mode": player_design_mode,
		"player_redesign_migration_complete": player_redesign_migration_complete,
		"player_sprite_sheet_redesign_complete": player_sprite_sheet_redesign_complete,
		"day_cycle_mode": day_cycle_mode,
		"weather_override": weather_override,
		"game_difficulty": game_difficulty,
		"social_xp": social_xp,
		"profile_setup_complete": profile_setup_complete,
		"recent_lobbies": recent_lobbies,
		"lobby_directory_url_override": lobby_directory_url_override,
		"visited_scene_paths": visited_scene_paths,
		"dungeon1_etage_floor": dungeon1_etage_floor,
		"dungeon1_highest_etage_floor": dungeon1_highest_etage_floor,
		"dungeon_rebirth_count": dungeon_rebirth_count,
		"dungeon_rebirth_ready": dungeon_rebirth_ready,
		"floor60_slayer_active": floor60_slayer_active,
		"rift_session_end_unix": rift_session_end_unix,
		"rift_time_remaining_seconds": rift_time_remaining_seconds,
		"rift_reentry_cooldown_end_unix": rift_reentry_cooldown_end_unix,
		"rift_paid_entry_count": rift_paid_entry_count,
		"rift_boss_defeated_mask": rift_boss_defeated_mask,
		"rift_weather_rolled": rift_weather_rolled,
		"rift_weather_storm": rift_weather_storm,
		"total_play_time_seconds": total_play_time_seconds,
	}

func load_from_disk() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var content := file.get_as_text()
	if content.is_empty():
		return
	var json := JSON.new()
	if json.parse(content) != OK:
		return
	if not (json.data is Dictionary):
		return
	var state := json.data as Dictionary
	var loaded_player_state: Variant = state.get("player_state", {})
	if loaded_player_state is Dictionary:
		player_state = (loaded_player_state as Dictionary).duplicate(true)
	else:
		player_state = {}
	unlocked_achievements.clear()
	var saved_achievements: Variant = state.get("unlocked_achievements", {})
	if saved_achievements is Dictionary:
		for achievement_id in (saved_achievements as Dictionary).keys():
			var key := String(achievement_id)
			if not ACHIEVEMENT_CATALOG.get_entry(key).is_empty() and bool(saved_achievements[achievement_id]):
				unlocked_achievements[key] = true
	achievement_mushroom_counts.clear()
	var saved_mushrooms: Variant = state.get("achievement_mushroom_counts", {})
	if saved_mushrooms is Dictionary:
		for species in MUSHROOM_CATALOG.SPECIES:
			var species_id := String(species.get("id", ""))
			achievement_mushroom_counts[species_id] = clampi(int(saved_mushrooms.get(species_id, 0)), 0, 2)
	if not state.has("achievement_mushroom_counts"):
		_seed_mushroom_achievement_from_legacy_inventory()
	rimuru_phase3_defeated = bool(state.get("rimuru_phase3_defeated", false))
	rimuru_trial_completed = bool(state.get("rimuru_trial_completed", false))
	in_rimuru_trial = bool(state.get("in_rimuru_trial", false))
	tutorial_intro_shown = bool(state.get("tutorial_intro_shown", false))
	tutorial_level4_shown = bool(state.get("tutorial_level4_shown", false))
	tutorial_rimuru_shown = bool(state.get("tutorial_rimuru_shown", false))
	tutorial_path1_shown = bool(state.get("tutorial_path1_shown", false))
	tutorial_slime_killed = bool(state.get("tutorial_slime_killed", false))
	tutorial_electro_slime_shown = bool(state.get("tutorial_electro_slime_shown", false))
	tutorial_electro_slime_pending = false
	tutorial_core_mechanics_shown = bool(state.get("tutorial_core_mechanics_shown", false))
	tutorial_screenshot_intro_shown = bool(state.get("tutorial_screenshot_intro_shown", false))
	tutorial_boss_phases_shown = bool(state.get("tutorial_boss_phases_shown", false))
	tutorial_boss_phases_pending = false
	environment_tutorial_shown = bool(state.get("environment_tutorial_shown", false))
	tutorial_mobile_controls_shown = bool(state.get("tutorial_mobile_controls_shown", false))
	gail_tutorial_stage = clampi(int(state.get("gail_tutorial_stage", 0)), 0, 5)
	gail_intro_complete = bool(state.get("gail_intro_complete", false))
	cave_lantern_lit = bool(state.get("cave_lantern_lit", false))
	cave_slime_king_defeated = bool(state.get("cave_slime_king_defeated", false))
	great_fog_defeated = bool(state.get("great_fog_defeated", false))
	pending_respawn_death_prompt = bool(state.get("pending_respawn_death_prompt", false))
	coins = int(state.get("coins", 0))
	taro_highest_defeated_level = int(state.get("taro_highest_defeated_level", 0))
	taro_active_quest_level = int(state.get("taro_active_quest_level", 0))
	slime_slayer_highest_defeated_tier = int(state.get("slime_slayer_highest_defeated_tier", 0))
	slime_slayer_active_tier = int(state.get("slime_slayer_active_tier", 0))
	slime_slayer_in_progress = bool(state.get("slime_slayer_in_progress", false))
	slime_slayer_pending_spawn = bool(state.get("slime_slayer_pending_spawn", false))
	gamertag = String(state.get("gamertag", ""))
	special_gamertag_unlocked = bool(state.get("special_gamertag_unlocked", false))
	lore_npc_states.clear()
	var lore_states_variant: Variant = state.get("lore_npc_states", {})
	if lore_states_variant is Dictionary:
		for lore_quest_id in (lore_states_variant as Dictionary).keys():
			var lore_state: Variant = (lore_states_variant as Dictionary).get(lore_quest_id, {})
			if lore_state is Dictionary:
				lore_npc_states[String(lore_quest_id)] = (lore_state as Dictionary).duplicate(true)
	town_states.clear()
	var town_states_variant: Variant = state.get("town_states", {})
	if town_states_variant is Dictionary:
		for town_id in (town_states_variant as Dictionary).keys():
			var town_state: Variant = (town_states_variant as Dictionary).get(town_id, {})
			if town_state is Dictionary:
				town_states[String(town_id)] = (town_state as Dictionary).duplicate(true)
	class_id = _sanitize_class(String(state.get("class_id", DEFAULT_CLASS_ID)))
	player_design_mode = sanitize_player_design_mode(String(state.get("player_design_mode", DEFAULT_PLAYER_DESIGN)))
	player_redesign_migration_complete = bool(state.get("player_redesign_migration_complete", false))
	player_sprite_sheet_redesign_complete = bool(state.get("player_sprite_sheet_redesign_complete", false))
	# Existing saves used the old sprites by default. Switch them once to the
	# supplied player sheet while preserving the class-design toggle for later choices.
	if not player_redesign_migration_complete:
		player_design_mode = PLAYER_DESIGN_CLASSIC
		player_redesign_migration_complete = true
		call_deferred("save_to_disk")
	if not player_sprite_sheet_redesign_complete:
		player_design_mode = PLAYER_DESIGN_CLASSIC
		player_sprite_sheet_redesign_complete = true
		call_deferred("save_to_disk")
	day_cycle_mode = sanitize_day_cycle_mode(String(state.get("day_cycle_mode", DAY_CYCLE_MODE_AUTO)))
	weather_override = sanitize_weather_override(String(state.get("weather_override", "")))
	game_difficulty = sanitize_game_difficulty(String(state.get("game_difficulty", GAME_DIFFICULTY_EASY)))
	if game_difficulty.is_empty():
		game_difficulty = GAME_DIFFICULTY_EASY
	social_xp = maxi(0, int(state.get("social_xp", 0)))
	profile_setup_complete = bool(state.get("profile_setup_complete", false))
	lobby_directory_url_override = String(state.get("lobby_directory_url_override", "")).strip_edges()
	recent_lobbies.clear()
	var lobbies_variant: Variant = state.get("recent_lobbies", [DEFAULT_LOCAL_LOBBY_ENTRY])
	if lobbies_variant is Array:
		for entry in (lobbies_variant as Array):
			var lobby := String(entry).strip_edges()
			if not lobby.is_empty():
				recent_lobbies.append(lobby)
	if recent_lobbies.is_empty():
		recent_lobbies.append(DEFAULT_LOCAL_LOBBY_ENTRY)
	visited_scene_paths.clear()
	var visited_variant: Variant = state.get("visited_scene_paths", [])
	if visited_variant is Array:
		for scene_entry in (visited_variant as Array):
			var scene_path := String(scene_entry).strip_edges()
			if scene_path.is_empty():
				continue
			if not visited_scene_paths.has(scene_path):
				visited_scene_paths.append(scene_path)
	dungeon1_etage_floor = maxi(1, int(state.get("dungeon1_etage_floor", 1)))
	dungeon1_highest_etage_floor = maxi(dungeon1_etage_floor, int(state.get("dungeon1_highest_etage_floor", dungeon1_etage_floor)))
	dungeon_rebirth_count = maxi(0, int(state.get("dungeon_rebirth_count", 0)))
	_backfill_achievements_from_progress()
	dungeon_rebirth_ready = bool(state.get("dungeon_rebirth_ready", false))
	floor60_slayer_active = bool(state.get("floor60_slayer_active", false))
	var saved_rift_end := maxi(0, int(state.get("rift_session_end_unix", 0)))
	if state.has("rift_time_remaining_seconds"):
		rift_time_remaining_seconds = clampf(float(state.get("rift_time_remaining_seconds", RIFT_RUN_DURATION_SECONDS)), 0.0, float(RIFT_RUN_DURATION_SECONDS))
	elif saved_rift_end > 0:
		rift_time_remaining_seconds = clampf(float(saved_rift_end - _get_unix_time_sec()), 0.0, float(RIFT_RUN_DURATION_SECONDS))
	else:
		rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
	rift_session_end_unix = 0
	rift_session_active = false
	rift_reentry_cooldown_end_unix = maxi(0, int(state.get("rift_reentry_cooldown_end_unix", 0)))
	rift_paid_entry_count = clampi(int(state.get("rift_paid_entry_count", 0)), 0, RIFT_REENTRY_BUY_COSTS.size())
	rift_boss_defeated_mask = clampi(int(state.get("rift_boss_defeated_mask", 0)), 0, 7)
	rift_weather_rolled = bool(state.get("rift_weather_rolled", false))
	rift_weather_storm = bool(state.get("rift_weather_storm", false))
	total_play_time_seconds = maxi(0, int(state.get("total_play_time_seconds", 0)))
	_clear_elapsed_rift_cooldown(false)

func save_to_disk() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_serialize_state(), "\t"))

func is_achievement_unlocked(achievement_id: String) -> bool:
	return bool(unlocked_achievements.get(achievement_id, false))

func get_mushroom_achievement_progress() -> int:
	var total := 0
	for species in MUSHROOM_CATALOG.SPECIES:
		total += clampi(int(achievement_mushroom_counts.get(String(species.get("id", "")), 0)), 0, 2)
	return total

func unlock_achievement(achievement_id: String) -> void:
	if ACHIEVEMENT_CATALOG.get_entry(achievement_id).is_empty() or is_achievement_unlocked(achievement_id):
		return
	unlocked_achievements[achievement_id] = true
	save_to_disk()
	achievement_progress_changed.emit()
	_play_achievement_sound()
	achievement_unlocked.emit(achievement_id)

func _play_achievement_sound() -> void:
	if _achievement_sound_player == null or not is_instance_valid(_achievement_sound_player) or _achievement_sound_player.stream == null:
		return
	_achievement_sound_player.stop()
	_achievement_sound_player.pitch_scale = 1.0
	_achievement_sound_player.play()
	duck_music_for_special_sound(_achievement_sound_player.stream.get_length() + 0.12, 10.0)

func duck_music_for_special_sound(duration_sec: float, duck_db: float = 10.0) -> void:
	if duration_sec <= 0.0:
		return
	var now_sec := Time.get_ticks_msec() / 1000.0
	_special_sound_duck_until_sec = maxf(_special_sound_duck_until_sec, now_sec + duration_sec)
	_special_sound_duck_db = maxf(_special_sound_duck_db, duck_db)
	_apply_music_mix_now()

func record_mushroom_acquired(item_id: String, amount: int = 1) -> void:
	if amount <= 0:
		return
	var species_index := MUSHROOM_CATALOG.get_species_index(item_id)
	if species_index < 0 or String(MUSHROOM_CATALOG.SPECIES[species_index].get("id", "")) != item_id:
		return
	var previous := clampi(int(achievement_mushroom_counts.get(item_id, 0)), 0, 2)
	var current := mini(2, previous + amount)
	if current == previous:
		return
	achievement_mushroom_counts[item_id] = current
	if get_mushroom_achievement_progress() >= MUSHROOM_CATALOG.SPECIES.size() * 2:
		unlock_achievement("surgical_precision")
	else:
		save_to_disk()
		achievement_progress_changed.emit()

func show_achievement_panel() -> void:
	var achievement_ui := get_node_or_null("AchievementUI")
	if achievement_ui != null and achievement_ui.has_method("show_panel"):
		achievement_ui.call("show_panel")

func _backfill_achievements_from_progress() -> void:
	if slime_slayer_highest_defeated_tier > 0:
		unlocked_achievements["dungeon_master"] = true
	if great_fog_defeated:
		unlocked_achievements["fogbreaker"] = true
	if dungeon_rebirth_count > 0:
		unlocked_achievements["reborn"] = true
	if taro_highest_defeated_level >= 5:
		unlocked_achievements["taro_conqueror"] = true
	if get_mushroom_achievement_progress() >= MUSHROOM_CATALOG.SPECIES.size() * 2:
		unlocked_achievements["surgical_precision"] = true

func _seed_mushroom_achievement_from_legacy_inventory() -> void:
	var inventory: Variant = player_state.get("inventory_items", [])
	if not (inventory is Array):
		return
	for item_variant in (inventory as Array):
		if not (item_variant is Dictionary):
			continue
		var item: Dictionary = item_variant
		var item_id := String(item.get("id", ""))
		var species_index := MUSHROOM_CATALOG.get_species_index(item_id)
		if species_index < 0 or String(MUSHROOM_CATALOG.SPECIES[species_index].get("id", "")) != item_id:
			continue
		achievement_mushroom_counts[item_id] = mini(2, maxi(0, int(item.get("count", 0))))

func add_play_time_seconds(seconds: int) -> void:
	if seconds <= 0:
		return
	total_play_time_seconds += seconds
	save_to_disk()

func _get_unix_time_sec() -> int:
	return int(Time.get_unix_time_from_system())

func _clear_elapsed_rift_cooldown(should_save: bool = true) -> void:
	if rift_reentry_cooldown_end_unix <= 0:
		return
	if _get_unix_time_sec() < rift_reentry_cooldown_end_unix:
		return
	rift_reentry_cooldown_end_unix = 0
	rift_paid_entry_count = 0
	rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
	rift_boss_defeated_mask = 0
	rift_weather_rolled = false
	rift_weather_storm = false
	if should_save:
		save_to_disk()

func get_rift_remaining_seconds() -> int:
	if is_rift_debug_mode():
		return RIFT_RUN_DURATION_SECONDS
	return maxi(0, ceili(rift_time_remaining_seconds))

func is_rift_session_active() -> bool:
	return rift_session_active and (rift_time_remaining_seconds > 0.0 or is_rift_debug_mode())

func is_rift_debug_mode() -> bool:
	return gamertag.strip_edges() == RIFT_DEBUG_GAMERTAG

func get_rift_cooldown_remaining_seconds() -> int:
	if is_rift_debug_mode():
		return 0
	# A partially used run can always be resumed; cooldown only applies after exhaustion.
	if rift_time_remaining_seconds > 0.0:
		return 0
	_clear_elapsed_rift_cooldown()
	if rift_reentry_cooldown_end_unix <= 0:
		return 0
	return maxi(0, rift_reentry_cooldown_end_unix - _get_unix_time_sec())

func can_enter_rift() -> Dictionary:
	if is_rift_debug_mode():
		return {"ok": true, "reason": ""}
	if dungeon1_highest_etage_floor < RIFT_REQUIRED_DUNGEON_FLOOR:
		return {
			"ok": false,
			"reason": "Reach Dungeon Floor %d first." % RIFT_REQUIRED_DUNGEON_FLOOR,
		}
	if get_rift_cooldown_remaining_seconds() > 0:
		return {
			"ok": false,
			"reason": "The Foggy is unstable right now.",
		}
	return {"ok": true, "reason": ""}

func get_next_rift_buy_cost() -> int:
	_clear_elapsed_rift_cooldown()
	if rift_paid_entry_count < 0 or rift_paid_entry_count >= RIFT_REENTRY_BUY_COSTS.size():
		return -1
	return int(RIFT_REENTRY_BUY_COSTS[rift_paid_entry_count])

func can_buy_rift_reentry() -> bool:
	return get_rift_cooldown_remaining_seconds() > 0 and get_next_rift_buy_cost() > 0

func begin_rift_session(paid_entry: bool = false) -> bool:
	if is_rift_debug_mode():
		rift_session_active = true
		rift_session_end_unix = 0
		save_to_disk()
		return true
	if paid_entry:
		if not can_buy_rift_reentry():
			return false
		rift_paid_entry_count = mini(rift_paid_entry_count + 1, RIFT_REENTRY_BUY_COSTS.size())
		rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
		rift_boss_defeated_mask = 0
		rift_weather_rolled = false
	else:
		if get_rift_cooldown_remaining_seconds() > 0:
			return false
	rift_reentry_cooldown_end_unix = 0
	if rift_time_remaining_seconds <= 0.0:
		rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
		rift_boss_defeated_mask = 0
		rift_weather_rolled = false
	rift_session_active = true
	rift_session_end_unix = _get_unix_time_sec() + ceili(rift_time_remaining_seconds)
	save_to_disk()
	return true

func end_rift_session(_start_cooldown: bool = true) -> void:
	rift_session_active = false
	rift_session_end_unix = 0
	if is_rift_debug_mode():
		save_to_disk()
		return
	if rift_time_remaining_seconds <= 0.0:
		rift_time_remaining_seconds = 0.0
		rift_boss_defeated_mask = 0
		rift_weather_rolled = false
		rift_weather_storm = false
		rift_reentry_cooldown_end_unix = _get_unix_time_sec() + RIFT_REENTRY_COOLDOWN_SECONDS
	else:
		rift_reentry_cooldown_end_unix = 0
	save_to_disk()

func mark_rift_boss_defeated(tier: int) -> void:
	if tier < 1 or tier > 3:
		return
	rift_boss_defeated_mask |= 1 << (tier - 1)

func is_rift_boss_defeated(tier: int) -> bool:
	if tier < 1 or tier > 3:
		return false
	return (rift_boss_defeated_mask & (1 << (tier - 1))) != 0

func set_profile(new_gamertag: String, new_class_id: String) -> void:
	gamertag = new_gamertag
	class_id = _sanitize_class(new_class_id)
	profile_setup_complete = true
	save_to_disk()

func sanitize_player_design_mode(input_mode: String) -> String:
	var normalized := input_mode.to_lower().strip_edges()
	return normalized if VALID_PLAYER_DESIGNS.has(normalized) else DEFAULT_PLAYER_DESIGN

func set_player_design_mode(new_mode: String) -> void:
	player_design_mode = sanitize_player_design_mode(new_mode)
	save_to_disk()

func unlock_special_gamertag() -> void:
	if special_gamertag_unlocked:
		return
	special_gamertag_unlocked = true
	save_to_disk()

func set_lobby_directory_url_override(new_value: String) -> void:
	lobby_directory_url_override = new_value.strip_edges().trim_suffix("/")
	save_to_disk()

func _resolve_web_lobby_directory_url() -> String:
	if not OS.has_feature("web"):
		return ""
	var resolved := String(JavaScriptBridge.eval("""
		(function () {
			if (window.location.protocol === "file:") {
				return "";
			}
			if (typeof window.GAME_LOBBY_DIRECTORY_URL === "string" && window.GAME_LOBBY_DIRECTORY_URL.trim().length > 0) {
				return window.GAME_LOBBY_DIRECTORY_URL.trim().replace(/[/]+$/, "");
			}
			return new URL(".", window.location.href).href.replace(/[/]+$/, "");
		})()
	""", true)).strip_edges()
	return resolved.trim_suffix("/")

func get_lobby_directory_url() -> String:
	if not lobby_directory_url_override.is_empty():
		return lobby_directory_url_override.trim_suffix("/")
	if OS.has_feature("web"):
		return _resolve_web_lobby_directory_url()
	return DEFAULT_LOBBY_DIRECTORY_URL

func start_public_lobby_advertisement(display_name: String, join_url: String) -> void:
	if get_lobby_directory_url().is_empty():
		return
	_advertised_lobby_name = display_name.strip_edges()
	_advertised_lobby_join_url = join_url.strip_edges()
	if _advertised_lobby_name.is_empty() or _advertised_lobby_join_url.is_empty():
		return
	_request_lobby_directory("/api/register", {
		"display_name": _advertised_lobby_name,
		"host_name": gamertag,
		"join_url": _advertised_lobby_join_url,
	})

func stop_public_lobby_advertisement() -> void:
	if _lobby_directory_timer != null:
		_lobby_directory_timer.stop()
	if get_lobby_directory_url().is_empty():
		_clear_public_lobby_advertisement()
		return
	if _advertised_lobby_id.is_empty() or _advertised_lobby_token.is_empty():
		_clear_public_lobby_advertisement()
		return
	_request_lobby_directory("/api/unregister", {
		"id": _advertised_lobby_id,
		"token": _advertised_lobby_token,
	})

func _clear_public_lobby_advertisement() -> void:
	_advertised_lobby_id = ""
	_advertised_lobby_token = ""
	_advertised_lobby_name = ""
	_advertised_lobby_join_url = ""

func _request_lobby_directory(path: String, payload: Dictionary) -> void:
	var base_url := get_lobby_directory_url()
	if _lobby_directory_request == null or base_url.is_empty():
		return
	if _lobby_directory_request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	var body := JSON.stringify(payload)
	_lobby_directory_mode = path
	var err := _lobby_directory_request.request(
		base_url.trim_suffix("/") + path,
		["Content-Type: application/json"],
		HTTPClient.METHOD_POST,
		body
	)
	if err != OK and path != "/api/unregister":
		_lobby_directory_mode = ""

func _on_lobby_directory_heartbeat_timeout() -> void:
	if _advertised_lobby_id.is_empty() or _advertised_lobby_token.is_empty():
		return
	_request_lobby_directory("/api/heartbeat", {
		"id": _advertised_lobby_id,
		"token": _advertised_lobby_token,
	})

func _on_lobby_directory_request_completed(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var mode := _lobby_directory_mode
	_lobby_directory_mode = ""
	if response_code < 200 or response_code >= 300:
		if mode == "/api/unregister":
			_clear_public_lobby_advertisement()
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not (json.data is Dictionary):
		return
	var data := json.data as Dictionary
	match mode:
		"/api/register":
			_advertised_lobby_id = String(data.get("id", ""))
			_advertised_lobby_token = String(data.get("token", ""))
			if not _advertised_lobby_id.is_empty() and not _advertised_lobby_token.is_empty() and _lobby_directory_timer != null:
				_lobby_directory_timer.start()
		"/api/unregister":
			_clear_public_lobby_advertisement()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if rift_session_active:
			rift_session_active = false
			rift_session_end_unix = 0
			save_to_disk()
		stop_public_lobby_advertisement()

func can_change_class_now(in_combat: bool) -> bool:
	return profile_setup_complete and not in_combat

func add_recent_lobby(address: String) -> void:
	var cleaned := address.strip_edges()
	if cleaned.is_empty():
		return
	recent_lobbies.erase(cleaned)
	recent_lobbies.insert(0, cleaned)
	if recent_lobbies.size() > 12:
		recent_lobbies = recent_lobbies.slice(0, 12)
	save_to_disk()

func queue_tutorial_text(text: String) -> void:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return
	tutorial_queue.append(trimmed)

func pop_tutorial_text() -> String:
	if tutorial_queue.is_empty():
		return ""
	return tutorial_queue.pop_front()

func clear_tutorial_text_queue() -> void:
	tutorial_queue.clear()

func play_background_music(path: String, volume_db: float = -12.0) -> void:
	if path.is_empty():
		stop_background_music()
		return
	play_background_music_candidates([path], volume_db)

func play_background_music_candidates(paths: Array[String], volume_db: float = -12.0) -> void:
	if paths.is_empty():
		stop_background_music()
		return
	var resolved_path := _resolve_audio_stream_path(paths)
	var stream := load(resolved_path) as AudioStream if not resolved_path.is_empty() else null
	if stream == null:
		push_warning("Failed to load background music candidates: %s" % ", ".join(paths))
		stop_background_music()
		return
	_ensure_music_player()
	clear_encounter_music()
	_music_base_volume_db = volume_db
	if _current_music_path == resolved_path and _music_player.playing:
		_apply_music_mix_now()
		return
	_pending_background_music_path = resolved_path
	_pending_background_music_stream = stream
	if _pending_music_fade_in or _music_player.stream == null or not _music_player.playing:
		_start_pending_background_music()
	else:
		_fade_to_pending_background_music()

func _fade_to_pending_background_music() -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	_kill_music_tween()
	_background_music_transition_active = true
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -40.0, 1.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_music_tween.tween_callback(Callable(self, "_start_pending_background_music"))

func _start_pending_background_music() -> void:
	if _music_player == null or not is_instance_valid(_music_player) or _pending_background_music_stream == null:
		_background_music_transition_active = false
		return
	_kill_music_tween()
	_background_music_transition_active = true
	_music_player.stop()
	_music_player.stream = _pending_background_music_stream
	_music_player.volume_db = -40.0
	_music_player.play()
	_current_music_path = _pending_background_music_path
	_pending_background_music_path = ""
	_pending_background_music_stream = null
	_pending_music_fade_in = false
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", _get_background_music_target_volume(), 1.60).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_music_tween.finished.connect(_finish_background_music_transition, CONNECT_ONE_SHOT)

func _finish_background_music_transition() -> void:
	_background_music_transition_active = false
	_music_tween = null
	_apply_music_mix_now()

func set_encounter_music_candidates(paths: Array[String], blend: float, volume_db: float = -7.0, duck_db: float = 7.5) -> void:
	if paths.is_empty():
		clear_encounter_music()
		return
	var request_key := "|".join(paths)
	_ensure_encounter_music_player()
	if request_key != _encounter_music_request_key or _encounter_music_player.stream == null:
		var resolved_path := _resolve_audio_stream_path(paths)
		var stream := load(resolved_path) as AudioStream if not resolved_path.is_empty() else null
		if stream == null:
			clear_encounter_music(true)
			return
		_encounter_music_player.stop()
		_encounter_music_player.stream = stream
		_encounter_music_player.volume_db = -40.0
		_encounter_music_player.play()
		_encounter_music_path = resolved_path
		_encounter_music_request_key = request_key
	_encounter_music_target_volume_db = volume_db
	_encounter_music_duck_db = duck_db
	_encounter_music_mix_target = clampf(blend, 0.0, 1.0)
	_clear_encounter_music_when_silent = false
func clear_encounter_music(immediate: bool = false) -> void:
	if immediate:
		_stop_encounter_music_immediately()
		return
	_encounter_music_mix_target = 0.0
	_clear_encounter_music_when_silent = true

func set_menu_music_candidates(paths: Array[String], volume_db: float = -20.0, duck_db: float = 9.0) -> void:
	if paths.is_empty():
		clear_menu_music()
		return
	var request_key := "|".join(paths)
	_ensure_menu_music_player()
	if request_key != _menu_music_request_key or _menu_music_player.stream == null:
		var resolved_path := _resolve_audio_stream_path(paths)
		var stream := load(resolved_path) as AudioStream if not resolved_path.is_empty() else null
		if stream == null:
			clear_menu_music()
			return
		_pending_menu_music_path = resolved_path
		_pending_menu_music_stream = stream
		_menu_music_request_key = request_key
	_menu_music_volume_db = volume_db
	_menu_music_duck_db = duck_db
	if _pending_menu_music_stream != null:
		if _menu_music_player.playing and _menu_music_player.stream != null:
			_fade_to_pending_menu_music()
		else:
			_start_pending_menu_music()
	_apply_music_mix_now()

func _fade_to_pending_menu_music() -> void:
	_kill_menu_music_tween()
	_menu_music_tween = create_tween()
	_menu_music_tween.tween_property(_menu_music_player, "volume_db", -40.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_menu_music_tween.tween_callback(Callable(self, "_start_pending_menu_music"))

func _start_pending_menu_music() -> void:
	if _menu_music_player == null or not is_instance_valid(_menu_music_player) or _pending_menu_music_stream == null:
		return
	_kill_menu_music_tween()
	_menu_music_player.stop()
	_menu_music_player.stream = _pending_menu_music_stream
	_menu_music_player.volume_db = -40.0
	_menu_music_player.play()
	_menu_music_path = _pending_menu_music_path
	_pending_menu_music_path = ""
	_pending_menu_music_stream = null
	_menu_music_tween = create_tween()
	_menu_music_tween.tween_property(_menu_music_player, "volume_db", _menu_music_volume_db, 1.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func clear_menu_music(immediate: bool = false) -> void:
	_menu_music_request_key = ""
	_menu_music_path = ""
	_pending_menu_music_path = ""
	_pending_menu_music_stream = null
	if _menu_music_player != null and is_instance_valid(_menu_music_player) and _menu_music_player.playing and not immediate:
		_kill_menu_music_tween()
		_menu_music_tween = create_tween()
		_menu_music_tween.tween_property(_menu_music_player, "volume_db", -40.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_menu_music_tween.tween_callback(Callable(self, "_stop_menu_music"))
	elif _menu_music_player != null and is_instance_valid(_menu_music_player):
		_stop_menu_music()
	_apply_music_mix_now()

func _stop_menu_music() -> void:
	_kill_menu_music_tween()
	if _menu_music_player != null and is_instance_valid(_menu_music_player):
		_menu_music_player.stop()
		_menu_music_player.stream = null
	_apply_music_mix_now()

func _kill_menu_music_tween() -> void:
	if _menu_music_tween != null and is_instance_valid(_menu_music_tween):
		_menu_music_tween.kill()
	_menu_music_tween = null

func _resolve_audio_stream_path(paths: Array[String]) -> String:
	var available: Array[String] = []
	for candidate in paths:
		if not ResourceLoader.exists(candidate):
			continue
		var loaded := load(candidate)
		if loaded is AudioStream:
			available.append(candidate)
	return available.pick_random() if not available.is_empty() else ""

func stop_background_music() -> void:
	_kill_music_tween()
	_stop_encounter_music_immediately()
	clear_menu_music(true)
	_background_music_transition_active = false
	_pending_background_music_path = ""
	_pending_background_music_stream = null
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	_current_music_path = ""

func _ensure_music_player() -> void:
	if _music_player != null and is_instance_valid(_music_player):
		return
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "BackgroundMusic"
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)
	_music_player.finished.connect(_on_music_finished)

func _ensure_encounter_music_player() -> void:
	if _encounter_music_player != null and is_instance_valid(_encounter_music_player):
		return
	_encounter_music_player = AudioStreamPlayer.new()
	_encounter_music_player.name = "EncounterMusic"
	_encounter_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_encounter_music_player)
	_encounter_music_player.finished.connect(_on_encounter_music_finished)

func _ensure_menu_music_player() -> void:
	if _menu_music_player != null and is_instance_valid(_menu_music_player):
		return
	_menu_music_player = AudioStreamPlayer.new()
	_menu_music_player.name = "MenuMusic"
	_menu_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_menu_music_player)
	_menu_music_player.finished.connect(_on_menu_music_finished)

func _on_music_finished() -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	if _music_player.stream == null:
		return
	_music_player.play()

func _on_encounter_music_finished() -> void:
	if _encounter_music_player == null or not is_instance_valid(_encounter_music_player):
		return
	if _encounter_music_player.stream == null:
		return
	_encounter_music_player.play()

func _on_menu_music_finished() -> void:
	if _menu_music_player == null or not is_instance_valid(_menu_music_player):
		return
	if _menu_music_player.stream == null:
		return
	_menu_music_player.play()

func transition_with_loading(target_scene_path: String, loading_text: String = "Loading", fade_out_sec: float = 1.25, hold_sec: float = 0.65) -> bool:
	# Callers use this result to avoid marking the player as transitioning when
	# a previous scene fade is still completing.
	if _transition_in_progress:
		return false
	if target_scene_path.strip_edges().is_empty() or not ResourceLoader.exists(target_scene_path):
		return false
	_transition_in_progress = true
	_pending_music_fade_in = true
	_show_transition_overlay(loading_text)
	_fade_out_music(fade_out_sec)
	_transition_timer.stop()
	_transition_timer.wait_time = maxf(0.05, fade_out_sec + hold_sec)
	_transition_timer.timeout.connect(func() -> void:
		var change_error := get_tree().change_scene_to_file(target_scene_path)
		if change_error != OK:
			_transition_in_progress = false
			_transition_dots_timer.stop()
			if _transition_rect != null:
				_transition_rect.visible = false
			return
		_transition_clear_timer.start(0.82)
	, CONNECT_ONE_SHOT)
	_transition_timer.start()
	return true

func begin_threaded_loading(loading_text: String = "Loading") -> bool:
	if _transition_in_progress:
		return false
	_transition_in_progress = true
	_pending_music_fade_in = true
	_transition_timer.stop()
	_transition_clear_timer.stop()
	_show_transition_overlay(loading_text)
	_fade_out_music(0.25)
	return true

func finish_threaded_loading() -> void:
	if _transition_in_progress:
		_transition_clear_timer.start(0.55)

func cancel_threaded_loading() -> void:
	if _transition_in_progress:
		_clear_transition_overlay()

func start_fast_travel(target_scene_path: String) -> void:
	if _fast_travel_in_progress or target_scene_path.strip_edges().is_empty():
		return
	_fast_travel_in_progress = true
	var player := _get_current_player()
	var scene_root := get_tree().current_scene
	if player != null and scene_root != null:
		var departure_fx := FAST_TRAVEL_FX_SCRIPT.new()
		scene_root.add_child(departure_fx)
		departure_fx.begin_departure(player.global_position)
		_nudge_camera_upward(player)
		await get_tree().create_timer(0.20).timeout
		player.visible = false
		await departure_fx.finished
	get_tree().change_scene_to_file(target_scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	var arrival_player := _get_current_player()
	var arrival_scene := get_tree().current_scene
	if arrival_player != null and arrival_scene != null:
		arrival_player.visible = false
		arrival_player.set_physics_process(false)
		var arrival_fx := FAST_TRAVEL_FX_SCRIPT.new()
		arrival_scene.add_child(arrival_fx)
		arrival_fx.begin_arrival(arrival_player.global_position)
		await arrival_fx.finished
		arrival_player.visible = true
		arrival_player.set_physics_process(true)
	_fast_travel_in_progress = false

func _get_current_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("player")
	for candidate in players:
		if candidate is Node2D and is_instance_valid(candidate):
			return candidate as Node2D
	return null

func _nudge_camera_upward(player: Node2D) -> void:
	if player == null:
		return
	var cameras := player.find_children("*", "Camera2D", true, false)
	if cameras.is_empty():
		return
	var camera := cameras[0] as Camera2D
	if camera == null:
		return
	var original_offset := camera.offset
	var tween := create_tween()
	tween.tween_property(camera, "offset", original_offset + Vector2(0.0, -66.0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "offset", original_offset, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func is_transition_in_progress() -> bool:
	return _transition_in_progress

func queue_scene_spawn_marker(scene_path: String, marker_name: String) -> void:
	pending_scene_spawn_path = scene_path.strip_edges()
	pending_scene_spawn_marker = marker_name.strip_edges()

func consume_scene_spawn_marker(scene_path: String) -> String:
	var normalized_scene_path := scene_path.strip_edges()
	if pending_scene_spawn_path != normalized_scene_path:
		return ""
	var marker_name := pending_scene_spawn_marker
	pending_scene_spawn_path = ""
	pending_scene_spawn_marker = ""
	return marker_name

func _fade_out_music(duration: float) -> void:
	_kill_music_tween()
	var fade_background := _music_player != null and is_instance_valid(_music_player) and _music_player.stream != null and _music_player.playing
	var fade_encounter := _encounter_music_player != null and is_instance_valid(_encounter_music_player) and _encounter_music_player.stream != null and _encounter_music_player.playing
	if not fade_background and not fade_encounter:
		return
	_music_tween = create_tween()
	var tween_duration := maxf(0.05, duration)
	if fade_background:
		_background_music_transition_active = true
		_music_tween.parallel().tween_property(_music_player, "volume_db", -40.0, tween_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if fade_encounter:
		_encounter_music_transition_active = true
		_music_tween.parallel().tween_property(_encounter_music_player, "volume_db", -40.0, tween_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

func _kill_music_tween() -> void:
	if _music_tween != null and is_instance_valid(_music_tween):
		_music_tween.kill()
	_music_tween = null

func _show_transition_overlay(text: String) -> void:
	if _transition_rect == null or _transition_label == null:
		return
	_transition_base_text = text.strip_edges()
	if _transition_base_text.is_empty():
		_transition_base_text = "Loading"
	_transition_dot_count = 0
	_transition_rect.visible = true
	_transition_rect.color = Color(0.02, 0.03, 0.05, 0.0)
	_transition_label.text = _transition_base_text
	_set_transition_symbol_frame(0)
	_transition_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, 0.0))
	_transition_dots_timer.start()
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.parallel().tween_property(_transition_rect, "color:a", 0.92, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(_set_transition_text_alpha, 0.0, 1.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _clear_transition_overlay() -> void:
	if _transition_rect == null or _transition_label == null:
		_transition_in_progress = false
		return
	_transition_dots_timer.stop()
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.parallel().tween_property(_transition_rect, "color:a", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(_set_transition_text_alpha, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(func() -> void:
		if _transition_rect != null:
			_transition_rect.visible = false
		if _transition_label != null:
			_transition_label.text = _transition_base_text
		_transition_in_progress = false
	)

func _advance_transition_dots() -> void:
	_transition_dot_count = (_transition_dot_count + 1) % 4
	_set_transition_symbol_frame(_transition_dot_count)

func _set_transition_symbol_frame(frame_index: int) -> void:
	if _transition_symbol == null or _transition_symbol_frames.is_empty():
		return
	_transition_symbol.texture = _transition_symbol_frames[wrapi(frame_index, 0, _transition_symbol_frames.size())]

func _set_transition_text_alpha(alpha: float) -> void:
	if _transition_label == null:
		return
	var fade_alpha := clampf(alpha, 0.0, 1.0)
	_transition_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, fade_alpha))
	if _transition_symbol != null:
		_transition_symbol.modulate = Color(1.0, 1.0, 1.0, fade_alpha)

func _update_encounter_music_mix(delta: float) -> void:
	if delta <= 0.0:
		_apply_music_mix_now()
		return
	var mix_speed := clampf(delta * 1.25, 0.0, 1.0)
	_encounter_music_mix_current = lerpf(_encounter_music_mix_current, _encounter_music_mix_target, mix_speed)
	if absf(_encounter_music_mix_current - _encounter_music_mix_target) <= 0.01:
		_encounter_music_mix_current = _encounter_music_mix_target
	_apply_music_mix_now()
	if _clear_encounter_music_when_silent and _encounter_music_mix_current <= 0.01 and _encounter_music_mix_target <= 0.0:
		_stop_encounter_music_immediately()

func _apply_music_mix_now() -> void:
	var clamped_mix := clampf(_encounter_music_mix_current, 0.0, 1.0)
	var menu_duck := _menu_music_duck_db if _menu_music_player != null and is_instance_valid(_menu_music_player) and _menu_music_player.stream != null and _menu_music_player.playing else 0.0
	var special_sound_duck := _get_special_sound_duck_db()
	if _music_player != null and is_instance_valid(_music_player) and _music_player.stream != null and not _background_music_transition_active:
		_music_player.volume_db = _get_background_music_target_volume()
	if _menu_music_player != null and is_instance_valid(_menu_music_player) and _menu_music_player.stream != null and not _menu_music_tween:
		_menu_music_player.volume_db = _menu_music_volume_db - special_sound_duck
	if _encounter_music_player == null or not is_instance_valid(_encounter_music_player):
		return
	if _encounter_music_player.stream == null:
		return
	if not _encounter_music_transition_active:
		_encounter_music_player.volume_db = lerpf(-40.0, _encounter_music_target_volume_db, clamped_mix) - menu_duck - special_sound_duck
	if clamped_mix > 0.01 and not _encounter_music_player.playing:
		_encounter_music_player.play()

func _stop_encounter_music_immediately() -> void:
	_encounter_music_mix_target = 0.0
	_encounter_music_mix_current = 0.0
	_clear_encounter_music_when_silent = false
	_encounter_music_transition_active = false
	_encounter_music_request_key = ""
	_encounter_music_path = ""
	if _encounter_music_player != null and is_instance_valid(_encounter_music_player):
		_encounter_music_player.stop()
		_encounter_music_player.stream = null
	if _music_player != null and is_instance_valid(_music_player) and _music_player.stream != null and not _background_music_transition_active:
		var menu_duck := _menu_music_duck_db if _menu_music_player != null and is_instance_valid(_menu_music_player) and _menu_music_player.stream != null and _menu_music_player.playing else 0.0
		_music_player.volume_db = _music_base_volume_db - menu_duck - _get_special_sound_duck_db()

func _get_background_music_target_volume() -> float:
	var clamped_mix := clampf(_encounter_music_mix_current, 0.0, 1.0)
	var menu_duck := _menu_music_duck_db if _menu_music_player != null and is_instance_valid(_menu_music_player) and _menu_music_player.stream != null and _menu_music_player.playing else 0.0
	return lerpf(_music_base_volume_db, _music_base_volume_db - _encounter_music_duck_db, clamped_mix) - menu_duck - _get_special_sound_duck_db()

func _get_special_sound_duck_db() -> float:
	if _special_sound_duck_until_sec <= Time.get_ticks_msec() / 1000.0:
		return 0.0
	return _special_sound_duck_db

func get_taro_slayer_xp_cost(level_value: int) -> int:
	match level_value:
		1:
			return 300
		2:
			return 400
		3:
			return 500
		4:
			return 750
		5:
			return 1500
		_:
			return 0

func get_slime_slayer_xp_cost(tier_value: int) -> int:
	match tier_value:
		1:
			return 1000
		2:
			return 2000
		3:
			return 4000
		4:
			return 8000
		5:
			return 16000
		6:
			return 32000
		_:
			return 0

func can_unlock_taro_level(level_value: int) -> bool:
	if level_value <= 1:
		return true
	return taro_highest_defeated_level >= (level_value - 1)

func can_unlock_slime_slayer_tier(tier_value: int) -> bool:
	if tier_value <= 1:
		return true
	return slime_slayer_highest_defeated_tier >= (tier_value - 1)

func record_taro_defeat(level_value: int) -> void:
	taro_highest_defeated_level = maxi(taro_highest_defeated_level, clampi(level_value, 1, 5))
	if taro_highest_defeated_level >= 5:
		unlock_achievement("taro_conqueror")

func activate_taro_quest(level_value: int) -> void:
	taro_active_quest_level = clampi(level_value, 1, 5)

func consume_active_taro_quest() -> int:
	var active := taro_active_quest_level
	taro_active_quest_level = 0
	return active

func activate_slime_slayer_quest(tier_value: int) -> void:
	slime_slayer_active_tier = clampi(tier_value, 1, 6)
	slime_slayer_pending_spawn = true
	slime_slayer_in_progress = false
	save_to_disk()

func start_slime_slayer_run() -> int:
	var active_tier := clampi(slime_slayer_active_tier, 0, 6)
	if active_tier <= 0:
		return 0
	slime_slayer_pending_spawn = false
	slime_slayer_in_progress = true
	save_to_disk()
	return active_tier

func complete_slime_slayer_run(tier_value: int) -> void:
	var clamped_tier := clampi(tier_value, 1, 6)
	slime_slayer_highest_defeated_tier = maxi(slime_slayer_highest_defeated_tier, clamped_tier)
	if floor60_slayer_active:
		dungeon_rebirth_ready = true
		floor60_slayer_active = false
	slime_slayer_active_tier = 0
	slime_slayer_in_progress = false
	slime_slayer_pending_spawn = false
	save_to_disk()
	unlock_achievement("dungeon_master")

func fail_slime_slayer_run() -> void:
	floor60_slayer_active = false
	slime_slayer_active_tier = 0
	slime_slayer_in_progress = false
	slime_slayer_pending_spawn = false
	save_to_disk()

func is_dungeon1_floor_progress_locked(target_floor: int = 0) -> bool:
	var encounter_active := slime_slayer_pending_spawn or slime_slayer_in_progress or slime_slayer_active_tier > 0
	if not encounter_active:
		return false
	if target_floor <= 0:
		return true
	return target_floor > dungeon1_etage_floor

func mark_scene_visited(scene_path: String) -> void:
	var cleaned := scene_path.strip_edges()
	if cleaned.is_empty():
		return
	if not visited_scene_paths.has(cleaned):
		visited_scene_paths.append(cleaned)
		save_to_disk()

func reset_warp_progress_after_rebirth() -> void:
	visited_scene_paths.clear()
	visited_scene_paths.append(WARP_SCENE_WORLD)
	dungeon1_etage_floor = 1
	dungeon1_highest_etage_floor = 1
	rift_session_end_unix = 0
	rift_time_remaining_seconds = float(RIFT_RUN_DURATION_SECONDS)
	rift_session_active = false
	rift_reentry_cooldown_end_unix = 0
	rift_paid_entry_count = 0
	rift_boss_defeated_mask = 0
	rift_weather_rolled = false
	rift_weather_storm = false
	save_to_disk()


func is_floor60_rebirth_slayer_needed(floor_value: int) -> bool:
	return floor_value == DUNGEON_REBIRTH_FLOOR and not dungeon_rebirth_ready and not floor60_slayer_active


func arm_floor60_rebirth_slayer() -> bool:
	if not is_floor60_rebirth_slayer_needed(dungeon1_etage_floor):
		return false
	floor60_slayer_active = true
	slime_slayer_active_tier = 6
	slime_slayer_pending_spawn = true
	slime_slayer_in_progress = false
	save_to_disk()
	return true


func can_perform_dungeon_rebirth() -> bool:
	return dungeon_rebirth_ready and not floor60_slayer_active


func complete_dungeon_rebirth() -> int:
	if not can_perform_dungeon_rebirth():
		return dungeon_rebirth_count
	dungeon_rebirth_count += 1
	dungeon_rebirth_ready = false
	floor60_slayer_active = false
	reset_warp_progress_after_rebirth()
	save_to_disk()
	unlock_achievement("reborn")
	return dungeon_rebirth_count


func get_boss_extra_phase_count() -> int:
	return clampi(dungeon_rebirth_count, 0, 3)

func has_visited_scene(scene_path: String) -> bool:
	var cleaned := scene_path.strip_edges()
	if cleaned.is_empty():
		return false
	return visited_scene_paths.has(cleaned)

func get_highest_cleared_dungeon1_floor() -> int:
	if dungeon1_highest_etage_floor <= 1:
		return 1
	return maxi(1, dungeon1_highest_etage_floor - 1)

func has_reached_rift_requirement() -> bool:
	return is_rift_debug_mode() or dungeon1_highest_etage_floor >= RIFT_REQUIRED_DUNGEON_FLOOR

func get_warp_scene_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in WARP_SCENES:
		var scene_path := String(entry.get("path", ""))
		if scene_path.is_empty():
			continue
		if bool(WARP_BLOCKED_SCENES.get(scene_path, false)):
			continue
		if not ResourceLoader.exists(scene_path):
			continue
		result.append(entry.duplicate(true))
	var max_floor := maxi(FREE_DUNGEON_WARP_STARTING_MAX_FLOOR, dungeon1_highest_etage_floor)
	for floor_value in range(1, max_floor + 1):
		result.append({
			"id": "dungeon_floor_%d" % floor_value,
			"name": "Dungeon 1 — F%d" % floor_value,
			"path": WARP_SCENE_DUNGEON_1_ETAGE_X,
			"min_level": 1,
			"needs_rimuru_phase3": false,
			"target_floor": floor_value,
		})
	return result

func can_warp_to_scene(scene_path: String, player_level: int, target_floor: int = 0) -> Dictionary:
	var cleaned := scene_path.strip_edges()
	if cleaned.is_empty():
		return {"ok": false, "reason": "Invalid scene path."}
	if bool(WARP_BLOCKED_SCENES.get(cleaned, false)):
		return {"ok": false, "reason": "Warp to boss scenes is disabled."}
	if not ResourceLoader.exists(cleaned):
		return {"ok": false, "reason": "Scene file is missing."}
	if cleaned != WARP_SCENE_DUNGEON_1_ETAGE_X and not has_visited_scene(cleaned):
		return {"ok": false, "reason": "You must visit this scene first."}
	var entry_found := false
	var min_level := 1
	var needs_rimuru := false
	if cleaned == WARP_SCENE_DUNGEON_1_ETAGE_X:
		entry_found = true
		min_level = 1
		needs_rimuru = false
	for entry in WARP_SCENES:
		var entry_path := String(entry.get("path", ""))
		if entry_path != cleaned:
			continue
		entry_found = true
		min_level = int(entry.get("min_level", 1))
		needs_rimuru = bool(entry.get("needs_rimuru_phase3", false))
		break
	if not entry_found:
		return {"ok": false, "reason": "Warp is not available for this scene."}
	if player_level < min_level:
		return {"ok": false, "reason": "Required level: %d." % min_level}
	if needs_rimuru and not rimuru_phase3_defeated:
		return {"ok": false, "reason": "Defeat the Slime King (Phase 3/3) first."}
	if cleaned == WARP_SCENE_DUNGEON_1_ETAGE_X and target_floor > 0:
		if target_floor > maxi(FREE_DUNGEON_WARP_STARTING_MAX_FLOOR, dungeon1_highest_etage_floor):
			return {"ok": false, "reason": "This floor is outside the current dungeon warp range."}
		if is_dungeon1_floor_progress_locked(target_floor):
			return {"ok": false, "reason": "Defeat the Slime Slayer on this floor first."}
	return {"ok": true, "reason": ""}

func record_dungeon1_floor_reached(floor_value: int) -> void:
	var clamped_floor: int = maxi(1, floor_value)
	dungeon1_etage_floor = clamped_floor
	if clamped_floor > dungeon1_highest_etage_floor:
		dungeon1_highest_etage_floor = clamped_floor
	save_to_disk()

func set_dungeon1_active_floor(floor_value: int) -> void:
	var max_floor: int = maxi(FREE_DUNGEON_WARP_STARTING_MAX_FLOOR, dungeon1_highest_etage_floor)
	var target_floor := clampi(floor_value, 1, max_floor)
	if is_dungeon1_floor_progress_locked(target_floor):
		target_floor = dungeon1_etage_floor
	dungeon1_etage_floor = target_floor
	save_to_disk()
