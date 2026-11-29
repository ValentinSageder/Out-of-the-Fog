extends Area2D

const CATALOG := preload("res://scripts/mushroom_catalog.gd")
const HIGH_EFFECT := preload("res://scripts/mushroom_high_effect.gd")

var mushroom_id := ""
var _collected := false
var _rng := RandomNumberGenerator.new()
var _touching_player: Node2D

func configure(item_id: String) -> void:
	mushroom_id = item_id

func _ready() -> void:
	_rng.randomize()
	collision_layer = 0
	collision_mask = 4 # Player
	monitoring = true
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	shape.shape = circle
	add_child(shape)
	var sprite := Sprite2D.new()
	sprite.name = "MushroomSprite"
	sprite.texture = CATALOG.get_frame(mushroom_id, false)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	add_to_group("cuttable_mushrooms")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if _collected or not _is_player(body):
		return
	_touching_player = body
	queue_redraw()

func _on_body_exited(body: Node2D) -> void:
	if _touching_player == body:
		_touching_player = null
		queue_redraw()

func _is_player(body: Node2D) -> bool:
	return body != null and body.has_method("add_inventory_loot") and (body.is_in_group("player") or (body.has_method("get_team") and body.get_team() == &"player"))

func try_cut(body: Node2D) -> bool:
	if _collected or not _is_player(body) or _touching_player != body or not overlaps_body(body):
		return false
	if global_position.distance_to(body.global_position) > 15.0:
		return false
	_collected = true
	if int(body.add_inventory_loot(mushroom_id, 1, false)) <= 0:
		_collected = false
		return false
	var high_effect := get_tree().root.get_node_or_null("MushroomHighEffect") as CanvasLayer
	if high_effect == null:
		high_effect = HIGH_EFFECT.new() as CanvasLayer
		high_effect.name = "MushroomHighEffect"
		get_tree().root.add_child(high_effect)
	high_effect.call("trigger")
	if mushroom_id == "mushroom_blitzling":
		var weather := String(global.get_current_world_weather_state().get("type", ""))
		var shock_chance := 0.65 if weather == global.WEATHER_THUNDERSTORM else 0.25 if weather == global.WEATHER_RAIN else 0.0
		if _rng.randf() < shock_chance:
			if body.has_method("apply_weather_lightning_hit"):
				body.apply_weather_lightning_hit(6, self, 14.0, 0.55, false)
			else:
				if body.has_method("take_damage"):
					body.take_damage({"source": self, "team_tag": &"neutral", "base_damage": 6, "damage_type": &"electric", "knockback": 14.0})
				if body.has_method("apply_taro_night_stun"):
					body.apply_taro_night_stun(0.55)
	elif mushroom_id == "mushroom_stolperpilz" and _rng.randf() < 0.35 and body.has_method("apply_taro_night_stun"):
		body.apply_taro_night_stun(0.45)
	monitoring = false
	_touching_player = null
	queue_redraw()
	var sprite := get_node_or_null("MushroomSprite") as Sprite2D
	if sprite != null:
		var tween := create_tween().set_parallel(true)
		tween.tween_property(sprite, "rotation", -0.45, 0.18)
		tween.tween_property(sprite, "scale", Vector2(0.25, 0.25), 0.18)
		tween.tween_property(sprite, "modulate:a", 0.0, 0.18)
		tween.chain().tween_callback(queue_free)
	else:
		queue_free()
	return true

func _draw() -> void:
	if _touching_player != null and is_instance_valid(_touching_player) and not _collected:
		draw_circle(Vector2(0.0, -11.0), 1.3, Color(0.9, 1.0, 0.75, 0.85))
