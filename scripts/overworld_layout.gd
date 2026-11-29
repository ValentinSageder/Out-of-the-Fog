@tool
extends Node2D

# Visual blockout for the editable Overworld scene. Keep the large shapes here
# while the TileMap layers in the scene stay free for final tiles and details.

const MAP_RECT := Rect2(-160.0, -120.0, 3360.0, 2240.0)
const GRASS := Color("#315f38")
const GRASS_DARK := Color("#21472c")
const PLATEAU := Color("#526b2c")
const PLATEAU_SHADOW := Color("#263818")
const PATH := Color("#9a6f48")
const PATH_SHADOW := Color("#6c482e")
const WATER := Color("#3f75a4")
const WATER_DEEP := Color("#285171")
const ROCK := Color("#373940")
const ROCK_LIGHT := Color("#70747d")

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(MAP_RECT, GRASS)
	_draw_plateau()
	_draw_lake_and_valley()
	_draw_mountain_wall()
	_draw_southern_forest()
	_draw_route()
	_draw_landmark_labels()

func _draw_plateau() -> void:
	var plateau := PackedVector2Array([
		Vector2(-80, -70), Vector2(720, -70), Vector2(850, 20), Vector2(820, 300),
		Vector2(730, 470), Vector2(710, 590), Vector2(650, 690), Vector2(540, 700),
		Vector2(460, 610), Vector2(260, 600), Vector2(80, 520), Vector2(-80, 410),
	])
	draw_colored_polygon(plateau, PLATEAU_SHADOW)
	var plateau_top := PackedVector2Array([
		Vector2(-70, -80), Vector2(690, -80), Vector2(805, 10), Vector2(778, 280),
		Vector2(690, 438), Vector2(640, 540), Vector2(535, 550), Vector2(435, 520),
		Vector2(250, 520), Vector2(95, 455), Vector2(-70, 350),
	])
	draw_colored_polygon(plateau_top, PLATEAU)
	draw_polyline(plateau_top, Color("#14291a"), 13.0, true)
	# A small lake and ruins make the starting plateau recognizable.
	draw_ellipse(Vector2(355, 155), Vector2(138, 55), WATER_DEEP)
	draw_ellipse(Vector2(355, 146), Vector2(130, 49), WATER)
	draw_rect(Rect2(530, 84, 120, 18), Color("#c9c8b8"))
	draw_rect(Rect2(546, 68, 88, 16), Color("#73766e"))

func _draw_lake_and_valley() -> void:
	var lake := PackedVector2Array([
		Vector2(670, 630), Vector2(1000, 480), Vector2(1390, 500), Vector2(1640, 650),
		Vector2(1680, 980), Vector2(1540, 1120), Vector2(1180, 1130), Vector2(850, 1040),
		Vector2(650, 880), Vector2(610, 750),
	])
	draw_colored_polygon(lake, WATER_DEEP)
	var lake_inner := lake.duplicate()
	for i in lake_inner.size():
		lake_inner[i] += (Vector2(1140, 790) - lake_inner[i]) * 0.055
	draw_colored_polygon(lake_inner, WATER)
	# The Forgotten Valley is the broad grassland south-west of the lake.
	draw_colored_polygon(PackedVector2Array([
		Vector2(220, 810), Vector2(610, 760), Vector2(760, 1000), Vector2(900, 1450),
		Vector2(610, 1770), Vector2(50, 1720), Vector2(-100, 1300),
	]), Color("#658444"))

func _draw_mountain_wall() -> void:
	var mountains := PackedVector2Array([
		Vector2(1710, -90), Vector2(3120, -90), Vector2(3120, 1380), Vector2(2670, 1410),
		Vector2(2380, 1220), Vector2(2100, 1300), Vector2(1890, 1120), Vector2(1690, 920),
		Vector2(1760, 710), Vector2(1580, 550),
	])
	draw_colored_polygon(mountains, ROCK)
	draw_polyline(mountains, Color("#1d2026"), 16.0, true)
	var peaks := [
		Vector2(1910, 280), Vector2(2110, 180), Vector2(2310, 360), Vector2(2520, 210),
		Vector2(2730, 480), Vector2(2250, 720), Vector2(2460, 840), Vector2(2720, 970),
	]
	for peak in peaks:
		_draw_mountain(peak, 115.0)
	_draw_mountain(Vector2(2320, 530), 190.0)

func _draw_southern_forest() -> void:
	var forest := PackedVector2Array([
		Vector2(-110, 1450), Vector2(610, 1450), Vector2(980, 1640), Vector2(1180, 2100),
		Vector2(-110, 2100),
	])
	draw_colored_polygon(forest, GRASS_DARK)
	for x in range(0, 1050, 90):
		var y := 1530.0 + float((x * 37) % 290)
		draw_circle(Vector2(x, y), 38.0, Color("#1b3b24"))
		draw_circle(Vector2(x + 10, y - 13), 29.0, Color("#2d6133"))

func _draw_route() -> void:
	# The only opening in the plateau walls. It takes the player down to the lake.
	var descent := PackedVector2Array([
		Vector2(575, 535), Vector2(670, 535), Vector2(700, 660), Vector2(760, 760),
		Vector2(850, 810), Vector2(920, 880), Vector2(1040, 930), Vector2(1080, 1030),
		Vector2(1015, 1090), Vector2(900, 1015), Vector2(820, 920), Vector2(700, 850),
		Vector2(620, 720), Vector2(540, 620),
	])
	draw_colored_polygon(descent, PATH_SHADOW)
	var descent_inner := descent.duplicate()
	for i in descent_inner.size():
		descent_inner[i] += (Vector2(770, 790) - descent_inner[i]) * 0.13
	draw_colored_polygon(descent_inner, PATH)
	# Route toward the Forgotten Valley and the mountain pass.
	draw_polyline(PackedVector2Array([
		Vector2(980, 1030), Vector2(790, 1210), Vector2(600, 1390), Vector2(440, 1540),
	]), PATH_SHADOW, 46.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(980, 1030), Vector2(790, 1210), Vector2(600, 1390), Vector2(440, 1540),
	]), PATH, 30.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(1280, 900), Vector2(1530, 800), Vector2(1750, 720), Vector2(1930, 620),
	]), PATH_SHADOW, 46.0, true)
	draw_polyline(PackedVector2Array([
		Vector2(1280, 900), Vector2(1530, 800), Vector2(1750, 720), Vector2(1930, 620),
	]), PATH, 30.0, true)

func _draw_mountain(center: Vector2, size: float) -> void:
	var triangle := PackedVector2Array([
		center + Vector2(-size, size * 0.72), center + Vector2(0, -size), center + Vector2(size, size * 0.72),
	])
	draw_colored_polygon(triangle, Color("#24272f"))
	draw_polyline(triangle, Color("#11141a"), 8.0, true)
	var snow := PackedVector2Array([
		center + Vector2(-size * 0.30, -size * 0.12), center + Vector2(0, -size * 0.76), center + Vector2(size * 0.34, -size * 0.08),
	])
	draw_colored_polygon(snow, ROCK_LIGHT)

func _draw_landmark_labels() -> void:
	# Editor-facing markers: visible when selecting the scene, not gameplay UI.
	draw_circle(Vector2(280, 310), 12.0, Color("#e9d56c"))
	draw_circle(Vector2(620, 610), 10.0, Color("#f0b24f"))
	draw_circle(Vector2(1130, 1030), 11.0, Color("#74c8e8"))
	draw_circle(Vector2(450, 1540), 11.0, Color("#9ac867"))
	draw_circle(Vector2(1930, 620), 11.0, Color("#d3d9ea"))

func draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(25):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
