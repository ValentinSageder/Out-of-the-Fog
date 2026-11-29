extends Node

const BOSS_SCRIPT := preload("res://scripts/dungeon_ember_warden.gd")
const BOSS_SCENE := preload("res://scenes/Enemies/dungeon_ember_warden.tscn")
const TARO_SCENE := preload("res://scenes/World/Taro.tscn")
const SLAYER_SCENE := preload("res://scenes/Enemies/slime_slayer_boss.tscn")
const WORLD_SCRIPT := preload("res://scripts/world_transitions.gd")
const DUNGEON_ENTRANCE_SCENE := preload("res://scenes/dungeon_1.tscn")


func _ready() -> void:
	var previous_rebirth_count := global.dungeon_rebirth_count
	global.dungeon_rebirth_count = 0
	var rules := BOSS_SCRIPT.new()
	assert(int(rules.call("get_milestone_rank_for_floor", 10)) == 1, "F10 should be the first boss rank")
	assert(int(rules.call("get_milestone_rank_for_floor", 80)) == 8, "Milestone rank must keep scaling after the phase cap")
	assert(int(rules.call("get_phase_count_for_floor", 10)) == 2, "F10 should have two phases")
	assert(int(rules.call("get_phase_count_for_floor", 20)) == 3, "F20 should add a phase")
	assert(int(rules.call("get_phase_count_for_floor", 50)) == 6, "F50 should reach the six-phase cap")
	assert(int(rules.call("get_phase_count_for_floor", 100)) == 6, "Late floors must stay at six phases")
	assert(int(rules.call("get_prime_taro_level_for_floor", 10)) == 10, "F10 Taro Prime should show level 10")
	assert(int(rules.call("get_prime_taro_level_for_floor", 50)) == 50, "F50 Taro Prime should reach level 50")
	assert(int(rules.call("get_prime_taro_level_for_floor", 100)) == 50, "Taro Prime display level must cap at 50")
	assert(int(rules.call("get_max_summon_taro_level_for_floor", 10)) == 1, "F10 summons must stay at Taro level 1")
	assert(int(rules.call("get_max_summon_taro_level_for_floor", 50)) == 5, "F50 summons may reach Taro level 5")
	assert(
		float(rules.call("get_special_cooldown_for_floor", 50, 6)) < float(rules.call("get_special_cooldown_for_floor", 10, 1)),
		"Later milestone patterns should execute faster"
	)
	rules.free()

	var world_rules := WORLD_SCRIPT.new()
	assert(not bool(world_rules.call("_is_dungeon_milestone_boss_floor", 9)), "F9 must be a normal floor")
	assert(bool(world_rules.call("_is_dungeon_milestone_boss_floor", 10)), "F10 must spawn the boss")
	assert(bool(world_rules.call("_is_dungeon_milestone_boss_floor", 100)), "Every tenth floor must spawn the boss")
	assert(bool(world_rules.call("_is_dungeon_taro_floor", 5)), "F5 should spawn a normal Taro")
	assert(not bool(world_rules.call("_is_dungeon_taro_floor", 10)), "Boss floors must not spawn normal Taros")
	assert(int(world_rules.call("_get_dungeon_taro_level", 5)) == 1, "F5 Taro should be level 1")
	assert(int(world_rules.call("_get_dungeon_taro_level", 15)) == 2, "F15 Taro should be level 2")
	assert(int(world_rules.call("_get_dungeon_taro_level", 45)) == 5, "F45 Taro should reach level 5")
	assert(int(world_rules.call("_get_dungeon_taro_count", 45)) == 1, "F45 should still have one Taro")
	assert(int(world_rules.call("_get_dungeon_taro_count", 55)) == 2, "F55 should add a second Taro")
	assert(int(world_rules.call("_get_dungeon_taro_count", 65)) == 3, "Each later Taro floor should add one more")
	world_rules.free()
	var has_floor60_warp := false
	for entry in global.get_warp_scene_entries():
		if String(entry.get("path", "")) == global.WARP_SCENE_DUNGEON_1_ETAGE_X and int(entry.get("target_floor", 0)) == 60:
			has_floor60_warp = true
			break
	assert(has_floor60_warp, "Dungeon warp list does not include F60")
	assert(bool(global.can_warp_to_scene(global.WARP_SCENE_DUNGEON_1_ETAGE_X, 1, 60).get("ok", false)), "F60 warp is not freely available")

	var entrance := DUNGEON_ENTRANCE_SCENE.instantiate()
	var world_return_collision := entrance.get_node_or_null("ground/cliff/ysort/path_1_transition_point/CollisionShape2D") as CollisionShape2D
	assert(world_return_collision != null and world_return_collision.disabled, "Dungeon entrance can still return to the World scene")
	entrance.free()

	var trial_taro := TARO_SCENE.instantiate()
	trial_taro.call("set_taro_level", 5, false)
	trial_taro.call("configure_dungeon_challenge", 45, 5)
	add_child(trial_taro)
	await get_tree().process_frame
	assert(int(trial_taro.get("dungeon_challenge_rank")) == 5, "F45 Taro trial rank was not configured")
	assert(int(trial_taro.get("current_max_health")) > 25000, "Five-step Taro upscaling is too weak")
	trial_taro.set("_grave_rush_charge", float(trial_taro.get("grave_rush_charge_time")))
	assert(bool(trial_taro.call("_update_grave_rush", 0.01, Vector2.RIGHT, 300.0)), "Taro did not answer sustained kiting with Grave Rush")
	assert(float(trial_taro.get("_grave_rush_time")) > 0.0, "Taro's Grave Rush did not enter its pursuit window")
	trial_taro.queue_free()
	await get_tree().process_frame

	var boss := BOSS_SCENE.instantiate()
	boss.call("configure_floor", 50)
	add_child(boss)
	await get_tree().process_frame
	assert(int(boss.get("phase_count")) == 6, "Configured F50 boss did not keep six phases")
	assert(int(boss.get("current_max_health")) > 0, "Boss health was not configured")
	assert(StringName(boss.get("team_tag")) == &"boss", "Boss combat team is incorrect")
	var sprite := boss.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	assert(sprite != null and sprite.sprite_frames != null, "Boss sprite frames were not built")
	for animation_name in [&"Idle", &"walk_front", &"walk_side", &"walk_back", &"attack", &"special", &"death"]:
		assert(sprite.sprite_frames.has_animation(animation_name), "Missing boss animation: %s" % animation_name)
		assert(sprite.sprite_frames.get_frame_count(animation_name) > 0, "Boss animation has no frames: %s" % animation_name)
	boss.call("_play_walk_animation", Vector2.RIGHT)
	assert(not sprite.flip_h, "Right-facing Taro Prime is mirrored")
	boss.call("_play_walk_animation", Vector2.LEFT)
	assert(sprite.flip_h, "Left-facing Taro Prime is not mirrored")
	var first_panel_id := (boss.get("_boss_panel") as PanelContainer).get_instance_id()
	boss.call("_start_phase", 6, false)
	await get_tree().process_frame
	assert((boss.get("_boss_panel") as PanelContainer).get_instance_id() != first_panel_id, "Phase transition reused the old boss panel")
	assert(not bool(boss.get("_phase_damage_open")), "New phase should begin with a survival window")
	assert(is_equal_approx(float(boss.get("_phase_survival_time_left")), 20.0), "New phase survival window is not 20 seconds")
	assert((boss.get("_orbit_flames") as Array).size() == 7, "Final phase did not create its orbit pattern")
	assert((boss.get("_beams") as Array).size() == 3, "Final phase did not create all rotating beams")
	var prime_summons := boss.get("_prime_summons") as Array
	assert(prime_summons.size() == 3, "Final phase did not summon three Taros")
	for summon in prime_summons:
		assert(int(summon.get("taro_level")) <= 5, "Taro Prime summoned above normal Taro level 5")
	boss.call("_open_damage_window")
	assert(bool(boss.get("_phase_damage_open")) and bool(boss.get("can_take_damage")), "Damage window did not open after survival")
	boss.call("_execute_special_pattern")
	assert(not (boss.get("_projectiles") as Array).is_empty(), "Final phase did not fire its projectile pattern")
	var fire_projectile := ((boss.get("_projectiles") as Array)[0].get("node") as AnimatedSprite2D)
	assert(fire_projectile != null and fire_projectile.sprite_frames != null, "Taro Prime projectile does not use the fire pixel sprite")
	assert(fire_projectile.sprite_frames.get_frame_count(&"fly") == 4, "Taro Prime fire projectile should animate all four pixel frames")
	var psycho_target := Node2D.new()
	psycho_target.global_position = boss.global_position + Vector2(180.0, 0.0)
	add_child(psycho_target)
	boss.set("player", psycho_target)
	boss.call("_spawn_psycho_wave_attack")
	var psycho_waves := boss.get("_psycho_waves") as Array
	assert(psycho_waves.size() == 3, "Final-phase Taro Prime did not fire a three-wave psycho fan")
	var psycho_wave := psycho_waves[0].get("node") as Node2D
	var psycho_sprite := psycho_wave.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	assert(psycho_sprite != null and psycho_sprite.sprite_frames.get_frame_count(&"default") == 6, "Psycho attack does not use the 1-2-3-4-3-2 wave animation")
	psycho_target.queue_free()
	boss.queue_free()
	await get_tree().process_frame

	var rebirth_slayer := SLAYER_SCENE.instantiate()
	rebirth_slayer.call("configure_floor60_rebirth")
	add_child(rebirth_slayer)
	await get_tree().process_frame
	assert(int(rebirth_slayer.get("_phase_count")) == 4, "F60 Slayer should have four base phases")
	rebirth_slayer.set("_phase", 4)
	rebirth_slayer.call("_apply_phase_package", 4, false)
	assert(not (rebirth_slayer.get("_phase_circles") as Array).is_empty(), "Rebirth phase did not add circle mechanics")
	assert(not (rebirth_slayer.get("_following_orbs") as Array).is_empty(), "Rebirth phase did not add following projectiles")
	rebirth_slayer.queue_free()
	await get_tree().process_frame

	global.dungeon_rebirth_count = 1
	var rebirth_rules := BOSS_SCRIPT.new()
	assert(int(rebirth_rules.call("get_phase_count_for_floor", 10)) == 3, "Rebirth should add one Taro Prime phase")
	rebirth_rules.free()
	global.dungeon_rebirth_count = previous_rebirth_count

	print("DUNGEON_EMBER_WARDEN_SMOKE_TEST_OK")
	get_tree().quit(0)
