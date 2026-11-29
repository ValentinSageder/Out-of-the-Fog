extends SceneTree

const BOBBER_SCRIPT := preload("res://scripts/fishing_bobber.gd")
const CHARACTER_SCRIPT := preload("res://scripts/fishing_character.gd")

var failures := 0

func _init() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	var bobber := BOBBER_SCRIPT.new()
	root.add_child(bobber)
	await process_frame
	var bobber_sprite := bobber.get_node("Bobber") as AnimatedSprite2D
	_check(bobber_sprite.sprite_frames.get_frame_count(&"cast") == 1, "Only the hook frame belongs to the cast")
	_check(bobber_sprite.sprite_frames.get_frame_count(&"float") == 5, "Floating bobber needs its ripple frames")
	_check(bobber_sprite.sprite_frames.get_frame_count(&"submerged") == 1, "Bite needs the blue submerged frame")
	_check(bobber_sprite.sprite_frames.get_animation_loop(&"float"), "The bobber must float until a bite or reel")
	_check(
		(bobber_sprite.sprite_frames.get_frame_texture(&"cast", 0) as AtlasTexture).region.position == Vector2(288, 16),
		"Cast must use the hook frame in the lower row"
	)
	_check((bobber_sprite.sprite_frames.get_frame_texture(&"submerged", 0) as AtlasTexture).region.position == Vector2(336, 16), "Bite must submerge the blue bobber")
	_check(bobber.get_node_or_null("Attention") == null, "The old double-exclamation alert must be removed")
	bobber.cast()
	await create_timer(0.15).timeout
	_check(bobber.is_casting(), "Hook frame must remain visible throughout the cast arc")
	bobber.land()
	_check(bobber.is_resting(), "Bobber must float after landing")
	_check(bobber_sprite.animation == &"float", "Bobber must switch to floating frames after landing")
	bobber.trigger_catch()
	_check(bobber.is_catching(), "Bite must become active")
	_check(bobber_sprite.animation == &"submerged", "Bobber must sink at the bite")
	bobber.end_bite()
	_check(bobber.is_resting(), "Missed bite must return to floating")

	var character := CHARACTER_SCRIPT.new()
	root.add_child(character)
	await process_frame
	var character_sprite := character.get_sprite()
	_check(character_sprite.sprite_frames.get_frame_count(&"front") == 3, "Front must have three frames")
	_check(character_sprite.sprite_frames.get_frame_count(&"side") == 3, "Side must have three frames")
	_check(character_sprite.sprite_frames.get_frame_count(&"back") == 1, "Back must have one frame")
	_check(character_sprite.sprite_frames.get_animation_speed(&"front") > character_sprite.sprite_frames.get_animation_speed(&"side"), "Front must be faster than side")
	_check(character_sprite.sprite_frames.get_animation_speed(&"front") <= 3.0, "Front movement must be slow")
	_check(character_sprite.speed_scale == 1.0, "Character animation must not be sped up twice")
	character.play_cast_motion()
	_check(not character_sprite.is_playing(), "Cast windup must pause the normal cycle")
	await create_timer(0.45).timeout
	_check(character_sprite.scale.distance_to(Vector2.ONE) < 0.01, "Cast pose must settle back to normal")
	character.set_facing(2) # FishingCharacter.Facing.BACK
	_check(not character_sprite.is_playing(), "Back view must stay still")

	if failures == 0:
		print("FISHING_ASSET_ANIMATION_TEST_OK: bobber without exclamations and character directional frames")
	quit(1 if failures else 0)
