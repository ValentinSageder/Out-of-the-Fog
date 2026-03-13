extends Node2D

# --- Einstellungen ---
@export var enemy_scene: PackedScene
@export var spawn_interval: float = 3
@export var max_enemies: int = 15

# --- Intern ---
var current_enemies: Array[Node2D] = []
var spawn_timer: Timer

func _ready() -> void:
	spawn_timer = Timer.new()
	spawn_timer.wait_time = spawn_interval
	spawn_timer.one_shot = false
	spawn_timer.autostart = true
	add_child(spawn_timer)
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)


func _on_spawn_timer_timeout() -> void:
	# 1) Safe cleanup: entferne null / freed / nicht im Baum stehende Einträge
	current_enemies = current_enemies.filter(func(enemy):
		return enemy != null and is_instance_valid(enemy) and enemy.is_inside_tree()
	)

	# Limit prüfen
	if current_enemies.size() >= max_enemies:
		return

	# Spawnpunkt auswählen
	var spawn_points = get_children().filter(func(c): return c is Marker2D)
	if spawn_points.is_empty():
		return

	var spawn_point: Marker2D = spawn_points[randi() % spawn_points.size()]

	# Gegner instanziieren
	if enemy_scene == null:
		return

	var enemy_instance: Node2D = enemy_scene.instantiate()
	enemy_instance.global_position = spawn_point.global_position

	# Gegner in Szene hinzufügen (oder als child von self, je nach gewünschter Struktur)
	get_tree().current_scene.add_child(enemy_instance)

	# Gegner in Liste speichern
	current_enemies.append(enemy_instance)

	# Connect tree_exited *without* binding the node itself.
	# This is the correct connect usage: connect(signal_name, callable, binds_array)
	# We avoid binding the enemy node to prevent accidental reference cycles.
	enemy_instance.connect("tree_exited", Callable(self, "_on_enemy_tree_exited"))


func _on_enemy_tree_exited() -> void:
	# Wenn ein Gegner den Baum verlässt, räumen wir die Liste auf (null-safe).
	# Keine Argumente hier - wir führen die gleiche safe-filter-Cleanup durch.
	current_enemies = current_enemies.filter(func(enemy):
		return enemy != null and is_instance_valid(enemy) and enemy.is_inside_tree()
		)
