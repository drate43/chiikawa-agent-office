extends SceneTree

func _initialize() -> void:
	var base := "res://assets/candidates/village_training_target_20261030/"
	var source := Image.load_from_file(base + "source.png")
	var crop := source.get_region(Rect2i(230, 123, 824, 986))
	crop.resize(165, 197, Image.INTERPOLATE_LANCZOS)
	assert(crop.save_png(base + "training_target.png") == OK)
	var tiny := crop.duplicate() as Image
	tiny.resize(40, 48, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(240, 120, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#dbe6bc"))
	canvas.blend_rect(tiny, Rect2i(0, 0, 40, 48), Vector2i(24, 40))
	var enlarged := tiny.duplicate() as Image
	enlarged.resize(80, 96, Image.INTERPOLATE_NEAREST)
	canvas.blend_rect(enlarged, Rect2i(0, 0, 80, 96), Vector2i(100, 12))
	assert(canvas.save_png(base + "scale_review.png") == OK)
	quit()
