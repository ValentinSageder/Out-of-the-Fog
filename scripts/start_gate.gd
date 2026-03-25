extends Control

const GAME_SCENE_PATH := "res://scenes/World/forrest.tscn"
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
const START_MENU_BG_SHADER_PATH := "res://shaders/start_gate_river_bg.gdshader"

var _name_input: LineEdit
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

func _ready() -> void:
	_build_ui()
	_fill_from_profile()

func _build_ui() -> void:
	anchor_right = 1.0
	anchor_bottom = 1.0

	var backdrop := ColorRect.new()
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	backdrop.color = Color(1.0, 1.0, 1.0, 1.0)
	var bg_shader := load(START_MENU_BG_SHADER_PATH) as Shader
	if bg_shader != null:
		var bg_material := ShaderMaterial.new()
		bg_material.shader = bg_shader
		backdrop.material = bg_material
	add_child(backdrop)

	var backdrop_tint := ColorRect.new()
	backdrop_tint.anchor_right = 1.0
	backdrop_tint.anchor_bottom = 1.0
	backdrop_tint.color = Color(0.05, 0.08, 0.06, 0.34)
	add_child(backdrop_tint)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -265
	panel.offset_right = 265
	panel.offset_top = -190
	panel.offset_bottom = 190
	add_child(panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.12, 0.09, 0.94)
	style.border_color = Color(0.66, 0.53, 0.37, 0.88)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	style.shadow_size = 8
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := Label.new()
	title.text = "SOLO ADVENTURE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.94, 0.95, 0.89, 1.0))
	root.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Choose your name and class, then start your run."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color(0.82, 0.88, 0.79, 0.95)
	root.add_child(subtitle)

	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color(0.10, 0.16, 0.12, 0.96)
	field_style.border_color = Color(0.52, 0.41, 0.29, 0.85)
	field_style.set_border_width_all(1)
	field_style.set_corner_radius_all(8)

	var field_focus_style := StyleBoxFlat.new()
	field_focus_style.bg_color = Color(0.13, 0.21, 0.15, 0.98)
	field_focus_style.border_color = Color(0.72, 0.60, 0.42, 0.95)
	field_focus_style.set_border_width_all(1)
	field_focus_style.set_corner_radius_all(8)

	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color(0.14, 0.20, 0.15, 0.98)
	button_style.border_color = Color(0.58, 0.45, 0.31, 0.90)
	button_style.set_border_width_all(1)
	button_style.set_corner_radius_all(8)

	var button_hover_style := StyleBoxFlat.new()
	button_hover_style.bg_color = Color(0.20, 0.30, 0.21, 0.98)
	button_hover_style.border_color = Color(0.75, 0.62, 0.43, 0.95)
	button_hover_style.set_border_width_all(1)
	button_hover_style.set_corner_radius_all(8)

	var button_pressed_style := StyleBoxFlat.new()
	button_pressed_style.bg_color = Color(0.11, 0.17, 0.12, 0.98)
	button_pressed_style.border_color = Color(0.50, 0.39, 0.28, 0.95)
	button_pressed_style.set_border_width_all(1)
	button_pressed_style.set_corner_radius_all(8)

	var name_label := Label.new()
	name_label.text = "Gamertag (3-16, A-Z, 0-9, _)"
	root.add_child(name_label)

	_name_input = LineEdit.new()
	_name_input.placeholder_text = "Player_001"
	_name_input.add_theme_stylebox_override("normal", field_style)
	_name_input.add_theme_stylebox_override("focus", field_focus_style)
	_name_input.add_theme_color_override("font_color", Color(0.93, 0.95, 0.90, 1.0))
	_name_input.add_theme_color_override("font_placeholder_color", Color(0.66, 0.72, 0.64, 0.9))
	root.add_child(_name_input)

	var class_label := Label.new()
	class_label.text = "Class"
	root.add_child(class_label)

	_class_select = OptionButton.new()
	for class_id in CLASS_IDS:
		_class_select.add_item(String(CLASS_LABELS.get(class_id, class_id.capitalize())))
	_class_select.add_theme_stylebox_override("normal", field_style)
	_class_select.add_theme_stylebox_override("hover", field_focus_style)
	_class_select.add_theme_color_override("font_color", Color(0.93, 0.95, 0.90, 1.0))
	root.add_child(_class_select)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	root.add_child(actions)

	var play_btn := Button.new()
	play_btn.text = "Start Game"
	play_btn.custom_minimum_size = Vector2(0, 32)
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.add_theme_stylebox_override("normal", button_style)
	play_btn.add_theme_stylebox_override("hover", button_hover_style)
	play_btn.add_theme_stylebox_override("pressed", button_pressed_style)
	play_btn.add_theme_color_override("font_color", Color(0.93, 0.95, 0.90, 1.0))
	play_btn.pressed.connect(_on_start_offline_pressed)
	actions.add_child(play_btn)

	var new_game_btn := Button.new()
	new_game_btn.text = "New Game"
	new_game_btn.custom_minimum_size = Vector2(0, 32)
	new_game_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_game_btn.add_theme_stylebox_override("normal", button_style)
	new_game_btn.add_theme_stylebox_override("hover", button_hover_style)
	new_game_btn.add_theme_stylebox_override("pressed", button_pressed_style)
	new_game_btn.add_theme_color_override("font_color", Color(0.93, 0.95, 0.90, 1.0))
	new_game_btn.pressed.connect(_on_new_game_pressed)
	actions.add_child(new_game_btn)

	_multiplayer_note_label = Label.new()
	_multiplayer_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_multiplayer_note_label.modulate = Color(0.82, 0.89, 0.79, 0.88)
	_multiplayer_note_label.text = "Singleplayer mode enabled."
	root.add_child(_multiplayer_note_label)

	_host_info_label = Label.new()
	_host_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_info_label.modulate = Color(0.76, 0.85, 0.75, 0.84)
	_host_info_label.text = "No multiplayer, no public server setup. Just play."
	root.add_child(_host_info_label)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.modulate = Color(0.92, 0.80, 0.62, 0.95)
	root.add_child(_status_label)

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
		_status_label.text = "Invalid Gamertag. Use 3-16 chars: A-Z, 0-9, _"
		return false
	global.set_profile(name_text, _selected_class_id())
	if _directory_url_input != null:
		global.set_lobby_directory_url_override(_directory_url_input.text)
	_status_label.text = ""
	return true

func _enter_game() -> void:
	get_tree().call_deferred("change_scene_to_file", GAME_SCENE_PATH)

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
	_status_label.text = "New game created. Set Gamertag and Class to continue."

func _on_host_pressed() -> void:
	_status_label.text = "Multiplayer removed. Use Start Game."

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
	_status_label.text = "Multiplayer removed. Use Start Game."

func _on_join_pressed() -> void:
	_status_label.text = "Multiplayer removed. Use Start Game."
