extends Node

const MOBILE_CONTROLS_SCRIPT := preload("res://scripts/mobile_controls.gd")


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	ProjectSettings.set_setting("mobile_controls/force_show", true)
	var player_stub := Node.new()
	player_stub.set_script(preload("res://tests/mobile_player_stub.gd"))
	add_child(player_stub)
	var controls := MOBILE_CONTROLS_SCRIPT.new()
	add_child(controls)
	controls.call("setup", player_stub)
	await get_tree().process_frame
	var layout: Dictionary = controls.call("get_layout_snapshot")
	assert(MOBILE_CONTROLS_SCRIPT.IN_USE_ITEM_OVERLAY.get_size() == Vector2(32, 32), "Selected-slot overlay did not import")
	assert(float(layout.get("stick_radius", 0.0)) > 0.0, "Touch stick was not laid out")
	var centers: Dictionary = layout.get("button_centers", {})
	for button_id in ["attack", "dash", "skill", "heal", "bracelet"]:
		assert(centers.has(button_id), "Missing touch button: %s" % button_id)
	controls.call("_set_move_vector", Vector2(0.75, -0.5))
	assert(Input.get_action_strength(&"move_right") > 0.7, "Right movement action was not synthesized")
	assert(Input.get_action_strength(&"move_up") > 0.4, "Up movement action was not synthesized")
	controls.call("_set_move_vector", Vector2.ZERO)
	assert(Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down") == Vector2.ZERO, "Movement actions were not released")
	assert(not controls.call("_register_stick_tap", Vector2.RIGHT), "The first joystick tap must not sprint")
	assert(controls.call("_register_stick_tap", Vector2.RIGHT), "A second tap in the same direction must start sprinting")
	controls.call("_set_move_vector", Vector2.RIGHT)
	assert(Input.is_action_pressed(&"sprint"), "Double-tap sprint was not synthesized")
	controls.call("_set_move_vector", Vector2.ZERO)
	controls.call("_set_button_action", "attack", true)
	assert(player_stub.mobile_use_item_requests == 1, "Use Item touch did not directly reach the player")
	assert(Input.is_action_pressed(&"mobile_attack"), "Attack button did not press its mobile InputMap action")
	controls.call("_set_button_action", "attack", false)
	assert(not Input.is_action_pressed(&"mobile_attack"), "Attack button did not release its mobile InputMap action")
	var bar_origin: Vector2 = controls.get("_bar_origin")
	var bar_cell_size: float = controls.get("_bar_cell_size")
	assert(bar_cell_size >= 42.0, "Mobile hotbar cells are too small to tap comfortably")
	var bar_rect := Rect2(bar_origin, Vector2(bar_cell_size * 10.0, bar_cell_size))
	var bracelet_center: Vector2 = centers["bracelet"]
	var nearest_bar_point := Vector2(clampf(bracelet_center.x, bar_rect.position.x, bar_rect.end.x), clampf(bracelet_center.y, bar_rect.position.y, bar_rect.end.y))
	assert(bracelet_center.distance_to(nearest_bar_point) > float((layout.get("button_radii", {}) as Dictionary)["bracelet"]) * 1.12, "Larger hotbar overlaps the bracelet button")
	assert(controls.call("_button_at", bar_origin + Vector2(bar_cell_size * 1.5, bar_cell_size * 0.5)) == "slot_1", "Fishing rod slot is not touchable")
	assert(controls.call("_button_at", bar_origin + Vector2(bar_cell_size * 9.5, bar_cell_size * 0.5)) == "slot_9", "Inventory slot is not touchable")
	var rod_touch := InputEventScreenTouch.new()
	rod_touch.index = 7
	rod_touch.position = bar_origin + Vector2(bar_cell_size * 1.5, bar_cell_size * 0.5)
	rod_touch.pressed = true
	controls.call("_handle_touch", rod_touch)
	assert(player_stub.mobile_selected_item_slot == 1, "Quickbar touch did not select the weapon")
	assert(int(controls.get("_picker_slot")) == 1, "Weapon slot did not open the equipment picker")
	var picker_rows: Array = controls.get("_picker_rects")
	var choose_touch := InputEventScreenTouch.new()
	choose_touch.index = 8
	var second_row: Rect2 = picker_rows[1]
	choose_touch.position = second_row.get_center()
	choose_touch.pressed = true
	controls.call("_handle_touch", choose_touch)
	assert(player_stub.mobile_equipment_choice_id == "taro_sword", "Picker did not choose the tapped weapon")
	assert(int(controls.get("_picker_slot")) == -1, "Picker did not close after choosing")
	var tool_touch := InputEventScreenTouch.new()
	tool_touch.index = 9
	tool_touch.position = bar_origin + Vector2(bar_cell_size * 0.5, bar_cell_size * 0.5)
	tool_touch.pressed = true
	controls.call("_handle_touch", tool_touch)
	assert(int(controls.get("_picker_slot")) == -1, "Single fishing rod incorrectly opened a picker")
	player_stub.extra_tool_owned = true
	controls.call("_handle_touch", tool_touch)
	assert(int(controls.get("_picker_slot")) == 0, "Extra tool did not open the tool picker")
	controls.call("_close_equipment_picker")
	var bait_touch := InputEventScreenTouch.new()
	bait_touch.index = 10
	bait_touch.position = bar_origin + Vector2(bar_cell_size * 8.5, bar_cell_size * 0.5)
	bait_touch.pressed = true
	assert(controls.call("_button_at", bait_touch.position) == "slot_8", "Bait slot cannot be tapped")
	controls.call("_handle_touch", bait_touch)
	assert(player_stub.mobile_selected_item_slot == 8 and int(controls.get("_picker_slot")) == 8, "Bait slot did not open its choices")
	var bait_rows: Array = controls.get("_picker_rects")
	var choose_bait := InputEventScreenTouch.new()
	choose_bait.index = 11
	var bait_row: Rect2 = bait_rows[1]
	choose_bait.position = bait_row.get_center()
	choose_bait.pressed = true
	controls.call("_handle_touch", choose_bait)
	assert(player_stub.active_bait_id == "bait_nebelmade", "Touch picker did not select bait")
	controls.set("_stick_touch_start", Vector2(20.0, 500.0))
	controls.set("_stick_touch_started_at", Time.get_ticks_msec() / 1000.0)
	assert(controls.call("_try_trigger_spin_swipe", Vector2(120.0, 500.0)), "Right swipe was not recognized as spin")
	assert(player_stub.mobile_spin_requests == 1, "Spin swipe did not directly reach the player")
	controls.call("_set_button_action", "dash", true)
	controls.call("_set_button_action", "skill", true)
	assert(player_stub.mobile_dash_requests == 1, "Dash touch did not directly reach the player")
	assert(player_stub.mobile_skill_requests == 1, "Skill touch did not directly reach the player")
	controls.call("_set_button_action", "heal", true)
	controls.call("_set_button_action", "bracelet", true)
	controls.call("_set_button_action", "menu", true)
	assert(player_stub.mobile_heal_requests == 1, "Heal touch did not directly reach the player")
	assert(player_stub.mobile_bracelet_requests == 1, "Bracelet touch did not directly reach the player")
	assert(player_stub.mobile_menu_requests == 1, "Menu touch did not directly reach the player")
	player_stub.world_input_enabled = false
	await get_tree().process_frame
	assert(not controls.visible, "Touch controls remained visible over a menu")
	player_stub.world_input_enabled = true
	await get_tree().process_frame
	assert(controls.visible, "Touch controls did not return after closing a menu")
	ProjectSettings.set_setting("mobile_controls/force_show", false)
	if not DisplayServer.is_touchscreen_available() and not OS.has_feature("mobile"):
		await get_tree().process_frame
		assert(controls.visible, "Desktop hotbar is hidden")
		var tool_key := InputEventKey.new()
		tool_key.keycode = KEY_1
		tool_key.pressed = true
		assert(controls.call("_handle_desktop_hotbar_input", tool_key), "Desktop tool shortcut was not handled")
		assert(player_stub.mobile_selected_item_slot == 0, "Desktop tool shortcut did not select the rod")
		assert(controls.call("_handle_desktop_hotbar_input", tool_key), "Repeated tool shortcut was not handled")
		assert(player_stub.mobile_equipment_choice_id == "mining_pickaxe", "Repeated tool shortcut did not cycle equipment")
		var weapon_key := InputEventKey.new()
		weapon_key.keycode = KEY_2
		weapon_key.pressed = true
		controls.call("_handle_desktop_hotbar_input", weapon_key)
		assert(player_stub.mobile_selected_item_slot == 1, "Desktop weapon shortcut did not select the sword")
		controls.call("_handle_desktop_hotbar_input", weapon_key)
		assert(player_stub.mobile_equipment_choice_id == "taro_sword", "Repeated weapon shortcut did not cycle weapons")
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		assert(controls.call("_handle_desktop_hotbar_input", wheel) and player_stub.mobile_selected_item_slot == 0, "Mouse wheel did not change the desktop hotbar slot")
		var right_key := InputEventKey.new()
		right_key.keycode = KEY_RIGHT
		right_key.pressed = true
		assert(controls.call("_handle_desktop_hotbar_input", right_key) and player_stub.mobile_selected_item_slot == 1, "Right arrow did not advance the desktop hotbar")
		var up_key := InputEventKey.new()
		up_key.keycode = KEY_UP
		up_key.pressed = true
		assert(controls.call("_handle_desktop_hotbar_input", up_key) and player_stub.mobile_selected_item_slot == 0, "Up arrow did not move back in the desktop hotbar")
		up_key.shift_pressed = true
		assert(not controls.call("_handle_desktop_hotbar_input", up_key), "Shift plus arrows must remain available for quick select")
		var bait_key := InputEventKey.new()
		bait_key.keycode = KEY_9
		bait_key.pressed = true
		assert(controls.call("_handle_desktop_hotbar_input", bait_key) and player_stub.mobile_selected_item_slot == 8, "Number 9 did not select bait")
		assert(controls.call("_handle_desktop_hotbar_input", bait_key) and player_stub.active_bait_id == "bait_goldflocke", "Repeated number 9 did not cycle bait")
	print("MOBILE_CONTROLS_SMOKE_TEST_OK")
	get_tree().quit(0)
