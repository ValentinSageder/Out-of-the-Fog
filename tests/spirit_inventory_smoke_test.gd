extends Node

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const EXPECTED_IDS := ["berserk", "healer", "mage", "tank"]


func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	player.set("_collected_spirit_ids", [])
	player.call("_ensure_spirit_collection_defaults")

	var collected: Array = player.get("_collected_spirit_ids")
	if collected != EXPECTED_IDS:
		_fail("default spirit collection is incomplete: %s" % [collected])
		return

	player.set("player_class_id", "mage")
	var entries: Array = player.call("_get_inventory_spirit_entries")
	if entries.size() != EXPECTED_IDS.size():
		_fail("spirit inventory does not expose every collected spirit")
		return

	for entry_variant in entries:
		if not (entry_variant is Dictionary):
			_fail("spirit inventory entry is not a dictionary")
			return
		var entry := entry_variant as Dictionary
		var class_id := String(entry.get("spirit_class", ""))
		var frames: SpriteFrames = player.call("_get_inventory_spirit_preview_frames", class_id)
		if frames == null or frames.get_frame_count(&"default") != 4:
			_fail("%s inventory preview does not contain four idle frames" % class_id)
			return
		if bool(entry.get("spirit_equipped", false)) != (class_id == "mage"):
			_fail("%s has an incorrect bound status" % class_id)
			return

	player.set("_collected_spirit_ids", [])
	player.call("_restore_spirit_collection", {"collected_spirit_ids": ["healer"]})
	collected = player.get("_collected_spirit_ids")
	if collected.size() != 2 or not collected.has("healer") or not collected.has("mage"):
		_fail("saved collections do not preserve the saved and currently bound spirits")
		return

	player.call("_ensure_spirit_collection_defaults")
	var hud_root := CanvasLayer.new()
	player.set("_hud_root", hud_root)
	player.call("_setup_inventory_ui")
	var page_buttons: Dictionary = player.get("_inventory_page_buttons")
	if not page_buttons.has(&"spirits"):
		_fail("inventory has no Spirits page button")
		return
	player.call("_set_inventory_page", &"spirits")
	var title := player.get("_inventory_title") as Label
	var slot_buttons: Array = player.get("_inventory_slot_buttons")
	if title == null or not title.text.contains("4 / 4"):
		_fail("Spirit inventory does not show its collection counter")
		return
	if slot_buttons.size() < 4 or (slot_buttons[0] as Button).disabled:
		_fail("collected Spirit slots are not selectable")
		return
	hud_root.free()

	player.free()
	print("spirit_inventory_smoke_test: PASS")
	get_tree().quit()


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
