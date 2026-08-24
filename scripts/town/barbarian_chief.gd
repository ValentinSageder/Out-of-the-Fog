extends "res://scripts/town/barbarian.gd"

## Barbarian warband chief: bigger stats, and a toast-free war-horn aura pulse
## every 12 s that stamps a "war_horn_until" meta on all barbarians within
## 300 px — barbarians read that meta for a x1.25 damage bonus on payloads.

const WAR_HORN_INTERVAL := 12.0
const WAR_HORN_RADIUS := 300.0
const WAR_HORN_BUFF_DURATION := 6.0

var _war_horn_left := WAR_HORN_INTERVAL


func _init() -> void:
	# Runs before scene property restore and before _ready, so barbarian.gd's
	# _ready applies these chief-grade stats.
	barbarian_base_health = 1400
	barbarian_base_attack = 55
	barbarian_base_defense = 12
	barbarian_speed = 64.0
	barbarian_xp_reward = 600
	barbarian_coin_reward = 80
	barbarian_kind = "barbarian_chief"


func _physics_process(delta: float) -> void:
	if alive:
		_war_horn_left -= delta
		if _war_horn_left <= 0.0:
			_war_horn_left = WAR_HORN_INTERVAL
			_pulse_war_horn()
	super._physics_process(delta)


func _pulse_war_horn() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var until := _town_now() + WAR_HORN_BUFF_DURATION
	var radius_sq := WAR_HORN_RADIUS * WAR_HORN_RADIUS
	for node in tree.get_nodes_in_group("barbarian"):
		var raider := node as Node2D
		if raider == null or not is_instance_valid(raider):
			continue
		if global_position.distance_squared_to(raider.global_position) > radius_sq:
			continue
		raider.set_meta("war_horn_until", until)
	_play_war_horn_pulse_visual()


func _play_war_horn_pulse_visual() -> void:
	var sprite := _get_anim_sprite()
	if sprite == null:
		return
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color(1.35, 0.85, 0.65, 1.0), 0.12)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.4)
