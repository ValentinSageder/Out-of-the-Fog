extends Node2D

const WORLD_SCENE := preload("res://scenes/World/World.tscn")
const FISHING_LOOT := preload("res://scripts/fishing_loot.gd")
const FISHING_BAIT := preload("res://scripts/fishing_bait.gd")
const FISHING_PROGRESSION := preload("res://scripts/fishing_progression.gd")
const CRAFTING_RECIPES := preload("res://scripts/crafting_recipes.gd")

func _ready() -> void:
	var world := WORLD_SCENE.instantiate() as Node2D
	add_child(world)
	var player := world.get_node("ysort/player") as CharacterBody2D
	var world_camera := player.get_node("world_camera") as Camera2D
	player.set("_disable_save_for_tests", true)
	player.set("fishing_level", 1)
	player.set("fishing_xp", 0)
	var catches_before := int(player.get("fishing_successful_catches"))
	assert((FISHING_BAIT.get_icon("bait_nebelmade") as AtlasTexture).region == Rect2(0, 0, 32, 32), "First bait icon is missing")
	for bait_index in range(FISHING_BAIT.BAITS.size()):
		var bait: Dictionary = FISHING_BAIT.BAITS[bait_index]
		assert((FISHING_BAIT.get_icon(String(bait["id"])) as AtlasTexture).region.position.x == bait_index * 32, "Bait artwork does not match its type")
		assert(not FISHING_BAIT.get_item_template(String(bait["id"])).is_empty(), "Bait is missing its inventory item")
	assert(int(player.call("_get_shop_item_price", "bait_nebelmade", FISHING_BAIT.get_item_template("bait_nebelmade"))) == 18, "Bait has no shop price")
	assert(absf(FISHING_LOOT.get_treasure_chance(0, false, false, 0.12) - 0.27) < 0.001, "Gold bait does not raise treasure chance")
	assert(absf(FISHING_PROGRESSION.sea_creature_chance(1, false, 0.08) - 0.14) < 0.001, "Crab bait does not raise sea creature chance")
	assert(FISHING_PROGRESSION.bite_wait_seconds(RandomNumberGenerator.new(), 50, true, 0.1) >= 3.0, "Bait broke the three-second bite minimum")
	var nebelmade_before := int(player.call("_get_inventory_item_count", "bait_nebelmade"))
	player.set("active_fishing_bait_id", "")
	player.call("add_inventory_loot", "bait_nebelmade", 2, false)
	player.call("select_mobile_item_slot", 8)
	assert(int(player.call("get_mobile_selected_item_slot")) == 8 and int((player.call("get_mobile_bait_slot") as Dictionary).get("count", 0)) == nebelmade_before + 2, "Bait has no usable hotbar slot")
	player.call("request_mobile_use_item")
	assert(String(player.call("get_active_fishing_bait_id")) == "bait_nebelmade", "Use Item did not attach bait")
	player.call("request_mobile_use_item")
	assert(String(player.call("get_active_fishing_bait_id")).is_empty(), "Use Item did not remove bait")
	player.call("request_mobile_use_item")
	assert(String(player.call("get_active_fishing_bait_id")) == "bait_nebelmade" and int(player.call("_get_inventory_item_count", "bait_nebelmade")) == nebelmade_before + 2, "Selecting bait consumed it too early")
	player.call("select_mobile_item_slot", 1)
	var water := world.get_node("water") as TileMapLayer
	var better_water := world.get_node("water_better") as TileMapLayer
	var travel := world.get_node("BoatTravel")
	var grass_spawner := world.get_node("ysort/GrassSlimeSpawner")
	var hotspots := world.get_node("FishingHotspots")
	var shoreline := world.get_node("WaterShoreline") as Node2D
	var house := world.get_node("ysort/ForgottenValleyHouse")
	assert(player != null and water != null and better_water != null and travel != null and hotspots != null and shoreline != null and house != null and grass_spawner != null)
	for action in [&"move_left", &"move_right", &"move_up", &"move_down", &"hud_nav_prev", &"hud_nav_next"]:
		for binding in InputMap.action_get_events(action):
			if binding is InputEventKey:
				var binding_key := binding as InputEventKey
				assert(not [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN].has(binding_key.keycode) and not [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN].has(binding_key.physical_keycode), "Arrow key still conflicts with desktop hotbar")
	assert(int(shoreline.call("get_edge_pixel_count")) > 0 and (shoreline.get_node("PixelShoreline") as Sprite2D).texture != null, "Painted water has no clean shoreline overlay")
	var shore_image := (shoreline.get_node("PixelShoreline") as Sprite2D).texture.get_image()
	var caustics := shoreline.get_node("WaterCaustics") as Sprite2D
	assert(caustics.texture != null and caustics.material is ShaderMaterial, "Water caustics animation is missing")
	var coast_mask := caustics.texture.get_image()
	assert(coast_mask.get_size() == shore_image.get_size(), "Coast fade does not align with the shoreline")
	var found_edge := false
	var found_mid_fade := false
	var found_open_water := false
	for shore_y in range(coast_mask.get_height()):
		for shore_x in range(coast_mask.get_width()):
			var shore_alpha := shore_image.get_pixel(shore_x, shore_y).a
			var caustic_alpha := coast_mask.get_pixel(shore_x, shore_y).a
			if shore_alpha > 0.4:
				assert(caustic_alpha < 0.01, "Caustic lines cross the coast")
				found_edge = true
			if caustic_alpha > 0.2 and caustic_alpha < 0.8:
				found_mid_fade = true
			if caustic_alpha > 0.99:
				found_open_water = true
			if found_edge and found_mid_fade and found_open_water:
				break
		if found_edge and found_mid_fade and found_open_water:
			break
	assert(found_edge and found_mid_fade and found_open_water, "Animated lines need a gradual fade between coast and open water")
	var world_hotspots: Array = hotspots.call("get_active_positions")
	assert(world_hotspots.size() >= 2, "Several small hotspots should spawn on the painted World water")
	assert((hotspots.get("_large_candidates") as Array).size() > 0, "The broad lake has no Caryptis spawn candidates")
	for hotspot_position in world_hotspots:
		assert(bool(travel.call("_is_water_at", hotspot_position)), "World hotspot spawned off water")
	assert(player.global_position.distance_to(Vector2(8, 36)) < 1.0, "Player did not spawn in front of the house")
	assert(world_camera.zoom.is_equal_approx(Vector2(2.55, 2.55)), "Land camera did not start closer")
	assert(String(house.get("room_scene")) == "res://scenes/dungeon_1.tscn", "House does not lead to the dungeon")
	assert(house.get_node("Door/DoorTrigger") is CollisionShape2D, "House door has no trigger")
	await get_tree().physics_frame
	assert(not bool(player.call("is_in_boat")), "House spawn is inside the water")
	var mobile_slots: Array = player.call("get_mobile_item_slots")
	assert(mobile_slots.size() == 2, "Six crafting points are still occupied by regular hotbar items")
	var fish_before := int(player.call("_get_inventory_item_count", "fish_sonnendublone"))
	var gold_bait_before := int(player.call("_get_inventory_item_count", "bait_goldflocke"))
	player.call("add_inventory_loot", "fish_sonnendublone", 1, false)
	player.call("select_mobile_item_slot", 2)
	var crafting_table := player.get_node("HUD/CraftingTable") as Control
	assert(crafting_table.visible and get_tree().paused, "Tapping a crafting point did not open the crafting table")
	var grid_node := crafting_table.find_child("CraftingGrid3x2", true, false) as GridContainer
	assert(grid_node != null and grid_node.columns == 3 and grid_node.get_child_count() == 6, "Crafting table is not a 3x2 grid")
	crafting_table.call("_select_recipe", CRAFTING_RECIPES.RECIPES[2])
	assert(not (crafting_table.find_child("CraftButton", true, false) as Button).disabled, "Owned ingredients did not enable crafting")
	crafting_table.call("_on_craft_pressed")
	assert(int(player.call("_get_inventory_item_count", "fish_sonnendublone")) == fish_before and int(player.call("_get_inventory_item_count", "bait_goldflocke")) == gold_bait_before + 2, "Crafting did not exchange the ingredient for bait")
	player.call("choose_mobile_equipment", 8, "bait_goldflocke")
	assert(String(player.call("get_active_fishing_bait_id")) == "bait_goldflocke", "Bait picker did not switch to crafted bait")
	player.call("choose_mobile_equipment", 8, "bait_nebelmade")
	var crab_before := int(player.call("_get_inventory_item_count", "bait_krabbenstueck"))
	player.call("add_inventory_loot", "fish_grauschlund", 1, false)
	player.call("add_inventory_loot", "mushroom_schleimpilz", 1, false)
	crafting_table.call("_select_ingredient", "fish_grauschlund")
	crafting_table.call("_on_slot_pressed", 0)
	crafting_table.call("_select_ingredient", "mushroom_schleimpilz")
	crafting_table.call("_on_slot_pressed", 1)
	assert(CRAFTING_RECIPES.find_recipe(player.call("get_crafting_hotbar_grid")).get("output", "") == "bait_krabbenstueck", "Manual 3x2 placement did not match a recipe")
	crafting_table.call("_on_craft_pressed")
	assert(int(player.call("_get_inventory_item_count", "bait_krabbenstueck")) == crab_before + 2, "Manual crafting did not create bait")
	player.call("_close_crafting_menu")
	assert(not get_tree().paused and not crafting_table.visible, "Crafting table did not close cleanly")
	assert(String((mobile_slots[0] as Dictionary).get("id")) == "fishing_rod" and not String((mobile_slots[1] as Dictionary).get("id")).is_empty(), "Mobile quickbar is missing the fishing rod or weapon")
	assert((mobile_slots[0] as Dictionary).get("icon") is Texture2D, "Fishing rod has no hotbar image")
	var rod_choices: Array = player.call("get_mobile_equipment_choices", 0)
	assert(rod_choices.size() >= 2 and String((rod_choices[1] as Dictionary).get("id")) == "fishing_rod_silver", "Second fishing rod design is missing")
	assert((mobile_slots[1] as Dictionary).get("icon") is Texture2D, "Equipped weapon has no hotbar image")
	assert((player.get("_top_right_hud") as HBoxContainer).get_child_count() == 2, "The blue menu book is still visible")
	assert((player.get("_inventory_overlay") as Node).find_child("InventoryMenuButton", true, false) != null, "Inventory has no way to open the menu")
	for y in range(7):
		for x in range(10, 18):
			water.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
	assert(bool(hotspots.call("place_hotspot_at", Vector2(188, 82))), "Could not place a hotspot on painted water")
	player.global_position = Vector2(168, 8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(bool(player.call("is_in_boat")), "Water did not put the player in the boat")
	await get_tree().create_timer(0.45).timeout
	assert(world_camera.zoom.x < 2.3 and world_camera.zoom.x > 1.9, "Boat camera did not zoom out smoothly")
	assert(int(player.call("get_mobile_selected_item_slot")) == 0, "Boat did not select the fishing rod")
	assert(player.collision_mask & 16 == 0, "Boat is still blocked by water")
	player.set("current_dir", "down")
	player.call("request_mobile_use_item")
	await get_tree().create_timer(0.65).timeout
	assert(travel.get("_bobber") is FishingBobber, "Boat attack did not cast the fishing bobber")
	var line_points: PackedVector2Array = travel.call("_get_line_points")
	assert(line_points.size() == 2, "Fishing line is missing")
	assert(line_points[0].distance_to(travel.to_local(player.global_position + Vector2(0.0, -10.0))) < 0.1, "Fishing line does not start at the boat")
	assert(line_points[1].distance_to(travel.to_local((travel.get("_bobber") as FishingBobber).global_position)) < 0.1, "Fishing line does not reach the bobber")
	var throw_line: PackedVector2Array = travel.call("_get_render_line_points")
	assert(throw_line.size() == 17 and throw_line[0].distance_to(line_points[0]) < 0.1 and throw_line[16].distance_to(line_points[1]) < 0.1, "Throw line must connect the boat and flying bobber")
	assert(throw_line[8].distance_to(line_points[0].lerp(line_points[1], 0.5)) > 1.0, "Throw line has no visible casting arc")
	assert(bool(travel.get("_cast_hotspot")), "Cast target did not activate the hotspot bonus")
	await get_tree().create_timer(0.9).timeout
	assert(int(player.call("_get_inventory_item_count", "bait_nebelmade")) == nebelmade_before + 1 and String((travel.get("_cast_bait") as Dictionary).get("id", "")) == "bait_nebelmade", "Water cast did not consume one selected bait")
	assert((travel.get("_bobber") as FishingBobber).global_position.distance_to(Vector2(188, 82)) < 20.0, "Whirlpool did not draw the landed bobber inward")
	assert((travel.get("_bobber") as FishingBobber).global_position.distance_to(travel.get("_cast_target")) < 0.1, "Fishing target did not follow the drifting bobber")
	travel.call("_begin_bite")
	assert(travel.get("_approach_sprite") is AnimatedSprite2D and not bool(travel.get("_bite_active")), "Fish should swim toward the bobber before CATCH")
	await get_tree().create_timer(1.1).timeout
	assert(bool(travel.get("_bite_active")) and (travel.get("_bobber") as FishingBobber).is_catching(), "CATCH did not follow the approaching fish")
	player.call("_start_primary_attack")
	assert(int(player.get("fishing_successful_catches")) == catches_before + 1, "Reeling did not grant a catch")
	assert(int(player.get("fishing_xp")) > 0 or int(player.get("fishing_level")) > 1, "A successful catch did not grant Fishing XP")
	if not String(travel.get("_last_catch_id")).is_empty():
		assert(int(player.call("_get_inventory_item_count", String(travel.get("_last_catch_id")))) > 0, "Caught item did not reach inventory")
	player.global_position = Vector2(10000, 8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(not bool(player.call("is_in_boat")), "Player did not leave the boat on land")
	await get_tree().create_timer(0.45).timeout
	assert(world_camera.zoom.x > 2.2, "Land camera did not zoom back in")
	assert(player.collision_mask & 16 != 0, "Land movement does not block water")
	for y in range(7):
		for x in range(40, 48):
			better_water.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
	player.global_position = Vector2(648, 8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(bool(player.call("is_in_boat")), "Waterbetter did not put the player in the boat")
	player.set("current_dir", "down")
	player.call("_start_primary_attack")
	await get_tree().create_timer(0.65).timeout
	assert(travel.get("_bobber") is FishingBobber, "Waterbetter did not allow casting")
	travel.call("_begin_bite")
	await get_tree().create_timer(1.1).timeout
	player.call("_start_primary_attack")
	assert(int(player.get("fishing_successful_catches")) == catches_before + 2, "Waterbetter did not grant a catch")
	if not String(travel.get("_last_catch_id")).is_empty():
		assert(int(player.call("_get_inventory_item_count", String(travel.get("_last_catch_id")))) > 0, "Waterbetter loot did not reach inventory")
	await get_tree().create_timer(0.3).timeout
	player.call("_start_primary_attack")
	await get_tree().create_timer(0.65).timeout
	assert(travel.get("_bobber") is FishingBobber, "Pre-bite cast did not create a bobber")
	player.call("_start_primary_attack")
	await get_tree().create_timer(0.3).timeout
	assert(travel.get("_bobber") == null, "Pre-bite bobber could not be manually reeled in")
	assert(int(player.get("fishing_successful_catches")) == catches_before + 2, "Early reel granted loot")
	player.call("_start_primary_attack")
	await get_tree().create_timer(0.65).timeout
	travel.call("_begin_bite")
	await get_tree().create_timer(3.5).timeout
	assert(int(player.get("fishing_successful_catches")) == catches_before + 2, "Missed bite granted loot")
	assert(travel.get("_bobber") is FishingBobber, "Missed bite removed the resting bobber")
	player.call("_start_primary_attack")
	await get_tree().create_timer(0.3).timeout
	assert(travel.get("_bobber") == null, "Manual reel did not clear the bobber")
	for entry in FISHING_LOOT.CATCHES:
		player.call("add_inventory_loot", String(entry["id"]), 1, false)
	var visible_inventory: Array = player.get("_inventory_view_indices")
	var inventory_slots: Array = player.get("_inventory_slot_buttons")
	assert(inventory_slots.size() >= visible_inventory.size(), "Fishing loot exceeded visible inventory slots")
	player.global_position = Vector2(10000, 8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(not bool(player.call("is_in_boat")), "Player did not leave the Waterbetter boat")
	player.global_position = Vector2(8, 36)
	await get_tree().physics_frame
	var door_collision := player.move_and_collide(Vector2(0, -66))
	assert(door_collision == null, "House entrance is blocked")
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(bool(house.get("_transition_started")), "Touching the house door did not enter the dungeon")
	var dungeon := (load("res://scenes/dungeon_1.tscn") as PackedScene).instantiate()
	var exit_shape := dungeon.get_node_or_null("ground/cliff/ysort/path_1_transition_point/CollisionShape2D") as CollisionShape2D
	assert(exit_shape != null and not exit_shape.disabled, "Dungeon exit back to the house is disabled")
	dungeon.free()
	print("WORLD_BOAT_HOUSE_SMOKE_TEST_OK")
	get_tree().quit(0)
