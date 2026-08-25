extends Node2D
class_name FarmlandsIntroStory

const PHYSICS_LAYERS := preload("res://scripts/collision_layers.gd")
const SLIME_SCENE := preload("res://scenes/enemy.tscn")
const MERCHANT_SCENE := preload("res://scenes/Town/traveling_merchant.tscn")
const BARBARIAN_SCENE := preload("res://scenes/Town/barbarian.tscn")
const LANTERN_TEXTURE := preload("res://art/Towns/generated/prop_lantern_post.png")

const TOWN_ID := "halmstead"
const Hohenfels_SCENE := "res://scenes/World/hohenfels.tscn"
const LANTERN_POSITIONS: Array[Vector2] = [
	Vector2(-1330, 182), Vector2(-1200, 92), Vector2(-1080, -14),
	Vector2(-970, -124), Vector2(-866, -236),
]
const MINE_CENTER := Vector2(-804, -306)
const ROYAL_GATE := Vector2(-160, -1248)
const ESCORT_ROUTE: Array[Vector2] = [
	Vector2(-1450, 260), Vector2(-608, 192), Vector2(-608, -240),
	Vector2(-160, -240), Vector2(-160, -720), ROYAL_GATE,
]
const BANDIT_POSITIONS: Array[Vector2] = [
	Vector2(-570, -80), Vector2(-390, -250), Vector2(-175, -480),
	Vector2(-238, -790), Vector2(-102, -1010),
]

var _player: Node2D
var _world_root: Node2D
var _lanterns: Array[Node2D] = []
var _merchant: CharacterBody2D
var _mine_slimes_alive := 0
var _transition_started := false
var _hint: Label

func _ready() -> void:
	name = "FirstActStory"
	_world_root = get_parent() as Node2D
	_player = get_tree().get_first_node_in_group("player") as Node2D
	_build_lantern_path()
	_build_mine_sign()
	_build_hint()
	var state := _state()
	if not bool(state.get("intro_started", false)):
		state["intro_started"] = true
		_store_state(state)
		global.queue_tutorial_text("Beyond the Foggy Valley lies Halmstead. Relight the five lanterns on the abandoned mine-road.")
	if _lantern_count() >= LANTERN_POSITIONS.size() and not bool(state.get("intro_mine_cleared", false)):
		call_deferred("_spawn_mine_encounter")
	elif bool(state.get("intro_mine_cleared", false)) and not bool(state.get("intro_escort_complete", false)):
		call_deferred("_begin_merchant_escort")

func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	_update_hint()
	if _merchant != null and is_instance_valid(_merchant) and not _transition_started:
		if _merchant.global_position.distance_to(ROYAL_GATE) <= 150.0 \
				and _player != null and _player.global_position.distance_to(_merchant.global_position) <= 260.0:
			_complete_merchant_escort()

func _unhandled_input(event: InputEvent) -> void:
	if event == null or _player == null or not is_instance_valid(_player):
		return
	var interact := false
	if event is InputEventKey:
		var key_event := event as InputEventKey
		interact = key_event.pressed and not key_event.echo and key_event.keycode == KEY_E
	elif event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		interact = mouse_event.pressed and mouse_event.button_index == MOUSE_BUTTON_RIGHT
	if not interact:
		return
	var nearest := _nearest_unlit_lantern()
	if nearest != null:
		_light_lantern(nearest)
		get_viewport().set_input_as_handled()

func can_enter_hohenfels() -> bool:
	return bool(_state().get("intro_escort_complete", false))

func _state() -> Dictionary:
	if towns != null and towns.has_method("get_state"):
		return (towns.get_state(TOWN_ID) as Dictionary).duplicate(true)
	return (global.town_states.get(TOWN_ID, {}) as Dictionary).duplicate(true)

func _store_state(state: Dictionary) -> void:
	global.town_states[TOWN_ID] = state.duplicate(true)
	global.save_to_disk()

func _lantern_count() -> int:
	return clampi(int(_state().get("intro_lanterns_lit", 0)), 0, LANTERN_POSITIONS.size())

func _build_lantern_path() -> void:
	var lit_count := _lantern_count()
	for index in range(LANTERN_POSITIONS.size()):
		var lantern := Node2D.new()
		lantern.name = "MineRoadLantern_%d" % (index + 1)
		lantern.position = LANTERN_POSITIONS[index]
		lantern.set_meta("story_lantern_index", index)
		var sprite := Sprite2D.new()
		sprite.name = "PixelArt"
		sprite.texture = LANTERN_TEXTURE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = Vector2(0, -20)
		lantern.add_child(sprite)
		_world_root.add_child(lantern)
		_lanterns.append(lantern)
		_set_lantern_visual(lantern, index < lit_count)

func _set_lantern_visual(lantern: Node2D, lit: bool) -> void:
	lantern.set_meta("lit", lit)
	var sprite := lantern.get_node_or_null("PixelArt") as Sprite2D
	if sprite != null:
		sprite.modulate = Color(1.0, 0.88, 0.56, 1.0) if lit else Color(0.30, 0.35, 0.37, 0.92)
	var glow := lantern.get_node_or_null("WarmGlow") as PointLight2D
	if lit and glow == null:
		glow = PointLight2D.new()
		glow.name = "WarmGlow"
		glow.position = Vector2(0, -28)
		glow.texture = _radial_light_texture()
		glow.energy = 0.8
		glow.color = Color(1.0, 0.58, 0.18)
		glow.texture_scale = 2.2
		lantern.add_child(glow)
	elif glow != null:
		glow.visible = lit

func _radial_light_texture() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in range(32):
		for x in range(32):
			var distance := Vector2(float(x) - 15.5, float(y) - 15.5).length() / 16.0
			var alpha := clampf(1.0 - distance, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 0.72, 0.24, alpha * alpha))
	return ImageTexture.create_from_image(image)

func _build_mine_sign() -> void:
	var sign := Label.new()
	sign.name = "AbandonedMineLabel"
	sign.text = "ABANDONED MINE"
	sign.position = MINE_CENTER + Vector2(-58, -72)
	sign.add_theme_font_size_override("font_size", 10)
	sign.add_theme_color_override("font_color", Color(0.80, 0.72, 0.55))
	sign.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.02, 0.95))
	sign.add_theme_constant_override("shadow_offset_x", 1)
	sign.add_theme_constant_override("shadow_offset_y", 1)
	_world_root.add_child(sign)

func _build_hint() -> void:
	_hint = Label.new()
	_hint.name = "StoryInteractionHint"
	_hint.text = "[E] Light lantern"
	_hint.position = Vector2(-70, -66)
	_hint.size = Vector2(140, 20)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
	_hint.visible = false
	add_child(_hint)

func _nearest_unlit_lantern() -> Node2D:
	var nearest: Node2D
	var nearest_distance := 82.0
	for lantern in _lanterns:
		if bool(lantern.get_meta("lit", false)):
			continue
		var distance := _player.global_position.distance_to(lantern.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = lantern
	return nearest

func _update_hint() -> void:
	if _hint == null or _player == null:
		return
	var nearest := _nearest_unlit_lantern()
	_hint.visible = nearest != null
	if nearest != null:
		_hint.global_position = nearest.global_position + Vector2(-70, -70)

func _light_lantern(lantern: Node2D) -> void:
	var index := int(lantern.get_meta("story_lantern_index", 0))
	var lit_count := _lantern_count()
	# The road is taught in order, keeping the opening readable rather than
	# turning it into a hunt for five unrelated switches.
	if index > lit_count:
		global.queue_tutorial_text("The flame will not carry that far. Light the nearer lantern first.")
		return
	if index < lit_count:
		return
	_set_lantern_visual(lantern, true)
	lit_count += 1
	var state := _state()
	state["intro_lanterns_lit"] = lit_count
	_store_state(state)
	global.queue_tutorial_text("Mine-road lantern %d / %d rekindled." % [lit_count, LANTERN_POSITIONS.size()])
	if lit_count >= LANTERN_POSITIONS.size():
		global.queue_tutorial_text("The abandoned mine is visible now. Something moves between the broken carts...")
		_spawn_mine_encounter()

func _spawn_mine_encounter() -> void:
	if _mine_slimes_alive > 0 or bool(_state().get("intro_mine_cleared", false)):
		return
	var offsets := [Vector2(-70, -20), Vector2(-32, 38), Vector2(18, -8), Vector2(62, 32), Vector2(78, -42), Vector2(-4, -62)]
	for offset in offsets:
		var slime := SLIME_SCENE.instantiate()
		slime.name = "MineSlime"
		slime.global_position = MINE_CENTER + offset
		_world_root.add_child(slime)
		_mine_slimes_alive += 1
		if slime.has_signal("died"):
			slime.died.connect(_on_mine_slime_died)

func _on_mine_slime_died(_victim: Node, _killer: Node) -> void:
	_mine_slimes_alive = maxi(0, _mine_slimes_alive - 1)
	if _mine_slimes_alive > 0:
		return
	var state := _state()
	state["intro_mine_cleared"] = true
	_store_state(state)
	if towns != null:
		towns.add_reputation(TOWN_ID, 24)
	global.queue_tutorial_text("The upper mine is clear. Halmstead's people gather at the road — and a frightened merchant arrives from the south.")
	_begin_merchant_escort()

func _begin_merchant_escort() -> void:
	if _merchant != null or bool(_state().get("intro_escort_complete", false)):
		return
	_merchant = MERCHANT_SCENE.instantiate() as CharacterBody2D
	_merchant.name = "StoryMerchantOdo"
	_merchant.set("merchant_name", "Merchant Odo")
	_merchant.global_position = ESCORT_ROUTE[0]
	_world_root.add_child(_merchant)
	_merchant.call("configure", ESCORT_ROUTE)
	_spawn_escort_bandits()
	global.queue_tutorial_text("Odo: \"The fog-road to Hohenfels crawls with bandits. Walk beside me, and I shall bring you before the royal gates.\"")

func _spawn_escort_bandits() -> void:
	for index in range(BANDIT_POSITIONS.size()):
		var bandit := BARBARIAN_SCENE.instantiate()
		bandit.name = "EscortBandit_%d" % (index + 1)
		bandit.global_position = BANDIT_POSITIONS[index]
		bandit.set("barbarian_kind", "barbarian_raider")
		bandit.set("barbarian_base_health", 150)
		bandit.set("barbarian_base_attack", 18)
		bandit.set("barbarian_base_defense", 3)
		_world_root.add_child(bandit)

func _complete_merchant_escort() -> void:
	_transition_started = true
	var state := _state()
	state["intro_escort_complete"] = true
	_store_state(state)
	if towns != null:
		towns.add_reputation(TOWN_ID, 20)
	global.queue_tutorial_text("Odo: \"Hohenfels. Keep near me — the heralds dislike strangers who arrive without a name.\"")
	await get_tree().create_timer(2.2).timeout
	global.queue_scene_spawn_marker(Hohenfels_SCENE, "FromFarmlandsSpawn")
	global.transition_with_loading(Hohenfels_SCENE, "The Road to Hohenfels", 0.9, 0.7)
