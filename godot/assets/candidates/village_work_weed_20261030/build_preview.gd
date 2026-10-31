extends SceneTree

func _initialize() -> void:
	var base := "res://assets/candidates/village_work_weed_20261030/"
	var source := Image.load_from_file(base + "source.png")
	var crop := source.get_region(Rect2i(64, 175, 1036, 956))
	crop.resize(207, 191, Image.INTERPOLATE_LANCZOS)
	assert(crop.save_png(base + "work_weed.png") == OK)
	var tiny := crop.duplicate() as Image
	tiny.resize(20, 24, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(160, 100, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#dbe6bc"))
	canvas.blend_rect(tiny, Rect2i(0, 0, 20, 24), Vector2i(20, 38))
	var enlarged := tiny.duplicate() as Image
	enlarged.resize(60, 72, Image.INTERPOLATE_NEAREST)
	canvas.blend_rect(enlarged, Rect2i(0, 0, 60, 72), Vector2i(76, 14))
	assert(canvas.save_png(base + "scale_review.png") == OK)
	quit()
