extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")

func _ready() -> void:
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var player := world.get_node("ysort/player")
	player.set("_disable_save_for_tests", true)
	var hotspots := world.get_node("FishingHotspots")
	var candidates: Array = hotspots.get("_large_candidates")
	assert(candidates.size() > 0, "Caryptis needs broad painted water")
	var center: Vector2 = candidates[candidates.size() / 2]
	var shore_safe := false
	for layer in hotspots.get("_water_layers"):
		var cell: Vector2i = layer.local_to_map(layer.to_local(center))
		if hotspots.call("_has_clearance", layer, cell, 16):
			shore_safe = true
	assert(shore_safe, "Caryptis must have enough open water for its full visual")
	assert(bool(hotspots.call("place_hotspot_at", center, "caryptis")))
	var caryptis_visual: AnimatedSprite2D = hotspots.find_child("CaryptisVortex", true, false) as AnimatedSprite2D
	assert(caryptis_visual != null and 128.0 * caryptis_visual.scale.x >= 480.0, "Caryptis should dominate the broad lake")
	assert(caryptis_visual.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "The water animation must retain crisp pixels")
	assert(caryptis_visual.sprite_frames.get_frame_count(&"flow") == 32 and caryptis_visual.sprite_frames.get_animation_loop(&"flow") and caryptis_visual.is_playing(), "Caryptis needs a seamless 32-frame sprite loop")
	var first_frame := caryptis_visual.frame
	var first_body_rotation := caryptis_visual.rotation
	var eye: ColorRect = hotspots.find_child("CaryptisEye", true, false) as ColorRect
	assert(eye != null and (eye.material as ShaderMaterial).shader == load("res://shaders/fishing_caryptis_eye.gdshader"), "Caryptis needs a separate pixel-art eye")
	var first_eye_look: Vector2 = (eye.material as ShaderMaterial).get_shader_parameter("eye_look")
	for spot in hotspots.get("_active"):
		if spot["kind"] == "caryptis":
			spot["eye_timer"] = 0.0
			spot["blink_timer"] = 0.0
	await get_tree().create_timer(0.17).timeout
	assert(caryptis_visual.frame != first_frame and caryptis_visual.rotation > first_body_rotation, "Caryptis body must rotate clockwise while its water frames animate")
	assert(is_zero_approx(eye.rotation), "Caryptis eye must stay upright while the body rotates")
	assert((eye.material as ShaderMaterial).get_shader_parameter("eye_look") != first_eye_look, "Caryptis should look in changing directions")
	assert(float((eye.material as ShaderMaterial).get_shader_parameter("blink")) > 0.0, "Caryptis should blink")
	var bonus: Dictionary = hotspots.call("get_fishing_bonus_at", center + Vector2(45, 0), center + Vector2(60, 0))
	assert(float(bonus.get("treasure_bonus", 0.0)) >= 0.25 and float(bonus.get("xp_multiplier", 0.0)) > 1.0, "Fishing within Caryptis must grant strong bonuses")
	var pulled: Vector2 = hotspots.call("apply_whirlpool_current", center + Vector2(50, 0), Vector2.ZERO, 0.2)
	assert(pulled.x < 0.0 and pulled.y > absf(pulled.x) * 2.0, "Caryptis should carry the boat clockwise around its eye")
	var outer_pull: Vector2 = hotspots.call("apply_whirlpool_current", center + Vector2(110, 0), Vector2.ZERO, 1.0 / 60.0)
	assert(outer_pull.y > 3.5 and absf(outer_pull.y) > absf(outer_pull.x) * 2.0, "Caryptis outer current should rotate more than pull inward")
	var small_spot_position := Vector2.ZERO
	for spot in hotspots.get("_active"):
		if spot["kind"] != "small":
			continue
		var small_position: Vector2 = spot["position"]
		var small_visual: AnimatedSprite2D = spot["visual"]
		assert(small_visual.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and small_visual.sprite_frames.get_frame_count(&"flow") == 32, "Small hotspots should use the pixel-art loop")
		shore_safe = false
		for layer in hotspots.get("_water_layers"):
			var cell: Vector2i = layer.local_to_map(layer.to_local(small_position))
			if hotspots.call("_has_clearance", layer, cell, 4):
				shore_safe = true
		assert(shore_safe, "Small hotspots must remain away from shore")
		small_spot_position = small_position
		var small_pull: Vector2 = hotspots.call("apply_whirlpool_current", small_position + Vector2(20, 0), Vector2.ZERO, 1.0 / 60.0)
		assert(small_pull.y > 3.5 and absf(small_pull.y) > absf(small_pull.x) * 2.0, "Small whirlpools should rotate the boat")
		break
	assert(small_spot_position != Vector2.ZERO, "No small whirlpool remains to test stamina")
	var small_drain := float(hotspots.call("get_stamina_drain_at", small_spot_position))
	var large_drain := float(hotspots.call("get_stamina_drain_at", center + Vector2(110, 0)))
	assert(small_drain > 0.0 and large_drain >= small_drain * 3.0, "Caryptis should drain much more stamina than a small hotspot")
	var travel := world.get_node("BoatTravel")
	travel.call("_set_boating", true)
	player.global_position = center + Vector2(110, 0)
	player.set("current_stamina", 80.0)
	Input.action_press(&"move_right")
	player.call("_handle_boat_movement", 0.5)
	Input.action_release(&"move_right")
	var stamina_after_steering := float(player.get("current_stamina"))
	assert(is_equal_approx(stamina_after_steering, 80.0 - large_drain * 0.5), "Steering in Caryptis should spend stamina")
	player.call("_handle_boat_movement", 0.5)
	assert(is_equal_approx(float(player.get("current_stamina")), stamina_after_steering), "Hands off the controls should not spend stamina in the current")
	player.global_position = small_spot_position
	player.set("current_stamina", 80.0)
	Input.action_press(&"move_right")
	player.call("_handle_boat_movement", 0.5)
	Input.action_release(&"move_right")
	assert(is_equal_approx(float(player.get("current_stamina")), 80.0 - small_drain * 0.5), "Steering in a small hotspot should spend less stamina")
	var boat_position := center + Vector2(110, 0)
	var boat_velocity := Vector2.ZERO
	for step in range(6 * 60):
		boat_velocity = boat_velocity.move_toward(Vector2.ZERO, 210.0 / 60.0)
		boat_velocity = hotspots.call("apply_whirlpool_current", boat_position, boat_velocity, 1.0 / 60.0)
		boat_position += boat_velocity / 60.0
	assert(boat_position.distance_to(center) > 40.0 and boat_position.distance_to(center) < 180.0, "The boat should remain fishable in Caryptis for several seconds")
	assert(absf((boat_position - center).angle()) > 0.5, "The boat should travel around Caryptis")
	var bobber: Vector2 = hotspots.call("advance_bobber_in_whirlpool", center + Vector2(50, 0), 0.2)
	assert(bobber.distance_to(center) < 50.0, "Caryptis should draw the bobber inward")
	assert(bobber.y > center.y, "The bobber should orbit in the same direction as the boat and shader")
	await get_tree().process_frame
	hotspots.call("apply_whirlpool_current", center, Vector2.ZERO, 0.1)
	await get_tree().process_frame
	assert(not bool(player.get("alive")), "Caryptis eye must be lethal")
	var cutscene: CanvasLayer = player.get("_death_cutscene") as CanvasLayer
	assert(cutscene != null and String(cutscene.get("death_message")) == "You died by the same stuff, that people drink", "Water death needs its own message")
	assert(String(load("res://scripts/death_cutscene.gd").new().get("death_message")) == "You died, but if your dead, how can you read this!?", "Ordinary death message changed")
	print("CARYPTIS_SMOKE_TEST_OK")
	get_tree().quit(0)
