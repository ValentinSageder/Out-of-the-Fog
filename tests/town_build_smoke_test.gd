extends Node

## Smoke test: TownBuilder.build for every registry town id into a fresh
## Node2D — building/NPC/knight/board counts match the registry, and a
## damage_building call propagates a visual state change to the building node.
## Run: /Applications/Godot.app/Contents/MacOS/Godot --headless --path . res://tests/town_build_smoke_test.tscn

const TownRegistry := preload("res://scripts/town/town_registry.gd")
const TownBuilder := preload("res://scripts/town/town_builder.gd")


func _fail(message: String) -> void:
	printerr("TOWN_BUILD_SMOKE_TEST_FAIL: %s" % message)
	get_tree().quit(1)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		_fail(message)
	return condition


func _ready() -> void:
	await get_tree().process_frame
	var town_states_snapshot: Dictionary = global.town_states.duplicate(true)
	var ok := true
	for town_id_variant in TownRegistry.town_ids():
		if not _test_build_town(String(town_id_variant)):
			ok = false
			break
	if ok:
		ok = _test_damage_propagation()
	global.town_states = town_states_snapshot
	global.save_to_disk()
	if not ok:
		return
	print("TOWN_BUILD_SMOKE_TEST_OK")
	get_tree().quit(0)


func _test_build_town(town_id: String) -> bool:
	global.town_states.erase(town_id)
	var parent := Node2D.new()
	parent.name = "Region_%s" % town_id
	add_child(parent)
	var root := TownBuilder.build(town_id, parent)
	if not _check(root != null, "build returned null for %s" % town_id):
		return false
	if not _check(root.name == StringName("Town_%s" % town_id), "bad root name for %s" % town_id):
		return false
	var def := TownRegistry.get_town(town_id)
	var expected_buildings := TownRegistry.buildings_for(town_id).size()
	var expected_npcs := (def.get("npcs", []) as Array).size()
	var is_capital := String(def.get("size", "")) == TownRegistry.SIZE_CAPITAL

	var building_count := 0
	var npc_count := 0
	var knight_count := 0
	var board_count := 0
	for child in root.get_children():
		if child.is_in_group("town_building"):
			building_count += 1
		elif child.is_in_group("town_knight"):
			knight_count += 1
		elif child.is_in_group("town_npc"):
			npc_count += 1
		elif child.is_in_group("town_board"):
			board_count += 1

	if not _check(building_count == expected_buildings,
			"%s: expected %d buildings, built %d" % [town_id, expected_buildings, building_count]):
		return false
	if not is_capital and not _check(building_count > 0, "%s: no buildings" % town_id):
		return false
	if not _check(npc_count == expected_npcs,
			"%s: expected %d NPCs, built %d" % [town_id, expected_npcs, npc_count]):
		return false
	var expects_knight := TownRegistry.has_knight(town_id)
	if not _check(knight_count == (1 if expects_knight else 0),
			"%s: expected %s knight, built %d" % [town_id, "a" if expects_knight else "no", knight_count]):
		return false
	var expects_board := false
	for entry_variant in (def.get("layout", []) as Array):
		if String((entry_variant as Dictionary).get("prop", "")) == "prop_town_board":
			expects_board = true
			break
	if not _check(board_count == (1 if expects_board else 0),
			"%s: expected %s town board, built %d" % [town_id, "a" if expects_board else "no", board_count]):
		return false
	parent.queue_free()
	global.town_states.erase(town_id)
	return true


func _test_damage_propagation() -> bool:
	var town_id := "halmstead"
	global.town_states.erase(town_id)
	var parent := Node2D.new()
	parent.name = "Region_damage_check"
	add_child(parent)
	var root := TownBuilder.build(town_id, parent)
	if not _check(root != null, "damage check: build failed"):
		return false
	var building: Node = null
	for child in root.get_children():
		if child.is_in_group("town_building") and int(child.get("building_index")) == 0:
			building = child
			break
	if not _check(building != null, "damage check: building index 0 not found"):
		return false
	var sprite := building.get_node_or_null("sprite") as Sprite2D
	if not _check(sprite != null and sprite.texture != null, "damage check: building has no sprite texture"):
		return false
	var texture_before := sprite.texture
	var modulate_before := sprite.modulate
	towns.damage_building(town_id, 0, 1.0)
	if not _check(is_equal_approx(towns.get_building_damage(town_id, 0), 1.0),
			"damage check: damage did not persist"):
		return false
	var changed: bool = sprite.texture != texture_before or sprite.modulate != modulate_before
	if not _check(changed, "damage check: no visual change after full damage"):
		return false
	# Rebuild (state-side) flips the visuals back.
	var state: Dictionary = towns.get_state(town_id)
	var damage_map: Dictionary = state.get("building_damage", {})
	damage_map["0"] = 0.0
	towns.building_state_changed.emit(town_id, 0)
	if not _check(sprite.texture == texture_before, "damage check: intact texture not restored"):
		return false
	parent.queue_free()
	global.town_states.erase(town_id)
	return true
