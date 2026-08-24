extends Area2D

## Interaction zone wired next to a town's `prop_town_board` prop by
## TownBuilder. Tracks player proximity (radius 40) and opens the town board
## panel (town_ui.gd) on E. Everything is duck-typed / null-guarded so the
## zone works headless and while the rest of the town UI lands incrementally.

const TOWN_UI_PATH := "res://scripts/town/town_ui.gd"
const INTERACT_RADIUS := 40.0

var town_id: String = ""

var _player_inside := false
var _hint: Label


func configure(p_town_id: String) -> void:
	town_id = p_town_id


func _ready() -> void:
	add_to_group("town_board")
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = CollisionLayers.PLAYER
	if get_node_or_null(^"shape") == null:
		var shape := CollisionShape2D.new()
		shape.name = "shape"
		var circle := CircleShape2D.new()
		circle.radius = INTERACT_RADIUS
		shape.shape = circle
		add_child(shape)
	_hint = Label.new()
	_hint.name = "hint"
	_hint.text = "[E] Town board"
	_hint.position = Vector2(-60, -58)
	_hint.size = Vector2(120, 16)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 10)
	_hint.add_theme_color_override("font_color", Color(0.93, 0.95, 0.89, 1.0))
	_hint.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_hint.add_theme_constant_override("shadow_offset_x", 1)
	_hint.add_theme_constant_override("shadow_offset_y", 1)
	_hint.visible = false
	add_child(_hint)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = true
	if _hint != null:
		_hint.visible = true
	_mark_visited()


func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = false
	if _hint != null:
		_hint.visible = false


func _input(event: InputEvent) -> void:
	if not _player_inside:
		return
	var key_event := event as InputEventKey
	if key_event == null:
		return
	if not key_event.pressed or key_event.echo or key_event.keycode != KEY_E:
		return
	var tree := get_tree()
	if tree == null:
		return
	var player := tree.get_first_node_in_group("player")
	if player != null and player.has_method("_can_accept_world_input") \
			and not bool(player.call("_can_accept_world_input")):
		return
	_open_board()
	var viewport := get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()


func _open_board() -> void:
	if not ResourceLoader.exists(TOWN_UI_PATH):
		push_warning("TownBoardZone: town_ui.gd missing — cannot open board")
		return
	var ui_script: GDScript = load(TOWN_UI_PATH)
	if ui_script == null or not _script_has_method(ui_script, "get_singleton"):
		return
	var ui: Object = ui_script.call("get_singleton", get_tree())
	if ui != null and ui.has_method("open_town_board"):
		ui.call("open_town_board", town_id)


func _mark_visited() -> void:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var towns_node := tree.root.get_node_or_null(^"towns")
	if towns_node != null and towns_node.has_method("mark_visited"):
		towns_node.call("mark_visited", town_id)


static func _script_has_method(script: Script, method_name: String) -> bool:
	for entry in script.get_script_method_list():
		if String((entry as Dictionary).get("name", "")) == method_name:
			return true
	return false
