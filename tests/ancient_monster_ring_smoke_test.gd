extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const VILLAGER_SCRIPT := preload("res://scripts/town/villager_npc.gd")


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate()
	add_child(player)
	await get_tree().process_frame
	var template: Dictionary = player.call("_get_inventory_item_template", "ancient_monster_ring")
	assert(String(template.get("name", "")) == "Monster Ring", "Monster Ring lore name is missing")
	assert(String(template.get("category", "")) == "Dwarfen Treasure", "Monster Ring treasure category is missing")
	assert(String(template.get("description", "")).contains("Monsters do not fear their own kind."), "Monster Ring lore quote is missing")
	assert(String(template.get("description", "")).contains("the real monster was you"), "Monster Ring ending lore is missing")
	assert(String(template.get("equip_slot", "")) == "ancient_monster_ring_slot", "Ancient Monster Ring needs its own equipment slot")
	assert(int(template.get("accessory_rarity_tier", -1)) == 5, "Ancient Monster Ring must be Special rarity")
	player.inventory_items.append(template.merged({"count": 1}, true))
	player.equipped_items["ancient_monster_ring_slot"] = "ancient_monster_ring"
	player.call("_update_ancient_monster_ring_presence")
	assert(bool(player.call("is_ancient_monster_ring_active")), "Ancient Monster Ring did not activate")
	assert(player.get_node_or_null("AncientMonsterRingAura") == null, "Monster Ring still floats above the player")
	var ring_status := player.get("_ancient_monster_ring_hud_icon") as TextureRect
	assert(ring_status != null and ring_status.visible, "Monster Ring status is missing beside the health bar")
	var frames := player.call("_get_ancient_monster_ring_frames") as SpriteFrames
	assert(frames.get_frame_count(&"pulse") == 37, "Ancient Monster Ring did not import all 37 Aseprite frames")
	assert(float(ENEMY_SCRIPT.ANCIENT_MONSTER_RING_DROP_CHANCE) <= 0.00005, "Ancient Monster Ring drop is not extremely rare")

	var first_monster := ENEMY_SCENE.instantiate()
	var second_monster := ENEMY_SCENE.instantiate()
	add_child(first_monster)
	add_child(second_monster)
	await get_tree().process_frame
	assert(bool(first_monster.call("_should_ignore_player_due_to_monster_ring", player)), "An unprovoked monster did not accept the disguise")
	player.call("provoke_monster_with_ring", first_monster)
	assert(not bool(first_monster.call("_should_ignore_player_due_to_monster_ring", player)), "A provoked monster remained peaceful")
	assert(bool(second_monster.call("_should_ignore_player_due_to_monster_ring", player)), "Provoking one monster angered another monster")

	var villager := VILLAGER_SCRIPT.new()
	villager.set("_player", player)
	villager.global_position = player.global_position + Vector2(40.0, 0.0)
	assert(bool(villager.call("_is_uneasy_near_ring_bearer")), "Humans do not feel uneasy near the ring bearer")

	villager.free()
	first_monster.queue_free()
	second_monster.queue_free()
	player.queue_free()
	await get_tree().process_frame
	print("ANCIENT_MONSTER_RING_SMOKE_TEST_OK")
	get_tree().quit(0)
