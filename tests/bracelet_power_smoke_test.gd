extends Node

func _ready() -> void:
	var initial_time_scale := Engine.time_scale
	var initial_pause_state := get_tree().paused
	var packed := load("res://scenes/player.tscn") as PackedScene
	assert(packed != null, "Player scene could not be loaded")
	var player := packed.instantiate()
	add_child(player)
	await get_tree().process_frame
	# Player startup can present a saved tutorial/difficulty prompt. Capture the
	# stable state after that startup work before exercising Wraith World.
	initial_time_scale = Engine.time_scale
	initial_pause_state = get_tree().paused

	player.equipped_items["devastation_bracelet"] = "bracelet_of_devastation"
	player.call("_apply_class_player_design")
	player.call("set_bracelet_power_active", true)
	assert(bool(player.call("is_bracelet_power_active")), "Bracelet power did not activate")
	assert(bool(player.call("is_hidden_by_bracelet")), "Active bracelet does not hide the player")
	assert(get_tree().paused, "Bracelet power did not stop the outside world")
	assert(is_equal_approx(Engine.time_scale, initial_time_scale), "World stop unexpectedly changed the player time scale")
	assert(player.get("_bracelet_power_material") is ShaderMaterial, "Bracelet fog shader was not created")
	player.call("_update_bracelet_power_effect", 0.5)
	assert(bool((player.get("_bracelet_power_rect") as ColorRect).visible), "Bracelet fog overlay did not fade in")
	var aura := player.get_node_or_null("BraceletFogAura") as Node2D
	assert(aura != null and aura.visible and aura.modulate.a > 0.5, "Player fog aura did not appear")
	var ambient_eyes := player.get("_bracelet_ambient_fog_eye_field") as Node2D
	assert(ambient_eyes != null and ambient_eyes.get_index() < player.get_index(), "Ambient fog-eyes are not behind the actors")
	assert(ambient_eyes.get_child_count() == 8, "Fog-eye field did not start with the expected population")
	var smallest_eye_scale := INF
	var largest_eye_scale := 0.0
	for eye_variant in ambient_eyes.get_children():
		var eye := eye_variant as Node2D
		if eye == null:
			continue
		smallest_eye_scale = minf(smallest_eye_scale, eye.scale.x)
		largest_eye_scale = maxf(largest_eye_scale, eye.scale.x)
	assert(largest_eye_scale - smallest_eye_scale > 0.15, "Ambient fog-eyes are not differently sized")
	var fixed_eye_field_position := ambient_eyes.global_position
	player.global_position += Vector2(40.0, 20.0)
	player.call("_update_bracelet_fog_eye_population", 0.1)
	assert(ambient_eyes.global_position.is_equal_approx(fixed_eye_field_position), "Fog-eyes followed the player instead of staying in the world")
	player.call("_update_bracelet_fog_eye_population", 0.5)
	assert(ambient_eyes.get_child_count() == 9, "Fog-eye population did not grow over time")
	var oldest_ambient_eye := ambient_eyes.get_child(0)
	player.call("_update_bracelet_fog_eye_population", 1.2)
	assert(oldest_ambient_eye.is_queued_for_deletion(), "Old fog-eye did not despawn")
	assert(ambient_eyes.get_child_count() > 9, "Fog-eye population stopped growing while eyes relocated")
	var sprite := player.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, 0) as AtlasTexture
	assert(texture != null and texture.atlas.resource_path.ends_with("player_bracelet_power_grayed.png"), "Active bracelet does not use the supplied grayed sprite sheet")
	var enemy_scene := load("res://scenes/enemy.tscn") as PackedScene
	assert(enemy_scene != null, "Enemy scene could not be loaded")
	var enemy := enemy_scene.instantiate()
	add_child(enemy)
	enemy.global_position = player.global_position + Vector2(20.0, 0.0)
	enemy.set("player", player)
	enemy.set("_remembered_player", player)
	enemy.set("_player_inside_detection", true)
	player.call("_update_bracelet_fog_eye_population", 0.5)
	enemy.call("_update_player_awareness", Time.get_ticks_msec() / 1000.0)
	assert(not bool(enemy.get("_player_visible")), "Enemy can still see the hidden player")
	var health_before := int(player.current_health)
	enemy.call("_try_attack_target", player)
	assert(int(player.current_health) == health_before, "Enemy attacked through bracelet concealment")
	player.call("_start_primary_attack", true)
	assert(bool(player.call("is_bracelet_power_active")), "Attacking should keep Bracelet power active")
	assert(bool(player.get("attack_in_progress")), "Player could not attack from within Bracelet fog")

	player.call("set_bracelet_power_active", false)
	assert(not bool(player.call("is_hidden_by_bracelet")), "Bracelet power did not deactivate")
	assert(get_tree().paused == initial_pause_state, "World pause state was not restored")
	assert(is_equal_approx(Engine.time_scale, initial_time_scale), "World time scale was not restored")
	assert(ambient_eyes.is_queued_for_deletion(), "Cosmetic fog-eyes were not cleared")
	enemy.call("_update_player_awareness", Time.get_ticks_msec() / 1000.0)
	assert(bool(enemy.get("_player_visible")), "Enemy perception did not return after bracelet power ended")
	print("BRACELET_POWER_SMOKE_TEST_OK")
	get_tree().quit(0)
