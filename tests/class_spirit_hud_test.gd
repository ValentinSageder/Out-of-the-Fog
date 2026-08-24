extends Node

const PLAYER_SCENE := preload("res://scenes/player.tscn")


func _ready() -> void:
	var player := PLAYER_SCENE.instantiate() as Node2D
	add_child(player)
	await get_tree().process_frame
	await get_tree().process_frame
	var hud := player.get_node_or_null("HUD") as CanvasLayer
	var spirit_panel := hud.get_node_or_null("BoundSpiritHUD") as PanelContainer if hud != null else null
	var spirits := get_tree().get_nodes_in_group("class_spirit")
	if spirit_panel == null or spirits.is_empty():
		_fail("Bound spirit HUD was not created")
		return
	var spirit := spirits[0] as Node2D
	if spirit == null or spirit.get_parent() == player or spirit.get_parent().name != "SpiritContent":
		_fail("Class spirit is not attached to the HUD")
		return
	if spirit_panel.position.y != 12.0:
		_fail("Bound spirit HUD is not positioned at the top")
		return
	print("CLASS_SPIRIT_HUD_TEST_PASS")
	get_tree().quit(0)


func _fail(message: String) -> void:
	push_error(message)
	get_tree().quit(1)
