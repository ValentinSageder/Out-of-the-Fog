extends Node

const PLAYER_SCRIPT := preload("res://scripts/player.gd")


func _ready() -> void:
	var player := PLAYER_SCRIPT.new()
	player.call("_ensure_spirit_collection_defaults")
	player.set("player_class_id", "berserk")
	var hud := CanvasLayer.new()
	add_child(hud)
	player.set("_hud_root", hud)
	player.call("_setup_inventory_ui")
	player.call("_set_inventory_page", &"spirits")
	var overlay := player.get("_inventory_overlay") as ColorRect
	overlay.visible = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/spirit_inventory_preview.png")
	player.free()
	get_tree().quit()
