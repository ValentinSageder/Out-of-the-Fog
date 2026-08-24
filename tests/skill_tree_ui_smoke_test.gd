extends Node

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const LORE_NPC_SCRIPT := preload("res://scripts/lore_npc.gd")
const SWORDSMASTER_NPC_SCRIPT := preload("res://scripts/swordsmaster_npc.gd")
const EXPECTED_ICON_IDS := [
	"CORE", "HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT",
	"ATTACK_SPEED", "CRIT_DAMAGE", "TRUE_DEFENSE", "STAMINA", "REGENERATION",
]

func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	var hud_root := CanvasLayer.new()
	add_child(hud_root)
	player.set("_hud_root", hud_root)
	player.call("_setup_skill_tree_ui")

	for skill_id in EXPECTED_ICON_IDS:
		var icon := player.call("_get_skill_tree_icon_texture", skill_id) as AtlasTexture
		assert(icon != null and icon.atlas != null, "%s has no Skill Tree pixel-art icon" % skill_id)
		assert(icon.region.size.x > 300.0 and icon.region.size.y > 300.0, "%s atlas region is cropped incorrectly" % skill_id)

	var core_stage_regions: Array[Rect2] = []
	for stage_value in range(1, 6):
		var stage_icon := player.call("_get_core_stage_icon_texture", stage_value) as AtlasTexture
		assert(stage_icon != null and stage_icon.atlas != null, "Core stage %d has no unique pixel-art design" % stage_value)
		assert(not stage_icon.region in core_stage_regions, "Core stage %d reuses another stage's atlas cell" % stage_value)
		core_stage_regions.append(stage_icon.region)

	var graph := player.get("_skill_tree_graph") as Control
	var content := player.get("_skill_tree_content") as Control
	var skill_tree_panel := player.get("_skill_tree_panel") as PanelContainer
	var core_button := player.get("_center_node_button") as Button
	var overlay := player.get("_skill_tree_overlay") as ColorRect
	assert(graph != null and graph.custom_minimum_size.x >= 4300.0, "Skill Tree canvas is too narrow for twenty ranks")
	assert(content != null and content.get_child_count() > 0, "Skill Tree content layer was not created")
	assert(skill_tree_panel.get_theme_stylebox("panel") is StyleBoxFlat, "Skill Tree window has no clean pixel-art panel frame")
	var pixel_ui_button_found := false
	for descendant in skill_tree_panel.find_children("*", "Button", true, false):
		var descendant_button := descendant as Button
		if descendant_button != null and descendant_button.text == "Center [R]":
			pixel_ui_button_found = descendant_button.get_theme_stylebox("normal") is StyleBoxTexture
			break
	assert(pixel_ui_button_found, "Skill Tree controls are missing their custom pixel-art frames")
	assert(core_button.get_theme_stylebox("normal") is StyleBoxEmpty, "Crystal core still has a circular button frame")
	assert(overlay.z_index == 0, "Skill Tree overlay is using a z-index that can cover its own controls")
	var world_hud := PanelContainer.new()
	hud_root.add_child(world_hud)
	player.set("_hud_panel", world_hud)
	player.call("_set_skill_tree_world_hud_visible", false)
	assert(not world_hud.visible, "World HUD remains visible over the Skill Tree")
	player.call("_set_skill_tree_world_hud_visible", true)
	assert(world_hud.visible, "World HUD visibility was not restored after closing the Skill Tree")
	player.set("_hud_panel", null)

	var path_nodes: Dictionary = player.get("_skill_nodes_by_id")
	var path_titles: Dictionary = player.get("_skill_path_title_labels")
	var path_root_labels: Dictionary = player.get("_skill_path_root_labels")
	for skill_id in ["HEALTH", "ATTACK", "DEFENSE", "SPEED", "CRIT"]:
		var nodes := path_nodes.get(skill_id, []) as Array
		assert(nodes.size() == 20, "%s path does not contain twenty ranks" % skill_id)
		var first_node := nodes[0] as Button
		var fruit_node := nodes[-1] as Button
		assert(first_node.custom_minimum_size == Vector2(54.0, 54.0), "%s early ranks are not branch knots" % skill_id)
		assert(first_node.get_node_or_null("SkillIcon") == null, "%s symbol appears before the rank-20 fruit" % skill_id)
		assert(fruit_node.custom_minimum_size == Vector2(108.0, 108.0), "%s rank-20 fruit is not visually distinct" % skill_id)
		assert(fruit_node.get_node_or_null("SkillIcon") is TextureRect, "%s rank-20 fruit has no pixel-art symbol" % skill_id)
		assert(fruit_node.get_node_or_null("SkillCaption") is Label, "%s rank-20 fruit has no MAX caption" % skill_id)
		assert(path_titles.get(skill_id, null) is Label, "%s path has no readable heading" % skill_id)
		assert(path_root_labels.get(skill_id, null) is Label, "%s path has no near-core route tag" % skill_id)

	var crown_bark := player.get("_skill_outer_ring_bark") as Line2D
	var crown_vine := player.get("_skill_outer_ring_vine") as Line2D
	assert(crown_bark != null and crown_bark.closed and crown_bark.points.size() >= 128, "Outer skills are not joined by a complete bark crown")
	assert(crown_vine != null and crown_vine.closed, "Outer skill crown has no living vine layer")

	var scroll := player.get("_skill_tree_scroll") as ScrollContainer
	assert(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "Skill Tree horizontal scrollbar is visible")
	assert(scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_SHOW_NEVER, "Skill Tree vertical scrollbar is visible")
	overlay.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	scroll.scroll_horizontal = 1000
	scroll.scroll_vertical = 1000
	await get_tree().process_frame
	var pan_before := Vector2(scroll.scroll_horizontal, scroll.scroll_vertical)
	player.call("_sync_skill_tree_pan_position")
	player.call("_pan_skill_tree_by", Vector2(-80.0, -45.0))
	assert(scroll.scroll_horizontal == int(pan_before.x) + 80 and scroll.scroll_vertical == int(pan_before.y) + 45, "Skill Tree drag movement is not one-to-one")

	var lifebloom := player.call("_get_inventory_item_template", "lifebloom_prism") as Dictionary
	assert(not lifebloom.is_empty() and float(lifebloom.get("mana_from_health_regen_ratio", 0.0)) == 0.05, "Lifebloom Prism does not convert 5% health regen")
	player.set("regeneration_skill_level", 10)
	var mana_regen_without_prism := float(player.call("_get_current_mana_regen_per_second"))
	var equipped: Dictionary = player.get("equipped_items")
	equipped["lifebloom_prism_slot"] = "lifebloom_prism"
	player.set("equipped_items", equipped)
	var mana_regen_with_prism := float(player.call("_get_current_mana_regen_per_second"))
	var expected_conversion := (float(player.call("_get_effective_regen_amount")) / 1.25) * 0.05
	assert(is_equal_approx(mana_regen_with_prism - mana_regen_without_prism, expected_conversion), "Lifebloom Prism mana conversion is calculated incorrectly")

	player.set("alive", true)
	player.set("_skill_tree_open", true)
	assert(not bool(player.call("_can_accept_world_input")), "World interaction remains active behind the Skill Tree")
	var lore_npc := LORE_NPC_SCRIPT.new()
	lore_npc.set("_player", player)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	right_click.pressed = true
	lore_npc.call("_input", right_click)
	assert(not bool(lore_npc.get("_dialogue_open")), "Friendly lore NPC opened behind the Skill Tree")
	var swordsmaster := SWORDSMASTER_NPC_SCRIPT.new()
	swordsmaster.set("_trade_player", player)
	assert(not bool(swordsmaster.call("request_trade_if_available", player)), "Swordsmaster trade opened behind the Skill Tree")
	player.set("_skill_tree_open", false)
	player.set("_inventory_menu_open", true)
	assert(not bool(player.call("_can_accept_world_input")), "World interaction remains active behind a menu")
	lore_npc.free()
	swordsmaster.free()

	hud_root.queue_free()
	player.free()
	print("SKILL_TREE_UI_SMOKE_TEST_OK")
	get_tree().quit(0)
