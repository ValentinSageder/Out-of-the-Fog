extends Control

## Shared item bar for desktop and mobile. Touch-only movement and action
## buttons are drawn on phones and tablets.

const MOVEMENT_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_up", &"move_down",
]
const RETRO_CONTROL_SPRITES := {
	"stick_base": preload("res://art/ui/generated/mobile_controls/sprites/stick_base.png"),
	"stick_knob": preload("res://art/ui/generated/mobile_controls/sprites/stick_knob.png"),
	"attack": preload("res://art/ui/generated/mobile_controls/sprites/attack.png"),
	"skill": preload("res://art/ui/generated/mobile_controls/sprites/skill.png"),
	"dash": preload("res://art/ui/generated/mobile_controls/sprites/dash.png"),
	"heal": preload("res://art/ui/generated/mobile_controls/sprites/heal.png"),
	"bracelet": preload("res://art/ui/generated/mobile_controls/sprites/bracelet.png"),
	"menu": preload("res://art/ui/generated/mobile_controls/sprites/menu.png"),
}
const INVENTORY_QUICKBAR: Texture2D = preload("res://art/ui/inventory_quickbar.png")
const IN_USE_ITEM_OVERLAY: Texture2D = preload("res://art/ui/in_use_item_overlay.png")
const BUTTON_ACTIONS: Dictionary = {
	"attack": &"mobile_attack",
	"dash": &"mobile_dash",
	"skill": &"mobile_skill",
	# These actions are intentionally mobile-only. Their behavior is invoked
	# directly below so a tap cannot be lost between input frames or trigger the
	# same ability twice through the regular desktop bindings.
	"heal": &"mobile_heal",
	"bracelet": &"mobile_bracelet",
	"menu": &"mobile_menu",
}
const BUTTON_LABELS: Dictionary = {
	"attack": "ATTACK", "dash": "DASH", "skill": "SKILL",
	"heal": "HEAL", "bracelet": "FOG", "menu": "MENU",
}
const DEAD_ZONE := 0.16
const SPIN_SWIPE_MIN_DISTANCE := 76.0
const SPIN_SWIPE_MAX_DURATION := 0.70
const SPRINT_DOUBLE_TAP_WINDOW := 0.32
const SPRINT_DOUBLE_TAP_DIRECTION_DOT := 0.60

var target_player: Node
var _move_touch_id := -1
var _move_vector := Vector2.ZERO
var _stick_touch_start := Vector2.ZERO
var _stick_touch_started_at := -1.0
var _spin_swipe_triggered := false
var _last_stick_tap_at := -10.0
var _last_stick_tap_direction := Vector2.ZERO
var _double_tap_sprint_active := false
var _button_touches: Dictionary = {}
var _button_pressed: Dictionary = {}
var _button_centers: Dictionary = {}
var _button_radii: Dictionary = {}
var _stick_center := Vector2.ZERO
var _stick_radius := 88.0
var _knob_radius := 36.0
var _last_viewport_size := Vector2.ZERO
var _bar_origin := Vector2.ZERO
var _bar_cell_size := 44.0
var _picker_slot := -1
var _picker_choices: Array = []
var _picker_rects: Array[Rect2] = []
var _picker_panel := Rect2()


func _ready() -> void:
	name = "MobileControls"
	_ensure_required_actions()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	set_process_input(true)
	set_process(true)
	if _should_show_touch_controls():
		_remove_emulated_mouse_attack_binding()
	_update_layout()


func _ensure_required_actions() -> void:
	for action in MOVEMENT_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	for action_variant in BUTTON_ACTIONS.values():
		var action := action_variant as StringName
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	if not InputMap.has_action(&"sprint"):
		InputMap.add_action(&"sprint")


func setup(player: Node) -> void:
	target_player = player


func _should_show_touch_controls() -> bool:
	var force_show := bool(ProjectSettings.get_setting("mobile_controls/force_show", false))
	return force_show or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func _remove_emulated_mouse_attack_binding() -> void:
	# iOS can emulate a left click for every finger tap. Without this guard,
	# touching the joystick would also fire the mouse-bound attack action.
	if not InputMap.has_action(&"attack"):
		return
	for event in InputMap.action_get_events(&"attack"):
		if event is InputEventMouseButton:
			InputMap.action_erase_event(&"attack", event)


func _process(_delta: float) -> void:
	var viewport_size := get_viewport_rect().size
	if not viewport_size.is_equal_approx(_last_viewport_size):
		_update_layout()
	# Menus use regular Godot controls. Hide the touch layer completely while a
	# menu is open so it cannot sit over or intercept an Equip button.
	var show_controls := _world_input_allowed()
	if visible != show_controls:
		visible = show_controls
		set_process_input(show_controls)
	if not show_controls:
		_picker_slot = -1
		_picker_choices.clear()
		_picker_rects.clear()
		_release_gameplay_inputs()


func _exit_tree() -> void:
	_release_all_inputs()


func _world_input_allowed() -> bool:
	if target_player == null or not is_instance_valid(target_player):
		return false
	if target_player.has_method("_can_accept_world_input"):
		# Fog Bracelet pauses the surrounding world while the player is still
		# allowed to attack, dash and leave the fog. Menu state is already part of
		# the player's input check, so do not use the tree pause flag here.
		return bool(target_player.call("_can_accept_world_input"))
	# Fallback targets do not expose menu state, so keep their controls hidden
	# while the scene tree is paused.
	if get_tree().paused:
		return false
	return true


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if not _should_show_touch_controls():
		if _handle_desktop_hotbar_input(event):
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		_handle_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_drag(event as InputEventScreenDrag)


func _handle_desktop_hotbar_input(event: InputEvent) -> bool:
	if not _world_input_allowed() or target_player == null:
		return false
	if event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed or key.echo or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
			return false
		if [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN].has(key.keycode):
			if key.shift_pressed:
				return false
			var direction := -1 if key.keycode == KEY_LEFT or key.keycode == KEY_UP else 1
			_cycle_hotbar_slot(direction)
			queue_redraw()
			return true
		var slot := -1
		match key.keycode:
			KEY_1, KEY_KP_1: slot = 0
			KEY_2, KEY_KP_2: slot = 1
			KEY_3, KEY_KP_3: slot = 2
			KEY_4, KEY_KP_4: slot = 3
			KEY_5, KEY_KP_5: slot = 4
			KEY_6, KEY_KP_6: slot = 5
			KEY_7, KEY_KP_7: slot = 6
			KEY_8, KEY_KP_8: slot = 7
			KEY_9, KEY_KP_9: slot = 8
			KEY_0, KEY_KP_0: slot = 9
		if slot < 0:
			return false
		if (slot < 2 or slot == 8) and int(target_player.call("get_mobile_selected_item_slot")) == slot:
			_cycle_desktop_equipment(slot)
		else:
			target_player.call("select_mobile_item_slot", slot)
		queue_redraw()
		return true
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if not mouse.pressed:
			return false
		if mouse.button_index == MOUSE_BUTTON_WHEEL_UP or mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_hotbar_slot(-1 if mouse.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			queue_redraw()
			return true
	return false


func _cycle_hotbar_slot(direction: int) -> void:
	var usable_slots := [0, 1, 8]
	var current := int(target_player.call("get_mobile_selected_item_slot"))
	var index := usable_slots.find(current)
	if index < 0:
		index = 0
	target_player.call("select_mobile_item_slot", usable_slots[wrapi(index + direction, 0, usable_slots.size())])


func _cycle_desktop_equipment(slot: int) -> void:
	var choices: Array = target_player.call("get_mobile_equipment_choices", slot)
	if choices.size() <= 1:
		return
	var active_id := ""
	if slot == 8:
		active_id = String(target_player.call("get_active_fishing_bait_id"))
	else:
		var active_slots: Array = target_player.call("get_mobile_item_slots")
		active_id = String((active_slots[slot] as Dictionary).get("id", ""))
	for index in range(choices.size()):
		if String((choices[index] as Dictionary).get("id", "")) == active_id:
			target_player.call("choose_mobile_equipment", slot, String((choices[(index + 1) % choices.size()] as Dictionary).get("id", "")))
			return
	target_player.call("choose_mobile_equipment", slot, String((choices[0] as Dictionary).get("id", "")))


func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		var button_id := _button_at(event.position)
		if not button_id.is_empty():
			if _world_input_allowed():
				if button_id.begins_with("picker_item_"):
					var choice_index := int(button_id.trim_prefix("picker_item_"))
					if choice_index >= 0 and choice_index < _picker_choices.size() and target_player.has_method("choose_mobile_equipment"):
						target_player.call("choose_mobile_equipment", _picker_slot, String((_picker_choices[choice_index] as Dictionary).get("id", "")))
					_close_equipment_picker()
					get_viewport().set_input_as_handled()
					return
				if button_id == "picker_close":
					_close_equipment_picker()
					get_viewport().set_input_as_handled()
					return
				if button_id.begins_with("slot_"):
					var slot := int(button_id.trim_prefix("slot_"))
					if target_player != null and target_player.has_method("select_mobile_item_slot"):
						target_player.call("select_mobile_item_slot", slot)
					if (slot < 2 or slot == 8) and target_player.has_method("get_mobile_equipment_choices"):
						var choices: Array = target_player.call("get_mobile_equipment_choices", slot)
						if choices.size() > 1:
							_open_equipment_picker(slot, choices)
					queue_redraw()
					get_viewport().set_input_as_handled()
					return
				_button_touches[event.index] = button_id
				_set_button_action(button_id, true)
				get_viewport().set_input_as_handled()
			return
		if _world_input_allowed() and _can_start_stick(event.position):
			_register_stick_tap(_get_stick_direction(event.position))
			_move_touch_id = event.index
			_stick_touch_start = event.position
			_stick_touch_started_at = Time.get_ticks_msec() / 1000.0
			_spin_swipe_triggered = false
			_update_stick(event.position)
			get_viewport().set_input_as_handled()
	else:
		if event.index == _move_touch_id:
			_move_touch_id = -1
			_stick_touch_started_at = -1.0
			_spin_swipe_triggered = false
			_double_tap_sprint_active = false
			_set_move_vector(Vector2.ZERO)
			get_viewport().set_input_as_handled()
		if _button_touches.has(event.index):
			var button_id := String(_button_touches[event.index])
			_button_touches.erase(event.index)
			_set_button_action(button_id, false)
			get_viewport().set_input_as_handled()


func _handle_drag(event: InputEventScreenDrag) -> void:
	if event.index != _move_touch_id:
		return
	if not _world_input_allowed():
		_move_touch_id = -1
		_set_move_vector(Vector2.ZERO)
		return
	if _try_trigger_spin_swipe(event.position):
		_set_move_vector(Vector2.ZERO)
		get_viewport().set_input_as_handled()
		return
	_update_stick(event.position)
	get_viewport().set_input_as_handled()


func _try_trigger_spin_swipe(position: Vector2) -> bool:
	if _spin_swipe_triggered or _stick_touch_started_at < 0.0:
		return false
	# A quick lower-left flick to the right activates spin. It intentionally
	# accepts the entire joystick area so the gesture is easy to repeat on a
	# phone; holding the joystick still performs normal movement.
	var swipe := position - _stick_touch_start
	if swipe.x < SPIN_SWIPE_MIN_DISTANCE or absf(swipe.y) > swipe.x * 0.72:
		return false
	if (Time.get_ticks_msec() / 1000.0) - _stick_touch_started_at > SPIN_SWIPE_MAX_DURATION:
		return false
	_spin_swipe_triggered = true
	if target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_spin_attack"):
		target_player.call("request_mobile_spin_attack")
	return true


func _can_start_stick(position: Vector2) -> bool:
	return position.distance_to(_stick_center) <= _stick_radius * 1.65


func _button_at(position: Vector2) -> String:
	if _picker_slot >= 0:
		for index in range(_picker_rects.size()):
			if _picker_rects[index].has_point(position):
				return "picker_item_%d" % index
		return "picker_close"
	var bar_rect := Rect2(_bar_origin, Vector2(_bar_cell_size * 10.0, _bar_cell_size))
	if bar_rect.has_point(position):
		var slot := int((position.x - _bar_origin.x) / _bar_cell_size)
		return "slot_%d" % slot
	# Menu, creator support and coins live together in Player's top-right HUD.
	# This prevents two overlapping touch targets in that corner on iOS.
	for button_id in ["heal", "bracelet", "dash", "skill", "attack"]:
		var center: Vector2 = _button_centers.get(button_id, Vector2.ZERO)
		var radius: float = float(_button_radii.get(button_id, 0.0))
		if position.distance_to(center) <= radius * 1.12:
			return button_id
	return ""


func _update_stick(position: Vector2) -> void:
	var raw := (position - _stick_center) / _stick_radius
	if raw.length() > 1.0:
		raw = raw.normalized()
	if raw.length() <= DEAD_ZONE:
		_set_move_vector(Vector2.ZERO)
		return
	var strength := inverse_lerp(DEAD_ZONE, 1.0, raw.length())
	_set_move_vector(raw.normalized() * strength)


func _get_stick_direction(position: Vector2) -> Vector2:
	var raw := (position - _stick_center) / maxf(1.0, _stick_radius)
	if raw.length() <= DEAD_ZONE:
		return Vector2.ZERO
	return raw.normalized()


func _register_stick_tap(direction: Vector2) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var is_double_tap := direction != Vector2.ZERO \
		and (now - _last_stick_tap_at) <= SPRINT_DOUBLE_TAP_WINDOW \
		and direction.dot(_last_stick_tap_direction) >= SPRINT_DOUBLE_TAP_DIRECTION_DOT
	_double_tap_sprint_active = is_double_tap
	_last_stick_tap_at = now
	_last_stick_tap_direction = direction
	return is_double_tap


func _set_move_vector(value: Vector2) -> void:
	_move_vector = value.limit_length(1.0)
	for action in MOVEMENT_ACTIONS:
		Input.action_release(action)
	Input.action_release(&"sprint")
	if _move_vector.x < 0.0:
		Input.action_press(&"move_left", -_move_vector.x)
	elif _move_vector.x > 0.0:
		Input.action_press(&"move_right", _move_vector.x)
	if _move_vector.y < 0.0:
		Input.action_press(&"move_up", -_move_vector.y)
	elif _move_vector.y > 0.0:
		Input.action_press(&"move_down", _move_vector.y)
	if _double_tap_sprint_active and _move_vector.length() > DEAD_ZONE:
		Input.action_press(&"sprint", _move_vector.length())
	queue_redraw()


func _set_button_action(button_id: String, pressed: bool) -> void:
	var action: StringName = BUTTON_ACTIONS.get(button_id, &"")
	if action == &"":
		return
	_button_pressed[button_id] = pressed
	if pressed and button_id == "attack" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_use_item"):
		target_player.call("request_mobile_use_item")
	elif pressed and button_id == "dash" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_dash"):
		target_player.call("request_mobile_dash")
	elif pressed and button_id == "skill" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_class_skill"):
		target_player.call("request_mobile_class_skill")
	elif pressed and button_id == "heal" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_heal"):
		target_player.call("request_mobile_heal")
	elif pressed and button_id == "bracelet" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_bracelet_power"):
		target_player.call("request_mobile_bracelet_power")
	elif pressed and button_id == "menu" and target_player != null and is_instance_valid(target_player) and target_player.has_method("request_mobile_menu"):
		target_player.call("request_mobile_menu")
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
	var action_event := InputEventAction.new()
	action_event.action = action
	action_event.pressed = pressed
	action_event.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(action_event)
	queue_redraw()


func _release_gameplay_inputs() -> void:
	if _move_touch_id != -1 or _move_vector != Vector2.ZERO:
		_move_touch_id = -1
		_double_tap_sprint_active = false
		_set_move_vector(Vector2.ZERO)
	for finger_variant in _button_touches.keys().duplicate():
		var finger := int(finger_variant)
		var button_id := String(_button_touches[finger])
		if button_id == "menu":
			continue
		_button_touches.erase(finger)
		_set_button_action(button_id, false)


func _release_all_inputs() -> void:
	_move_touch_id = -1
	_double_tap_sprint_active = false
	_set_move_vector(Vector2.ZERO)
	for button_id_variant in _button_pressed.keys().duplicate():
		var button_id := String(button_id_variant)
		if bool(_button_pressed.get(button_id, false)):
			_set_button_action(button_id, false)
	_button_touches.clear()


func _update_layout() -> void:
	_last_viewport_size = get_viewport_rect().size
	var viewport_size := _last_viewport_size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var scale_factor := clampf(minf(viewport_size.x / 1280.0, viewport_size.y / 720.0), 0.72, 1.35)
	var safe := _get_safe_margins(viewport_size)
	_stick_radius = 88.0 * scale_factor
	_knob_radius = 35.0 * scale_factor
	_stick_center = Vector2(safe.x + _stick_radius + 34.0 * scale_factor, viewport_size.y - safe.w - _stick_radius - 28.0 * scale_factor)
	var attack_radius := 58.0 * scale_factor
	var small_radius := 39.0 * scale_factor
	var utility_radius := 30.0 * scale_factor
	var right_edge := viewport_size.x - safe.z
	var bottom_edge := viewport_size.y - safe.w
	_bar_cell_size = 60.0 * scale_factor
	_bar_origin = Vector2((viewport_size.x - _bar_cell_size * 10.0) * 0.5, bottom_edge - _bar_cell_size - 22.0 * scale_factor)
	if _picker_slot >= 0:
		_layout_equipment_picker()
	_button_centers = {
		"attack": Vector2(right_edge - attack_radius - 28.0 * scale_factor, bottom_edge - attack_radius - 24.0 * scale_factor),
		# Keep a clear touch gap around the main attack button so it cannot be
		# confused with dash during fast combat.
		"dash": Vector2(right_edge - 214.0 * scale_factor, bottom_edge - 58.0 * scale_factor),
		"skill": Vector2(right_edge - 66.0 * scale_factor, bottom_edge - 188.0 * scale_factor),
		"heal": Vector2(right_edge - 278.0 * scale_factor, bottom_edge - 151.0 * scale_factor),
		"bracelet": Vector2(right_edge - 278.0 * scale_factor, bottom_edge - 225.0 * scale_factor),
	}
	_button_radii = {
		"attack": attack_radius, "dash": small_radius, "skill": small_radius,
		"heal": utility_radius, "bracelet": utility_radius,
	}
	queue_redraw()


func _get_safe_margins(viewport_size: Vector2) -> Vector4:
	var fallback := 18.0 * clampf(viewport_size.y / 720.0, 0.72, 1.35)
	var margins := Vector4(fallback, fallback, fallback, fallback)
	var window_size_i := DisplayServer.window_get_size()
	var safe_rect_i := DisplayServer.get_display_safe_area()
	if window_size_i.x <= 0 or window_size_i.y <= 0 or safe_rect_i.size.x <= 0 or safe_rect_i.size.y <= 0:
		return margins
	var window_size := Vector2(window_size_i)
	var ratio := viewport_size / window_size
	margins.x = maxf(margins.x, float(safe_rect_i.position.x) * ratio.x)
	margins.y = maxf(margins.y, float(safe_rect_i.position.y) * ratio.y)
	margins.z = maxf(margins.z, float(window_size_i.x - safe_rect_i.end.x) * ratio.x)
	margins.w = maxf(margins.w, float(window_size_i.y - safe_rect_i.end.y) * ratio.y)
	return margins


func _draw() -> void:
	if not visible:
		return
	var blocked := not _world_input_allowed()
	if _should_show_touch_controls():
		var idle_alpha := 0.30 if blocked else 0.78
		var stick_size := _stick_radius * 2.36
		_draw_retro_sprite("stick_base", _stick_center, stick_size, idle_alpha)
		var knob_position := _stick_center + _move_vector * (_stick_radius - _knob_radius * 0.55)
		_draw_retro_sprite("stick_knob", knob_position, _knob_radius * 2.18, 0.34 if blocked else 0.90)
		for button_id in ["dash", "skill", "heal", "bracelet", "attack"]:
			_draw_button(button_id, blocked)
	_draw_inventory_quickbar(blocked)
	if _should_show_touch_controls() and _picker_slot >= 0:
		_draw_equipment_picker()

func _draw_inventory_quickbar(blocked: bool) -> void:
	if target_player == null or not is_instance_valid(target_player) or not target_player.has_method("get_mobile_item_slots"):
		return
	var slots: Array = target_player.call("get_mobile_item_slots")
	var selected := int(target_player.call("get_mobile_selected_item_slot"))
	var width := _bar_cell_size * 10.0
	var background := Rect2(_bar_origin - Vector2(5.0, 5.0), Vector2(width + 10.0, _bar_cell_size + 10.0))
	draw_rect(background, Color(0.025, 0.06, 0.09, 0.77))
	draw_rect(background, Color(0.49, 0.73, 0.80, 0.72), false, 2.0)
	var crafting_grid: Array = target_player.call("get_crafting_hotbar_grid") if target_player.has_method("get_crafting_hotbar_grid") else []
	for slot in range(10):
		var cell := Rect2(_bar_origin + Vector2(_bar_cell_size * slot, 0.0), Vector2.ONE * _bar_cell_size)
		if slot == selected:
			draw_rect(cell.grow(3.0), Color(1.0, 0.78, 0.28, 0.32))
		var source := Rect2(float((2 if slot < 2 else slot) * 16), 0.0, 16.0, 16.0)
		draw_texture_rect_region(INVENTORY_QUICKBAR, cell, source, Color(0.85, 0.96, 1.0, 0.55 if blocked else 1.0))
		if slot >= 2 and slot <= 7:
			var ingredient_id := String(crafting_grid[slot - 2]) if crafting_grid.size() == 6 else ""
			if not ingredient_id.is_empty():
				var craft_icon := target_player.call("_get_custom_inventory_item_icon_texture", ingredient_id) as Texture2D
				if craft_icon != null:
					var draw_size := Vector2.ONE * (_bar_cell_size * 0.55)
					draw_texture_rect(craft_icon, Rect2(cell.get_center() - draw_size * 0.5, draw_size), false, Color.WHITE)
			else:
				draw_circle(cell.get_center(), _bar_cell_size * 0.07, Color(0.95, 0.79, 0.48, 0.9))
		elif slot < slots.size() and slot < 2:
			var entry: Dictionary = slots[slot]
			_draw_quick_item_icon(entry, cell.get_center(), _bar_cell_size * 0.68, 0.55 if blocked else 1.0)
		elif slot == 8 and target_player.has_method("get_mobile_bait_slot"):
			var bait_entry: Dictionary = target_player.call("get_mobile_bait_slot")
			_draw_quick_item_icon(bait_entry, cell.get_center(), _bar_cell_size * 0.62, 0.55 if blocked or int(bait_entry.get("count", 0)) <= 0 else 1.0)
			if bool(bait_entry.get("active", false)):
				draw_circle(cell.position + Vector2(_bar_cell_size * 0.81, _bar_cell_size * 0.18), _bar_cell_size * 0.075, Color(1.0, 0.83, 0.37))
			if int(bait_entry.get("count", 0)) > 0:
				draw_string(ThemeDB.fallback_font, cell.position + Vector2(_bar_cell_size * 0.68, _bar_cell_size * 0.87), str(bait_entry["count"]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(1.0, 0.96, 0.77))
		if slot == selected:
			draw_texture_rect(IN_USE_ITEM_OVERLAY, cell, false, Color(1.0, 1.0, 1.0, 0.55 if blocked else 1.0))
			draw_rect(cell.grow(2.0), Color(1.0, 0.82, 0.35, 0.95 if not blocked else 0.55), false, 3.0)
			draw_rect(cell.grow(-2.0), Color(1.0, 0.96, 0.67, 0.75 if not blocked else 0.40), false, 1.0)
		if not _should_show_touch_controls() and slot != 8:
			var shortcut := "0" if slot == 9 else str(slot + 1)
			draw_string(ThemeDB.fallback_font, cell.position + Vector2(5.0, 13.0), shortcut, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(1.0, 0.95, 0.75) if slot == selected else Color(0.74, 0.82, 0.85, 0.82))
	var selected_name := "Item"
	if selected >= 0 and selected < slots.size():
		selected_name = String((slots[selected] as Dictionary).get("name", "Item"))
	elif selected == 8 and target_player.has_method("get_mobile_bait_slot"):
		var selected_bait: Dictionary = target_player.call("get_mobile_bait_slot")
		selected_name = "Köder: %s" % String(selected_bait.get("name", "Köder"))
		if not bool(selected_bait.get("active", false)) and int(selected_bait.get("count", 0)) > 0:
			selected_name += " (nicht angelegt)"
	draw_string(ThemeDB.fallback_font, _bar_origin + Vector2(0.0, -11.0), selected_name, HORIZONTAL_ALIGNMENT_CENTER, width, maxi(15, int(_bar_cell_size * 0.33)), Color(1.0, 0.91, 0.65))

func _draw_quick_item_icon(entry: Dictionary, center: Vector2, icon_size: float, alpha: float) -> void:
	var icon := entry.get("icon") as Texture2D
	if icon != null:
		var source_size := icon.get_size()
		var scale := minf(icon_size / maxf(1.0, source_size.x), icon_size / maxf(1.0, source_size.y))
		var drawn_size := source_size * scale
		draw_texture_rect(icon, Rect2(center - drawn_size * 0.5, drawn_size), false, Color(1.0, 1.0, 1.0, alpha))
	elif String(entry.get("kind", "")) == "tool":
		var size := Vector2.ONE * icon_size
		draw_texture_rect_region(INVENTORY_QUICKBAR, Rect2(center - size * 0.5, size), Rect2(0.0, 0.0, 16.0, 16.0), Color(1.0, 1.0, 1.0, alpha))

func _open_equipment_picker(slot: int, choices: Array) -> void:
	_picker_slot = slot
	_picker_choices = choices.duplicate(true)
	_layout_equipment_picker()
	queue_redraw()

func _close_equipment_picker() -> void:
	_picker_slot = -1
	_picker_choices.clear()
	_picker_rects.clear()
	queue_redraw()

func _layout_equipment_picker() -> void:
	_picker_rects.clear()
	if _picker_slot < 0 or _picker_choices.is_empty():
		return
	var available_height := maxf(100.0, _bar_origin.y - 40.0)
	var row_height := minf(_bar_cell_size * 1.12, available_height / float(_picker_choices.size()))
	var width := _bar_cell_size * 5.5
	var x := clampf(_bar_origin.x + float(_picker_slot) * _bar_cell_size - 10.0, 12.0, get_viewport_rect().size.x - width - 12.0)
	var height := row_height * float(_picker_choices.size()) + 26.0
	_picker_panel = Rect2(Vector2(x, _bar_origin.y - height - 10.0), Vector2(width, height))
	for index in range(_picker_choices.size()):
		_picker_rects.append(Rect2(Vector2(x + 5.0, _picker_panel.position.y + 23.0 + row_height * float(index)), Vector2(width - 10.0, row_height)))

func _draw_equipment_picker() -> void:
	draw_rect(_picker_panel, Color(0.025, 0.05, 0.09, 0.96))
	draw_rect(_picker_panel, Color(0.61, 0.83, 0.89, 0.9), false, 2.0)
	var title := "WERKZEUG" if _picker_slot == 0 else "WAFFE" if _picker_slot == 1 else "KÖDER"
	draw_string(ThemeDB.fallback_font, _picker_panel.position + Vector2(8.0, 17.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color(1.0, 0.9, 0.63))
	var active_id := ""
	if target_player != null and target_player.has_method("get_mobile_item_slots"):
		if _picker_slot == 8 and target_player.has_method("get_active_fishing_bait_id"):
			active_id = String(target_player.call("get_active_fishing_bait_id"))
		else:
			var slots: Array = target_player.call("get_mobile_item_slots")
			if _picker_slot < slots.size():
				active_id = String((slots[_picker_slot] as Dictionary).get("id", ""))
	for index in range(_picker_rects.size()):
		var row := _picker_rects[index]
		var entry: Dictionary = _picker_choices[index]
		var chosen := String(entry.get("id", "")) == active_id
		draw_rect(row.grow(-2.0), Color(0.18, 0.30, 0.38, 0.98) if chosen else Color(0.08, 0.14, 0.20, 0.90))
		if chosen:
			draw_rect(row.grow(-2.0), Color(1.0, 0.83, 0.39), false, 1.5)
		_draw_quick_item_icon(entry, row.position + Vector2(row.size.y * 0.5, row.size.y * 0.5), row.size.y * 0.66, 1.0)
		draw_string(ThemeDB.fallback_font, row.position + Vector2(row.size.y + 3.0, row.size.y * 0.69), String(entry.get("name", "Item")), HORIZONTAL_ALIGNMENT_LEFT, row.size.x - row.size.y - 6.0, 13, Color(0.96, 0.94, 0.83))


func _draw_button(button_id: String, disabled: bool) -> void:
	var center: Vector2 = _button_centers.get(button_id, Vector2.ZERO)
	var radius: float = float(_button_radii.get(button_id, 0.0))
	if radius <= 0.0:
		return
	var pressed := bool(_button_pressed.get(button_id, false))
	var in_boat := target_player != null and is_instance_valid(target_player) and target_player.has_method("is_in_boat") and bool(target_player.call("is_in_boat"))
	var alpha := 0.32 if disabled or (in_boat and button_id == "dash") else (1.0 if pressed else 0.86)
	# The generated sprites already contain the outline, stone face and shadow.
	# Keeping them mostly opaque gives the controls a deliberate retro look while
	# still allowing the dungeon to be visible behind them.
	_draw_retro_sprite(button_id, center, radius * 2.26, alpha)
	if button_id == "attack":
		_draw_selected_item_on_use_button(center, radius, alpha)
		_draw_cooldown_overlay(button_id, center, radius, alpha)
		return
	var font := ThemeDB.fallback_font
	var label := String(BUTTON_LABELS.get(button_id, button_id.to_upper()))
	var font_size := maxi(10, int(radius * (0.39 if label.length() > 2 else 0.66)))
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var text_position := center - Vector2(text_size.x * 0.5, -text_size.y * 0.34)
	draw_string(font, text_position + Vector2(1.0, 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.04, 0.05, 0.08, alpha))
	draw_string(font, text_position, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color(0.96, 0.92, 0.78, alpha))
	_draw_cooldown_overlay(button_id, center, radius, alpha)

func _draw_selected_item_on_use_button(center: Vector2, radius: float, alpha: float) -> void:
	var selected := 0
	var slots: Array = []
	if target_player != null and is_instance_valid(target_player):
		if target_player.has_method("get_mobile_selected_item_slot"):
			selected = int(target_player.call("get_mobile_selected_item_slot"))
		if target_player.has_method("get_mobile_item_slots"):
			slots = target_player.call("get_mobile_item_slots")
	var icon_center := center + Vector2(0.0, -radius * 0.23)
	if selected >= 0 and selected < slots.size():
		_draw_quick_item_icon(slots[selected] as Dictionary, icon_center, radius * 0.67, alpha)
	elif selected == 8 and target_player.has_method("get_mobile_bait_slot"):
		_draw_quick_item_icon(target_player.call("get_mobile_bait_slot") as Dictionary, icon_center, radius * 0.67, alpha)
	draw_arc(center, radius * 0.74, -PI * 0.88, -PI * 0.12, 24, Color(1.0, 0.81, 0.43, alpha * 0.8), 2.0, true)
	var font := ThemeDB.fallback_font
	var label_width := font.get_string_size("USE ITEM", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var label_position := center + Vector2(-label_width * 0.5, radius * 0.49)
	draw_string(font, label_position + Vector2(1.0, 1.0), "USE ITEM", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(0.02, 0.025, 0.04, alpha))
	draw_string(font, label_position, "USE ITEM", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(1.0, 0.94, 0.77, alpha))


func _draw_cooldown_overlay(button_id: String, center: Vector2, radius: float, alpha: float) -> void:
	if target_player == null or not is_instance_valid(target_player) or not target_player.has_method("get_mobile_cooldown_state"):
		return
	var state: Dictionary = target_player.call("get_mobile_cooldown_state", button_id) as Dictionary
	var remaining := maxf(0.0, float(state.get("remaining", 0.0)))
	if remaining <= 0.01:
		return
	var duration := maxf(0.05, float(state.get("duration", 1.0)))
	var progress := clampf(remaining / duration, 0.0, 1.0)
	draw_circle(center, radius * 0.82, Color(0.015, 0.025, 0.06, 0.58 * alpha))
	draw_arc(center, radius * 0.88, -PI * 0.5, -PI * 0.5 + TAU * progress, 36, Color(0.38, 0.82, 1.0, 0.96 * alpha), maxf(3.0, radius * 0.10), true)
	var seconds_text := "%d" % maxi(1, int(ceil(remaining)))
	var cooldown_font_size := maxi(12, int(radius * 0.48))
	var cooldown_size := ThemeDB.fallback_font.get_string_size(seconds_text, HORIZONTAL_ALIGNMENT_LEFT, -1, cooldown_font_size)
	var cooldown_position := center - Vector2(cooldown_size.x * 0.5, -cooldown_size.y * 0.34)
	draw_string(ThemeDB.fallback_font, cooldown_position + Vector2(1.0, 1.0), seconds_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cooldown_font_size, Color(0.01, 0.02, 0.05, alpha))
	draw_string(ThemeDB.fallback_font, cooldown_position, seconds_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cooldown_font_size, Color(0.90, 0.97, 1.0, alpha))


func _draw_retro_sprite(sprite_id: String, center: Vector2, size: float, alpha: float) -> void:
	# These are deliberately separate images rather than regions in one sprite
	# sheet. The source artwork has irregular transparent padding, so a grid crop
	# cut neighbouring buttons into the visible control on iPhone.
	var sprite: Texture2D = RETRO_CONTROL_SPRITES.get(sprite_id) as Texture2D
	if sprite == null:
		return
	var destination := Rect2(center - Vector2.ONE * size * 0.5, Vector2.ONE * size)
	draw_texture_rect(sprite, destination, false, Color(1.0, 1.0, 1.0, alpha), false)


func get_layout_snapshot() -> Dictionary:
	return {
		"stick_center": _stick_center,
		"stick_radius": _stick_radius,
		"button_centers": _button_centers.duplicate(true),
		"button_radii": _button_radii.duplicate(true),
	}
