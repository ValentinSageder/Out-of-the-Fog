extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame

	player.equipped_items["wither_heal_rune_slot"] = "wither_heal_rune"
	player.equipped_items["wither_shield_rune_slot"] = "wither_shield_rune"
	player.call("_refresh_wither_rune_state")
	assert(bool(player.call("_has_wither_heal_shield_combo")), "Heal and shield runes did not form the visual combo")
	player.call("_trigger_wither_dash_visuals", false)

	var combo := player.get_node_or_null("heali") as Node2D
	assert(combo != null, "Combined heali animation was not created")
	var player_sprite := player.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	assert(player_sprite != null and combo.position.is_equal_approx(player_sprite.position), "Combined heali animation is not centered on the player sprite")
	assert(combo.scale.is_equal_approx(Vector2(2.6, 2.6)), "Combined heali animation does not surround the player")
	assert(player.get_node_or_null("unholy_heal_anim") == null, "Separate heal animation appeared during the combo")
	assert(player.get_node_or_null("unholy_protection_anim") == null, "Separate shield animation appeared during the combo")
	assert(bool(player.call("_has_wither_heal_visual_active")), "Heali does not count as the active heal effect")
	assert(bool(player.call("_has_wither_shield_visual_active")), "Heali does not count as the active shield effect")
	var combo_sprite := combo.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	assert(combo_sprite != null and combo_sprite.is_playing(), "Combined heali animation is not playing")
	var combo_texture := combo_sprite.sprite_frames.get_frame_texture(&"default", 0) as AtlasTexture
	assert(combo_texture != null and combo_texture.atlas.resource_path.ends_with("heali.png"), "Combined animation does not use heali.png")

	print("UNHOLY_HEALI_COMBO_SMOKE_TEST_OK")
	get_tree().quit(0)
