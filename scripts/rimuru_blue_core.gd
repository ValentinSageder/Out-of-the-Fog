extends Node2D

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const BOSS_ROOM_CIRCLE_VFX_SCRIPT := preload("res://scripts/boss_room_circle_vfx.gd")

signal destroyed(world_position: Vector2, attacker: Node)

var radius: float = 28.0
var _alive: bool = true
var _outer_poly: Polygon2D
var _inner_poly: Polygon2D
var _hitbox: Area2D
var _pixel_vfx: Node2D

func _ready() -> void:
	_build_core()

func configure(core_radius: float) -> void:
	radius = maxf(8.0, core_radius)
	if is_inside_tree():
		_rebuild_visuals()

func take_damage(damage_info: Dictionary) -> int:
	if not _alive:
		return 0
	var source: Node = damage_info.get("source", null)
	if source == null or not source.has_method("get_team") or source.get_team() != &"player":
		return 0
	_alive = false
	destroyed.emit(global_position, source)
	queue_free()
	return 1

func set_time_progress(progress: float) -> void:
	if _outer_poly == null:
		return
	var p := clampf(progress, 0.0, 1.0)
	_outer_poly.color = Color(0.20, 0.58, 1.0, lerpf(0.24, 0.70, 1.0 - p))
	if _inner_poly != null:
		_inner_poly.color = Color(0.66, 0.92, 1.0, lerpf(0.18, 0.44, p))
	if _pixel_vfx != null and _pixel_vfx.has_method("set_blue_time_progress"):
		_pixel_vfx.call("set_blue_time_progress", p)

func _build_core() -> void:
	top_level = false
	z_as_relative = false
	z_index = 180

	_outer_poly = Polygon2D.new()
	_outer_poly.visible = false
	_outer_poly.z_as_relative = false
	_outer_poly.z_index = 520
	add_child(_outer_poly)

	_inner_poly = Polygon2D.new()
	_inner_poly.visible = false
	_inner_poly.z_as_relative = false
	_inner_poly.z_index = 521
	add_child(_inner_poly)

	_hitbox = Area2D.new()
	_hitbox.name = "enemy_hitbox"
	_hitbox.monitoring = true
	_hitbox.monitorable = true
	_hitbox.collision_layer = PHYSICS_LAYERS.ACTORS
	_hitbox.collision_mask = 0
	add_child(_hitbox)

	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	_hitbox.add_child(shape)

	_rebuild_visuals()
	_pixel_vfx = BOSS_ROOM_CIRCLE_VFX_SCRIPT.new()
	_pixel_vfx.name = "BlueCircleLaserVFX"
	_pixel_vfx.configure(true)
	add_child(_pixel_vfx)

func _rebuild_visuals() -> void:
	if _outer_poly != null:
		_outer_poly.polygon = _make_circle(radius, 32)
		_outer_poly.color = Color(0.12, 0.52, 1.0, 0.92)
	if _inner_poly != null:
		_inner_poly.polygon = _make_circle(radius * 0.54, 24)
		_inner_poly.color = Color(0.82, 0.98, 1.0, 0.76)
	if _hitbox != null:
		var shape_node := _hitbox.get_node_or_null("CollisionShape2D")
		if shape_node is CollisionShape2D and shape_node.shape is CircleShape2D:
			(shape_node.shape as CircleShape2D).radius = radius

func _make_circle(r: float, points: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(points):
		var a := TAU * float(i) / float(points)
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts
