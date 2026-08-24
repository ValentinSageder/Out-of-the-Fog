extends Node

const LORE_NPC_SCRIPT := preload("res://scripts/lore_npc.gd")
const WIND_SLIME_SCENE := preload("res://scenes/Enemies/slime1_craftpix.tscn")
const PLAYER_SCRIPT := preload("res://scripts/player.gd")

func _ready() -> void:
	var lore_npc := LORE_NPC_SCRIPT.new()
	add_child(lore_npc)
	await get_tree().process_frame

	var dialogue_panel := lore_npc.get("_dialogue_panel") as PanelContainer
	assert(dialogue_panel != null, "Lore dialogue panel was not created")
	var visible_rect := get_viewport().get_visible_rect()
	var panel_rect := dialogue_panel.get_global_rect()
	assert(panel_rect.position.y >= 0.0 and panel_rect.end.y <= visible_rect.end.y, "Lore dialogue extends outside the viewport")
	var dialogue_scroll: ScrollContainer = null
	for descendant in dialogue_panel.find_children("*", "ScrollContainer", true, false):
		dialogue_scroll = descendant as ScrollContainer
		break
	assert(dialogue_scroll != null, "Lore dialogue has no scrollable text body")
	assert(dialogue_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO, "Lore dialogue text cannot scroll")
	var primary_button := lore_npc.get("_primary_button") as Button
	assert(primary_button != null and primary_button.get_global_rect().end.y <= panel_rect.end.y, "Lore dialogue action is outside its panel")
	var crest := lore_npc.get("_dialogue_crest") as TextureRect
	var divider := lore_npc.get("_dialogue_divider") as TextureRect
	var quest_seal := lore_npc.get("_quest_seal") as TextureRect
	assert(crest != null and crest.texture is AtlasTexture, "Lore dialogue has no custom keeper crest")
	assert(divider != null and divider.texture is AtlasTexture, "Lore dialogue has no pixel-art story divider")
	assert(quest_seal != null and quest_seal.texture is AtlasTexture, "Lore dialogue has no pixel-art quest seal")
	assert((crest.texture as AtlasTexture).filter_clip, "Lore crest can bleed into neighbouring atlas cells")

	var slime := WIND_SLIME_SCENE.instantiate()
	add_child(slime)
	await get_tree().process_frame
	var sprite := slime.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var body_hitbox := slime.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var attack_hitbox := slime.get_node_or_null("enemy_hitbox/CollisionShape2D") as CollisionShape2D
	assert(sprite != null and body_hitbox != null and attack_hitbox != null, "Scaled slime is missing its sprite or combat hitboxes")
	var expected_center_y := 2.0 * sprite.scale.y
	assert(is_equal_approx(body_hitbox.position.y, expected_center_y), "Slime body hitbox is not aligned to its scaled sprite")
	assert(is_equal_approx(attack_hitbox.position.y, expected_center_y), "Slime attack hitbox is not aligned to its scaled sprite")

	var player := PLAYER_SCRIPT.new()
	var potion_preview := player.call("_get_inventory_potion_preview_texture", "small_heal_potion") as AtlasTexture
	assert(potion_preview != null and potion_preview.filter_clip, "Potion reward preview can bleed into neighbouring atlas pixels")

	lore_npc.queue_free()
	slime.queue_free()
	player.free()
	print("LORE_UI_AND_SLIME_ALIGNMENT_SMOKE_TEST_OK")
	get_tree().quit(0)
