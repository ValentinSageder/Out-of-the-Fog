extends Node

const CLASS_SPIRIT_SCRIPT := preload("res://scripts/class_spirit.gd")
const EXPECTED_SCALE := 0.21


func _ready() -> void:
	for class_id in ["berserk", "healer", "mage", "tank"]:
		var spirit := CLASS_SPIRIT_SCRIPT.new() as Node2D
		spirit.call("configure", class_id)
		add_child(spirit)
		await get_tree().process_frame
		var sprite := spirit.get_node_or_null("PixelArt") as Sprite2D
		if sprite == null or not is_equal_approx(sprite.scale.x, EXPECTED_SCALE):
			push_error("Spirit scale failed for %s" % class_id)
			get_tree().quit(1)
			return
		spirit.queue_free()
	print("CLASS_SPIRIT_SCALE_TEST_PASS")
	get_tree().quit(0)
