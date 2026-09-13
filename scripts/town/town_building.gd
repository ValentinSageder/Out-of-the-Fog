extends Node2D

## One town building: sprite (intact/burnt swap), collision footprint, fire +
## smoke visuals, and damage-state bookkeeping against the `towns` autoload.
## The node origin is the building's ground contact point (sprite bottom-center)
## so Y-sorting behaves like other world objects. Scene:
## scenes/Town/town_building.tscn — but the script also self-assembles missing
## children so bare .new() instances work in isolated tests.

const TownRegistry := preload("res://scripts/town/town_registry.gd")

const FIRE_SHEET_PATH := "res://art/Dungeon 1/PNG/fire_animation.png"
# fire_animation.png measures 176x288 -> 4 columns x 6 rows of 44x48 cells
# (verified with PIL); we loop the 4 frames of the top row.
const FIRE_CELL := Vector2i(44, 48)
const FIRE_FPS := 8.0

# Fallbacks for windmill art whose BUILDING_DEFS entry names no "blades"
# texture or "hub": the axle painted at (40, 37) on the old 80x128 canvas ->
# local (0, -91) with the sprite bottom-center anchored at the node origin.
const BLADES_TEXTURE_PATH := "res://art/Towns/generated/windmill_blades.png"
const WINDMILL_HUB_OFFSET := Vector2(0, -91)
const BLADES_SPIN_RAD_PER_SEC := 0.8

const RUINED_THRESHOLD := 0.999

# Fire keeps burning this long after the last damage tick; raid_ended snuffs it
# immediately (DESIGN section 4: building -> burning -> charred ruin).
const BURN_TIMEOUT_SECONDS := 10.0

# Buildings in the "forgotten Valley" style ship window/door state art
# (BUILDING_DEFS "states": true). Day and night art are overlaid and crossfaded
# with the world clock, the same way scripts/forgotten_valley_house.gd does it.
const STATE_REFRESH_SECONDS := 0.25
const DOOR_OPEN_RADIUS := 34.0
const DOOR_OFFSET := Vector2(0, -8)
# World-clock hours in which some houses put their lights out (purple windows).
const LIGHTS_OUT_FROM := 0.5
const LIGHTS_OUT_TO := 5.0

var town_id: String = ""
var building_index: int = -1
var building_id: String = ""

var _sprite: Sprite2D
var _body: StaticBody2D
var _footprint: CollisionShape2D
var _blades: Sprite2D
var _fire_sprites: Array[Sprite2D] = []
var _smoke: CPUParticles2D
var _size: Vector2 = Vector2(64, 80)
var _burning := false
var _fire_time := 0.0
var _towns_connected := false
var _burn_timer: Timer
var _last_damage := 0.0
var _raid_active := false
var _night_sprite: Sprite2D
var _has_states := false
var _state_timer := 0.0
var _state_key := ""
var _ruined := false

static var _state_textures: Dictionary = {}


func _ready() -> void:
	_ensure_children()
	_connect_towns()
	set_process(_wants_process())
	if not building_id.is_empty():
		_refresh_from_state()


## Primary entry point (called by TownBuilder right after instancing).
func setup(building_key: String, p_town_id: String, index: int) -> void:
	building_id = building_key
	town_id = p_town_id
	building_index = index
	name = "Building_%s_%d" % [building_id, index]
	add_to_group("town_building")
	_ensure_children()

	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	if def.is_empty():
		push_warning("TownBuilding: unknown building id %s" % building_id)
	_size = def.get("size", Vector2(64, 80))
	_sprite.centered = false
	_sprite.offset = Vector2(-_size.x / 2.0, -_size.y)
	_has_states = bool(def.get("states", false))
	if _has_states:
		_ensure_night_sprite()
	_apply_texture(false)

	# Footprint rect is defined relative to the sprite base (bottom-center).
	# "footprints" lists solid parts that leave a passage between them (the
	# gatehouse); "footprint" is then only their overall base.
	var foot: Rect2 = def.get("footprint",
		Rect2(-_size.x / 2.0 + 5.0, -minf(26.0, _size.y * 0.3),
			_size.x - 10.0, minf(26.0, _size.y * 0.3)))
	var parts: Array = def.get("footprints", [foot])
	for child in _body.get_children():
		if child != _footprint and child is CollisionShape2D:
			_body.remove_child(child)
			child.queue_free()
	for part_index in parts.size():
		var part: Rect2 = parts[part_index]
		var shape_node := _footprint
		if part_index > 0:
			shape_node = CollisionShape2D.new()
			shape_node.name = "footprint_%d" % part_index
			_body.add_child(shape_node)
		var rect := RectangleShape2D.new()
		rect.size = part.size
		shape_node.shape = rect
		shape_node.position = part.position + part.size / 2.0

	if building_id == "windmill":
		_ensure_blades()
	_connect_towns()
	_refresh_from_state()
	set_process(_wants_process())


## Back-compat alias for the earlier nucleus convention.
func configure(p_town_id: String, p_index: int, p_building_id: String) -> void:
	setup(p_building_id, p_town_id, p_index)


## Swaps to the burnt sprite at damage >= 1.0; before that the walls darken
## progressively with soot.
func apply_damage_state(damage: float) -> void:
	damage = clampf(damage, 0.0, 1.0)
	var ruined := damage >= RUINED_THRESHOLD
	_apply_texture(ruined)
	if ruined:
		set_burning(false)
	elif damage > 0.0:
		var soot := 1.0 - 0.45 * damage
		_sprite.modulate = Color(soot, soot * 0.96, soot * 0.92)
	else:
		_sprite.modulate = Color(1, 1, 1)
		set_burning(false)
	if _blades != null:
		_apply_blades(ruined)
		_blades.modulate = _sprite.modulate
	if _night_sprite != null:
		var tint := _sprite.modulate
		_night_sprite.modulate = Color(tint.r, tint.g, tint.b, _night_sprite.modulate.a)


## Shows/hides the looping fire animation + smoke column while raiders torch
## the building. The damage value itself lives in the `towns` autoload.
func set_burning(active: bool) -> void:
	if active == _burning:
		return
	_burning = active
	if active:
		_spawn_fire_sprites()
		_spawn_smoke()
	else:
		for fire in _fire_sprites:
			if is_instance_valid(fire):
				fire.queue_free()
		_fire_sprites.clear()
		if _smoke != null:
			_smoke.emitting = false
	set_process(_wants_process())


func is_burning() -> bool:
	return _burning


func get_damage() -> float:
	var towns_node := _get_towns()
	if towns_node == null or town_id.is_empty() or building_index < 0:
		return 0.0
	if not towns_node.has_method("get_building_damage"):
		return 0.0
	return float(towns_node.call("get_building_damage", town_id, building_index))


func is_ruined() -> bool:
	return get_damage() >= RUINED_THRESHOLD


## Convenience for raiders: routes damage through the towns autoload (which
## echoes it back to us via building_state_changed) and lights the fire.
func apply_raid_damage(amount_ratio: float) -> void:
	var towns_node := _get_towns()
	if towns_node == null or not towns_node.has_method("damage_building"):
		return
	towns_node.call("damage_building", town_id, building_index, amount_ratio)
	if not is_ruined():
		set_burning(true)
		_restart_burn_timeout()


## Back-compat alias.
func refresh_visuals() -> void:
	_refresh_from_state()


func _process(delta: float) -> void:
	if _has_states:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state_timer = STATE_REFRESH_SECONDS
			_update_state_visuals(false)
	if _blades != null and _blades.visible and not _ruined:
		_blades.rotation += BLADES_SPIN_RAD_PER_SEC * delta
	if _burning and not _fire_sprites.is_empty():
		_fire_time += delta
		for fire in _fire_sprites:
			if not is_instance_valid(fire) or fire.hframes <= 0:
				continue
			var col := int(_fire_time * FIRE_FPS + fire.get_meta("phase", 0)) % fire.hframes
			fire.frame_coords = Vector2i(col, 0)


# ---------------------------------------------------------------------------
# Internals
# ---------------------------------------------------------------------------

func _ensure_children() -> void:
	_sprite = get_node_or_null(^"sprite") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "sprite"
		add_child(_sprite)
	_sprite.centered = false
	_body = get_node_or_null(^"body") as StaticBody2D
	if _body == null:
		_body = StaticBody2D.new()
		_body.name = "body"
		add_child(_body)
	_body.collision_layer = CollisionLayers.WORLD
	_body.collision_mask = 0
	_footprint = _body.get_node_or_null(^"footprint") as CollisionShape2D
	if _footprint == null:
		_footprint = CollisionShape2D.new()
		_footprint.name = "footprint"
		_body.add_child(_footprint)


func _ensure_blades() -> void:
	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	var path := String(def.get("blades", BLADES_TEXTURE_PATH))
	if _blades != null or not ResourceLoader.exists(path):
		return
	_blades = Sprite2D.new()
	_blades.name = "blades"
	_blades.texture = load(path)
	_blades.position = def.get("hub", WINDMILL_HUB_OFFSET)
	_blades.z_index = 1
	add_child(_blades)
	set_process(true)


## A ruined mill keeps its charred, motionless sails when the art has them
## ("blades_burnt"); otherwise the sails are gone.
func _apply_blades(ruined: bool) -> void:
	var def: Dictionary = TownRegistry.BUILDING_DEFS.get(building_id, {})
	var path := String(def.get("blades", BLADES_TEXTURE_PATH))
	if ruined:
		path = String(def.get("blades_burnt", ""))
	_blades.visible = not path.is_empty() and ResourceLoader.exists(path)
	if _blades.visible and _blades.texture.resource_path != path:
		_blades.texture = load(path)


func _apply_texture(burnt: bool) -> void:
	_sprite.modulate = Color(1, 1, 1)
	_ruined = burnt
	var path := TownRegistry.building_texture_path(building_id, burnt)
	if ResourceLoader.exists(path):
		_sprite.texture = load(path)
	else:
		var intact := TownRegistry.building_texture_path(building_id, false)
		if ResourceLoader.exists(intact):
			_sprite.texture = load(intact)
			if burnt:
				# No burnt art yet: keep the intact sprite but char it near-black.
				_sprite.modulate = Color(0.28, 0.25, 0.24)
		else:
			push_warning("TownBuilding: missing texture for %s (%s)" % [building_id, path])
			_sprite.texture = _fallback_texture()
	if _has_states:
		_state_key = ""
		if burnt:
			if _night_sprite != null:
				_night_sprite.visible = false
		else:
			_update_state_visuals(true)


func _fallback_texture() -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(1.0, 0.0, 1.0, 1.0))
	return ImageTexture.create_from_image(image)


func _refresh_from_state() -> void:
	_sync_raid_flag()
	var damage := get_damage()
	_last_damage = damage
	apply_damage_state(damage)


func _connect_towns() -> void:
	if _towns_connected:
		return
	var towns_node := _get_towns()
	if towns_node == null or not towns_node.has_signal("building_state_changed"):
		return
	towns_node.connect("building_state_changed", _on_building_state_changed)
	if towns_node.has_signal("raid_started"):
		towns_node.connect("raid_started", _on_raid_started)
	if towns_node.has_signal("raid_ended"):
		towns_node.connect("raid_ended", _on_raid_ended)
	_towns_connected = true


## A town still held by barbarians counts as "under the torch", so a garrison
## that keeps burning it relights the fires. Only ever RAISES the flag —
## raid_ended is what lowers it, so a refresh mid-raid cannot snuff the fires —
## and never probes with an empty town id (that would mint a junk state entry).
func _sync_raid_flag() -> void:
	if _raid_active or town_id.is_empty():
		return
	var towns_node := _get_towns()
	if towns_node == null or not towns_node.has_method("get_stance"):
		return
	if String(towns_node.call("get_stance", town_id)) == "occupied":
		_raid_active = true


## Damage climbing during a raid means raiders are torching this building right
## now: light the fire. It goes out on raid_ended, on ruin, or when the damage
## stops rising for BURN_TIMEOUT_SECONDS.
func _on_building_state_changed(changed_town: String, changed_index: int) -> void:
	if changed_town != town_id or changed_index != building_index:
		return
	var damage := get_damage()
	var rising := damage > _last_damage + 0.0001
	_last_damage = damage
	_refresh_from_state()
	if rising and _raid_active and damage > 0.0 and damage < RUINED_THRESHOLD:
		set_burning(true)
		_restart_burn_timeout()


func _on_raid_started(raided_town: String) -> void:
	if raided_town == town_id:
		_raid_active = true


func _on_raid_ended(raided_town: String, _town_survived: bool) -> void:
	if raided_town != town_id:
		return
	_raid_active = false
	_stop_burn_timeout()
	set_burning(false)


func _restart_burn_timeout() -> void:
	if _burn_timer == null:
		_burn_timer = Timer.new()
		_burn_timer.name = "burn_timeout"
		_burn_timer.one_shot = true
		_burn_timer.wait_time = BURN_TIMEOUT_SECONDS
		_burn_timer.timeout.connect(_on_burn_timeout)
		add_child(_burn_timer)
	_burn_timer.start(BURN_TIMEOUT_SECONDS)


func _stop_burn_timeout() -> void:
	if _burn_timer != null:
		_burn_timer.stop()


func _on_burn_timeout() -> void:
	set_burning(false)


## Resolves the `towns` autoload without referencing it by identifier, so the
## script parses and runs even in isolated test setups without the autoload.
func _get_towns() -> Node:
	var tree := get_tree()
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(^"towns")


func _spawn_fire_sprites() -> void:
	if not ResourceLoader.exists(FIRE_SHEET_PATH):
		push_warning("TownBuilding: missing fire sheet %s" % FIRE_SHEET_PATH)
		return
	var texture: Texture2D = load(FIRE_SHEET_PATH)
	if texture == null:
		return
	var hframes := maxi(1, texture.get_width() / FIRE_CELL.x)
	var vframes := maxi(1, texture.get_height() / FIRE_CELL.y)
	var spots := [
		Vector2(-_size.x * 0.28, -_size.y * 0.72),
		Vector2(_size.x * 0.22, -_size.y * 0.52),
		Vector2(0, -_size.y * 0.30),
	]
	var phase := 0
	for spot_variant in spots:
		var fire := Sprite2D.new()
		fire.name = "fire_%d" % phase
		fire.texture = texture
		fire.hframes = hframes
		fire.vframes = vframes
		fire.frame_coords = Vector2i(phase % hframes, 0)
		fire.set_meta("phase", phase)
		fire.position = spot_variant
		fire.scale = Vector2(0.6, 0.6)
		fire.z_index = 2
		add_child(fire)
		_fire_sprites.append(fire)
		phase += 1
	_fire_time = 0.0


func _spawn_smoke() -> void:
	if _smoke == null:
		_smoke = CPUParticles2D.new()
		_smoke.name = "smoke"
		_smoke.amount = 14
		_smoke.lifetime = 1.8
		_smoke.explosiveness = 0.0
		_smoke.direction = Vector2(0, -1)
		_smoke.spread = 16.0
		_smoke.gravity = Vector2(0, -22)
		_smoke.initial_velocity_min = 8.0
		_smoke.initial_velocity_max = 20.0
		_smoke.scale_amount_min = 2.0
		_smoke.scale_amount_max = 4.0
		_smoke.color = Color(0.26, 0.25, 0.24, 0.55)
		_smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		_smoke.emission_sphere_radius = maxf(6.0, _size.x * 0.2)
		_smoke.z_index = 2
		add_child(_smoke)
	_smoke.position = Vector2(0, -_size.y * 0.85)
	_smoke.emitting = true


# ---------------------------------------------------------------------------
# Window / door states
# ---------------------------------------------------------------------------

func _wants_process() -> bool:
	return _blades != null or _burning or _has_states


func _ensure_night_sprite() -> void:
	if _night_sprite == null:
		_night_sprite = get_node_or_null(^"night_sprite") as Sprite2D
	if _night_sprite == null:
		_night_sprite = Sprite2D.new()
		_night_sprite.name = "night_sprite"
		add_child(_night_sprite)
	_night_sprite.centered = false
	_night_sprite.offset = _sprite.offset
	_night_sprite.visible = false


## Picks the day and night art for the current situation and crossfades them.
## A ruined building shows only its burnt sprite.
func _update_state_visuals(force: bool) -> void:
	if not _has_states or _night_sprite == null:
		return
	if _ruined:
		_night_sprite.visible = false
		return
	var night := _night_amount()
	var door_open := _player_near_door()
	var abandoned := _town_abandoned()
	var day_state := "grey" if abandoned else "day"
	var night_state := "grey" if abandoned else ("purple" if _lights_out() else "night")
	var key := "%s|%s|%s" % [day_state, night_state, door_open]
	if force or key != _state_key:
		_state_key = key
		_sprite.texture = _state_texture(day_state, door_open)
		_night_sprite.texture = _state_texture(night_state, door_open)
	var tint := _sprite.modulate
	_night_sprite.modulate = Color(tint.r, tint.g, tint.b, night)
	_night_sprite.visible = night > 0.001


func _state_texture(state: String, door_open: bool) -> Texture2D:
	var path := TownRegistry.building_state_texture_path(building_id, state, door_open)
	if not _state_textures.has(path):
		_state_textures[path] = load(path) if ResourceLoader.exists(path) else null
	var texture: Texture2D = _state_textures[path]
	if texture == null and (state != "day" or door_open):
		return _state_texture("day", false)
	return texture if texture != null else _sprite.texture


## Same blend as scripts/forgotten_valley_house.gd: full night, plus a partial
## glow through dawn and dusk.
func _night_amount() -> float:
	var world := _get_autoload("global")
	if world == null or not world.has_method("get_current_world_day_cycle_state"):
		return 0.0
	var cycle: Dictionary = world.call("get_current_world_day_cycle_state")
	var night := clampf(float(cycle.get("night", 0.0)), 0.0, 1.0)
	var twilight := maxf(float(cycle.get("dawn", 0.0)), float(cycle.get("dusk", 0.0)))
	return clampf(maxf(night, twilight * 0.42), 0.0, 1.0)


func _lights_out() -> bool:
	var world := _get_autoload("global")
	if world == null or not world.has_method("get_world_clock_hour"):
		return false
	var hour := float(world.call("get_world_clock_hour"))
	if hour < LIGHTS_OUT_FROM or hour > LIGHTS_OUT_TO:
		return false
	return absi(hash(town_id) + building_index * 7919) % 3 == 0


func _player_near_door() -> bool:
	if not is_inside_tree():
		return false
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return false
	return player.global_position.distance_to(global_position + DOOR_OFFSET) <= DOOR_OPEN_RADIUS


## Windows go grey while barbarians hold the town: nobody is home.
func _town_abandoned() -> bool:
	if town_id.is_empty():
		return false
	var towns_node := _get_towns()
	if towns_node == null or not towns_node.has_method("get_stance"):
		return false
	return String(towns_node.call("get_stance", town_id)) == "occupied"


func _get_autoload(autoload_name: String) -> Node:
	var tree := get_tree()
	if tree == null:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(NodePath(autoload_name))

