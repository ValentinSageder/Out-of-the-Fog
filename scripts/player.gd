extends "res://scripts/combatant.gd"

const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.2
const ATTACK_BONUS_DAMAGE := 0
const REGEN_INTERVAL := 1.25
const REGEN_AMOUNT := 3
const REGEN_COMBAT_LOCKOUT := 4.0
const DEATH_CUTSCENE_SCRIPT := preload("res://scripts/death_cutscene.gd")
const TRIAL_POTION_COUNT := 8
const TRIAL_POTION_HEAL_RATIO := 0.35
const PROMPT_DISMISS_DELAY := 2.0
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
var _hp_label: Label
var _xp_bar: ProgressBar
var _level_label: Label
var _stats_label: Label
var _cooldowns_label: Label
var _feedback_label: Label
var _space_was_down: bool = false
var _shift_was_down: bool = false
var coins: int = 0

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
var _last_combat_timestamp: float = -1000.0
var _rimuru_trial_potions: int = 0

const SKILL_TREE_ZOOM_MIN := 0.45
const SKILL_TREE_ZOOM_MAX := 1.8
const SKILL_TREE_ZOOM_STEP := 0.08
const SLAYER_LEVEL_MAX := 5
const SLAYER_COIN_START_COST := 30

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	defense_growth = 2
	speed_growth = 2.5
	crit_growth = 0.01
	base_xp_to_next_level = 50
	xp_curve_multiplier = 1.28
	super._ready()
	# Defensive reset for scene transitions/reloads.
	visible = true
	if has_node("CollisionShape2D"):
		$CollisionShape2D.disabled = false
	_restore_persistent_state()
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
	_setup_tutorial_prompt_ui()
	_queue_initial_tutorial_messages()
	_update_hud_stats()
	_update_cooldown_ui()
	call_deferred("_consume_queued_tutorial_prompt")

func _exit_tree() -> void:
	_save_persistent_state()

func _physics_process(_delta: float) -> void:
	_check_level4_tutorial_unlock()
	if not _tutorial_prompt_active and not _death_cutscene_active:
		_consume_queued_tutorial_prompt()
	if not alive:
		return
	if _skill_tree_open or _slayer_menu_open:
		velocity = Vector2.ZERO
		return

	_update_ult_buffs()

	_handle_dash_input()
	if is_dashing:
		velocity = dash_velocity
	else:
		_handle_player_movement()

	move_and_slide()

	if attack_window_open:
		_apply_attack_hits()

	_handle_attack_input()
	if attack_window_open:
		# Allow hit registration in the exact frame attack starts.
		_apply_attack_hits()
	_update_cooldown_ui()

func _handle_player_movement() -> void:
	if attack_in_progress:
		velocity = Vector2.ZERO
		return

	var direction := _get_movement_input()
	if direction == Vector2.ZERO:
		velocity = Vector2.ZERO
		_play_anim(0)
		return

	if abs(direction.x) > abs(direction.y):
		current_dir = "right" if direction.x > 0 else "left"
	else:
		current_dir = "down" if direction.y > 0 else "up"

	velocity = direction.normalized() * _get_effective_speed()
	_play_anim(1)

func _handle_dash_input() -> void:
	if not can_dash or is_dashing or attack_in_progress:
		_shift_was_down = Input.is_key_pressed(KEY_SHIFT)
		return
	var shift_down := Input.is_key_pressed(KEY_SHIFT)
	var dash_pressed := shift_down and not _shift_was_down
	_shift_was_down = shift_down
	if not dash_pressed:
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
	dash_velocity = direction.normalized() * (_get_effective_speed() * 2.35)
	_dash_duration_timer.start()
	_dash_cooldown_timer.start()
	_apply_dash_ult_buffs()

func _handle_attack_input() -> void:
	if attack_in_progress or is_dashing:
		_space_was_down = Input.is_key_pressed(KEY_SPACE)
		return
	var space_down := Input.is_key_pressed(KEY_SPACE)
	var attack_pressed := space_down and not _space_was_down
	_space_was_down = space_down
	if not attack_pressed:
		return
	if not _attack_cooldown.is_stopped():
		return

	attack_in_progress = true
	attack_window_open = true
	_attacked_in_swing.clear()
	_play_attack_anim()
	_attack_window_timer.start()
	_attack_cooldown.start()

func _get_movement_input() -> Vector2:
	var x := 0.0
	var y := 0.0
	if Input.is_key_pressed(KEY_A):
		x -= 1.0
	if Input.is_key_pressed(KEY_D):
		x += 1.0
	if Input.is_key_pressed(KEY_W):
		y -= 1.0
	if Input.is_key_pressed(KEY_S):
		y += 1.0

	var input_vec := Vector2(x, y)
	if input_vec == Vector2.ZERO:
		input_vec = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	return input_vec.normalized()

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

	if event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_H:
			_try_use_trial_potion()
			get_viewport().set_input_as_handled()
			return
		if key_event.keycode == KEY_E:
			if _slayer_menu_open:
				_close_slayer_menu()
				get_viewport().set_input_as_handled()
				return
			if _skill_tree_open:
				_close_skill_tree()
			else:
				_open_skill_tree()
			get_viewport().set_input_as_handled()
			return
		if key_event.keycode == KEY_U:
			if _skill_tree_open:
				_close_skill_tree()
			if _slayer_menu_open:
				_close_slayer_menu()
			else:
				_open_slayer_menu()
			get_viewport().set_input_as_handled()
			return
		if _skill_tree_open and key_event.keycode == KEY_T:
			_skill_tree_show_stats = not _skill_tree_show_stats
			_update_skill_tree_ui()
			get_viewport().set_input_as_handled()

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
	_last_combat_timestamp = -1000.0
	_save_persistent_state()
	_show_tutorial_prompt("oh you died, but if you're dead how can you read this?", Callable(self, "_reload_scene_after_death_prompt"))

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
	hud_style.bg_color = Color(0.03, 0.06, 0.13, 0.82)
	hud_style.border_color = Color(0.58, 0.78, 0.98, 0.65)
	hud_style.set_corner_radius_all(14)
	hud_style.set_border_width_all(2)
	hud_style.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	hud_style.shadow_size = 6
	_hud_panel.add_theme_stylebox_override("panel", hud_style)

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
	hp_bg.bg_color = Color(0.10, 0.14, 0.20, 0.88)
	hp_bg.set_corner_radius_all(8)
	hp_bg.set_border_width_all(1)
	hp_bg.border_color = Color(0.37, 0.45, 0.58, 0.55)
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.25, 0.83, 0.40, 0.96)
	hp_fill.set_corner_radius_all(8)
	_hp_bar.add_theme_stylebox_override("fill", hp_fill)
	vbox.add_child(_hp_bar)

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
		_xp_bar.custom_minimum_size = Vector2(142, 8)
	else:
		_hud_panel.custom_minimum_size = Vector2(158, 56)
		_stats_label.visible = false
		_cooldowns_label.visible = false
		_feedback_label.visible = false
		_level_label.add_theme_font_size_override("font_size", 12)
		_hp_bar.custom_minimum_size = Vector2(142, 8)
		_xp_bar.custom_minimum_size = Vector2(142, 8)

	var viewport := get_viewport()
	if viewport != null:
		var resize_call := Callable(self, "_on_viewport_resized")
		if not viewport.size_changed.is_connected(resize_call):
			viewport.size_changed.connect(resize_call)
	_on_viewport_resized()

	_setup_skill_tree_ui()
	_setup_slayer_menu_ui()

	_on_health_changed(current_health, current_max_health)
	_on_xp_changed(current_xp, xp_to_next_level, level)
	_update_skill_tree_ui()
	_update_slayer_menu_ui()

func _on_viewport_resized() -> void:
	if _hud_panel == null:
		return
	if global.in_rimuru_trial:
		var vp_size := get_viewport().get_visible_rect().size
		_hud_panel.position = Vector2(16, vp_size.y - _hud_panel.custom_minimum_size.y - 16)
	else:
		_hud_panel.position = Vector2(12, 12)

func _on_health_changed(current_value: int, max_value: int) -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = max_value
	_hp_bar.value = current_value
	_hp_bar.tooltip_text = "HP"
	if _hp_label != null:
		_hp_label.text = "HP %d / %d" % [current_value, max_value]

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
	var text := "Attack: %s | Dash: %s" % [
		"Ready" if attack_ready else "Cooldown",
		"Ready" if dash_ready else "Cooldown"
	]
	if global.in_rimuru_trial:
		text += " | Potions (H): %d" % _rimuru_trial_potions
	_cooldowns_label.text = text

func _try_use_trial_potion() -> void:
	if not global.in_rimuru_trial:
		return
	if _death_cutscene_active or not alive or _skill_tree_open:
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
	panel_style.bg_color = Color(0.03, 0.07, 0.14, 0.96)
	panel_style.border_color = Color(0.72, 0.83, 1.0, 0.65)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	_slayer_menu_panel.add_theme_stylebox_override("panel", panel_style)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_slayer_menu_panel.add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	_slayer_menu_title = Label.new()
	_slayer_menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slayer_menu_title.add_theme_font_size_override("font_size", 18)
	root.add_child(_slayer_menu_title)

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
	hint.text = "U: Close   |   Start cost: 30 coins"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.modulate = Color(0.82, 0.88, 0.98, 0.8)
	hint.add_theme_font_size_override("font_size", 11)
	root.add_child(hint)

func _open_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = true
	_slayer_menu_overlay.visible = true
	_hud_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_update_slayer_menu_ui()

func _close_slayer_menu() -> void:
	if _slayer_menu_overlay == null:
		return
	_slayer_menu_open = false
	_slayer_menu_overlay.visible = false
	_hud_panel.visible = true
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
		mitigated = maxi(1, base_damage - current_defense)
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
	global.queue_tutorial_text("go to the point where both path's end")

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
	panel_style.bg_color = Color(0.90, 0.94, 1.0, 0.96)
	panel_style.border_color = Color(0.58, 0.76, 0.92, 1.0)
	panel_style.set_border_width_all(3)
	panel_style.set_corner_radius_all(14)
	_tutorial_prompt_panel.add_theme_stylebox_override("panel", panel_style)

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
	_tutorial_prompt_label.add_theme_color_override("font_color", Color(0.13, 0.24, 0.58, 1.0))
	prompt_margin.add_child(_tutorial_prompt_label)

	_tutorial_prompt_layer.visible = false

	_tutorial_prompt_delay_timer = Timer.new()
	_tutorial_prompt_delay_timer.one_shot = true
	_tutorial_prompt_delay_timer.wait_time = PROMPT_DISMISS_DELAY
	_tutorial_prompt_delay_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tutorial_prompt_delay_timer)
	_tutorial_prompt_delay_timer.timeout.connect(_on_tutorial_prompt_delay_timeout)

func _consume_queued_tutorial_prompt() -> void:
	if _tutorial_prompt_active or _death_cutscene_active:
		return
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
		current_health = current_max_health
		return

	level = int(state.get("level", level))
	current_xp = int(state.get("current_xp", 0))
	xp_to_next_level = int(state.get("xp_to_next_level", base_xp_to_next_level))
	skill_xp = int(state.get("skill_xp", 0))
	health_skill_level = int(state.get("health_skill_level", 0))
	attack_skill_level = int(state.get("attack_skill_level", 0))
	defense_skill_level = int(state.get("defense_skill_level", 0))
	speed_skill_level = int(state.get("speed_skill_level", 0))
	crit_skill_level = int(state.get("crit_skill_level", 0))
	coins = int(state.get("coins", 0))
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

func _save_persistent_state() -> void:
	var state_to_save := {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next_level": xp_to_next_level,
		"current_health": current_health,
		"skill_xp": skill_xp,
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
	var payload := {
		"source": self,
		"base_damage": maxi(1, current_attack + bonus_damage),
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
	var base_defense_value := maxi(0, base_defense + (defense_growth * level_offset))

	var health_bonus := 1.0 + (float(health_skill_level) * 0.01)
	var attack_bonus := 1.0 + (float(attack_skill_level) * 0.01)
	var defense_bonus := 1.0 + (float(defense_skill_level) * 0.01)

	current_max_health = maxi(1, int(round(float(base_health) * health_bonus)))
	current_attack = maxi(1, int(round(float(base_attack_value) * attack_bonus)))
	current_defense = maxi(0, int(round(float(base_defense_value) * defense_bonus)))

	var hp_ratio := clampf(float(previous_health) / float(previous_max), 0.0, 1.0)
	current_health = clampi(int(round(float(current_max_health) * hp_ratio)), 1, current_max_health)
	emit_signal("health_changed", current_health, current_max_health)

func _get_speed_dash_bonus() -> float:
	return min(2.0, float(_speed_dash_buffs_expiry.size()) * 0.5)

func _get_crit_dash_bonus() -> float:
	return min(0.8, float(_crit_dash_buffs_expiry.size()) * 0.25)

func _get_effective_speed() -> float:
	var skill_bonus := float(speed_skill_level) * 0.01
	return current_speed * (1.0 + skill_bonus + _get_speed_dash_bonus())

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
	backdrop.color = Color(0.02, 0.06, 0.16, 0.52)
	backdrop.anchor_left = 0.0
	backdrop.anchor_top = 0.0
	backdrop.anchor_right = 1.0
	backdrop.anchor_bottom = 1.0
	_skill_tree_overlay.add_child(backdrop)

	var margins := MarginContainer.new()
	margins.anchor_left = 0.0
	margins.anchor_top = 0.0
	margins.anchor_right = 1.0
	margins.anchor_bottom = 1.0
	margins.add_theme_constant_override("margin_left", 24)
	margins.add_theme_constant_override("margin_top", 18)
	margins.add_theme_constant_override("margin_right", 24)
	margins.add_theme_constant_override("margin_bottom", 18)
	_skill_tree_overlay.add_child(margins)

	_skill_tree_panel = PanelContainer.new()
	margins.add_child(_skill_tree_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.01, 0.05, 0.14, 0.86)
	panel_style.border_color = Color(0.24, 0.30, 0.42, 0.65)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(10)
	_skill_tree_panel.add_theme_stylebox_override("panel", panel_style)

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
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color(0.92, 0.95, 1.0, 0.95)
	header_box.add_child(title)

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
	stats_style.bg_color = Color(0.02, 0.07, 0.16, 0.72)
	stats_style.border_color = Color(0.35, 0.42, 0.58, 0.70)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(8)
	_skill_tree_stats_panel.add_theme_stylebox_override("panel", stats_style)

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
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_center_skill_tree_view()
	_update_skill_tree_ui()

func _close_skill_tree() -> void:
	if _skill_tree_panel == null or _skill_tree_overlay == null:
		return
	_skill_tree_open = false
	_skill_tree_show_stats = false
	_skill_tree_overlay.visible = false
	_hud_panel.visible = true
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
