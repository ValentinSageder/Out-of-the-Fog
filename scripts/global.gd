extends Node

const SAVE_PATH := "user://savegame.json"
const DEFAULT_CLASS_ID := "berserk"
const VALID_CLASSES := ["berserk", "healer", "mage", "tank"]
const DEFAULT_LOBBY_DIRECTORY_URL := "http://127.0.0.1:8787"
const LOBBY_DIRECTORY_HEARTBEAT_SECONDS := 15.0
const DEFAULT_LOCAL_LOBBY_ENTRY := "127.0.0.1:24567"
const WARP_SCENE_FORREST := "res://scenes/World/forrest.tscn"
const WARP_SCENE_PATH_1 := "res://scenes/World/path_1.tscn"
const WARP_SCENE_DUNGEON_1 := "res://dungeon_1.tscn"
const WARP_SCENE_DUNGEON_1_ETAGE_X := "res://dungeon_1_etage_x.tscn"
const WARP_BLOCKED_SCENES := {
	"res://scenes/World/rimuru_trial.tscn": true,
	"res://scenes/World/rimuru.tscn": true,
}
const WARP_SCENES: Array[Dictionary] = [
	{
		"id": "forrest",
		"name": "Forrest",
		"path": WARP_SCENE_FORREST,
		"min_level": 1,
		"needs_rimuru_phase3": false,
	},
	{
		"id": "path_1",
		"name": "Path 1",
		"path": WARP_SCENE_PATH_1,
		"min_level": 4,
		"needs_rimuru_phase3": true,
	},
	{
		"id": "dungeon_1",
		"name": "Dungeon 1",
		"path": WARP_SCENE_DUNGEON_1,
		"min_level": 4,
		"needs_rimuru_phase3": true,
	},
]

var player_current_attack = false
var player_state: Dictionary = {}
var rimuru_phase3_defeated: bool = false
var rimuru_trial_completed: bool = false
var in_rimuru_trial: bool = false
var tutorial_intro_shown: bool = false
var tutorial_level4_shown: bool = false
var tutorial_rimuru_shown: bool = false
var tutorial_path1_shown: bool = false
var tutorial_slime_killed: bool = false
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
var class_id: String = DEFAULT_CLASS_ID
var profile_setup_complete: bool = false
var recent_lobbies: Array[String] = [DEFAULT_LOCAL_LOBBY_ENTRY]
var lobby_directory_url_override: String = ""
var visited_scene_paths: Array[String] = []
var dungeon1_etage_floor: int = 1
var dungeon1_highest_etage_floor: int = 1
var _music_player: AudioStreamPlayer
var _current_music_path: String = ""
var _music_tween: Tween
var _transition_layer: CanvasLayer
var _transition_rect: ColorRect
var _transition_label: Label
var _transition_timer: Timer
var _transition_clear_timer: Timer
var _transition_dots_timer: Timer
var _transition_in_progress: bool = false
var _pending_music_fade_in: bool = false
var _transition_base_text: String = "Loading"
var _transition_dot_count: int = 0


enum SceneType {
	FORREST,
	PATH_1
}

var current_scene = SceneType.FORREST
var transition_scene = false
var _lobby_directory_request: HTTPRequest
var _lobby_directory_timer: Timer
var _lobby_directory_mode := ""
var _advertised_lobby_id := ""
var _advertised_lobby_token := ""
var _advertised_lobby_name := ""
var _advertised_lobby_join_url := ""


var player_exit_path_1_posx = 0
var player_exit_path_1_posy = 0

var player_start_path_1_posx = 0
var player_start_path_1_posy = 0

var game_first_loadin = true

func _ready() -> void:
	_setup_lobby_directory()
	_setup_transition_overlay()
	load_from_disk()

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

	_transition_timer = Timer.new()
	_transition_timer.one_shot = true
	add_child(_transition_timer)

	_transition_clear_timer = Timer.new()
	_transition_clear_timer.one_shot = true
	_transition_clear_timer.timeout.connect(_clear_transition_overlay)
	add_child(_transition_clear_timer)

	_transition_dots_timer = Timer.new()
	_transition_dots_timer.one_shot = false
	_transition_dots_timer.wait_time = 0.28
	_transition_dots_timer.timeout.connect(_advance_transition_dots)
	add_child(_transition_dots_timer)

func reset_all_progress() -> void:
	stop_public_lobby_advertisement()
	player_current_attack = false
	player_state = {}
	rimuru_phase3_defeated = false
	rimuru_trial_completed = false
	in_rimuru_trial = false
	tutorial_intro_shown = false
	tutorial_level4_shown = false
	tutorial_rimuru_shown = false
	tutorial_path1_shown = false
	tutorial_slime_killed = false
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
	class_id = DEFAULT_CLASS_ID
	profile_setup_complete = false
	recent_lobbies.clear()
	recent_lobbies.append(DEFAULT_LOCAL_LOBBY_ENTRY)
	lobby_directory_url_override = ""
	visited_scene_paths.clear()
	dungeon1_etage_floor = 1
	dungeon1_highest_etage_floor = 1
	current_scene = SceneType.FORREST
	transition_scene = false
	player_exit_path_1_posx = 0
	player_exit_path_1_posy = 0
	player_start_path_1_posx = 0
	player_start_path_1_posy = 0
	game_first_loadin = true
	save_to_disk()

func finish_changescenes() -> void:
	if transition_scene == true:
		transition_scene = false
		match current_scene:
			SceneType.FORREST:
				current_scene = SceneType.PATH_1
			SceneType.PATH_1:
				current_scene = SceneType.FORREST

func save_player_state(state: Dictionary) -> void:
	player_state = state.duplicate(true)
	save_to_disk()

func load_player_state() -> Dictionary:
	return player_state.duplicate(true)

func _sanitize_class(input_class: String) -> String:
	var lowered := input_class.to_lower()
	return lowered if VALID_CLASSES.has(lowered) else DEFAULT_CLASS_ID

func _serialize_state() -> Dictionary:
	return {
		"player_state": player_state,
		"rimuru_phase3_defeated": rimuru_phase3_defeated,
		"rimuru_trial_completed": rimuru_trial_completed,
		"in_rimuru_trial": in_rimuru_trial,
		"tutorial_intro_shown": tutorial_intro_shown,
		"tutorial_level4_shown": tutorial_level4_shown,
		"tutorial_rimuru_shown": tutorial_rimuru_shown,
		"tutorial_path1_shown": tutorial_path1_shown,
		"tutorial_slime_killed": tutorial_slime_killed,
		"pending_respawn_death_prompt": pending_respawn_death_prompt,
		"coins": coins,
		"taro_highest_defeated_level": taro_highest_defeated_level,
		"taro_active_quest_level": taro_active_quest_level,
		"slime_slayer_highest_defeated_tier": slime_slayer_highest_defeated_tier,
		"slime_slayer_active_tier": slime_slayer_active_tier,
		"slime_slayer_in_progress": slime_slayer_in_progress,
		"slime_slayer_pending_spawn": slime_slayer_pending_spawn,
		"gamertag": gamertag,
		"class_id": class_id,
		"profile_setup_complete": profile_setup_complete,
		"recent_lobbies": recent_lobbies,
		"lobby_directory_url_override": lobby_directory_url_override,
		"visited_scene_paths": visited_scene_paths,
		"dungeon1_etage_floor": dungeon1_etage_floor,
		"dungeon1_highest_etage_floor": dungeon1_highest_etage_floor,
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
	rimuru_phase3_defeated = bool(state.get("rimuru_phase3_defeated", false))
	rimuru_trial_completed = bool(state.get("rimuru_trial_completed", false))
	in_rimuru_trial = bool(state.get("in_rimuru_trial", false))
	tutorial_intro_shown = bool(state.get("tutorial_intro_shown", false))
	tutorial_level4_shown = bool(state.get("tutorial_level4_shown", false))
	tutorial_rimuru_shown = bool(state.get("tutorial_rimuru_shown", false))
	tutorial_path1_shown = bool(state.get("tutorial_path1_shown", false))
	tutorial_slime_killed = bool(state.get("tutorial_slime_killed", false))
	pending_respawn_death_prompt = bool(state.get("pending_respawn_death_prompt", false))
	coins = int(state.get("coins", 0))
	taro_highest_defeated_level = int(state.get("taro_highest_defeated_level", 0))
	taro_active_quest_level = int(state.get("taro_active_quest_level", 0))
	slime_slayer_highest_defeated_tier = int(state.get("slime_slayer_highest_defeated_tier", 0))
	slime_slayer_active_tier = int(state.get("slime_slayer_active_tier", 0))
	slime_slayer_in_progress = bool(state.get("slime_slayer_in_progress", false))
	slime_slayer_pending_spawn = bool(state.get("slime_slayer_pending_spawn", false))
	gamertag = String(state.get("gamertag", ""))
	class_id = _sanitize_class(String(state.get("class_id", DEFAULT_CLASS_ID)))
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

func save_to_disk() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_serialize_state(), "\t"))

func set_profile(new_gamertag: String, new_class_id: String) -> void:
	gamertag = new_gamertag
	class_id = _sanitize_class(new_class_id)
	profile_setup_complete = true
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

func play_background_music(path: String, volume_db: float = -12.0) -> void:
	if path.is_empty():
		stop_background_music()
		return
	play_background_music_candidates([path], volume_db)

func play_background_music_candidates(paths: Array[String], volume_db: float = -12.0) -> void:
	if paths.is_empty():
		stop_background_music()
		return
	var resolved_path := ""
	var stream: AudioStream = null
	for candidate in paths:
		var loaded := load(candidate)
		if loaded is AudioStream:
			resolved_path = candidate
			stream = loaded as AudioStream
			break
	if stream == null:
		push_warning("Failed to load background music candidates: %s" % ", ".join(paths))
		stop_background_music()
		return
	_ensure_music_player()
	_kill_music_tween()
	if _current_music_path == resolved_path and _music_player.playing and is_equal_approx(_music_player.volume_db, volume_db):
		return
	_music_player.stop()
	_music_player.stream = stream
	if _pending_music_fade_in:
		_music_player.volume_db = -36.0
	else:
		_music_player.volume_db = volume_db
	_music_player.play()
	_current_music_path = resolved_path
	if _pending_music_fade_in:
		_music_tween = create_tween()
		_music_tween.tween_property(_music_player, "volume_db", volume_db, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_pending_music_fade_in = false

func stop_background_music() -> void:
	_kill_music_tween()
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

func _on_music_finished() -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	if _music_player.stream == null:
		return
	_music_player.play()

func transition_with_loading(target_scene_path: String, loading_text: String = "Loading", fade_out_sec: float = 0.65, hold_sec: float = 0.55) -> void:
	if _transition_in_progress:
		return
	_transition_in_progress = true
	_pending_music_fade_in = true
	_show_transition_overlay(loading_text)
	_fade_out_music(fade_out_sec)
	_transition_timer.stop()
	_transition_timer.wait_time = maxf(0.05, fade_out_sec + hold_sec)
	_transition_timer.timeout.connect(func() -> void:
		get_tree().change_scene_to_file(target_scene_path)
		_transition_clear_timer.start(0.82)
	, CONNECT_ONE_SHOT)
	_transition_timer.start()

func _fade_out_music(duration: float) -> void:
	if _music_player == null or not is_instance_valid(_music_player):
		return
	if _music_player.stream == null or not _music_player.playing:
		return
	_kill_music_tween()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -40.0, maxf(0.05, duration)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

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
	_transition_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, 0.0))
	_transition_dots_timer.start()
	var tween := create_tween()
	tween.parallel().tween_property(_transition_rect, "color:a", 0.92, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(_set_transition_text_alpha, 0.0, 1.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _clear_transition_overlay() -> void:
	if _transition_rect == null or _transition_label == null:
		_transition_in_progress = false
		return
	_transition_dots_timer.stop()
	var tween := create_tween()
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
	if _transition_label == null:
		return
	_transition_dot_count = (_transition_dot_count + 1) % 4
	_transition_label.text = _transition_base_text + ".".repeat(_transition_dot_count)

func _set_transition_text_alpha(alpha: float) -> void:
	if _transition_label == null:
		return
	_transition_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.84, clampf(alpha, 0.0, 1.0)))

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
	slime_slayer_active_tier = 0
	slime_slayer_in_progress = false
	slime_slayer_pending_spawn = false
	save_to_disk()

func fail_slime_slayer_run() -> void:
	slime_slayer_active_tier = 0
	slime_slayer_in_progress = false
	slime_slayer_pending_spawn = false
	save_to_disk()

func mark_scene_visited(scene_path: String) -> void:
	var cleaned := scene_path.strip_edges()
	if cleaned.is_empty():
		return
	if not visited_scene_paths.has(cleaned):
		visited_scene_paths.append(cleaned)
		save_to_disk()

func has_visited_scene(scene_path: String) -> bool:
	var cleaned := scene_path.strip_edges()
	if cleaned.is_empty():
		return false
	return visited_scene_paths.has(cleaned)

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
	if ResourceLoader.exists(WARP_SCENE_DUNGEON_1_ETAGE_X):
		var highest_floor: int = maxi(1, dungeon1_highest_etage_floor)
		for floor_value in range(1, highest_floor + 1):
			result.append({
				"id": "dungeon_1_floor_%d" % floor_value,
				"name": "Dungeon 1 - F%d" % floor_value,
				"path": WARP_SCENE_DUNGEON_1_ETAGE_X,
				"target_floor": floor_value,
				"min_level": 4,
				"needs_rimuru_phase3": true,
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
	if not has_visited_scene(cleaned):
		return {"ok": false, "reason": "You must visit this scene first."}
	var entry_found := false
	var min_level := 1
	var needs_rimuru := false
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
		return {"ok": false, "reason": "Defeat Rimuru (Phase 3/3) first."}
	if cleaned == WARP_SCENE_DUNGEON_1_ETAGE_X and target_floor > 0:
		if target_floor > dungeon1_highest_etage_floor:
			return {"ok": false, "reason": "This floor has not been unlocked yet."}
	return {"ok": true, "reason": ""}

func record_dungeon1_floor_reached(floor_value: int) -> void:
	var clamped_floor: int = maxi(1, floor_value)
	dungeon1_etage_floor = clamped_floor
	if clamped_floor > dungeon1_highest_etage_floor:
		dungeon1_highest_etage_floor = clamped_floor
	save_to_disk()

func set_dungeon1_active_floor(floor_value: int) -> void:
	var max_floor: int = maxi(1, dungeon1_highest_etage_floor)
	dungeon1_etage_floor = clampi(floor_value, 1, max_floor)
	save_to_disk()
