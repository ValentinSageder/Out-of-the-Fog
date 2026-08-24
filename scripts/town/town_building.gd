class_name TownBuilding
extends StaticBody2D

## One town building: sprite (intact/burnt), collision footprint, burn/fire
## visuals, and raid durability. Anchored at bottom-center (position = ground
## contact point) so Y-sorting behaves like other world objects.

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const FIRE_SHEET_PATH := "res://art/Dungeon 1/PNG/fire_animation.png"
const FIRE_FRAME := Vector2i(44, 48)  # 4 cols x 6 rows sheet; row 0 = loop
const FIRE_COLUMNS := 4

var town_id: String = ""
var building_index: int = -1
var building_id: String = ""

var _sprite: Sprite2D
var _fire_sprites: Array[AnimatedSprite2D] = []
var _size: Vector2 = Vector2(64, 80)
var _burning := false


func configure(p_town_id: String, p_index: int, p_building_id: String) -> void:
	town_id = p_town_id
	building_index = p_index
	building_id = p_building_id
	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	_size = def.get("size", Vector2(64, 80))
	name = "Building_%s_%d" % [building_id, p_index]
	collision_layer = CollisionLayers.WORLD
	collision_mask = 0
	add_to_group("town_building")

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite"
	_sprite.centered = false
	_sprite.offset = Vector2(-_size.x / 2.0, -_size.y)
	add_child(_sprite)

	var shape := CollisionShape2D.new()
	shape.name = "Footprint"
	var rect := RectangleShape2D.new()
	var foot_h := minf(26.0, _size.y * 0.3)
	rect.size = Vector2(maxf(12.0, _size.x - 10.0), foot_h)
	shape.shape = rect
	shape.position = Vector2(0, -foot_h / 2.0)
	add_child(shape)

	if towns != null:
		towns.building_state_changed.connect(_on_building_state_changed)
	refresh_visuals()


func _on_building_state_changed(changed_town: String, changed_index: int) -> void:
	if changed_town == town_id and changed_index == building_index:
		refresh_visuals()


func get_damage() -> float:
	if towns == null or town_id.is_empty():
		return 0.0
	return towns.get_building_damage(town_id, building_index)


func is_ruined() -> bool:
	return get_damage() >= 0.999


func apply_raid_damage(amount_ratio: float) -> void:
	if towns == null:
		return
	towns.damage_building(town_id, building_index, amount_ratio)
	set_burning(true)


func refresh_visuals() -> void:
	var damage := get_damage()
	var texture_path := TownRegistry.building_texture_path(building_id, damage >= 0.999)
	if ResourceLoader.exists(texture_path):
		_sprite.texture = load(texture_path)
	elif ResourceLoader.exists(TownRegistry.building_texture_path(building_id, false)):
		_sprite.texture = load(TownRegistry.building_texture_path(building_id, false))
	# Partial damage tints the building sooty before it fully burns down.
	if damage >= 0.999:
		_sprite.modulate = Color(1, 1, 1)
		set_burning(false)
	elif damage > 0.0:
		var soot := 1.0 - 0.45 * damage
		_sprite.modulate = Color(soot, soot * 0.96, soot * 0.92)
	else:
		_sprite.modulate = Color(1, 1, 1)
		set_burning(false)


func set_burning(burning: bool) -> void:
	if burning == _burning:
		return
	_burning = burning
	if burning:
		_spawn_fire_sprites()
	else:
		for fire in _fire_sprites:
			if is_instance_valid(fire):
				fire.queue_free()
		_fire_sprites.clear()


func _spawn_fire_sprites() -> void:
	if not ResourceLoader.exists(FIRE_SHEET_PATH):
		return
	var texture: Texture2D = load(FIRE_SHEET_PATH)
	var columns := FIRE_COLUMNS
	var spots := [
		Vector2(-_size.x * 0.28, -_size.y * 0.75),
		Vector2(_size.x * 0.22, -_size.y * 0.55),
		Vector2(0, -_size.y * 0.35),
	]
	for spot in spots:
		var fire := AnimatedSprite2D.new()
		var frames := SpriteFrames.new()
		frames.remove_animation(&"default")
		frames.add_animation(&"burn")
		frames.set_animation_speed(&"burn", 8.0)
		frames.set_animation_loop(&"burn", true)
		for column in range(columns):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(column * FIRE_FRAME.x, 0, FIRE_FRAME.x, FIRE_FRAME.y)
			frames.add_frame(&"burn", atlas)
		fire.sprite_frames = frames
		fire.position = spot
		fire.scale = Vector2(0.6, 0.6)
		fire.z_index = 1
		add_child(fire)
		fire.play(&"burn")
		_fire_sprites.append(fire)
