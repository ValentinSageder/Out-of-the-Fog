@tool
extends Node2D

const WHEAT_LAYER := preload("res://scenes/World/growing_wheat.tscn")

func _ready() -> void:
	if not Engine.is_editor_hint():
		get_window().content_scale_size = Vector2i(960, 540)
		get_window().size = Vector2i(960, 540)
	_label("WEIZENFELDER  /  WACHSTUM", Vector2(32, 16), 26)
	_label("Alle 2 Sekunden eine Stufe  -  nach 8 Sekunden reif", Vector2(32, 54), 18)
	_label("Baupalette", Vector2(32, 99), 20)
	_label("Feld: begehbar", Vector2(340, 99), 20)
	_label("Beet: nur erhoehter Rand blockiert", Vector2(340, 299), 20)
	var palette := _layer(Vector2(32, 139))
	var source := palette.tile_set.get_source(0) as TileSetAtlasSource
	for index in range(source.get_tiles_count()):
		var coord := source.get_tile_id(index)
		palette.set_cell(coord, 0, coord)
	var flat := _layer(Vector2(340, 139))
	var raised := _layer(Vector2(340, 339))
	for y in range(3):
		for x in range(10):
			var atlas_x := 0 if x == 0 else (2 if x == 9 else 1)
			flat.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x, y))
			raised.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x + 1, y + 3))
	queue_redraw()
	if not Engine.is_editor_hint() and "--capture-wheat" in OS.get_cmdline_user_args():
		_capture_preview.call_deferred()

func _capture_preview() -> void:
	for child in get_children():
		if child is TileMapLayer:
			child.growth_enabled = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/wheat_preview_start.png")
	for child in get_children():
		if child is TileMapLayer:
			child.advance_growth(8.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/wheat_preview_ripe.png")
	get_tree().quit()

func _layer(at: Vector2) -> TileMapLayer:
	var scene: PackedScene = WHEAT_LAYER
	if not Engine.is_editor_hint() and "--spritecook" in OS.get_cmdline_user_args():
		scene = load("res://scenes/World/growing_wheat_spritecook.tscn") as PackedScene
	var layer := scene.instantiate() as TileMapLayer
	layer.position = at
	layer.scale = Vector2(3, 3)
	layer.seconds_per_stage = 2.0
	add_child(layer)
	return layer

func _label(text: String, at: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	add_child(label)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("192c24"))
