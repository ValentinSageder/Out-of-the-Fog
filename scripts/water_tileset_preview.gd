extends Node2D

const WATER := preload("res://scenes/World/animated_water.tscn")

func _ready() -> void:
	get_window().content_scale_size = Vector2i(960, 540)
	get_window().size = Vector2i(960, 540)
	_label("WASSER  /  16x16 TILESET", Vector2(32, 16), 25)
	_label("Drei Originalbilder  -  Animation alle 0,4 s", Vector2(32, 54), 18)
	_label("Alle Tiles", Vector2(32, 107), 20)
	_label("Wasser: blockiert", Vector2(360, 107), 20)
	_label("Erhoehtes Ufer: Mitte begehbar", Vector2(360, 313), 20)
	var palette := _layer(Vector2(32, 147))
	var source := palette.tile_set.get_source(0) as TileSetAtlasSource
	for index in range(source.get_tiles_count()):
		var coord := source.get_tile_id(index)
		palette.set_cell(coord, 0, coord)
	var water := _layer(Vector2(360, 147))
	var shore := _layer(Vector2(360, 353))
	for y in range(3):
		for x in range(10):
			var atlas_x := 1 if x == 0 else (3 if x == 9 else 2)
			water.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x, y))
			shore.set_cell(Vector2i(x, y), 0, Vector2i(atlas_x, y + 4))
	queue_redraw()
	if "--capture-water" in OS.get_cmdline_user_args():
		_capture.call_deferred()

func _capture() -> void:
	for child in get_children():
		if child is TileMapLayer:
			child.animation_enabled = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/tilesets/water_preview.png")
	for child in get_children():
		if child is TileMapLayer:
			child.advance_animation(0.8)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/water_preview_frame2.png")
	get_tree().quit()

func _layer(at: Vector2) -> TileMapLayer:
	var layer := WATER.instantiate() as TileMapLayer
	layer.position = at
	layer.scale = Vector2(3, 3)
	add_child(layer)
	return layer

func _label(value: String, at: Vector2, size: int) -> void:
	var label := Label.new()
	label.text = value
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	add_child(label)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("192c24"))
