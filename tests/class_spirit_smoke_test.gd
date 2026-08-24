extends SceneTree

const SPIRIT_SCRIPT := preload("res://scripts/class_spirit.gd")
const CLASS_ROWS := {
	"berserk": 0,
	"healer": 1,
	"mage": 2,
	"tank": 3,
}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for class_id: String in CLASS_ROWS:
		var spirit := SPIRIT_SCRIPT.new() as Node2D
		spirit.call("configure", class_id)
		root.add_child(spirit)
		await process_frame

		var sprite := spirit.get_node_or_null("PixelArt") as Sprite2D
		spirit.set_process(false)
		if sprite == null:
			_fail("%s spirit has no PixelArt sprite" % class_id)
			return
		if sprite.hframes != 4 or sprite.vframes != 4:
			_fail("%s spirit does not use a 4x4 sprite sheet" % class_id)
			return
		if sprite.frame_coords.y != int(CLASS_ROWS[class_id]):
			_fail("%s spirit uses the wrong sprite row" % class_id)
			return

		var first_frame := sprite.frame_coords.x
		spirit.call("_process", 0.2)
		if sprite.frame_coords.x == first_frame:
			_fail("%s spirit idle animation did not advance" % class_id)
			return

		spirit.call("play_attack_salto", 0.4, Vector2.LEFT)
		if sprite.hframes != 8 or sprite.texture.resource_path != "res://art/spirits/class_spirits_salto.png":
			_fail("%s spirit did not switch to the salto tileset" % class_id)
			return
		spirit.call("_process", 0.2)
		if sprite.frame_coords.x < 3 or is_zero_approx(sprite.rotation):
			_fail("%s spirit salto did not rotate and advance" % class_id)
			return
		spirit.call("_process", 0.25)
		if sprite.hframes != 4 or sprite.texture.resource_path != "res://art/spirits/class_spirits.png":
			_fail("%s spirit did not return to the idle tileset" % class_id)
			return
		if not is_zero_approx(sprite.rotation):
			_fail("%s spirit kept its salto rotation after landing" % class_id)
			return
		spirit.queue_free()
		await process_frame

	print("class_spirit_smoke_test: PASS")
	quit()


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
