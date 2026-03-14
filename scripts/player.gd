extends "res://scripts/combatant.gd"

const DASH_DURATION := 0.18
const DASH_COOLDOWN := 1.2
const ATTACK_BONUS_DAMAGE := 0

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
var _hp_bar: ProgressBar
var _xp_bar: ProgressBar
var _level_label: Label
var _stats_label: Label
var _cooldowns_label: Label
var _feedback_label: Label
var _space_was_down: bool = false
var _shift_was_down: bool = false

func _ready() -> void:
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
	_restore_persistent_state()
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
		var regen_call := Callable(self, "_on_regen_timeout")
		if not _regen_timer.timeout.is_connected(regen_call):
			_regen_timer.timeout.connect(regen_call)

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
	_update_hud_stats()
	_update_cooldown_ui()

func _exit_tree() -> void:
	_save_persistent_state()

func _physics_process(_delta: float) -> void:
	if not alive:
		return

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

	velocity = direction.normalized() * current_speed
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
	dash_velocity = direction.normalized() * (current_speed * 2.35)
	_dash_duration_timer.start()
	_dash_cooldown_timer.start()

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
		var owner := area.get_parent()
		_try_apply_hit_to_target(owner)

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
	if alive and current_health > 0 and current_health < current_max_health:
		heal(12)

func _on_died(_killer: Node) -> void:
	if has_node("AnimatedSprite2D") and $AnimatedSprite2D.sprite_frames.has_animation("death"):
		$AnimatedSprite2D.play("death")
	_save_persistent_state()
	queue_free()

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

	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.custom_minimum_size = Vector2(280, 170)
	_hud_root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(vbox)

	_level_label = Label.new()
	vbox.add_child(_level_label)

	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = true
	_hp_bar.custom_minimum_size = Vector2(260, 18)
	vbox.add_child(_hp_bar)

	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = true
	_xp_bar.custom_minimum_size = Vector2(260, 16)
	vbox.add_child(_xp_bar)

	_stats_label = Label.new()
	vbox.add_child(_stats_label)

	_cooldowns_label = Label.new()
	vbox.add_child(_cooldowns_label)

	_feedback_label = Label.new()
	_feedback_label.text = "Combat: Ready"
	vbox.add_child(_feedback_label)

	_on_health_changed(current_health, current_max_health)
	_on_xp_changed(current_xp, xp_to_next_level, level)

func _on_health_changed(current_value: int, max_value: int) -> void:
	if _hp_bar == null:
		return
	_hp_bar.max_value = max_value
	_hp_bar.value = current_value
	_hp_bar.tooltip_text = "HP"

func _on_xp_changed(current_value: int, required_value: int, level_value: int) -> void:
	if _xp_bar == null or _level_label == null:
		return
	_xp_bar.max_value = required_value
	_xp_bar.value = current_value
	_level_label.text = "Level %d  |  XP %d/%d" % [level_value, current_value, required_value]
	_update_hud_stats()

func _on_leveled_up(level_value: int) -> void:
	_feedback_label.text = "Level Up! Now Level %d" % level_value

func _on_damage_taken(_attacker: Node, amount: int, is_crit: bool) -> void:
	_feedback_label.text = "Took %d%s" % [amount, " (CRIT)" if is_crit else ""]

func _on_damage_dealt(_target: Node, amount: int, is_crit: bool) -> void:
	_feedback_label.text = "Hit %d%s" % [amount, " (CRIT)" if is_crit else ""]

func _update_hud_stats() -> void:
	if _stats_label == null:
		return
	_stats_label.text = "ATK %d  DEF %d  SPD %.0f  CRIT %.0f%%" % [
		current_attack,
		current_defense,
		current_speed,
		current_crit_chance * 100.0
	]

func _update_cooldown_ui() -> void:
	if _cooldowns_label == null:
		return
	var attack_ready := _attack_cooldown != null and _attack_cooldown.is_stopped() and not attack_in_progress
	var dash_ready := can_dash and not is_dashing
	_cooldowns_label.text = "Attack: %s | Dash: %s" % [
		"Ready" if attack_ready else "Cooldown",
		"Ready" if dash_ready else "Cooldown"
	]

func _restore_persistent_state() -> void:
	var state: Dictionary = global.load_player_state()
	if state.is_empty():
		current_health = current_max_health
		return

	level = int(state.get("level", level))
	current_xp = int(state.get("current_xp", 0))
	xp_to_next_level = int(state.get("xp_to_next_level", base_xp_to_next_level))
	_recalculate_stats(false)
	current_health = clampi(int(state.get("current_health", current_max_health)), 1, current_max_health)

func _save_persistent_state() -> void:
	global.save_player_state({
		"level": level,
		"current_xp": current_xp,
		"xp_to_next_level": xp_to_next_level,
		"current_health": current_health,
	})
