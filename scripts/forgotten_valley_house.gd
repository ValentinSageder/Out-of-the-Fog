extends Node2D

## Crossfades the forgotten valley house between its daylight and lit-window variants.

@onready var _day_house := $DayHouse as Sprite2D
@onready var _night_house := $NightHouse as Sprite2D

var _last_night_amount := -1.0


func _ready() -> void:
	_update_house_lighting(true)


func _process(_delta: float) -> void:
	_update_house_lighting()


func _update_house_lighting(force: bool = false) -> void:
	if _day_house == null or _night_house == null:
		return
	var cycle_state := global.get_current_world_day_cycle_state()
	var night := clampf(float(cycle_state.get("night", 0.0)), 0.0, 1.0)
	var twilight := maxf(float(cycle_state.get("dawn", 0.0)), float(cycle_state.get("dusk", 0.0)))
	var night_amount := clampf(maxf(night, twilight * 0.42), 0.0, 1.0)
	if not force and is_equal_approx(night_amount, _last_night_amount):
		return
	_last_night_amount = night_amount
	_day_house.modulate.a = 1.0 - night_amount
	_night_house.modulate.a = night_amount
