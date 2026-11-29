extends Node

const RELIC_SCENE := preload("res://scenes/Enemies/unholy_relic.tscn")
const RELIC_SCRIPT := preload("res://scripts/unholy_relic.gd")


func _ready() -> void:
	var relic := RELIC_SCENE.instantiate()
	add_child(relic)
	relic.set_physics_process(false)
	var sprite := relic.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var frames := sprite.sprite_frames
	assert(frames.get_frame_count(&"spin") == 5, "The body loop must still have five frames")
	assert(frames.get_frame_count(&"death") == 12, "The new death animation must have 12 frames")
	assert(not frames.get_animation_loop(&"death"), "Death must play once")
	for index in range(12):
		var frame := frames.get_frame_texture(&"death", index) as AtlasTexture
		assert(frame.region.position.x == float((index + 5) * 32), "Death frames must use Aseprite frames 6-17 in order")
	var sword_frames: Array = relic.get("_sword_frames")
	assert(sword_frames.size() == 15, "Sword animation must keep all 15 frames")
	assert((sword_frames[0] as AtlasTexture).region.position.x == 17.0 * 32.0, "Sword animation must start at Aseprite frame 18")
	assert((sword_frames[-1] as AtlasTexture).region.position.x == 31.0 * 32.0, "Sword animation must end at Aseprite frame 32")
	assert(RELIC_SCRIPT.SWORD_HOLD_FRAME == 22, "The held sword must remain Aseprite frame 23")
	var finished_state := {"value": false}
	sprite.animation_finished.connect(func() -> void: finished_state["value"] = true)
	relic.call("_set_phase", 2)
	sprite.rotation = 1.0
	var dealt: int = relic.take_damage({"base_damage": relic.current_health + 100,
		"team_tag": &"player", "knockback": 0.0})
	assert(dealt > 0 and not relic.alive, "A lethal player hit must start the death state")
	assert(sprite.animation == &"death" and sprite.is_playing(), "Death animation must start immediately")
	assert(is_zero_approx(sprite.rotation), "Death animation must not inherit the spin rotation")
	assert(sprite.modulate == Color.WHITE, "Death animation must not inherit the exposed tint")
	assert(not relic.get_node("healthbar").visible and not relic.get_node("BossName").visible, "Death HUD must disappear")
	assert(relic.collision_layer == 0 and relic.collision_mask == 0, "Dead relic must not collide")
	await get_tree().create_timer(0.55).timeout
	assert(is_instance_valid(relic), "Relic must remain until the death animation ends")
	assert(sprite.frame > 0 and sprite.frame < 11, "The death animation must progress")
	await get_tree().create_timer(0.85).timeout
	assert(bool(finished_state["value"]), "Death animation must reach its final frame")
	assert(not is_instance_valid(relic), "Relic must despawn only after death animation finishes")
	print("UNHOLY_RELIC_DEATH_SMOKE_TEST_OK")
	get_tree().quit(0)
