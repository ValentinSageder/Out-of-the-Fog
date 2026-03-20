extends "res://scripts/combatant.gd"

const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.2
const SPRINT_SPEED_MULTIPLIER := 1.6
const STAMINA_MAX := 100.0
const STAMINA_DRAIN_PER_SECOND := 32.0
const STAMINA_REGEN_PER_SECOND := 24.0
const STAMINA_REGEN_DELAY := 0.45
const ATTACK_BONUS_DAMAGE := 0
const REGEN_INTERVAL := 1.25
const REGEN_AMOUNT := 3
const REGEN_COMBAT_LOCKOUT := 4.0
const DEATH_CUTSCENE_SCRIPT := preload("res://scripts/death_cutscene.gd")
const TRIAL_POTION_COUNT := 8
const TRIAL_POTION_HEAL_RATIO := 0.35
const PROMPT_DISMISS_DELAY := 2.0
const CLASS_HEAL_RADIUS := 280.0
const CLASS_TANK_AURA_RADIUS := 260.0
const CLASS_SKILL_COOLDOWN := 8.0
const HEALER_BUFF_DURATION := 20.0
const MAGE_PROJECTILE_SPEED := 420.0
const MAGE_PROJECTILE_RADIUS := 14.0
const MAGE_PROJECTILE_DAMAGE_MULT := 0.65
const MAGE_YELLOW_CONE_DEGREES := 90.0
const MAGE_YELLOW_CONE_RANGE := 220.0
const MAGE_COLOR_CHANCE := 0.15
const BERSERK_BASE_MULT := 2.5
const PLAYER_MAX_SPEED := 350.0
const START_GATE_SCENE_PATH := "res://scenes/start_gate.tscn"
@export_range(0.0, 0.9, 0.05) var green_sector_damage_reduction: float = 0.5

var current_dir: String = "down"
var attack_in_progress: bool = false
var attack_window_open: bool = false
var can_dash: bool = true
var is_dashing: bool = false
var dash_velocity: Vector2 = Vector2.ZERO

var _dash_duration_timer: Timer
var _dash_cooldown_timer: Timer
var _attack_cooldown: Timer
var _attack_window_timer: Timer
var _regen_timer: Timer
var _player_hitbox: Area2D
var _attacked_in_swing: Dictionary = {}

var _hud_root: CanvasLayer
var _hud_panel: PanelContainer
var _hp_bar: ProgressBar
var _stamina_bar: ProgressBar
var _hp_label: Label
var _xp_bar: ProgressBar
var _class_skill_button: Button
var _level_label: Label
var _stats_label: Label
var _cooldowns_label: Label
var _feedback_label: Label
var _edge_nav_panel: PanelContainer
var _edge_skill_button: Button
var _edge_slayer_button: Button
var _edge_inventory_button: Button
var _edge_settings_button: Button
var _edge_tutorial_button: Button
var _edge_chat_button: Button
var _edge_nav_selected: int = 0
var _chat_has_unread: bool = false
var coins: int = 0
var rebirth_count: int = 0

const SKILL_MAX_LEVEL := 20
const CORE_UNLOCK_COST := 10
const SKILL_IDS := ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]

var skill_xp: int = 0
var health_skill_level: int = 0
var attack_skill_level: int = 0
var defense_skill_level: int = 0
var speed_skill_level: int = 0
var crit_skill_level: int = 0
var core_skill_unlocked: bool = false
var speed_ult_unlocked: bool = false
var crit_ult_unlocked: bool = false
var _speed_dash_buffs_expiry: Array[float] = []
var _crit_dash_buffs_expiry: Array[float] = []
var _skill_tree_open: bool = false

var _skill_tree_panel: PanelContainer
var _skill_tree_overlay: ColorRect
var _skill_tree_scroll: ScrollContainer
var _skill_tree_graph: Control
var _skill_tree_margins: MarginContainer
var _center_node_button: Button
var _skill_nodes_by_id: Dictionary = {}
var _skill_lines_by_id: Dictionary = {}
var _core_center: Vector2 = Vector2.ZERO
var _skill_tree_stats_panel: PanelContainer
var _skill_tree_stats_label: Label
var _skill_tree_show_stats: bool = false
var _dragging_tree: bool = false
var _drag_last_mouse: Vector2 = Vector2.ZERO
var _skill_tree_zoom: float = 1.0
var _slayer_menu_open: bool = false
var _slayer_menu_overlay: ColorRect
var _slayer_menu_panel: PanelContainer
var _slayer_menu_title: Label
var _slayer_menu_info: Label
var _slayer_menu_buttons: Array[Button] = []
var _inventory_menu_open: bool = false
var _inventory_overlay: ColorRect
var _inventory_panel: PanelContainer
var _inventory_grid: GridContainer
var _inventory_slot_buttons: Array[Button] = []
var _inventory_title: Label
var _inventory_detail_name: Label
var _inventory_detail_type: Label
var _inventory_detail_desc: Label
var _inventory_equip_button: Button
var _inventory_use_button: Button
var _inventory_selected_index: int = -1
var inventory_items: Array[Dictionary] = []
var equipped_items: Dictionary = {}
var _inventory_attack_bonus: int = 0
var _inventory_defense_bonus: int = 0
var _inventory_consumed_attack_bonus: int = 0
var _settings_menu_open: bool = false
var _settings_overlay: ColorRect
var _settings_panel: PanelContainer
var _settings_volume_label: Label
var _settings_volume_slider: HSlider
var _settings_rebind_hint_label: Label
var _system_profile_name_input: LineEdit
var _system_profile_class_select: OptionButton
var _system_profile_status: Label
var _controls_rows_root: VBoxContainer
var _controls_action_buttons: Dictionary = {}
var _controls_waiting_action: StringName = &""
var _controls_waiting_button: Button
var _controls_capture_started_at: float = -1.0
var _tutorial_menu_open: bool = false
var _tutorial_overlay: ColorRect
var _tutorial_panel: PanelContainer
var _lobby_chat_layer: CanvasLayer
var _lobby_chat_panel: PanelContainer
var _lobby_chat_log: RichTextLabel
var _lobby_chat_input: LineEdit
var _lobby_chat_close_button: Button
var _lobby_chat_peer_names: Dictionary = {}
var _lobby_chat_focus_locked: bool = false
var _death_cutscene_active: bool = false
var _death_cutscene: CanvasLayer
var _tutorial_prompt_layer: CanvasLayer
var _tutorial_prompt_panel: PanelContainer
var _tutorial_prompt_label: Label
var _tutorial_prompt_active: bool = false
var _tutorial_prompt_can_close: bool = false
var _tutorial_prompt_base_text: String = ""
var _tutorial_prompt_callback: Callable = Callable()
var _tutorial_prompt_delay_timer: Timer
var _respawn_prompt_delay_until: float = -1.0
var _last_combat_timestamp: float = -1000.0
var _rimuru_trial_potions: int = 0
var current_stamina: float = STAMINA_MAX
var _is_sprinting: bool = false
var _stamina_regen_block_until: float = -1.0
var player_class_id: String = "berserk"
var _class_skill_cooldown_until: float = -1.0
var _tank_aura_active: bool = false
var _healer_active_buffs: Array[Dictionary] = []
var _healer_external_bonuses := {
	"HEALTH": 0.0,
	"ATTACK": 0.0,
	"DEFENSE": 0.0,
	"SPEED": 0.0,
	"CRIT": 0.0,
}
var _rng_local := RandomNumberGenerator.new()
var _mage_projectiles: Array[Dictionary] = []
var _ui_palette_phase: float = 0.0
var _ui_animated_styles: Array[Dictionary] = []
const MAGE_EXTRA_COLOR_SEQUENCE := [
	Color(0.28, 0.96, 0.42, 1.0),
	Color(0.72, 0.38, 1.0, 1.0),
	Color(0.96, 0.26, 0.30, 1.0),
	Color(0.22, 0.92, 0.96, 1.0),
	Color(1.0, 0.60, 0.24, 1.0),
	Color(0.96, 0.96, 1.0, 1.0),
]

const SKILL_TREE_ZOOM_MIN := 0.45
const SKILL_TREE_ZOOM_MAX := 1.8
const SKILL_TREE_ZOOM_STEP := 0.08
const SLAYER_LEVEL_MAX := 5
const SLAYER_COIN_START_COST := 30
const EDGE_NAV_COUNT := 6
const REBINDABLE_ACTIONS := [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"attack",
	&"sprint",
	&"dash",
	&"class_skill",
	&"trial_potion",
	&"menu_skill_tree",
	&"menu_slayer",
	&"menu_inventory",
	&"menu_system",
	&"menu_tutorial",
	&"menu_close",
	&"hud_nav_prev",
	&"hud_nav_next",
	&"hud_nav_activate",
	&"skilltree_toggle_stats",
]

func _register_ui_style(
	style: StyleBoxFlat,
	bg_start: Color,
	bg_end: Color,
	border_start: Color,
	border_end: Color
) -> void:
	if style == null:
		return
	_ui_animated_styles.append({
		"style": style,
		"bg_start": bg_start,
		"bg_end": bg_end,
		"border_start": border_start,
		"border_end": border_end,
	})
	style.bg_color = bg_start
	style.border_color = border_start

func _update_ui_palette_motion(delta: float) -> void:
	_ui_palette_phase += delta * 0.45
	var t := 0.5 + 0.5 * sin(_ui_palette_phase)
	for entry in _ui_animated_styles:
		var style := entry.get("style", null) as StyleBoxFlat
		if style == null:
			continue
		var bg_start := entry.get("bg_start", Color(0.10, 0.14, 0.09, 0.92)) as Color
		var bg_end := entry.get("bg_end", Color(0.14, 0.20, 0.12, 0.92)) as Color
		var border_start := entry.get("border_start", Color(0.42, 0.33, 0.22, 0.78)) as Color
		var border_end := entry.get("border_end", Color(0.54, 0.43, 0.28, 0.78)) as Color
		style.bg_color = bg_start.lerp(bg_end, t)
		style.border_color = border_start.lerp(border_end, t)
	if _edge_nav_panel != null and _edge_nav_panel.visible:
		_update_edge_nav_selection()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng_local.randomize()
	_ensure_input_actions()
	if not is_in_group("player"):
		add_to_group("player")
	team_tag = &"player"
	base_max_health = 140
	base_attack = 18
	base_defense = 6
	base_speed = 120.0
	base_crit_chance = 0.12
	health_growth = 20
	attack_growth = 4
	defense_growth = 0
	speed_growth = 0.0
	crit_growth = 0.0
	base_xp_to_next_level = 90
	xp_curve_multiplier = 1.42
	super._ready()
	# Defensive reset for scene transitions/reloads.
	visible = true
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	_restore_persistent_state()
	player_class_id = global.class_id
	team_tag = &"player"
	_rimuru_trial_potions = TRIAL_POTION_COUNT if global.in_rimuru_trial else 0
	if current_health <= 0:
		current_health = current_max_health

	if has_node("attack_cooldown"):
		_attack_cooldown = $attack_cooldown
		_attack_cooldown.one_shot = true
		_attack_cooldown.stop()
	else:
		_attack_cooldown = Timer.new()
		_attack_cooldown.one_shot = true
		_attack_cooldown.wait_time = 0.35
		add_child(_attack_cooldown)

	if has_node("deal_attack_timer"):
		_attack_window_timer = $deal_attack_timer
		_attack_window_timer.one_shot = true
		_attack_window_timer.stop()
	else:
		_attack_window_timer = Timer.new()
		_attack_window_timer.one_shot = true
		_attack_window_timer.wait_time = 0.28
		add_child(_attack_window_timer)

	if has_node("regen"):
		_regen_timer = $regen
	else:
		_regen_timer = Timer.new()
		_regen_timer.name = "regen"
		add_child(_regen_timer)
	_regen_timer.one_shot = false
	_regen_timer.wait_time = REGEN_INTERVAL
	var regen_call := Callable(self, "_on_regen_timeout")
	if not _regen_timer.timeout.is_connected(regen_call):
		_regen_timer.timeout.connect(regen_call)
	_regen_timer.start()

	if has_node("player_hitbox"):
		_player_hitbox = $player_hitbox
		# Hitbox must detect enemies on physics layer 2.
		_player_hitbox.collision_mask = 2
		_player_hitbox.monitoring = true
		_player_hitbox.monitorable = true

	_dash_duration_timer = Timer.new()
	_dash_duration_timer.one_shot = true
	_dash_duration_timer.wait_time = DASH_DURATION
	add_child(_dash_duration_timer)
	_dash_duration_timer.timeout.connect(_on_dash_duration_timeout)

	_dash_cooldown_timer = Timer.new()
	_dash_cooldown_timer.one_shot = true
	_dash_cooldown_timer.wait_time = DASH_COOLDOWN
	add_child(_dash_cooldown_timer)
	_dash_cooldown_timer.timeout.connect(_on_dash_cooldown_timeout)

	var attack_window_call := Callable(self, "_on_attack_window_timeout")
	if not _attack_window_timer.timeout.is_connected(attack_window_call):
		_attack_window_timer.timeout.connect(attack_window_call)

	var attack_cooldown_call := Callable(self, "_on_attack_cooldown_timeout")
	if not _attack_cooldown.timeout.is_connected(attack_cooldown_call):
		_attack_cooldown.timeout.connect(attack_cooldown_call)

	health_changed.connect(_on_health_changed)
	xp_changed.connect(_on_xp_changed)
	leveled_up.connect(_on_leveled_up)
	damage_taken.connect(_on_damage_taken)
	damage_dealt.connect(_on_damage_dealt)

	if has_node("AnimatedSprite2D"):
		$AnimatedSprite2D.play("front_idle")
	_setup_hud()
	_setup_lobby_chat_ui()
	_setup_tutorial_prompt_ui()
	_queue_initial_tutorial_messages()
	_update_hud_stats()
	_update_cooldown_ui()
	if global.pending_respawn_death_prompt:
		global.pending_respawn_death_prompt = false
		_respawn_prompt_delay_until = (Time.get_ticks_msec() / 1000.0) + 0.8
	call_deferred("_consume_queued_tutorial_prompt")

func _setup_lobby_chat_ui() -> void:
	if not multiplayer.has_multiplayer_peer():
		return
	_lobby_chat_layer = CanvasLayer.new()
	_lobby_chat_layer.layer = 320
	add_child(_lobby_chat_layer)

	_lobby_chat_panel = PanelContainer.new()
	_lobby_chat_panel.anchor_left = 0.0
	_lobby_chat_panel.anchor_top = 1.0
	_lobby_chat_panel.anchor_right = 0.0
	_lobby_chat_panel.anchor_bottom = 1.0
	_lobby_chat_panel.offset_left = 10
	_lobby_chat_panel.offset_top = -330
	_lobby_chat_panel.offset_right = 340
	_lobby_chat_panel.offset_bottom = -10
	_lobby_chat_layer.add_child(_lobby_chat_panel)
	_lobby_chat_panel.visible = false

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.90)
	panel_style.border_color = Color(0.52, 0.40, 0.26, 0.76)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_lobby_chat_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.52, 0.40, 0.26, 0.76),
		Color(0.60, 0.47, 0.31, 0.80)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_lobby_chat_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title := Label.new()
	title.text = "Lobby Chat"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_child(title)

	_lobby_chat_close_button = Button.new()
	_lobby_chat_close_button.text = "Close"
	_lobby_chat_close_button.custom_minimum_size = Vector2(72, 0)
	_lobby_chat_close_button.pressed.connect(_on_lobby_chat_close_pressed)
	header.add_child(_lobby_chat_close_button)

	_lobby_chat_log = RichTextLabel.new()
	_lobby_chat_log.bbcode_enabled = false
	_lobby_chat_log.scroll_active = true
	_lobby_chat_log.fit_content = false
	_lobby_chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_lobby_chat_log)

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 6)
	root.add_child(input_row)

	_lobby_chat_input = LineEdit.new()
	_lobby_chat_input.placeholder_text = "Type message..."
	_lobby_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_chat_input.text_submitted.connect(_on_lobby_chat_submit)
	_lobby_chat_input.focus_entered.connect(_on_lobby_chat_focus_entered)
	input_row.add_child(_lobby_chat_input)

	var send_btn := Button.new()
	send_btn.text = "Send"
	send_btn.pressed.connect(_on_lobby_chat_send_pressed)
	input_row.add_child(send_btn)

	_lobby_chat_peer_names[multiplayer.get_unique_id()] = global.gamertag
	multiplayer.peer_connected.connect(_on_lobby_peer_connected)
	multiplayer.peer_disconnected.connect(_on_lobby_peer_disconnected)
	if multiplayer.is_server():
		_append_chat_line("[System] You are hosting this lobby.")
	else:
		_append_chat_line("[System] Connected to lobby.")
		rpc_id(1, "rpc_register_chat_name", global.gamertag)
	_lobby_chat_focus_locked = false
	_chat_has_unread = false
	_update_edge_nav_selection()

func _on_lobby_peer_connected(id: int) -> void:
	_append_chat_line("[System] Peer %d connected." % id)

func _on_lobby_peer_disconnected(id: int) -> void:
	var peer_name := String(_lobby_chat_peer_names.get(id, "Peer %d" % id))
	_lobby_chat_peer_names.erase(id)
	_append_chat_line("[System] %s disconnected." % peer_name)

func _append_chat_line(line: String) -> void:
	if _lobby_chat_log == null:
		return
	if _lobby_chat_log.text.is_empty():
		_lobby_chat_log.text = line
	else:
		_lobby_chat_log.text += "\n" + line
	_lobby_chat_log.scroll_to_line(maxi(0, _lobby_chat_log.get_line_count() - 1))

func _is_lobby_chat_open() -> bool:
	return _lobby_chat_panel != null and is_instance_valid(_lobby_chat_panel) and _lobby_chat_panel.visible

func _open_lobby_chat_panel() -> void:
	if _lobby_chat_panel == null or not is_instance_valid(_lobby_chat_panel):
		return
	_lobby_chat_panel.visible = true
	_chat_has_unread = false
	if _lobby_chat_input != null and is_instance_valid(_lobby_chat_input):
		_lobby_chat_input.grab_focus()
		_lobby_chat_focus_locked = true
	_update_edge_nav_selection()

func _on_lobby_chat_send_pressed() -> void:
	_submit_lobby_chat_from_input()

func _on_lobby_chat_submit(_text: String) -> void:
	_submit_lobby_chat_from_input()

func _submit_lobby_chat_from_input() -> void:
	if _lobby_chat_input == null:
		return
	var message := _lobby_chat_input.text.strip_edges()
	if message.is_empty():
		return
	if message.length() > 220:
		message = message.substr(0, 220)
	_lobby_chat_input.text = ""
	if not multiplayer.has_multiplayer_peer():
		_append_chat_line("%s: %s" % [global.gamertag, message])
		return
	if multiplayer.is_server():
		var sender := global.gamertag if not global.gamertag.is_empty() else "Host"
		rpc("rpc_receive_lobby_chat", sender, message)
	else:
		rpc_id(1, "rpc_submit_lobby_chat", message)

func _on_lobby_chat_close_pressed() -> void:
	_close_lobby_chat_panel()

func _on_lobby_chat_focus_entered() -> void:
	_lobby_chat_focus_locked = true

func _close_lobby_chat_panel() -> void:
	_lobby_chat_focus_locked = false
	if _lobby_chat_input != null and is_instance_valid(_lobby_chat_input):
		_lobby_chat_input.release_focus()
	if _lobby_chat_panel != null and is_instance_valid(_lobby_chat_panel):
		_lobby_chat_panel.visible = false
	_update_edge_nav_selection()

@rpc("any_peer", "reliable")
func rpc_register_chat_name(player_name: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var cleaned := player_name.strip_edges()
	if cleaned.is_empty():
		cleaned = "Peer %d" % sender_id
	_lobby_chat_peer_names[sender_id] = cleaned
	rpc("rpc_receive_lobby_chat", "System", "%s joined the lobby." % cleaned)

@rpc("any_peer", "reliable")
func rpc_submit_lobby_chat(message: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var sender_name := String(_lobby_chat_peer_names.get(sender_id, "Peer %d" % sender_id))
	var cleaned := message.strip_edges()
	if cleaned.is_empty():
		return
	if cleaned.length() > 220:
		cleaned = cleaned.substr(0, 220)
	rpc("rpc_receive_lobby_chat", sender_name, cleaned)

@rpc("authority", "call_local", "reliable")
func rpc_receive_lobby_chat(sender: String, message: String) -> void:
	_append_chat_line("%s: %s" % [sender, message])
	if not _is_lobby_chat_open() and sender != global.gamertag and sender != "System":
		_chat_has_unread = true
		_update_edge_nav_selection()

func _exit_tree() -> void:
	_save_persistent_state()

func _physics_process(delta: float) -> void:
	_update_ui_palette_motion(delta)
	_update_class_timers(delta)
	queue_redraw()
	_check_level4_tutorial_unlock()
	if not _tutorial_prompt_active and not _death_cutscene_active:
		_consume_queued_tutorial_prompt()
	if not alive:
		return
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open or _lobby_chat_focus_locked:
		velocity = Vector2.ZERO
		return

	_update_ult_buffs()

	_handle_dash_input()
	if is_dashing:
		velocity = dash_velocity
		_is_sprinting = false
	else:
		_handle_player_movement(delta)

	move_and_slide()
	_update_mage_projectiles(delta)

	if attack_window_open:
		_apply_attack_hits()

	_handle_attack_input()
	if attack_window_open:
		# Allow hit registration in the exact frame attack starts.
		_apply_attack_hits()
	_update_cooldown_ui()

func _make_key_event(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	return event

func _make_mouse_button_event(button_index: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button_index
	return event

func _get_default_action_events(action: StringName) -> Array[InputEvent]:
	match String(action):
		"move_left":
			return [_make_key_event(KEY_A)]
		"move_right":
			return [_make_key_event(KEY_D)]
		"move_up":
			return [_make_key_event(KEY_W)]
		"move_down":
			return [_make_key_event(KEY_S)]
		"attack":
			return [_make_mouse_button_event(MOUSE_BUTTON_LEFT), _make_key_event(KEY_SPACE)]
		"sprint":
			return [_make_key_event(KEY_CTRL)]
		"dash":
			return [_make_key_event(KEY_SHIFT)]
		"class_skill":
			return [_make_key_event(KEY_H)]
		"trial_potion":
			return [_make_key_event(KEY_P)]
		"menu_skill_tree":
			return [_make_key_event(KEY_E)]
		"menu_slayer":
			return [_make_key_event(KEY_U)]
		"menu_inventory":
			return [_make_key_event(KEY_I)]
		"menu_system":
			return [_make_key_event(KEY_O)]
		"menu_tutorial":
			return [_make_key_event(KEY_F1)]
		"menu_close":
			return [_make_key_event(KEY_ESCAPE)]
		"hud_nav_prev":
			return [_make_key_event(KEY_LEFT), _make_key_event(KEY_UP)]
		"hud_nav_next":
			return [_make_key_event(KEY_RIGHT), _make_key_event(KEY_DOWN)]
		"hud_nav_activate":
			return [_make_key_event(KEY_ENTER), _make_key_event(KEY_KP_ENTER)]
		"skilltree_toggle_stats":
			return [_make_key_event(KEY_T)]
		_:
			return []

func _ensure_input_actions() -> void:
	for action in REBINDABLE_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		if InputMap.action_get_events(action).is_empty():
			var defaults := _get_default_action_events(action)
			for event in defaults:
				InputMap.action_add_event(action, event)

func _handle_player_movement(delta: float) -> void:
	if attack_in_progress:
		velocity = Vector2.ZERO
		_update_stamina_state(delta, false, false)
		return

	var direction := _get_movement_input()
	if direction == Vector2.ZERO:
		velocity = Vector2.ZERO
		_play_anim(0)
		_update_stamina_state(delta, Input.is_action_pressed(&"sprint"), false)
		return

	if abs(direction.x) > abs(direction.y):
		current_dir = "right" if direction.x > 0 else "left"
	else:
		current_dir = "down" if direction.y > 0 else "up"

	var wants_sprint := Input.is_action_pressed(&"sprint")
	_update_stamina_state(delta, wants_sprint, true)
	var sprint_multiplier := SPRINT_SPEED_MULTIPLIER if _is_sprinting else 1.0
	var target_speed := minf(PLAYER_MAX_SPEED, _get_effective_speed() * sprint_multiplier)
	velocity = direction.normalized() * target_speed
	_play_anim(1)

func _update_stamina_state(delta: float, wants_sprint: bool, has_movement: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var can_sprint := wants_sprint and has_movement and not is_dashing and not attack_in_progress and current_stamina > 0.0
	_is_sprinting = can_sprint
	if _is_sprinting:
		current_stamina = maxf(0.0, current_stamina - (STAMINA_DRAIN_PER_SECOND * delta))
		_stamina_regen_block_until = now + STAMINA_REGEN_DELAY
		if current_stamina <= 0.01:
			current_stamina = 0.0
			_is_sprinting = false
	else:
		if now >= _stamina_regen_block_until:
			current_stamina = minf(STAMINA_MAX, current_stamina + (STAMINA_REGEN_PER_SECOND * delta))
	_update_stamina_bar()

func _handle_dash_input() -> void:
	if not can_dash or is_dashing or attack_in_progress:
		return
	if not Input.is_action_just_pressed(&"dash"):
		return

	var direction := _get_movement_input()
	if direction == Vector2.ZERO:
		match current_dir:
			"right": direction = Vector2.RIGHT
			"left": direction = Vector2.LEFT
			"up": direction = Vector2.UP
			_:
				direction = Vector2.DOWN

	is_dashing = true
	can_dash = false
	dash_velocity = direction.normalized() * minf(PLAYER_MAX_SPEED, _get_effective_speed() * 2.35)
	_dash_duration_timer.start()
	_dash_cooldown_timer.start()
	_apply_dash_ult_buffs()

func _handle_attack_input() -> void:
	if attack_in_progress or is_dashing:
		return
	if not Input.is_action_just_pressed(&"attack"):
		return
	if not _attack_cooldown.is_stopped():
		return

	attack_in_progress = true
	attack_window_open = true
	_attacked_in_swing.clear()
	_play_attack_anim()
	_attack_window_timer.start()
	_attack_cooldown.start()
	_on_primary_attack_started()

func _get_movement_input() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")

func _is_class(class_id_text: String) -> bool:
	return player_class_id == class_id_text

func _is_in_combat_now() -> bool:
	return (Time.get_ticks_msec() / 1000.0) - _last_combat_timestamp < 3.0

func _get_berserk_damage_multiplier() -> float:
	var level_float := float(level)
	var five_bonus: float = 1.0 + (0.10 * floor(level_float / 5.0))
	return BERSERK_BASE_MULT * (1.0 + (0.01 * level_float)) * five_bonus

func _on_primary_attack_started() -> void:
	if _is_class("mage"):
		_spawn_mage_attack_pattern()

func _spawn_mage_attack_pattern() -> void:
	var direction := _get_facing_direction()
	_spawn_mage_projectile(Color(0.32, 0.76, 1.0, 1.0), direction, 1.0, false)
	if level >= 2 and _rng_local.randf() <= MAGE_COLOR_CHANCE:
		_spawn_mage_projectile(Color(1.0, 0.90, 0.24, 1.0), direction, MAGE_PROJECTILE_DAMAGE_MULT, true)
	var extra_count := 0
	if level >= 10:
		extra_count = 1 + int(floor(float(level - 10) / 5.0))
	for i in range(extra_count):
		if _rng_local.randf() > MAGE_COLOR_CHANCE:
			continue
		var color: Color = MAGE_EXTRA_COLOR_SEQUENCE[i % MAGE_EXTRA_COLOR_SEQUENCE.size()]
		_spawn_mage_projectile(color, direction, 1.0, false)

func _spawn_mage_projectile(color: Color, direction: Vector2, damage_mult: float, yellow_cone: bool) -> void:
	var node := Node2D.new()
	node.position = global_position + (direction.normalized() * 20.0)
	var visual := Polygon2D.new()
	visual.polygon = _make_circle_polygon(MAGE_PROJECTILE_RADIUS, 20)
	visual.color = color
	node.add_child(visual)
	get_tree().current_scene.add_child(node)
	_mage_projectiles.append({
		"node": node,
		"dir": direction.normalized(),
		"damage_mult": damage_mult,
		"life": 0.9,
		"yellow_cone": yellow_cone,
		"hit_ids": {},
	})

func _make_circle_polygon(radius_value: float, points_count: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in range(points_count):
		var a := TAU * float(i) / float(points_count)
		result.append(Vector2(cos(a), sin(a)) * radius_value)
	return result

func _get_facing_direction() -> Vector2:
	match current_dir:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
		_:
			return Vector2.DOWN

func _iter_enemy_targets() -> Array[Node2D]:
	var result: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("damageable_enemy"):
		if node is Node2D and node.has_method("take_damage"):
			result.append(node as Node2D)
	if not result.is_empty():
		return result
	var root := get_tree().current_scene
	if root == null:
		return result
	for child in root.get_children():
		_collect_enemy_nodes_recursive(child, result)
	return result

func _collect_enemy_nodes_recursive(node: Node, result: Array[Node2D]) -> void:
	if node is Node2D and node.has_method("take_damage") and node.has_method("get_team"):
		var team: Variant = node.get_team()
		if team != &"player" and team != &"neutral":
			result.append(node as Node2D)
	for child in node.get_children():
		_collect_enemy_nodes_recursive(child, result)

func _update_mage_projectiles(delta: float) -> void:
	if _mage_projectiles.is_empty():
		return
	for i in range(_mage_projectiles.size() - 1, -1, -1):
		var proj := _mage_projectiles[i]
		var node := proj["node"] as Node2D
		if node == null or not is_instance_valid(node):
			_mage_projectiles.remove_at(i)
			continue
		proj["life"] = float(proj["life"]) - delta
		node.position += (proj["dir"] as Vector2) * MAGE_PROJECTILE_SPEED * delta
		var hit_target: Node2D = null
		for target in _iter_enemy_targets():
			if target == null or not is_instance_valid(target):
				continue
			if target.global_position.distance_to(node.global_position) <= MAGE_PROJECTILE_RADIUS + 10.0:
				hit_target = target
				break
		if hit_target != null:
			var payload := make_damage_payload(hit_target, 0, 0.0)
			payload["base_damage"] = maxi(1, int(round(float(payload["base_damage"]) * float(proj["damage_mult"]))))
			hit_target.take_damage(payload)
			if bool(proj["yellow_cone"]):
				_apply_mage_yellow_cone(node.global_position, proj["dir"] as Vector2, payload["base_damage"])
			node.queue_free()
			_mage_projectiles.remove_at(i)
			continue
		if float(proj["life"]) <= 0.0:
			node.queue_free()
			_mage_projectiles.remove_at(i)
			continue
		_mage_projectiles[i] = proj

func _apply_mage_yellow_cone(origin: Vector2, direction: Vector2, base_damage: int) -> void:
	var half_angle := deg_to_rad(MAGE_YELLOW_CONE_DEGREES * 0.5)
	for target in _iter_enemy_targets():
		if target == null or not is_instance_valid(target):
			continue
		var to_target := target.global_position - origin
		if to_target.length() > MAGE_YELLOW_CONE_RANGE:
			continue
		if absf(direction.angle_to(to_target.normalized())) > half_angle:
			continue
		var payload := make_damage_payload(target, 0, 0.0)
		payload["base_damage"] = maxi(1, int(round(float(base_damage) * MAGE_PROJECTILE_DAMAGE_MULT)))
		target.take_damage(payload)

func _trigger_class_skill() -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		rpc_id(1, "rpc_request_class_skill")
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < _class_skill_cooldown_until:
		return
	if _is_class("healer"):
		_apply_healer_skill()
		_class_skill_cooldown_until = now + CLASS_SKILL_COOLDOWN
	elif _is_class("tank"):
		_tank_aura_active = not _tank_aura_active
		_class_skill_cooldown_until = now + 0.5
		queue_redraw()

@rpc("any_peer", "reliable")
func rpc_request_class_skill() -> void:
	if multiplayer.has_multiplayer_peer() and not multiplayer.is_server():
		return
	_trigger_class_skill()

@rpc("authority", "reliable")
func rpc_spawn_mage_projectile(_origin: Vector2, _direction: Vector2, _color: Color) -> void:
	# Hook for future replicated visuals.
	pass

@rpc("authority", "reliable")
func rpc_apply_heal_aura(_origin: Vector2, _radius: float) -> void:
	# Hook for future replicated visuals/effects.
	pass

@rpc("authority", "reliable")
func rpc_set_tank_aura_active(_active: bool) -> void:
	# Hook for future sync.
	pass

@rpc("authority", "reliable")
func rpc_apply_tank_redirect(_amount: int) -> void:
	# Hook for future sync.
	pass

func _draw() -> void:
	if _is_class("tank") and _tank_aura_active:
		draw_arc(Vector2.ZERO, CLASS_TANK_AURA_RADIUS, 0.0, TAU, 96, Color(0.28, 0.76, 1.0, 0.65), 3.0, true)

func _iter_allied_players() -> Array[Node2D]:
	var players: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("player"):
		if node == null or not is_instance_valid(node):
			continue
		if not (node is Node2D):
			continue
		if not node.has_method("get_team") or node.get_team() != &"player":
			continue
		players.append(node as Node2D)
	return players

func _find_active_tank_guardian() -> Node2D:
	for ally in _iter_allied_players():
		if ally == self:
			continue
		if not ally.has_method("is_tank_guard_active"):
			continue
		if not bool(ally.is_tank_guard_active()):
			continue
		if ally.global_position.distance_to(global_position) > CLASS_TANK_AURA_RADIUS:
			continue
		return ally
	return null

func is_tank_guard_active() -> bool:
	return _is_class("tank") and _tank_aura_active and alive

func _apply_healer_skill() -> void:
	for ally in _iter_allied_players():
		if ally.global_position.distance_to(global_position) > CLASS_HEAL_RADIUS:
			continue
		if ally.has_method("heal"):
			var heal_amount := maxi(6, int(round(float(current_max_health) * 0.18)))
			ally.heal(heal_amount)
	_apply_healer_random_buffs()

func _apply_healer_random_buffs() -> void:
	var stage := int(level / 5.0)
	if stage <= 0:
		return
	var stats := ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]
	var buff_count := 1
	if level >= 25:
		buff_count = stats.size()
	var amount := 0.05 + (0.003 * float(level))
	for ally in _iter_allied_players():
		if ally.global_position.distance_to(global_position) > CLASS_HEAL_RADIUS:
			continue
		if not ally.has_method("apply_healer_stat_boost"):
			continue
		var shuffled := stats.duplicate()
		shuffled.shuffle()
		for idx in range(mini(buff_count, shuffled.size())):
			ally.apply_healer_stat_boost(shuffled[idx], amount, HEALER_BUFF_DURATION)

func apply_healer_stat_boost(stat_id: String, amount: float, duration: float) -> void:
	_healer_active_buffs.append({
		"stat_id": stat_id,
		"amount": amount,
		"expires_at": (Time.get_ticks_msec() / 1000.0) + duration,
	})
	_recompute_healer_external_bonuses()

func _recompute_healer_external_bonuses() -> void:
	var old_bonuses := _healer_external_bonuses.duplicate()
	for key in _healer_external_bonuses.keys():
		_healer_external_bonuses[key] = 0.0
	var now := Time.get_ticks_msec() / 1000.0
	_healer_active_buffs = _healer_active_buffs.filter(func(entry: Dictionary): return float(entry.get("expires_at", 0.0)) > now)
	for entry in _healer_active_buffs:
		var stat_id := String(entry.get("stat_id", ""))
		if _healer_external_bonuses.has(stat_id):
			_healer_external_bonuses[stat_id] = float(_healer_external_bonuses[stat_id]) + float(entry.get("amount", 0.0))
	if old_bonuses != _healer_external_bonuses:
		_refresh_skill_derived_stats()

func _update_class_timers(_delta: float) -> void:
	if not _healer_active_buffs.is_empty():
		_recompute_healer_external_bonuses()

func _apply_attack_hits() -> void:
	if _player_hitbox == null:
		return

	# Body overlap path (primary)
	for body in _player_hitbox.get_overlapping_bodies():
		_try_apply_hit_to_target(body)

	# Area overlap path (fallback for enemy hitboxes where body overlap is unreliable)
	for area in _player_hitbox.get_overlapping_areas():
		if area == null:
			continue
		# Avoid huge accidental range from detection_area overlaps.
		if area.name != "enemy_hitbox":
			continue
		var target_owner := area.get_parent()
		_try_apply_hit_to_target(target_owner)

func _try_apply_hit_to_target(target: Node) -> void:
	if target == null or target == self:
		return
	if not target.has_method("take_damage"):
		return
	if target.has_method("get_team") and target.get_team() == team_tag:
		return

	var target_id := target.get_instance_id()
	if _attacked_in_swing.has(target_id):
		return

	var payload := make_damage_payload(target, ATTACK_BONUS_DAMAGE, 0.0)
	target.take_damage(payload)
	_attacked_in_swing[target_id] = true

func _input(event: InputEvent) -> void:
	if _controls_waiting_action != &"":
		if _handle_controls_rebind_capture(event):
			get_viewport().set_input_as_handled()
		return

	if _tutorial_prompt_active:
		var dismiss := false
		if event is InputEventKey:
			var key_event := event as InputEventKey
			dismiss = key_event.pressed and not key_event.echo
		elif event is InputEventMouseButton:
			var mouse_event := event as InputEventMouseButton
			dismiss = mouse_event.pressed
		if dismiss and _tutorial_prompt_can_close:
			_dismiss_tutorial_prompt()
			get_viewport().set_input_as_handled()
			return

	if _lobby_chat_focus_locked:
		if event.is_action_pressed(&"menu_close"):
			_close_lobby_chat_panel()
			get_viewport().set_input_as_handled()
		return

	if not _is_pressed_non_echo_input(event):
		return

	if not _skill_tree_open and not _slayer_menu_open and not _inventory_menu_open and not _settings_menu_open and not _tutorial_menu_open:
		if event.is_action_pressed(&"hud_nav_prev"):
			_move_edge_nav_selection(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"hud_nav_next"):
			_move_edge_nav_selection(1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed(&"hud_nav_activate"):
			_activate_edge_nav_selection()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"class_skill") and not _skill_tree_open and not _slayer_menu_open and not _inventory_menu_open and not _settings_menu_open and not _tutorial_menu_open:
		_trigger_class_skill()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"trial_potion") and not _skill_tree_open and not _slayer_menu_open and not _inventory_menu_open and not _settings_menu_open and not _tutorial_menu_open:
		_try_use_trial_potion()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_close"):
		if _tutorial_menu_open:
			_close_tutorial_menu()
			get_viewport().set_input_as_handled()
			return
		if _settings_menu_open:
			_close_settings_menu()
			get_viewport().set_input_as_handled()
			return
		if _inventory_menu_open:
			_close_inventory_menu()
			get_viewport().set_input_as_handled()
			return
		if _slayer_menu_open:
			_close_slayer_menu()
			get_viewport().set_input_as_handled()
			return
		if _skill_tree_open:
			_close_skill_tree()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"menu_skill_tree"):
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _slayer_menu_open:
			_close_slayer_menu()
			get_viewport().set_input_as_handled()
			return
		if _inventory_menu_open:
			_close_inventory_menu()
			get_viewport().set_input_as_handled()
			return
		if _skill_tree_open:
			_close_skill_tree()
		else:
			_open_skill_tree()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_slayer"):
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _skill_tree_open:
			_close_skill_tree()
		if _inventory_menu_open:
			_close_inventory_menu()
		if _slayer_menu_open:
			_close_slayer_menu()
		else:
			_open_slayer_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_inventory"):
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _skill_tree_open:
			_close_skill_tree()
		if _slayer_menu_open:
			_close_slayer_menu()
		if _inventory_menu_open:
			_close_inventory_menu()
		else:
			_open_inventory_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_system"):
		if _tutorial_menu_open:
			_close_tutorial_menu()
		if _settings_menu_open:
			_close_settings_menu()
		else:
			if _skill_tree_open:
				_close_skill_tree()
			if _slayer_menu_open:
				_close_slayer_menu()
			if _inventory_menu_open:
				_close_inventory_menu()
			_open_settings_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"menu_tutorial"):
		if _settings_menu_open:
			_close_settings_menu()
		if _tutorial_menu_open:
			_close_tutorial_menu()
		else:
			if _skill_tree_open:
				_close_skill_tree()
			if _slayer_menu_open:
				_close_slayer_menu()
			if _inventory_menu_open:
				_close_inventory_menu()
			_open_tutorial_menu()
		get_viewport().set_input_as_handled()
		return

	if _skill_tree_open and event.is_action_pressed(&"skilltree_toggle_stats"):
		_skill_tree_show_stats = not _skill_tree_show_stats
		_update_skill_tree_ui()
		get_viewport().set_input_as_handled()

func _is_pressed_non_echo_input(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.pressed and not key_event.echo
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	return false

func _play_anim(movement: int) -> void:
	if not has_node("AnimatedSprite2D"):
		return
	var anim: AnimatedSprite2D = $AnimatedSprite2D

	if current_dir == "right":
		anim.flip_h = false
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif current_dir == "left":
		anim.flip_h = true
		anim.play("side_walk" if movement == 1 else "side_idle")
	elif current_dir == "down":
		anim.flip_h = false
		anim.play("front_walk" if movement == 1 else "front_idle")
	else:
		anim.flip_h = false
		anim.play("back_walk" if movement == 1 else "back_idle")

func _play_attack_anim() -> void:
	if not has_node("AnimatedSprite2D"):
		return
	var anim: AnimatedSprite2D = $AnimatedSprite2D
	if current_dir == "right":
		anim.flip_h = false
		anim.play("side_attack")
	elif current_dir == "left":
		anim.flip_h = true
		anim.play("side_attack")
	elif current_dir == "down":
		anim.play("front_attack")
	else:
		anim.play("back_attack")

func _on_dash_duration_timeout() -> void:
	is_dashing = false
	dash_velocity = Vector2.ZERO

func _on_dash_cooldown_timeout() -> void:
	can_dash = true

func _on_attack_window_timeout() -> void:
	attack_window_open = false
	attack_in_progress = false

func _on_attack_cooldown_timeout() -> void:
	# Marker only used for UI readiness. Timer state drives availability.
	pass

func _on_deal_attack_timer_timeout() -> void:
	# Scene compatibility hook; attack window is driven by runtime timer connection.
	pass

func _on_player_hitbox_body_entered(_body: Node2D) -> void:
	# Damage application is handled by attack-window overlap scans.
	pass

func _on_player_hitbox_body_exited(_body: Node2D) -> void:
	pass

func _on_regen_timeout() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var out_of_combat := (now - _last_combat_timestamp) >= REGEN_COMBAT_LOCKOUT
	if alive and out_of_combat and current_health > 0 and current_health < current_max_health:
		heal(REGEN_AMOUNT)

func _on_died(_killer: Node) -> void:
	if _death_cutscene_active:
		return
	_death_cutscene_active = true
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	if _inventory_menu_open:
		_close_inventory_menu()
	if _settings_menu_open:
		_close_settings_menu()
	if _tutorial_menu_open:
		_close_tutorial_menu()
	_set_edge_nav_visible(false)
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
	velocity = Vector2.ZERO
	if has_node("CollisionShape2D"):
		$CollisionShape2D.set_deferred("disabled", true)
	if _player_hitbox != null:
		_player_hitbox.monitoring = false
	visible = false
	_save_persistent_state()
	get_tree().paused = true
	var cutscene := DEATH_CUTSCENE_SCRIPT.new()
	_death_cutscene = cutscene
	if cutscene.has_signal("finished"):
		cutscene.finished.connect(_on_death_cutscene_finished)
	get_tree().root.add_child(cutscene)

func _on_death_cutscene_finished() -> void:
	get_tree().paused = false
	if _death_cutscene != null and is_instance_valid(_death_cutscene):
		_death_cutscene.queue_free()
	_death_cutscene = null
	_death_cutscene_active = false
	current_health = current_max_health
	current_stamina = STAMINA_MAX
	_is_sprinting = false
	_update_stamina_bar()
	_last_combat_timestamp = -1000.0
	_save_persistent_state()
	global.pending_respawn_death_prompt = true
	global.queue_tutorial_text("You died... but somehow you can still read this.")
	_reload_scene_after_death_prompt()

func _reload_scene_after_death_prompt() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _update_healthbar(_in_combat: bool) -> void:
	if has_node("healthbar"):
		$healthbar.max_value = current_max_health
		$healthbar.value = current_health
		$healthbar.visible = false

func player() -> void:
	pass

func _setup_hud() -> void:
	_hud_root = CanvasLayer.new()
	_hud_root.name = "HUD"
	add_child(_hud_root)

	_hud_panel = PanelContainer.new()
	_hud_root.add_child(_hud_panel)
	var hud_style := StyleBoxFlat.new()
	hud_style.bg_color = Color(0.09, 0.14, 0.11, 0.84)
	hud_style.border_color = Color(0.54, 0.42, 0.28, 0.66)
	hud_style.set_corner_radius_all(14)
	hud_style.set_border_width_all(2)
	hud_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	hud_style.shadow_size = 6
	_hud_panel.add_theme_stylebox_override("panel", hud_style)
	_register_ui_style(
		hud_style,
		Color(0.09, 0.14, 0.11, 0.84),
		Color(0.12, 0.18, 0.14, 0.84),
		Color(0.54, 0.42, 0.28, 0.66),
		Color(0.62, 0.50, 0.34, 0.70)
	)

	var frame := MarginContainer.new()
	frame.add_theme_constant_override("margin_left", 8)
	frame.add_theme_constant_override("margin_right", 8)
	frame.add_theme_constant_override("margin_top", 7)
	frame.add_theme_constant_override("margin_bottom", 7)
	_hud_panel.add_child(frame)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	frame.add_child(vbox)

	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 12)
	_level_label.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0, 1.0))
	vbox.add_child(_level_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(142, 8)
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.11, 0.16, 0.12, 0.90)
	hp_bg.set_corner_radius_all(8)
	hp_bg.set_border_width_all(1)
	hp_bg.border_color = Color(0.44, 0.33, 0.22, 0.58)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_register_ui_style(
		hp_bg,
		Color(0.11, 0.16, 0.12, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.44, 0.33, 0.22, 0.58),
		Color(0.52, 0.40, 0.27, 0.62)
	)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.31, 0.74, 0.40, 0.96)
	hp_fill.set_corner_radius_all(8)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	_register_ui_style(
		hp_fill,
		Color(0.31, 0.74, 0.40, 0.96),
		Color(0.37, 0.80, 0.45, 0.96),
		Color(0.31, 0.74, 0.40, 0.96),
		Color(0.37, 0.80, 0.45, 0.96)
	)
	vbox.add_child(_hp_bar)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(142, 8)
	var stamina_bg := StyleBoxFlat.new()
	stamina_bg.bg_color = Color(0.11, 0.16, 0.12, 0.90)
	stamina_bg.set_corner_radius_all(8)
	stamina_bg.set_border_width_all(1)
	stamina_bg.border_color = Color(0.44, 0.33, 0.22, 0.58)
	_stamina_bar.add_theme_stylebox_override("background", stamina_bg)
	_register_ui_style(
		stamina_bg,
		Color(0.11, 0.16, 0.12, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.44, 0.33, 0.22, 0.58),
		Color(0.52, 0.40, 0.27, 0.62)
	)
	var stamina_fill := StyleBoxFlat.new()
	stamina_fill.bg_color = Color(0.71, 0.57, 0.36, 0.96)
	stamina_fill.set_corner_radius_all(8)
	_stamina_bar.add_theme_stylebox_override("fill", stamina_fill)
	_register_ui_style(
		stamina_fill,
		Color(0.71, 0.57, 0.36, 0.96),
		Color(0.78, 0.62, 0.40, 0.96),
		Color(0.71, 0.57, 0.36, 0.96),
		Color(0.78, 0.62, 0.40, 0.96)
	)
	vbox.add_child(_stamina_bar)

	_class_skill_button = Button.new()
	_class_skill_button.text = "H"
	_class_skill_button.custom_minimum_size = Vector2(142, 26)
	_class_skill_button.pressed.connect(_trigger_class_skill)
	vbox.add_child(_class_skill_button)

	_hp_label = Label.new()
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_label.add_theme_font_size_override("font_size", 9)
	_hp_label.add_theme_color_override("font_color", Color(0.76, 0.90, 0.80, 0.96))
	vbox.add_child(_hp_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = true
	_xp_bar.custom_minimum_size = Vector2(142, 8)
	_xp_bar.visible = false
	vbox.add_child(_xp_bar)

	_stats_label = Label.new()
	vbox.add_child(_stats_label)

	_cooldowns_label = Label.new()
	vbox.add_child(_cooldowns_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Combat: Ready"
	vbox.add_child(_feedback_label)

	if global.in_rimuru_trial:
		_hud_panel.custom_minimum_size = Vector2(158, 56)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 12)
		_hp_bar.custom_minimum_size = Vector2(142, 8)
		_stamina_bar.custom_minimum_size = Vector2(142, 8)
		_xp_bar.custom_minimum_size = Vector2(142, 8)
	else:
		_hud_panel.custom_minimum_size = Vector2(158, 56)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 12)
		_hp_bar.custom_minimum_size = Vector2(142, 8)
		_stamina_bar.custom_minimum_size = Vector2(142, 8)
		_xp_bar.custom_minimum_size = Vector2(142, 8)

	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()

	_setup_skill_tree_ui()
	_setup_slayer_menu_ui()
	_setup_inventory_defaults()
	_setup_inventory_ui()
	_setup_settings_menu_ui()
	_setup_tutorial_menu_ui()
	_setup_edge_nav_icons()

	_on_health_changed(current_health, current_max_health)
	_on_xp_changed(current_xp, xp_to_next_level, level)
	_update_skill_tree_ui()
	_update_slayer_menu_ui()
	_update_inventory_ui()
	_update_stamina_bar()
	_update_class_skill_button_text()
	_on_viewport_resized()

func _setup_edge_nav_icons() -> void:
	if _hud_root == null:
		return
	_edge_nav_panel = PanelContainer.new()
	_edge_nav_panel.name = "EdgeNav"
	_hud_root.add_child(_edge_nav_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.11, 0.16, 0.12, 0.90)
	panel_style.border_color = Color(0.54, 0.42, 0.28, 0.76)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.30)
	panel_style.shadow_size = 8
	_edge_nav_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.11, 0.16, 0.12, 0.90),
		Color(0.14, 0.20, 0.15, 0.90),
		Color(0.54, 0.42, 0.28, 0.76),
		Color(0.62, 0.50, 0.34, 0.80)
	)
	_edge_nav_panel.custom_minimum_size = Vector2(512, 36)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	_edge_nav_panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	margin.add_child(hbox)

	_edge_skill_button = Button.new()
	_edge_skill_button.text = "Skill Tree"
	_edge_skill_button.custom_minimum_size = Vector2(46, 24)
	_edge_skill_button.pressed.connect(_on_edge_skill_pressed)
	hbox.add_child(_edge_skill_button)

	_edge_slayer_button = Button.new()
	_edge_slayer_button.text = "Slayer"
	_edge_slayer_button.custom_minimum_size = Vector2(40, 24)
	_edge_slayer_button.pressed.connect(_on_edge_slayer_pressed)
	hbox.add_child(_edge_slayer_button)

	_edge_inventory_button = Button.new()
	_edge_inventory_button.text = "Inventory"
	_edge_inventory_button.custom_minimum_size = Vector2(72, 24)
	_edge_inventory_button.pressed.connect(_on_edge_inventory_pressed)
	hbox.add_child(_edge_inventory_button)

	_edge_settings_button = Button.new()
	_edge_settings_button.text = "System"
	_edge_settings_button.custom_minimum_size = Vector2(64, 24)
	_edge_settings_button.pressed.connect(_on_edge_settings_pressed)
	hbox.add_child(_edge_settings_button)

	_edge_tutorial_button = Button.new()
	_edge_tutorial_button.text = "Tutorial"
	_edge_tutorial_button.custom_minimum_size = Vector2(68, 24)
	_edge_tutorial_button.pressed.connect(_on_edge_tutorial_pressed)
	hbox.add_child(_edge_tutorial_button)

	_edge_chat_button = Button.new()
	_edge_chat_button.text = "Chat"
	_edge_chat_button.custom_minimum_size = Vector2(56, 24)
	_edge_chat_button.pressed.connect(_on_edge_chat_pressed)
	_edge_chat_button.disabled = not multiplayer.has_multiplayer_peer()
	hbox.add_child(_edge_chat_button)

	_update_edge_nav_selection()
	_on_viewport_resized()

func _set_edge_nav_visible(visible_state: bool) -> void:
	if _edge_nav_panel != null:
		_edge_nav_panel.visible = visible_state

func _on_edge_skill_pressed() -> void:
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 0
	_update_edge_nav_selection()
	_open_skill_tree()

func _on_edge_slayer_pressed() -> void:
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 1
	_update_edge_nav_selection()
	_open_slayer_menu()

func _on_edge_inventory_pressed() -> void:
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 2
	_update_edge_nav_selection()
	_open_inventory_menu()

func _on_edge_settings_pressed() -> void:
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 3
	_update_edge_nav_selection()
	_open_settings_menu()

func _on_edge_tutorial_pressed() -> void:
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 4
	_update_edge_nav_selection()
	_open_tutorial_menu()

func _on_edge_chat_pressed() -> void:
	if _edge_chat_button == null or _edge_chat_button.disabled:
		return
	if _skill_tree_open or _slayer_menu_open or _inventory_menu_open or _settings_menu_open or _tutorial_menu_open:
		return
	_edge_nav_selected = 5
	_update_edge_nav_selection()
	_open_lobby_chat_panel()

func _move_edge_nav_selection(step: int) -> void:
	if _edge_nav_panel == null or not _edge_nav_panel.visible:
		return
	_edge_nav_selected = wrapi(_edge_nav_selected + step, 0, EDGE_NAV_COUNT)
	_update_edge_nav_selection()

func _activate_edge_nav_selection() -> void:
	if _edge_nav_selected == 0:
		_on_edge_skill_pressed()
	elif _edge_nav_selected == 1:
		_on_edge_slayer_pressed()
	elif _edge_nav_selected == 2:
		_on_edge_inventory_pressed()
	elif _edge_nav_selected == 3:
		_on_edge_settings_pressed()
	elif _edge_nav_selected == 4:
		_on_edge_tutorial_pressed()
	else:
		_on_edge_chat_pressed()

func _update_edge_nav_selection() -> void:
	if _edge_skill_button == null or _edge_slayer_button == null or _edge_inventory_button == null or _edge_settings_button == null or _edge_tutorial_button == null or _edge_chat_button == null:
		return
	var active_style := StyleBoxFlat.new()
	var pulse := 0.5 + 0.5 * sin(_ui_palette_phase * 1.35)
	active_style.bg_color = Color(0.30, 0.66, 0.40, 0.95).lerp(Color(0.36, 0.72, 0.46, 0.95), pulse)
	active_style.border_color = Color(0.78, 0.66, 0.46, 0.95).lerp(Color(0.86, 0.74, 0.52, 0.95), pulse)
	active_style.set_border_width_all(1)
	active_style.set_corner_radius_all(10)
	var idle_style := StyleBoxFlat.new()
	idle_style.bg_color = Color(0.12, 0.18, 0.13, 0.92).lerp(Color(0.14, 0.21, 0.15, 0.92), pulse)
	idle_style.border_color = Color(0.46, 0.35, 0.23, 0.72).lerp(Color(0.53, 0.41, 0.28, 0.72), pulse)
	idle_style.set_border_width_all(1)
	idle_style.set_corner_radius_all(10)
	var chat_unread_style := StyleBoxFlat.new()
	chat_unread_style.bg_color = idle_style.bg_color
	chat_unread_style.border_color = Color(0.86, 0.71, 0.34, 1.0).lerp(Color(0.93, 0.78, 0.42, 1.0), pulse)
	chat_unread_style.set_border_width_all(2)
	chat_unread_style.set_corner_radius_all(10)

	_edge_skill_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 0 else idle_style)
	_edge_slayer_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 1 else idle_style)
	_edge_inventory_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 2 else idle_style)
	_edge_settings_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 3 else idle_style)
	_edge_tutorial_button.add_theme_stylebox_override("normal", active_style if _edge_nav_selected == 4 else idle_style)
	var chat_style := active_style if _edge_nav_selected == 5 else (chat_unread_style if _chat_has_unread else idle_style)
	_edge_chat_button.add_theme_stylebox_override("normal", chat_style)
	_edge_skill_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_slayer_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_inventory_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_settings_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_tutorial_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))
	_edge_chat_button.add_theme_color_override("font_color", Color(0.98, 1.0, 1.0, 1.0))

func _on_viewport_resized() -> void:
	if _hud_panel == null:
		return
	var vp_size := get_viewport().get_visible_rect().size
	if global.in_rimuru_trial:
		_hud_panel.position = Vector2(16, vp_size.y - _hud_panel.custom_minimum_size.y - 16)
	else:
		_hud_panel.position = Vector2(12, 12)
	if _edge_nav_panel != null:
		var right_margin := 12.0
		var top_margin := 12.0
		_edge_nav_panel.position = Vector2(vp_size.x - _edge_nav_panel.custom_minimum_size.x - right_margin, top_margin)
	_layout_overlay_panels(vp_size)

func _layout_overlay_panels(vp_size: Vector2) -> void:
	if _skill_tree_margins != null:
		var horizontal_margin := int(clampf(vp_size.x * 0.02, 12.0, 32.0))
		var vertical_margin := int(clampf(vp_size.y * 0.02, 10.0, 24.0))
		_skill_tree_margins.add_theme_constant_override("margin_left", horizontal_margin)
		_skill_tree_margins.add_theme_constant_override("margin_right", horizontal_margin)
		_skill_tree_margins.add_theme_constant_override("margin_top", vertical_margin)
		_skill_tree_margins.add_theme_constant_override("margin_bottom", vertical_margin)

	if _slayer_menu_panel != null:
		var slayer_width := clampf(vp_size.x * 0.46, 360.0, 460.0)
		var slayer_height := clampf(vp_size.y * 0.58, 280.0, 380.0)
		_slayer_menu_panel.offset_left = -0.5 * slayer_width
		_slayer_menu_panel.offset_right = 0.5 * slayer_width
		_slayer_menu_panel.offset_top = -0.5 * slayer_height
		_slayer_menu_panel.offset_bottom = 0.5 * slayer_height

	if _inventory_panel != null:
		var inventory_width := clampf(vp_size.x * 0.74, 600.0, 760.0)
		var inventory_height := clampf(vp_size.y * 0.76, 400.0, 520.0)
		_inventory_panel.offset_left = -0.5 * inventory_width
		_inventory_panel.offset_right = 0.5 * inventory_width
		_inventory_panel.offset_top = -0.5 * inventory_height
		_inventory_panel.offset_bottom = 0.5 * inventory_height

	if _settings_panel != null:
		var settings_width := clampf(vp_size.x * 0.50, 460.0, 640.0)
		var settings_height := clampf(vp_size.y * 0.66, 420.0, 600.0)
		_settings_panel.offset_left = -0.5 * settings_width
		_settings_panel.offset_right = 0.5 * settings_width
		_settings_panel.offset_top = -0.5 * settings_height
		_settings_panel.offset_bottom = 0.5 * settings_height

	if _tutorial_panel != null:
		var tutorial_panel_width := clampf(vp_size.x * 0.64, 560.0, 860.0)
		var tutorial_panel_height := clampf(vp_size.y * 0.72, 360.0, 620.0)
		_tutorial_panel.offset_left = -0.5 * tutorial_panel_width
		_tutorial_panel.offset_right = 0.5 * tutorial_panel_width
		_tutorial_panel.offset_top = -0.5 * tutorial_panel_height
		_tutorial_panel.offset_bottom = 0.5 * tutorial_panel_height

	if _tutorial_prompt_panel != null:
		var tutorial_width := clampf(vp_size.x * 0.40, 380.0, 560.0)
		var bottom_margin := clampf(vp_size.y * 0.04, 18.0, 42.0)
		var panel_height := clampf(vp_size.y * 0.125, 86.0, 116.0)
		_tutorial_prompt_panel.offset_left = -0.5 * tutorial_width
		_tutorial_prompt_panel.offset_right = 0.5 * tutorial_width
		_tutorial_prompt_panel.offset_bottom = -bottom_margin
		_tutorial_prompt_panel.offset_top = _tutorial_prompt_panel.offset_bottom - panel_height

func _on_health_changed(current_value: int, max_value: int) -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = max_value
	_hp_bar.value = current_value
	_hp_bar.tooltip_text = "HP"
	if _hp_label != null:
		_hp_label.text = "HP %d / %d" % [current_value, max_value]

func _update_stamina_bar() -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = STAMINA_MAX
	_stamina_bar.value = current_stamina
	_stamina_bar.tooltip_text = "Stamina"

func _on_xp_changed(current_value: int, required_value: int, level_value: int) -> void:
	if _xp_bar == null or _level_label == null:
		return
	_xp_bar.max_value = required_value
	_xp_bar.value = current_value
	_level_label.text = "LEVEL %d   |   SKILL XP %d" % [level_value, skill_xp]
	_update_hud_stats()

func _on_leveled_up(level_value: int) -> void:
	_refresh_skill_derived_stats()
	_feedback_label.text = "Level Up! Now Level %d" % level_value
	_check_level4_tutorial_unlock()

func _on_damage_taken(_attacker: Node, amount: int, is_crit: bool) -> void:
	_last_combat_timestamp = Time.get_ticks_msec() / 1000.0
	_feedback_label.text = "Took %d%s" % [amount, " (CRIT)" if is_crit else ""]

func _on_damage_dealt(_target: Node, amount: int, is_crit: bool) -> void:
	_last_combat_timestamp = Time.get_ticks_msec() / 1000.0
	_feedback_label.text = "Hit %d%s" % [amount, " (CRIT)" if is_crit else ""]

func _update_hud_stats() -> void:
	if _stats_label == null:
		return
	_stats_label.text = "ATK %d  DEF %d  SPD %.0f  CRIT %.0f%%" % [
		current_attack,
		current_defense,
		_get_effective_speed(),
		_get_effective_crit_chance() * 100.0
	]

func _update_cooldown_ui() -> void:
	if _cooldowns_label == null:
		return
	var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
	var dash_ready := can_dash and not is_dashing
	var sprint_state := "Active" if _is_sprinting else "Ready"
	var text := "Attack: %s | Dash: %s | Sprint: %s" % [
		"Ready" if attack_ready else "Cooldown",
		"Ready" if dash_ready else "Cooldown",
		sprint_state
	]
	text += " | Skill: %s" % _get_action_bindings_text(&"class_skill")
	text += " | Potion: %s" % _get_action_bindings_text(&"trial_potion")
	text += " | STA: %d%%" % int(round((current_stamina / STAMINA_MAX) * 100.0))
	if global.in_rimuru_trial:
		text += " | Potions: %d" % _rimuru_trial_potions
	_cooldowns_label.text = text

func _try_use_trial_potion() -> void:
	if not global.in_rimuru_trial:
		return
	if _death_cutscene_active or not alive or _skill_tree_open or _inventory_menu_open:
		return
	if _rimuru_trial_potions <= 0:
		return
	if current_health >= current_max_health:
		return
	var heal_amount := maxi(1, int(round(float(current_max_health) * TRIAL_POTION_HEAL_RATIO)))
	heal(heal_amount)
	_rimuru_trial_potions -= 1
	_update_cooldown_ui()

func get_coins() -> int:
	return coins

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	global.coins = coins
	_update_slayer_menu_ui()
	_save_persistent_state()

func spend_coins(amount: int) -> bool:
	if amount <= 0:
		return true
	if coins < amount:
		return false
	coins -= amount
	global.coins = coins
	_update_slayer_menu_ui()
	_save_persistent_state()
	return true

func _setup_slayer_menu_ui() -> void:
	if _hud_root == null:
		return
	_slayer_menu_overlay = ColorRect.new()
	_slayer_menu_overlay.visible = false
	_slayer_menu_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_slayer_menu_overlay.anchor_left = 0.0
	_slayer_menu_overlay.anchor_top = 0.0
	_slayer_menu_overlay.anchor_right = 1.0
	_slayer_menu_overlay.anchor_bottom = 1.0
	_slayer_menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_slayer_menu_overlay)

	_slayer_menu_panel = PanelContainer.new()
	_slayer_menu_panel.anchor_left = 0.5
	_slayer_menu_panel.anchor_right = 0.5
	_slayer_menu_panel.anchor_top = 0.5
	_slayer_menu_panel.anchor_bottom = 0.5
	_slayer_menu_panel.offset_left = -210
	_slayer_menu_panel.offset_right = 210
	_slayer_menu_panel.offset_top = -150
	_slayer_menu_panel.offset_bottom = 150
	_slayer_menu_overlay.add_child(_slayer_menu_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.70)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_slayer_menu_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.70),
		Color(0.64, 0.51, 0.35, 0.74)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_slayer_menu_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	_slayer_menu_title = Label.new()
	_slayer_menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slayer_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_title.add_theme_font_size_override("font_size", 18)
	header_row.add_child(_slayer_menu_title)

	var slayer_close_btn := Button.new()
	slayer_close_btn.text = "Close"
	slayer_close_btn.custom_minimum_size = Vector2(78, 0)
	slayer_close_btn.pressed.connect(_close_slayer_menu)
	header_row.add_child(slayer_close_btn)

	_slayer_menu_info = Label.new()
	_slayer_menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slayer_menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_slayer_menu_info.add_theme_font_size_override("font_size", 12)
	root.add_child(_slayer_menu_info)

	var grid := GridContainer.new()
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	root.add_child(grid)

	_slayer_menu_buttons.clear()
	for level_value in range(1, SLAYER_LEVEL_MAX + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 28)
		btn.pressed.connect(_on_slayer_level_button_pressed.bind(level_value))
		grid.add_child(btn)
		_slayer_menu_buttons.append(btn)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" binding   |   Start cost: 30 coins"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = true
	_slayer_menu_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_slayer_menu_ui()

func _close_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = false
	_slayer_menu_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _on_slayer_level_button_pressed(level_value: int) -> void:
	_try_activate_slayer_quest(level_value)
	_update_slayer_menu_ui()

func _try_activate_slayer_quest(level_value: int) -> void:
	if level_value < 1 or level_value > SLAYER_LEVEL_MAX:
		return
	if global.taro_active_quest_level > 0:
		return
	if not global.can_unlock_taro_level(level_value):
		return
	var xp_cost := global.get_taro_slayer_xp_cost(level_value)
	if skill_xp < xp_cost:
		return
	if coins < SLAYER_COIN_START_COST:
		return

	skill_xp -= xp_cost
	if not spend_coins(SLAYER_COIN_START_COST):
		skill_xp += xp_cost
		return
	global.activate_taro_quest(level_value)
	_feedback_label.text = "Slayer quest started: Taro Lv.%d" % level_value
	_save_persistent_state()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func _setup_inventory_defaults() -> void:
	if not inventory_items.is_empty():
		return
	_inventory_consumed_attack_bonus = 0
	inventory_items = [
		{
			"id": "heal_potion",
			"name": "Heal Potion",
			"type": "consumable",
			"description": "Restores 25% of your max HP.",
			"count": 4,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": "power_tonic",
			"name": "Power Tonic",
			"type": "consumable",
			"description": "Adds +5 attack for this run.",
			"count": 1,
			"usable": true,
			"equippable": false,
			"equip_slot": "",
		},
		{
			"id": "bronze_charm",
			"name": "Bronze Charm",
			"type": "trinket",
			"description": "Equip to gain +2 attack.",
			"count": 1,
			"usable": false,
			"equippable": true,
			"equip_slot": "trinket",
			"attack_bonus": 2,
		},
		{
			"id": "guardian_ring",
			"name": "Guardian Ring",
			"type": "ring",
			"description": "Equip to gain +2 defense.",
			"count": 1,
			"usable": false,
			"equippable": true,
			"equip_slot": "ring",
			"defense_bonus": 2,
		},
	]
	equipped_items = {}

func _setup_inventory_ui() -> void:
	if _hud_root == null:
		return
	_inventory_overlay = ColorRect.new()
	_inventory_overlay.visible = false
	_inventory_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_inventory_overlay.anchor_left = 0.0
	_inventory_overlay.anchor_top = 0.0
	_inventory_overlay.anchor_right = 1.0
	_inventory_overlay.anchor_bottom = 1.0
	_inventory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_inventory_overlay)

	_inventory_panel = PanelContainer.new()
	_inventory_panel.anchor_left = 0.5
	_inventory_panel.anchor_right = 0.5
	_inventory_panel.anchor_top = 0.5
	_inventory_panel.anchor_bottom = 0.5
	_inventory_panel.offset_left = -340
	_inventory_panel.offset_right = 340
	_inventory_panel.offset_top = -220
	_inventory_panel.offset_bottom = 220
	_inventory_overlay.add_child(_inventory_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.70)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	_inventory_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.70),
		Color(0.64, 0.51, 0.35, 0.74)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_inventory_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	_inventory_title = Label.new()
	_inventory_title.text = "INVENTORY"
	_inventory_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inventory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_inventory_title.add_theme_font_size_override("font_size", 18)
	header_row.add_child(_inventory_title)

	var inventory_close_btn := Button.new()
	inventory_close_btn.text = "Close"
	inventory_close_btn.custom_minimum_size = Vector2(78, 0)
	inventory_close_btn.pressed.connect(_close_inventory_menu)
	header_row.add_child(inventory_close_btn)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(390, 320)
	split.add_child(left_panel)
	var left_style := StyleBoxFlat.new()
	left_style.bg_color = Color(0.12, 0.18, 0.13, 0.90)
	left_style.border_color = Color(0.48, 0.37, 0.25, 0.62)
	left_style.set_border_width_all(1)
	left_style.set_corner_radius_all(10)
	left_panel.add_theme_stylebox_override("panel", left_style)
	_register_ui_style(
		left_style,
		Color(0.12, 0.18, 0.13, 0.90),
		Color(0.15, 0.22, 0.16, 0.90),
		Color(0.48, 0.37, 0.25, 0.62),
		Color(0.56, 0.44, 0.30, 0.66)
	)

	var left_margin := MarginContainer.new()
	left_margin.add_theme_constant_override("margin_left", 8)
	left_margin.add_theme_constant_override("margin_right", 8)
	left_margin.add_theme_constant_override("margin_top", 8)
	left_margin.add_theme_constant_override("margin_bottom", 8)
	left_panel.add_child(left_margin)

	_inventory_grid = GridContainer.new()
	_inventory_grid.columns = 5
	_inventory_grid.add_theme_constant_override("h_separation", 6)
	_inventory_grid.add_theme_constant_override("v_separation", 6)
	left_margin.add_child(_inventory_grid)

	_inventory_slot_buttons.clear()
	for i in range(20):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(68, 56)
		btn.clip_text = true
		btn.pressed.connect(_on_inventory_slot_pressed.bind(i))
		_inventory_grid.add_child(btn)
		_inventory_slot_buttons.append(btn)

	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(250, 320)
	split.add_child(right_panel)
	var right_style := StyleBoxFlat.new()
	right_style.bg_color = Color(0.12, 0.18, 0.13, 0.90)
	right_style.border_color = Color(0.48, 0.37, 0.25, 0.62)
	right_style.set_border_width_all(1)
	right_style.set_corner_radius_all(10)
	right_panel.add_theme_stylebox_override("panel", right_style)
	_register_ui_style(
		right_style,
		Color(0.12, 0.18, 0.13, 0.90),
		Color(0.15, 0.22, 0.16, 0.90),
		Color(0.48, 0.37, 0.25, 0.62),
		Color(0.56, 0.44, 0.30, 0.66)
	)

	var right_margin := MarginContainer.new()
	right_margin.add_theme_constant_override("margin_left", 10)
	right_margin.add_theme_constant_override("margin_right", 10)
	right_margin.add_theme_constant_override("margin_top", 10)
	right_margin.add_theme_constant_override("margin_bottom", 10)
	right_panel.add_child(right_margin)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 8)
	right_margin.add_child(right_vbox)

	_inventory_detail_name = Label.new()
	_inventory_detail_name.text = "Select an item"
	_inventory_detail_name.add_theme_font_size_override("font_size", 17)
	right_vbox.add_child(_inventory_detail_name)

	_inventory_detail_type = Label.new()
	_inventory_detail_type.text = "Type: -"
	right_vbox.add_child(_inventory_detail_type)

	_inventory_detail_desc = Label.new()
	_inventory_detail_desc.text = "-"
	_inventory_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inventory_detail_desc.custom_minimum_size = Vector2(230, 142)
	right_vbox.add_child(_inventory_detail_desc)

	_inventory_equip_button = Button.new()
	_inventory_equip_button.text = "Equip"
	_inventory_equip_button.custom_minimum_size = Vector2(0, 32)
	_inventory_equip_button.pressed.connect(_on_inventory_equip_pressed)
	right_vbox.add_child(_inventory_equip_button)

	_inventory_use_button = Button.new()
	_inventory_use_button.text = "Use"
	_inventory_use_button.custom_minimum_size = Vector2(0, 32)
	_inventory_use_button.pressed.connect(_on_inventory_use_pressed)
	right_vbox.add_child(_inventory_use_button)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_inventory_menu() -> void:
	if _inventory_overlay == null:
		return
	_inventory_menu_open = true
	_inventory_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_inventory_ui()

func _close_inventory_menu() -> void:
	if _inventory_overlay == null:
		return
	_inventory_menu_open = false
	_inventory_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _setup_settings_menu_ui() -> void:
	if _hud_root == null:
		return
	_settings_overlay = ColorRect.new()
	_settings_overlay.visible = false
	_settings_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_settings_overlay.anchor_left = 0.0
	_settings_overlay.anchor_top = 0.0
	_settings_overlay.anchor_right = 1.0
	_settings_overlay.anchor_bottom = 1.0
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_settings_overlay)

	_settings_panel = PanelContainer.new()
	_settings_panel.anchor_left = 0.5
	_settings_panel.anchor_right = 0.5
	_settings_panel.anchor_top = 0.5
	_settings_panel.anchor_bottom = 0.5
	_settings_panel.offset_left = -260
	_settings_panel.offset_right = 260
	_settings_panel.offset_top = -210
	_settings_panel.offset_bottom = 210
	_settings_overlay.add_child(_settings_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_settings_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_settings_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 8)
	root.add_child(header_row)

	var title := Label.new()
	title.text = "SYSTEM"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_font_size_override("font_size", 22)
	header_row.add_child(title)

	var header_close_btn := Button.new()
	header_close_btn.text = "Close"
	header_close_btn.custom_minimum_size = Vector2(78, 0)
	header_close_btn.pressed.connect(_close_settings_menu)
	header_row.add_child(header_close_btn)

	_settings_volume_label = Label.new()
	_settings_volume_label.text = "Master Volume: 100%"
	_settings_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_volume_label.add_theme_font_size_override("font_size", 14)
	root.add_child(_settings_volume_label)

	_settings_volume_slider = HSlider.new()
	_settings_volume_slider.min_value = 0.0
	_settings_volume_slider.max_value = 100.0
	_settings_volume_slider.step = 1.0
	_settings_volume_slider.value_changed.connect(_on_settings_volume_changed)
	root.add_child(_settings_volume_slider)

	var master_bus_index := AudioServer.get_bus_index("Master")
	var initial_linear := 1.0
	if master_bus_index >= 0:
		initial_linear = db_to_linear(AudioServer.get_bus_volume_db(master_bus_index))
	_settings_volume_slider.value = clampf(initial_linear * 100.0, 0.0, 100.0)
	_on_settings_volume_changed(_settings_volume_slider.value)

	var profile_title := Label.new()
	profile_title.text = "Profile"
	profile_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	profile_title.add_theme_font_size_override("font_size", 17)
	root.add_child(profile_title)

	_system_profile_name_input = LineEdit.new()
	_system_profile_name_input.placeholder_text = "Gamertag"
	_system_profile_name_input.text = global.gamertag
	root.add_child(_system_profile_name_input)

	_system_profile_class_select = OptionButton.new()
	var classes := ["berserk", "healer", "mage", "tank"]
	for class_item in classes:
		_system_profile_class_select.add_item(class_item.capitalize())
	var selected_idx := classes.find(player_class_id)
	_system_profile_class_select.select(selected_idx if selected_idx >= 0 else 0)
	root.add_child(_system_profile_class_select)

	_system_profile_status = Label.new()
	_system_profile_status.modulate = Color(0.95, 0.78, 0.62, 0.95)
	_system_profile_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_system_profile_status)

	var profile_row := HBoxContainer.new()
	profile_row.add_theme_constant_override("separation", 8)
	root.add_child(profile_row)

	var profile_apply_btn := Button.new()
	profile_apply_btn.text = "Apply Profile"
	profile_apply_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_apply_btn.custom_minimum_size = Vector2(0, 30)
	profile_apply_btn.pressed.connect(_on_apply_profile_pressed)
	profile_row.add_child(profile_apply_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 30)
	save_btn.pressed.connect(_on_manual_save_pressed)
	profile_row.add_child(save_btn)

	var new_game_btn := Button.new()
	new_game_btn.text = "New Game"
	new_game_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_game_btn.custom_minimum_size = Vector2(0, 30)
	new_game_btn.pressed.connect(_on_new_game_pressed)
	profile_row.add_child(new_game_btn)

	var rebirth_btn := Button.new()
	rebirth_btn.text = "Rebirth"
	rebirth_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rebirth_btn.custom_minimum_size = Vector2(0, 30)
	rebirth_btn.pressed.connect(_on_rebirth_pressed)
	profile_row.add_child(rebirth_btn)

	var controls_title := Label.new()
	controls_title.text = "Controls"
	controls_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	controls_title.add_theme_font_size_override("font_size", 17)
	root.add_child(controls_title)

	_settings_rebind_hint_label = Label.new()
	_settings_rebind_hint_label.text = "Click an action, then press a key or mouse button."
	_settings_rebind_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_rebind_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_rebind_hint_label.add_theme_font_size_override("font_size", 12)
	_settings_rebind_hint_label.modulate = Color(0.86, 0.92, 1.0, 0.9)
	root.add_child(_settings_rebind_hint_label)

	var controls_scroll := ScrollContainer.new()
	controls_scroll.custom_minimum_size = Vector2(0, 230)
	controls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(controls_scroll)

	_controls_rows_root = VBoxContainer.new()
	_controls_rows_root.add_theme_constant_override("separation", 6)
	controls_scroll.add_child(_controls_rows_root)
	_controls_action_buttons.clear()
	for action in REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_controls_rows_root.add_child(row)

		var action_label := Label.new()
		action_label.text = _get_action_label(action)
		action_label.custom_minimum_size = Vector2(230, 0)
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(action_label)

		var bind_button := Button.new()
		bind_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bind_button.text = _get_action_bindings_text(action)
		bind_button.pressed.connect(_on_rebind_button_pressed.bind(action))
		row.add_child(bind_button)
		_controls_action_buttons[action] = bind_button

	var reset_btn := Button.new()
	reset_btn.text = "Reset Controls to Default"
	reset_btn.custom_minimum_size = Vector2(0, 32)
	reset_btn.pressed.connect(_on_reset_controls_pressed)
	root.add_child(reset_btn)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(0, 32)
	close_btn.pressed.connect(_close_settings_menu)
	root.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _on_settings_volume_changed(value: float) -> void:
	if _settings_volume_label != null:
		_settings_volume_label.text = "Master Volume: %d%%" % int(round(value))
	var master_bus_index := AudioServer.get_bus_index("Master")
	if master_bus_index < 0:
		return
	var linear := clampf(value / 100.0, 0.0, 1.0)
	if linear <= 0.0001:
		AudioServer.set_bus_volume_db(master_bus_index, -80.0)
		return
	AudioServer.set_bus_volume_db(master_bus_index, linear_to_db(linear))

func _validate_gamertag(name_text: String) -> bool:
	var cleaned := name_text.strip_edges()
	if cleaned.length() < 3 or cleaned.length() > 16:
		return false
	var regex := RegEx.new()
	regex.compile("^[A-Za-z0-9_]+$")
	return regex.search(cleaned) != null

func _on_apply_profile_pressed() -> void:
	if _system_profile_name_input == null or _system_profile_class_select == null:
		return
	var new_name := _system_profile_name_input.text.strip_edges()
	if not _validate_gamertag(new_name):
		if _system_profile_status != null:
			_system_profile_status.text = "Invalid Gamertag (3-16, A-Z, 0-9, _)."
		return
	var class_options := ["berserk", "healer", "mage", "tank"]
	var selected_idx := clampi(_system_profile_class_select.selected, 0, class_options.size() - 1)
	var new_class_id: String = String(class_options[selected_idx])
	if _is_in_combat_now():
		if _system_profile_status != null:
			_system_profile_status.text = "Class can only be changed out of combat."
		return
	global.set_profile(new_name, new_class_id)
	player_class_id = new_class_id
	_refresh_skill_derived_stats()
	_save_persistent_state()
	if _system_profile_status != null:
		_system_profile_status.text = "Profile updated."

func _on_manual_save_pressed() -> void:
	_save_persistent_state()
	global.save_to_disk()
	if _system_profile_status != null:
		_system_profile_status.text = "Game saved."

func _on_new_game_pressed() -> void:
	global.stop_public_lobby_advertisement()
	global.reset_all_progress()
	if multiplayer.has_multiplayer_peer():
		multiplayer.set_multiplayer_peer(null)
	_close_settings_menu()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().call_deferred("change_scene_to_file", START_GATE_SCENE_PATH)

func _on_rebirth_pressed() -> void:
	if _is_in_combat_now():
		if _system_profile_status != null:
			_system_profile_status.text = "Rebirth is only available out of combat."
		return
	_perform_rebirth()
	if _system_profile_status != null:
		_system_profile_status.text = "Rebirth complete. You are back at Level 1."

func _perform_rebirth() -> void:
	rebirth_count += 1
	level = 1
	current_xp = 0
	xp_to_next_level = base_xp_to_next_level
	skill_xp = 0
	health_skill_level = 0
	attack_skill_level = 0
	defense_skill_level = 0
	speed_skill_level = 0
	crit_skill_level = 0
	core_skill_unlocked = false
	speed_ult_unlocked = false
	crit_ult_unlocked = false
	_speed_dash_buffs_expiry.clear()
	_crit_dash_buffs_expiry.clear()
	_healer_active_buffs.clear()
	for key in _healer_external_bonuses.keys():
		_healer_external_bonuses[key] = 0.0
	_recalculate_stats(false)
	_refresh_skill_derived_stats()
	current_health = current_max_health
	current_stamina = STAMINA_MAX
	_update_stamina_bar()
	_update_hud_stats()
	_update_cooldown_ui()
	_update_skill_tree_ui()
	_update_slayer_menu_ui()
	_save_persistent_state()
	global.save_to_disk()

func _open_settings_menu() -> void:
	if _settings_overlay == null:
		return
	_settings_menu_open = true
	_settings_overlay.visible = true
	if _system_profile_name_input != null:
		_system_profile_name_input.text = global.gamertag
	if _system_profile_class_select != null:
		var classes := ["berserk", "healer", "mage", "tank"]
		var idx := classes.find(player_class_id)
		_system_profile_class_select.select(idx if idx >= 0 else 0)
	if _system_profile_status != null:
		_system_profile_status.text = ""
	_refresh_controls_bindings_ui()
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_settings_menu() -> void:
	if _settings_overlay == null:
		return
	_cancel_controls_rebind()
	_settings_menu_open = false
	_settings_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _get_action_label(action: StringName) -> String:
	match String(action):
		"move_left":
			return "Move Left"
		"move_right":
			return "Move Right"
		"move_up":
			return "Move Up"
		"move_down":
			return "Move Down"
		"attack":
			return "Attack"
		"sprint":
			return "Sprint"
		"dash":
			return "Dash"
		"class_skill":
			return "Class Skill"
		"trial_potion":
			return "Trial Potion"
		"menu_skill_tree":
			return "Open/Close Skill Tree"
		"menu_slayer":
			return "Open/Close Slayer Menu"
		"menu_inventory":
			return "Open/Close Inventory"
		"menu_system":
			return "Open/Close System Menu"
		"menu_tutorial":
			return "Open/Close Tutorial"
		"menu_close":
			return "Close Current Menu"
		"hud_nav_prev":
			return "HUD Select Previous"
		"hud_nav_next":
			return "HUD Select Next"
		"hud_nav_activate":
			return "HUD Activate Selection"
		"skilltree_toggle_stats":
			return "Skill Tree Toggle Stats"
		_:
			return String(action)

func _input_event_to_text(event: InputEvent) -> String:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		var code := key_event.physical_keycode if key_event.physical_keycode != 0 else key_event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		match mouse_event.button_index:
			MOUSE_BUTTON_LEFT:
				return "Mouse Left"
			MOUSE_BUTTON_RIGHT:
				return "Mouse Right"
			MOUSE_BUTTON_MIDDLE:
				return "Mouse Middle"
			MOUSE_BUTTON_WHEEL_UP:
				return "Mouse Wheel Up"
			MOUSE_BUTTON_WHEEL_DOWN:
				return "Mouse Wheel Down"
			_:
				return "Mouse Button %d" % mouse_event.button_index
	return event.as_text()

func _get_action_bindings_text(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "Unbound"
	var entries: Array[String] = []
	for event in events:
		entries.append(_input_event_to_text(event))
	return ", ".join(entries)

func _refresh_controls_bindings_ui() -> void:
	for action in _controls_action_buttons.keys():
		var btn_variant: Variant = _controls_action_buttons[action]
		if btn_variant is Button:
			var btn := btn_variant as Button
			btn.text = _get_action_bindings_text(StringName(action))
	_update_class_skill_button_text()

func _update_class_skill_button_text() -> void:
	if _class_skill_button == null:
		return
	_class_skill_button.text = "H  (%s)" % _get_action_bindings_text(&"class_skill")

func _on_rebind_button_pressed(action: StringName) -> void:
	_cancel_controls_rebind()
	_controls_waiting_action = action
	var now := Time.get_ticks_msec() / 1000.0
	_controls_capture_started_at = now
	var btn_variant: Variant = _controls_action_buttons.get(action, null)
	if btn_variant is Button:
		_controls_waiting_button = btn_variant as Button
		_controls_waiting_button.text = "Press key or mouse..."
	if _settings_rebind_hint_label != null:
		_settings_rebind_hint_label.text = "Binding \"%s\"... (ESC to cancel)" % _get_action_label(action)

func _cancel_controls_rebind() -> void:
	if _controls_waiting_button != null and is_instance_valid(_controls_waiting_button):
		_controls_waiting_button.text = _get_action_bindings_text(_controls_waiting_action)
	_controls_waiting_button = null
	_controls_waiting_action = &""
	_controls_capture_started_at = -1.0
	if _settings_rebind_hint_label != null:
		_settings_rebind_hint_label.text = "Click an action, then press a key or mouse button."

func _handle_controls_rebind_capture(event: InputEvent) -> bool:
	if _controls_waiting_action == &"":
		return false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		if not key_event.pressed or key_event.echo:
			return false
		if key_event.keycode == KEY_ESCAPE:
			_cancel_controls_rebind()
			return true
		_bind_action_to_single_event(_controls_waiting_action, key_event)
		return true
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if not mouse_event.pressed:
			return false
		var now := Time.get_ticks_msec() / 1000.0
		if (now - _controls_capture_started_at) < 0.16 and mouse_event.button_index == MOUSE_BUTTON_LEFT:
			return false
		_bind_action_to_single_event(_controls_waiting_action, mouse_event)
		return true
	return false

func _bind_action_to_single_event(action: StringName, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	var cloned := event.duplicate() as InputEvent
	if cloned is InputEventKey:
		var cloned_key := cloned as InputEventKey
		if cloned_key.physical_keycode == 0:
			cloned_key.physical_keycode = cloned_key.keycode
		cloned_key.keycode = KEY_NONE
	InputMap.action_add_event(action, cloned)
	_refresh_controls_bindings_ui()
	_cancel_controls_rebind()
	_save_persistent_state()

func _on_reset_controls_pressed() -> void:
	for action in REBINDABLE_ACTIONS:
		InputMap.action_erase_events(action)
		var defaults := _get_default_action_events(action)
		for event in defaults:
			InputMap.action_add_event(action, event)
	_refresh_controls_bindings_ui()
	_cancel_controls_rebind()
	_save_persistent_state()

func _setup_tutorial_menu_ui() -> void:
	if _hud_root == null:
		return
	_tutorial_overlay = ColorRect.new()
	_tutorial_overlay.visible = false
	_tutorial_overlay.color = Color(0.01, 0.03, 0.09, 0.92)
	_tutorial_overlay.anchor_left = 0.0
	_tutorial_overlay.anchor_top = 0.0
	_tutorial_overlay.anchor_right = 1.0
	_tutorial_overlay.anchor_bottom = 1.0
	_tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_tutorial_overlay)

	_tutorial_panel = PanelContainer.new()
	_tutorial_panel.anchor_left = 0.5
	_tutorial_panel.anchor_right = 0.5
	_tutorial_panel.anchor_top = 0.5
	_tutorial_panel.anchor_bottom = 0.5
	_tutorial_panel.offset_left = -320
	_tutorial_panel.offset_right = 320
	_tutorial_panel.offset_top = -220
	_tutorial_panel.offset_bottom = 220
	_tutorial_overlay.add_child(_tutorial_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.97)
	panel_style.border_color = Color(0.56, 0.43, 0.29, 0.74)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_tutorial_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.97),
		Color(0.13, 0.19, 0.14, 0.97),
		Color(0.56, 0.43, 0.29, 0.74),
		Color(0.64, 0.51, 0.35, 0.78)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_tutorial_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var title := Label.new()
	title.text = "TUTORIAL: CONTROLS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	root.add_child(title)

	var text := RichTextLabel.new()
	text.fit_content = false
	text.scroll_active = true
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.bbcode_enabled = true
	text.text = "[b]Movement & Combat[/b]\nUse your current Move bindings to walk.\nUse your current Sprint binding to sprint (uses stamina).\nUse your current Attack binding to attack.\nUse your current Dash binding to dash.\nUse your current Class Skill binding to trigger your class ability.\nUse your current Trial Potion binding in Rimuru Trial.\n\n[b]Menus[/b]\nSkill Tree, Slayer, Inventory, System and Tutorial can all be rebound.\nUse your current \"Close Menu\" binding to close open menus.\n\n[b]Skill Tree Extra[/b]\nToggle Stats can be rebound in System > Controls.\nMouse wheel = zoom\nHold left mouse and drag = pan\n\n[b]HUD Navigation[/b]\nSelect Previous / Select Next / Activate Selection are all rebindable.\n\n[b]Tip[/b]\nOpen [System -> Controls] anytime to change keys like in Minecraft."
	root.add_child(text)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(0, 32)
	close_btn.pressed.connect(_close_tutorial_menu)
	root.add_child(close_btn)

	var hint := Label.new()
	hint.text = "Close with your \"Close Menu\" or \"Open/Close Tutorial\" binding."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.84, 0.78, 0.66, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_tutorial_menu() -> void:
	if _tutorial_overlay == null:
		return
	_tutorial_menu_open = true
	_tutorial_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _close_tutorial_menu() -> void:
	if _tutorial_overlay == null:
		return
	_tutorial_menu_open = false
	_tutorial_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false

func _on_inventory_slot_pressed(index: int) -> void:
	_inventory_selected_index = index
	_update_inventory_ui()

func _on_inventory_equip_pressed() -> void:
	if _inventory_selected_index < 0 or _inventory_selected_index >= inventory_items.size():
		return
	_equip_inventory_item(_inventory_selected_index)
	_update_inventory_ui()

func _on_inventory_use_pressed() -> void:
	if _inventory_selected_index < 0 or _inventory_selected_index >= inventory_items.size():
		return
	_use_inventory_item(_inventory_selected_index)
	_update_inventory_ui()

func _equip_inventory_item(index: int) -> void:
	var item := inventory_items[index]
	if not bool(item.get("equippable", false)):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var slot := String(item.get("equip_slot", ""))
	if slot.is_empty():
		return
	equipped_items[slot] = String(item.get("id", ""))
	_apply_inventory_equip_bonuses()
	_refresh_skill_derived_stats()
	_update_hud_stats()
	_save_persistent_state()

func _use_inventory_item(index: int) -> void:
	var item := inventory_items[index]
	if not bool(item.get("usable", false)):
		return
	var count := int(item.get("count", 0))
	if count <= 0:
		return
	var item_id := String(item.get("id", ""))
	if item_id == "heal_potion":
		var heal_amount := maxi(1, int(round(float(current_max_health) * 0.25)))
		heal(heal_amount)
	elif item_id == "power_tonic":
		_inventory_consumed_attack_bonus += 5
		_refresh_skill_derived_stats()
	else:
		return
	item["count"] = count - 1
	inventory_items[index] = item
	_update_hud_stats()
	_save_persistent_state()

func _apply_inventory_equip_bonuses() -> void:
	_inventory_attack_bonus = 0
	_inventory_defense_bonus = 0
	for slot in equipped_items.keys():
		var equipped_id := String(equipped_items[slot])
		for item in inventory_items:
			if String(item.get("id", "")) != equipped_id:
				continue
			_inventory_attack_bonus += int(item.get("attack_bonus", 0))
			_inventory_defense_bonus += int(item.get("defense_bonus", 0))
			break

func _update_inventory_ui() -> void:
	if _inventory_grid == null:
		return
	for i in range(_inventory_slot_buttons.size()):
		var btn := _inventory_slot_buttons[i]
		if i >= inventory_items.size():
			btn.text = "Empty"
			btn.disabled = true
			continue
		var item := inventory_items[i]
		var item_name := String(item.get("name", "Item"))
		var count := int(item.get("count", 0))
		btn.disabled = false
		btn.text = "%s\nx%d" % [item_name, count]
		var selected := i == _inventory_selected_index
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.32, 0.68, 0.42, 0.92) if selected else Color(0.13, 0.20, 0.14, 0.92)
		style.border_color = Color(0.84, 0.74, 0.56, 0.95) if selected else Color(0.52, 0.41, 0.28, 0.72)
		style.set_border_width_all(1)
		style.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("normal", style)

	if _inventory_selected_index < 0 or _inventory_selected_index >= inventory_items.size():
		_inventory_detail_name.text = "Select an item"
		_inventory_detail_type.text = "Type: -"
		_inventory_detail_desc.text = "-"
		_inventory_equip_button.disabled = true
		_inventory_use_button.disabled = true
		return

	var selected_item := inventory_items[_inventory_selected_index]
	_inventory_detail_name.text = String(selected_item.get("name", "Item"))
	_inventory_detail_type.text = "Type: %s" % String(selected_item.get("type", "unknown"))
	_inventory_detail_desc.text = String(selected_item.get("description", ""))
	var selected_count := int(selected_item.get("count", 0))
	_inventory_equip_button.disabled = (not bool(selected_item.get("equippable", false))) or selected_count <= 0
	_inventory_use_button.disabled = (not bool(selected_item.get("usable", false))) or selected_count <= 0

func _is_in_attacker_green_sector(attacker: Node) -> bool:
	if attacker == null or not is_instance_valid(attacker):
		return false
	if not (attacker is Node2D):
		return false
	if not attacker.has_method("_is_position_in_safe_sector"):
		return false
	var in_sector: Variant = attacker.call("_is_position_in_safe_sector", global_position)
	return bool(in_sector)

func _is_slayer_boss_source(source: Node) -> bool:
	if source == null or not is_instance_valid(source):
		return false
	if source.has_method("set_taro_level"):
		return true
	if source.has_method("get_team") and source.get_team() == &"boss":
		return true
	var source_script: Script = source.get_script()
	if source_script != null:
		var script_path := String(source_script.resource_path)
		if script_path.ends_with("/taro.gd") or script_path.ends_with("/rimuru.gd"):
			return true
	return false

func take_damage(damage_info: Dictionary) -> int:
	if not alive or not can_take_damage:
		return 0

	var source: Node = damage_info.get("source", null)
	var source_team: StringName = damage_info.get("team_tag", &"neutral")
	if source_team == team_tag and source_team != &"neutral":
		return 0

	var base_damage: int = int(damage_info.get("base_damage", 1))
	var is_crit: bool = bool(damage_info.get("is_crit", false))
	var crit_bonus: float = float(damage_info.get("crit_bonus", 1.5))
	var knockback_strength: float = float(damage_info.get("knockback", 0.0))
	var redirected_damage := bool(damage_info.get("tank_redirected", false))
	var redirect_defense_scale := float(damage_info.get("redirect_defense_scale", 1.0))

	if not redirected_damage and source_team != &"player":
		var guardian := _find_active_tank_guardian()
		if guardian != null:
			var redirect_amount := maxi(1, int(round(float(base_damage) * 0.5)))
			base_damage = maxi(1, base_damage - redirect_amount)
			var redirect_payload := damage_info.duplicate(true)
			redirect_payload["base_damage"] = redirect_amount
			redirect_payload["tank_redirected"] = true
			redirect_payload["redirect_defense_scale"] = 0.99
			guardian.take_damage(redirect_payload)

	var mitigated: int = 0
	if _is_slayer_boss_source(source):
		var scaled_damage := maxi(1, base_damage)
		if is_crit:
			scaled_damage = maxi(1, int(round(float(scaled_damage) * crit_bonus)))
		var normal_part := int(round(float(scaled_damage) * 0.40))
		normal_part = clampi(normal_part, 0, scaled_damage)
		var true_part := scaled_damage - normal_part
		var mitigated_normal := 0
		if normal_part > 0:
			mitigated_normal = maxi(1, normal_part - current_defense)
		mitigated = maxi(1, true_part + mitigated_normal)
	else:
		var defense_value := int(round(float(current_defense) * redirect_defense_scale))
		mitigated = maxi(1, base_damage - defense_value)
		if is_crit:
			mitigated = maxi(1, int(round(float(mitigated) * crit_bonus)))

	if source_team != &"player" and _is_in_attacker_green_sector(source):
		var reduction_multiplier: float = 1.0 - clampf(green_sector_damage_reduction, 0.0, 0.9)
		mitigated = maxi(1, int(round(float(mitigated) * reduction_multiplier)))

	current_health = maxi(0, current_health - mitigated)
	can_take_damage = false
	_invuln_timer.wait_time = invulnerability_duration
	_invuln_timer.start()

	_apply_knockback(source, knockback_strength)
	_flash_sprite()
	_spawn_damage_text(mitigated, is_crit)

	emit_signal("damage_taken", source, mitigated, is_crit)
	emit_signal("health_changed", current_health, current_max_health)
	_update_healthbar(true)

	if source is Combatant:
		var combat_source: Combatant = source as Combatant
		if combat_source != null:
			combat_source._emit_damage_dealt(self, mitigated, is_crit)
	elif source != null and source.has_signal("damage_dealt"):
		source.emit_signal("damage_dealt", self, mitigated, is_crit)

	if current_health <= 0:
		_die(source)

	return mitigated

func _queue_initial_tutorial_messages() -> void:
	if not global.tutorial_intro_shown:
		global.tutorial_intro_shown = true
		global.queue_tutorial_text("Kill a slime")
	_check_level4_tutorial_unlock()

func _check_level4_tutorial_unlock() -> void:
	if global.tutorial_level4_shown:
		return
	if not global.tutorial_slime_killed:
		return
	if level < 4:
		return
	global.tutorial_level4_shown = true
	global.queue_tutorial_text("Go to the point where both paths end.")

func _setup_tutorial_prompt_ui() -> void:
	_tutorial_prompt_layer = CanvasLayer.new()
	_tutorial_prompt_layer.layer = 300
	add_child(_tutorial_prompt_layer)

	var shade := ColorRect.new()
	shade.anchor_left = 0.0
	shade.anchor_right = 1.0
	shade.anchor_top = 0.0
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.color = Color(0.02, 0.04, 0.08, 0.70)
	_tutorial_prompt_layer.add_child(shade)

	_tutorial_prompt_panel = PanelContainer.new()
	_tutorial_prompt_panel.anchor_left = 0.5
	_tutorial_prompt_panel.anchor_right = 0.5
	_tutorial_prompt_panel.anchor_top = 1.0
	_tutorial_prompt_panel.anchor_bottom = 1.0
	_tutorial_prompt_panel.offset_left = -210
	_tutorial_prompt_panel.offset_right = 210
	_tutorial_prompt_panel.offset_top = -118
	_tutorial_prompt_panel.offset_bottom = -28
	_tutorial_prompt_layer.add_child(_tutorial_prompt_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.93, 0.96, 0.90, 0.96)
	panel_style.border_color = Color(0.56, 0.44, 0.28, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	_tutorial_prompt_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.93, 0.96, 0.90, 0.96),
		Color(0.96, 0.98, 0.93, 0.96),
		Color(0.56, 0.44, 0.28, 1.0),
		Color(0.64, 0.52, 0.34, 1.0)
	)

	var prompt_margin := MarginContainer.new()
	prompt_margin.add_theme_constant_override("margin_left", 14)
	prompt_margin.add_theme_constant_override("margin_right", 14)
	prompt_margin.add_theme_constant_override("margin_top", 10)
	prompt_margin.add_theme_constant_override("margin_bottom", 10)
	_tutorial_prompt_panel.add_child(prompt_margin)

	_tutorial_prompt_label = Label.new()
	_tutorial_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tutorial_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tutorial_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tutorial_prompt_label.add_theme_font_size_override("font_size", 14)
	_tutorial_prompt_label.add_theme_color_override("font_color", Color(0.18, 0.28, 0.18, 1.0))
	prompt_margin.add_child(_tutorial_prompt_label)

	_tutorial_prompt_layer.visible = false

	_tutorial_prompt_delay_timer = Timer.new()
	_tutorial_prompt_delay_timer.one_shot = true
	_tutorial_prompt_delay_timer.wait_time = PROMPT_DISMISS_DELAY
	_tutorial_prompt_delay_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tutorial_prompt_delay_timer)
	_tutorial_prompt_delay_timer.timeout.connect(_on_tutorial_prompt_delay_timeout)
	_on_viewport_resized()

func _consume_queued_tutorial_prompt() -> void:
	if _tutorial_prompt_active or _death_cutscene_active:
		return
	if _respawn_prompt_delay_until > 0.0:
		var now := Time.get_ticks_msec() / 1000.0
		if now < _respawn_prompt_delay_until:
			return
		_respawn_prompt_delay_until = -1.0
	var text := global.pop_tutorial_text()
	if text.is_empty():
		return
	_show_tutorial_prompt(text)

func _show_tutorial_prompt(text: String, on_close: Callable = Callable()) -> void:
	if _tutorial_prompt_layer == null or _tutorial_prompt_label == null:
		return
	if _skill_tree_open:
		_close_skill_tree()
	if _slayer_menu_open:
		_close_slayer_menu()
	_tutorial_prompt_base_text = text.replace("your dead", "you're dead")
	_tutorial_prompt_callback = on_close
	_tutorial_prompt_can_close = false
	_tutorial_prompt_label.text = _tutorial_prompt_base_text
	_tutorial_prompt_layer.visible = true
	_tutorial_prompt_active = true
	if _tutorial_prompt_delay_timer != null:
		_tutorial_prompt_delay_timer.start()
	get_tree().paused = true

func _on_tutorial_prompt_delay_timeout() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_can_close = true
	if _tutorial_prompt_label != null:
		_tutorial_prompt_label.text = _tutorial_prompt_base_text + "\n\nPress any key..."

func _dismiss_tutorial_prompt() -> void:
	if not _tutorial_prompt_active:
		return
	_tutorial_prompt_active = false
	_tutorial_prompt_can_close = false
	_tutorial_prompt_base_text = ""
	if _tutorial_prompt_delay_timer != null:
		_tutorial_prompt_delay_timer.stop()
	if _tutorial_prompt_layer != null:
		_tutorial_prompt_layer.visible = false
	var on_close := _tutorial_prompt_callback
	_tutorial_prompt_callback = Callable()
	if on_close.is_valid():
		on_close.call_deferred()
		return
	get_tree().paused = false
	call_deferred("_consume_queued_tutorial_prompt")

func _restore_persistent_state() -> void:
	var state: Dictionary = global.load_player_state()
	if state.is_empty():
		coins = global.coins
		_setup_inventory_defaults()
		_apply_inventory_equip_bonuses()
		current_health = current_max_health
		current_stamina = STAMINA_MAX
		return

	_apply_saved_action_bindings(state.get("action_bindings", {}))
	player_class_id = String(state.get("class_id", global.class_id))
	global.class_id = player_class_id
	_tank_aura_active = bool(state.get("tank_aura_active", false))

	level = int(state.get("level", level))
	current_xp = int(state.get("current_xp", 0))
	xp_to_next_level = int(state.get("xp_to_next_level", base_xp_to_next_level))
	skill_xp = int(state.get("skill_xp", 0))
	rebirth_count = int(state.get("rebirth_count", 0))
	health_skill_level = int(state.get("health_skill_level", 0))
	attack_skill_level = int(state.get("attack_skill_level", 0))
	defense_skill_level = int(state.get("defense_skill_level", 0))
	speed_skill_level = int(state.get("speed_skill_level", 0))
	crit_skill_level = int(state.get("crit_skill_level", 0))
	coins = int(state.get("coins", 0))
	var saved_inventory: Variant = state.get("inventory_items", [])
	inventory_items.clear()
	if saved_inventory is Array:
		for entry in (saved_inventory as Array):
			if entry is Dictionary:
				inventory_items.append((entry as Dictionary).duplicate(true))
	if inventory_items.is_empty():
		_setup_inventory_defaults()
	var saved_equipped: Variant = state.get("equipped_items", {})
	equipped_items.clear()
	if saved_equipped is Dictionary:
		for key in (saved_equipped as Dictionary).keys():
			equipped_items[String(key)] = String((saved_equipped as Dictionary)[key])
	_apply_inventory_equip_bonuses()
	core_skill_unlocked = bool(state.get(
		"core_skill_unlocked",
		health_skill_level > 0 or attack_skill_level > 0 or defense_skill_level > 0 or speed_skill_level > 0 or crit_skill_level > 0
	))
	speed_ult_unlocked = bool(state.get("speed_ult_unlocked", speed_skill_level >= SKILL_MAX_LEVEL))
	crit_ult_unlocked = bool(state.get("crit_ult_unlocked", crit_skill_level >= SKILL_MAX_LEVEL))
	global.coins = coins
	global.taro_highest_defeated_level = int(state.get("taro_highest_defeated_level", global.taro_highest_defeated_level))
	global.taro_active_quest_level = int(state.get("taro_active_quest_level", global.taro_active_quest_level))
	_recalculate_stats(false)
	_refresh_skill_derived_stats()
	if global.in_rimuru_trial:
		# Trial ignores normal level progression, but keeps skill-tree investments.
		level = 1
		current_xp = 0
		xp_to_next_level = base_xp_to_next_level
		_recalculate_stats(false)
		_refresh_skill_derived_stats()
	current_health = clampi(int(state.get("current_health", current_max_health)), 1, current_max_health)
	current_stamina = clampf(float(state.get("current_stamina", STAMINA_MAX)), 0.0, STAMINA_MAX)

func _save_persistent_state() -> void:
	var state_to_save := {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next_level": xp_to_next_level,
		"current_health": current_health,
		"current_stamina": current_stamina,
		"class_id": player_class_id,
		"tank_aura_active": _tank_aura_active,
		"gamertag": global.gamertag,
			"skill_xp": skill_xp,
			"rebirth_count": rebirth_count,
		"health_skill_level": health_skill_level,
		"attack_skill_level": attack_skill_level,
		"defense_skill_level": defense_skill_level,
		"speed_skill_level": speed_skill_level,
		"crit_skill_level": crit_skill_level,
		"coins": coins,
		"core_skill_unlocked": core_skill_unlocked,
		"speed_ult_unlocked": speed_ult_unlocked,
		"crit_ult_unlocked": crit_ult_unlocked,
		"taro_highest_defeated_level": global.taro_highest_defeated_level,
		"taro_active_quest_level": global.taro_active_quest_level,
		"inventory_items": inventory_items,
		"equipped_items": equipped_items,
		"action_bindings": _serialize_action_bindings(),
	}
	if global.in_rimuru_trial:
		# Trial should not overwrite normal level/xp/hp progress, only keep skill tree persisted.
		var persisted: Dictionary = global.load_player_state()
		if not persisted.is_empty():
			state_to_save["level"] = int(persisted.get("level", level))
			state_to_save["current_xp"] = int(persisted.get("current_xp", current_xp))
			state_to_save["xp_to_next_level"] = int(persisted.get("xp_to_next_level", xp_to_next_level))
			state_to_save["current_health"] = int(persisted.get("current_health", current_health))
	global.save_player_state(state_to_save)

func _serialize_input_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"physical_keycode": int(key_event.physical_keycode),
			"keycode": int(key_event.keycode),
		}
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {
			"type": "mouse_button",
			"button_index": int(mouse_event.button_index),
		}
	return {}

func _deserialize_input_event(data: Dictionary) -> InputEvent:
	var event_type := String(data.get("type", ""))
	if event_type == "key":
		var key_event := InputEventKey.new()
		key_event.physical_keycode = int(data.get("physical_keycode", 0)) as Key
		key_event.keycode = int(data.get("keycode", 0)) as Key
		return key_event
	if event_type == "mouse_button":
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = int(data.get("button_index", 0)) as MouseButton
		return mouse_event
	return null

func _serialize_action_bindings() -> Dictionary:
	var serialized := {}
	for action in REBINDABLE_ACTIONS:
		var entries: Array[Dictionary] = []
		for event in InputMap.action_get_events(action):
			var encoded := _serialize_input_event(event)
			if not encoded.is_empty():
				entries.append(encoded)
		serialized[String(action)] = entries
	return serialized

func _apply_saved_action_bindings(saved_bindings: Variant) -> void:
	if not (saved_bindings is Dictionary):
		return
	var bindings := saved_bindings as Dictionary
	for action in REBINDABLE_ACTIONS:
		if not bindings.has(String(action)):
			continue
		InputMap.action_erase_events(action)
		var events_data: Variant = bindings[String(action)]
		if events_data is Array:
			for entry in (events_data as Array):
				if not (entry is Dictionary):
					continue
				var decoded := _deserialize_input_event(entry as Dictionary)
				if decoded != null:
					InputMap.action_add_event(action, decoded)
		if InputMap.action_get_events(action).is_empty():
			var defaults := _get_default_action_events(action)
			for event in defaults:
				InputMap.action_add_event(action, event)

func add_xp(amount: int) -> void:
	if global.in_rimuru_trial:
		return
	if amount <= 0:
		return
	super.add_xp(amount)
	skill_xp += amount
	_level_label.text = "LEVEL %d   |   SKILL XP %d" % [level, skill_xp]
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func ensure_min_level(target_level: int) -> void:
	if target_level <= level:
		return
	var safety := 0
	while level < target_level and safety < 50:
		safety += 1
		var needed := maxi(1, xp_to_next_level - current_xp)
		add_xp(needed)
	_save_persistent_state()

func make_damage_payload(target: Node = null, bonus_damage: int = 0, knockback_strength: float = 0.0, forced_crit: bool = false) -> Dictionary:
	var crit_roll := _rng.randf() < clampf(_get_effective_crit_chance(), 0.0, 1.0)
	var is_crit := forced_crit or crit_roll
	var scaled_damage := maxi(1, current_attack + bonus_damage)
	if _is_class("berserk"):
		scaled_damage = maxi(1, int(round(float(scaled_damage) * _get_berserk_damage_multiplier())))
	var payload := {
		"source": self,
		"base_damage": scaled_damage,
		"crit_bonus": crit_bonus_multiplier,
		"is_crit": is_crit,
		"knockback": knockback_strength,
		"team_tag": team_tag,
	}
	if target != null:
		payload["target"] = target
	return payload

func _get_speed_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_crit_upgrade_cost() -> int:
	return _get_next_upgrade_cost()

func _get_total_purchased_nodes() -> int:
	var total := health_skill_level + attack_skill_level + defense_skill_level + speed_skill_level + crit_skill_level
	if core_skill_unlocked:
		total += 1
	return total

func _get_next_upgrade_cost() -> int:
	return CORE_UNLOCK_COST + (_get_total_purchased_nodes() * 10)

func _get_skill_level(skill_id: String) -> int:
	match skill_id:
		"HEALTH":
			return health_skill_level
		"ATTACK":
			return attack_skill_level
		"DEFENSE":
			return defense_skill_level
		"SPEED":
			return speed_skill_level
		"CRIT":
			return crit_skill_level
		_:
			return 0

func _set_skill_level(skill_id: String, value: int) -> void:
	var level_value := clampi(value, 0, SKILL_MAX_LEVEL)
	match skill_id:
		"HEALTH":
			health_skill_level = level_value
		"ATTACK":
			attack_skill_level = level_value
		"DEFENSE":
			defense_skill_level = level_value
		"SPEED":
			speed_skill_level = level_value
		"CRIT":
			crit_skill_level = level_value

func _refresh_skill_derived_stats() -> void:
	var previous_max := maxi(1, current_max_health)
	var previous_health := current_health
	var level_offset := maxi(0, level - 1)
	var base_health := maxi(1, base_max_health + (health_growth * level_offset))
	var base_attack_value := maxi(1, base_attack + (attack_growth * level_offset))
	var base_defense_value := maxi(0, base_defense)
	var base_speed_value := base_speed
	var base_crit_value := clampf(base_crit_chance, 0.0, 1.0)
	var core_flat_bonus := 5 if core_skill_unlocked else 0
	var core_crit_bonus := 0.05 if core_skill_unlocked else 0.0

	var health_bonus := 1.0 + (float(health_skill_level) * 0.01)
	var attack_bonus := 1.0 + (float(attack_skill_level) * 0.01)
	var defense_bonus := 1.0 + (float(defense_skill_level) * 0.01)
	health_bonus += float(_healer_external_bonuses.get("HEALTH", 0.0))
	attack_bonus += float(_healer_external_bonuses.get("ATTACK", 0.0))
	defense_bonus += float(_healer_external_bonuses.get("DEFENSE", 0.0))

	current_max_health = maxi(1, int(round(float(base_health) * health_bonus)) + core_flat_bonus)
	current_attack = maxi(1, int(round(float(base_attack_value) * attack_bonus)) + core_flat_bonus + _inventory_attack_bonus)
	current_defense = maxi(0, int(round(float(base_defense_value) * defense_bonus)) + core_flat_bonus + _inventory_defense_bonus)
	current_speed = (base_speed_value + float(core_flat_bonus)) * (1.0 + float(_healer_external_bonuses.get("SPEED", 0.0)))
	current_crit_chance = clampf(base_crit_value + core_crit_bonus + float(_healer_external_bonuses.get("CRIT", 0.0)), 0.0, 1.0)

	var hp_ratio := clampf(float(previous_health) / float(previous_max), 0.0, 1.0)
	current_health = clampi(int(round(float(current_max_health) * hp_ratio)), 1, current_max_health)
	emit_signal("health_changed", current_health, current_max_health)

func _get_speed_dash_bonus() -> float:
	return min(2.0, float(_speed_dash_buffs_expiry.size()) * 0.5)

func _get_crit_dash_bonus() -> float:
	return min(0.8, float(_crit_dash_buffs_expiry.size()) * 0.25)

func _get_effective_speed() -> float:
	var skill_bonus := float(speed_skill_level) * 0.01
	return minf(PLAYER_MAX_SPEED, current_speed * (1.0 + skill_bonus + _get_speed_dash_bonus()))

func _get_effective_crit_chance() -> float:
	var skill_bonus := float(crit_skill_level) * 0.01
	return clampf(current_crit_chance + skill_bonus + _get_crit_dash_bonus(), 0.0, 1.0)

func _apply_dash_ult_buffs() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if speed_ult_unlocked and _speed_dash_buffs_expiry.size() < 4:
		_speed_dash_buffs_expiry.append(now + 20.0)
	if crit_ult_unlocked and _crit_dash_buffs_expiry.size() < 4:
		_crit_dash_buffs_expiry.append(now + 20.0)
	_update_hud_stats()

func _update_ult_buffs() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var speed_before := _speed_dash_buffs_expiry.size()
	var crit_before := _crit_dash_buffs_expiry.size()
	_speed_dash_buffs_expiry = _speed_dash_buffs_expiry.filter(func(expire_at: float): return expire_at > now)
	_crit_dash_buffs_expiry = _crit_dash_buffs_expiry.filter(func(expire_at: float): return expire_at > now)
	if speed_before != _speed_dash_buffs_expiry.size() or crit_before != _crit_dash_buffs_expiry.size():
		_update_hud_stats()

func _setup_skill_tree_ui() -> void:
	_skill_tree_overlay = ColorRect.new()
	_skill_tree_overlay.visible = false
	_skill_tree_overlay.color = Color(0.01, 0.03, 0.08, 0.99)
	_skill_tree_overlay.anchor_left = 0.0
	_skill_tree_overlay.anchor_top = 0.0
	_skill_tree_overlay.anchor_right = 1.0
	_skill_tree_overlay.anchor_bottom = 1.0
	_skill_tree_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_root.add_child(_skill_tree_overlay)

	var backdrop := ColorRect.new()
	backdrop.color = Color(0.08, 0.12, 0.09, 0.54)
	backdrop.anchor_left = 0.0
	backdrop.anchor_top = 0.0
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	_skill_tree_overlay.add_child(backdrop)

	_skill_tree_margins = MarginContainer.new()
	_skill_tree_margins.anchor_left = 0.0
	_skill_tree_margins.anchor_top = 0.0
	_skill_tree_margins.anchor_right = 1.0
	_skill_tree_margins.anchor_bottom = 1.0
	_skill_tree_margins.add_theme_constant_override("margin_left", 24)
	_skill_tree_margins.add_theme_constant_override("margin_top", 18)
	_skill_tree_margins.add_theme_constant_override("margin_right", 24)
	_skill_tree_margins.add_theme_constant_override("margin_bottom", 18)
	_skill_tree_overlay.add_child(_skill_tree_margins)

	_skill_tree_panel = PanelContainer.new()
	_skill_tree_margins.add_child(_skill_tree_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.10, 0.15, 0.11, 0.90)
	panel_style.border_color = Color(0.48, 0.38, 0.26, 0.68)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	_skill_tree_panel.add_theme_stylebox_override("panel", panel_style)
	_register_ui_style(
		panel_style,
		Color(0.10, 0.15, 0.11, 0.90),
		Color(0.13, 0.19, 0.14, 0.90),
		Color(0.48, 0.38, 0.26, 0.68),
		Color(0.56, 0.45, 0.31, 0.72)
	)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 8)
	_skill_tree_panel.add_child(root)

	var header_box := HBoxContainer.new()
	header_box.custom_minimum_size = Vector2(0, 36)
	header_box.add_theme_constant_override("separation", 12)
	root.add_child(header_box)

	var title := Label.new()
	title.text = "SKILL TREE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.modulate = Color(0.92, 0.95, 1.0, 0.95)
	header_box.add_child(title)

	var skilltree_close_btn := Button.new()
	skilltree_close_btn.text = "Close"
	skilltree_close_btn.custom_minimum_size = Vector2(82, 0)
	skilltree_close_btn.pressed.connect(_close_skill_tree)
	header_box.add_child(skilltree_close_btn)

	_skill_tree_scroll = ScrollContainer.new()
	_skill_tree_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_skill_tree_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_skill_tree_scroll)

	_skill_tree_graph = Control.new()
	_skill_tree_graph.custom_minimum_size = Vector2(4200, 4200)
	_skill_tree_graph.scale = Vector2.ONE * _skill_tree_zoom
	_skill_tree_graph.mouse_filter = Control.MOUSE_FILTER_PASS
	_skill_tree_graph.gui_input.connect(_on_skill_tree_graph_gui_input)
	_skill_tree_scroll.add_child(_skill_tree_graph)

	var graph_bg := ColorRect.new()
	graph_bg.position = Vector2.ZERO
	graph_bg.size = _skill_tree_graph.custom_minimum_size
	graph_bg.color = Color(0.01, 0.04, 0.11, 0.55)
	_skill_tree_graph.add_child(graph_bg)

	_core_center = Vector2(2100, 2100)
	var node_step := 98.0
	var skill_styles := {
		"HEALTH": {"dir": Vector2(-0.82, -0.58), "color": Color(0.24, 0.93, 0.48, 1.0)},
		"ATTACK": {"dir": Vector2(0.82, -0.58), "color": Color(0.98, 0.54, 0.20, 1.0)},
		"DEFENSE": {"dir": Vector2(-0.88, 0.46), "color": Color(0.38, 0.72, 1.0, 1.0)},
		"SPEED": {"dir": Vector2(0.0, -1.0), "color": Color(1.0, 0.90, 0.22, 1.0)},
		"CRIT": {"dir": Vector2(0.90, 0.42), "color": Color(0.95, 0.25, 0.30, 1.0)}
	}

	_center_node_button = _make_skill_node_button(Color(0.95, 0.90, 0.22, 1.0), "CORE")
	_center_node_button.position = _node_top_left(_core_center, 64.0)
	_center_node_button.pressed.connect(_on_core_upgrade_pressed)
	_skill_tree_graph.add_child(_center_node_button)

	_skill_nodes_by_id.clear()
	_skill_lines_by_id.clear()

	for skill_id in SKILL_IDS:
		_skill_nodes_by_id[skill_id] = []
		_skill_lines_by_id[skill_id] = []
		var style: Dictionary = skill_styles[skill_id]
		var direction: Vector2 = (style["dir"] as Vector2).normalized()
		var color: Color = style["color"] as Color

		for i in range(SKILL_MAX_LEVEL):
			var distance := node_step * float(i + 1)
			var skill_center := _core_center + (direction * distance)

			var line := _make_connector_line(_core_center, skill_center, Color(color.r, color.g, color.b, 0.82))
			line.visible = false
			_skill_tree_graph.add_child(line)
			(_skill_lines_by_id[skill_id] as Array).append(line)

			var skill_node := _make_path_node_button(skill_id, color)
			skill_node.position = _node_top_left(skill_center, 52.0)
			skill_node.pressed.connect(_on_skill_upgrade_pressed.bind(skill_id))
			skill_node.visible = false
			_skill_tree_graph.add_child(skill_node)
			(_skill_nodes_by_id[skill_id] as Array).append(skill_node)

	_skill_tree_stats_panel = PanelContainer.new()
	_skill_tree_stats_panel.visible = false
	_skill_tree_stats_panel.anchor_left = 0.5
	_skill_tree_stats_panel.anchor_right = 0.5
	_skill_tree_stats_panel.anchor_top = 1.0
	_skill_tree_stats_panel.anchor_bottom = 1.0
	_skill_tree_stats_panel.offset_left = -290
	_skill_tree_stats_panel.offset_right = 290
	_skill_tree_stats_panel.offset_top = -158
	_skill_tree_stats_panel.offset_bottom = -24
	_skill_tree_stats_panel.custom_minimum_size = Vector2(560, 120)
	_skill_tree_overlay.add_child(_skill_tree_stats_panel)

	var stats_style := StyleBoxFlat.new()
	stats_style.bg_color = Color(0.12, 0.18, 0.13, 0.76)
	stats_style.border_color = Color(0.50, 0.39, 0.26, 0.72)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(8)
	_skill_tree_stats_panel.add_theme_stylebox_override("panel", stats_style)
	_register_ui_style(
		stats_style,
		Color(0.12, 0.18, 0.13, 0.76),
		Color(0.15, 0.22, 0.16, 0.76),
		Color(0.50, 0.39, 0.26, 0.72),
		Color(0.58, 0.46, 0.32, 0.76)
	)

	_skill_tree_stats_label = Label.new()
	_skill_tree_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_tree_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skill_tree_stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_skill_tree_stats_label.add_theme_font_size_override("font_size", 20)
	_skill_tree_stats_panel.add_child(_skill_tree_stats_label)

func _on_core_upgrade_pressed() -> void:
	if core_skill_unlocked:
		return
	var cost := _get_next_upgrade_cost()
	if skill_xp < cost:
		return
	skill_xp -= cost
	core_skill_unlocked = true
	_update_skill_tree_ui()

func _open_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null or _skill_tree_scroll == null:
		return
	_skill_tree_open = true
	_skill_tree_show_stats = false
	_skill_tree_overlay.visible = true
	_hud_panel.visible = false
	_set_edge_nav_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_skill_tree_ui()
	_set_skill_tree_zoom(1.0)
	_center_skill_tree_view()
	call_deferred("_reset_skill_tree_spawn_to_core")

func _reset_skill_tree_spawn_to_core() -> void:
	if not _skill_tree_open or _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	_center_skill_tree_view()

func _close_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null:
		return
	_skill_tree_open = false
	_skill_tree_show_stats = false
	_skill_tree_overlay.visible = false
	_hud_panel.visible = true
	_set_edge_nav_visible(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	get_tree().paused = false
	_dragging_tree = false

func _on_skill_upgrade_pressed(skill_id: String) -> void:
	if not core_skill_unlocked:
		return
	var level_value := _get_skill_level(skill_id)
	if level_value >= SKILL_MAX_LEVEL:
		return
	var cost := _get_next_upgrade_cost()
	if skill_xp < cost:
		return
	skill_xp -= cost
	_set_skill_level(skill_id, level_value + 1)
	if skill_id == "SPEED" and speed_skill_level >= SKILL_MAX_LEVEL:
		speed_ult_unlocked = true
	if skill_id == "CRIT" and crit_skill_level >= SKILL_MAX_LEVEL:
		crit_ult_unlocked = true
	_refresh_skill_derived_stats()
	_update_skill_tree_ui()
	_update_hud_stats()

func _update_skill_tree_ui() -> void:
	if _center_node_button == null:
		return
	if _level_label != null:
		_level_label.text = "LEVEL %d   |   SKILL XP %d" % [level, skill_xp]
	if core_skill_unlocked:
		_center_node_button.text = "CORE"
		_center_node_button.disabled = true
	else:
		_center_node_button.text = "CORE"
		_center_node_button.disabled = skill_xp < _get_next_upgrade_cost()

	for skill_id in SKILL_IDS:
		var nodes_variant: Variant = _skill_nodes_by_id.get(skill_id, [])
		var lines_variant: Variant = _skill_lines_by_id.get(skill_id, [])
		var nodes: Array = nodes_variant as Array
		var lines: Array = lines_variant as Array
		var level_value := _get_skill_level(skill_id)
		for i in range(nodes.size()):
			var is_purchased := core_skill_unlocked and i < level_value
			var is_next := core_skill_unlocked and i == level_value and level_value < SKILL_MAX_LEVEL
			var is_first_locked := not core_skill_unlocked and i == 0
			var node: Button = nodes[i] as Button
			var line: ColorRect = lines[i] as ColorRect
			if line != null:
				line.visible = is_purchased
			if node == null:
				continue
			node.visible = is_purchased or is_next or is_first_locked
			node.disabled = not is_next or skill_xp < _get_next_upgrade_cost()
			node.modulate = Color(1.0, 1.0, 1.0, 1.0) if (is_purchased or is_next) else Color(1.0, 1.0, 1.0, 0.55)

	if _skill_tree_stats_panel != null:
		_skill_tree_stats_panel.visible = _skill_tree_show_stats
	if _skill_tree_stats_label != null:
		var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
		var dash_ready := can_dash and not is_dashing
		_skill_tree_stats_label.text = "ATK %d   DEF %d   SPD %.0f   CRIT %.0f%%\nSkill XP %d   HP %d/%d\nAttack %s   Dash %s\nLv: HP %d  ATK %d  DEF %d  SPD %d  CRIT %d" % [
			current_attack,
			current_defense,
			_get_effective_speed(),
			_get_effective_crit_chance() * 100.0,
			skill_xp,
			current_health,
			current_max_health,
			"Ready" if attack_ready else "Cooldown",
			"Ready" if dash_ready else "Cooldown",
			health_skill_level,
			attack_skill_level,
			defense_skill_level,
			speed_skill_level,
			crit_skill_level
		]

func _update_slayer_menu_ui() -> void:
	if _slayer_menu_title == null or _slayer_menu_info == null:
		return
	_slayer_menu_title.text = "SLAYER MENU"
	var active_text := "None"
	if global.taro_active_quest_level > 0:
		active_text = "Taro Lv.%d" % global.taro_active_quest_level
	_slayer_menu_info.text = "Coins: %d   |   Skill XP: %d\nHighest defeated Taro: Lv.%d\nActive quest: %s" % [
		coins,
		skill_xp,
		global.taro_highest_defeated_level,
		active_text
	]
	for i in range(_slayer_menu_buttons.size()):
		var level_value := i + 1
		var btn := _slayer_menu_buttons[i]
		if btn == null:
			continue
		var unlocked := global.can_unlock_taro_level(level_value)
		var xp_cost := global.get_taro_slayer_xp_cost(level_value)
		var can_afford := skill_xp >= xp_cost and coins >= SLAYER_COIN_START_COST
		var quest_busy := global.taro_active_quest_level > 0
		btn.text = "Summon Taro Lv.%d  (XP %d + 30 coins)" % [level_value, xp_cost]
		if not unlocked:
			btn.text = "Lv.%d Locked - Defeat Lv.%d first" % [level_value, level_value - 1]
		elif quest_busy:
			btn.text = "Quest active: Taro Lv.%d" % global.taro_active_quest_level
		btn.disabled = (not unlocked) or quest_busy or (not can_afford)

func _center_skill_tree_view() -> void:
	if _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	var view_size := _skill_tree_scroll.size
	var scaled_core := _core_center * _skill_tree_zoom
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(scaled_core.x - (view_size.x * 0.5)))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(scaled_core.y - (view_size.y * 0.5)))

func _set_skill_tree_zoom(new_zoom: float) -> void:
	if _skill_tree_scroll == null or _skill_tree_graph == null:
		return
	var old_zoom := _skill_tree_zoom
	_skill_tree_zoom = clampf(new_zoom, SKILL_TREE_ZOOM_MIN, SKILL_TREE_ZOOM_MAX)
	if is_equal_approx(old_zoom, _skill_tree_zoom):
		return

	var view_size := _skill_tree_scroll.size
	var old_center := Vector2(
		float(_skill_tree_scroll.scroll_horizontal),
		float(_skill_tree_scroll.scroll_vertical)
	) + (view_size * 0.5)
	var scale_ratio := _skill_tree_zoom / old_zoom

	_skill_tree_graph.scale = Vector2.ONE * _skill_tree_zoom

	var new_center := old_center * scale_ratio
	_skill_tree_scroll.scroll_horizontal = maxi(0, int(new_center.x - (view_size.x * 0.5)))
	_skill_tree_scroll.scroll_vertical = maxi(0, int(new_center.y - (view_size.y * 0.5)))

func _on_skill_tree_graph_gui_input(event: InputEvent) -> void:
	if not _skill_tree_open or _skill_tree_scroll == null:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging_tree = mb.pressed
			_drag_last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_skill_tree_zoom(_skill_tree_zoom + SKILL_TREE_ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_skill_tree_zoom(_skill_tree_zoom - SKILL_TREE_ZOOM_STEP)
	if event is InputEventMouseMotion and _dragging_tree:
		var mm := event as InputEventMouseMotion
		_skill_tree_scroll.scroll_horizontal -= int(mm.relative.x)
		_skill_tree_scroll.scroll_vertical -= int(mm.relative.y)

func _make_connector_line(from_pos: Vector2, to_pos: Vector2, color: Color) -> ColorRect:
	var line := ColorRect.new()
	var delta := to_pos - from_pos
	line.color = color
	line.position = from_pos
	line.size = Vector2(delta.length(), 4)
	line.rotation = delta.angle()
	return line

func _node_top_left(center_pos: Vector2, half_size: float) -> Vector2:
	return center_pos - Vector2(half_size, half_size)

func _make_path_node_button(caption: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(104, 104)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.03, 0.06, 0.12, 0.95)
	normal.border_color = color
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(52)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.12, 0.15, 0.24, 1.0)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.02, 0.05, 0.11, 0.9)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn

func _make_skill_node_button(border_color: Color, caption: String) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.custom_minimum_size = Vector2(128, 128)
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.03, 0.06, 0.12, 0.97)
	normal.border_color = border_color
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(64)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.10, 0.15, 0.24, 1.0)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.02, 0.05, 0.11, 0.92)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn
