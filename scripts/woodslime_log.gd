extends Node2D

@export var walk_through := false

func _ready() -> void:
	var log := get_node_or_null("PermanentLog") as StaticBody2D
	var slime := get_node_or_null("WoodSlime")
	if log != null:
		log.set("walk_through", walk_through)
		log.collision_layer = 0 if walk_through else 1
	if slime != null and slime.has_method("configure_log"):
		slime.call("configure_log", log)
