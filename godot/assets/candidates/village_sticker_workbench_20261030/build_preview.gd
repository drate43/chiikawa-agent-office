extends SceneTree

func _initialize() -> void:
	var base := "res://assets/candidates/village_sticker_workbench_20261030/"
	var source := Image.load_from_file(base + "source.png")
	var crop := source.get_region(Rect2i(74, 189, 1417, 677))
	crop.resize(284, 135, Image.INTERPOLATE_LANCZOS)
	assert(crop.save_png(base + "sticker_workbench.png") == OK)
	var tiny := crop.duplicate() as Image
	tiny.resize(72, 34, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(320, 120, false, Image.FORMAT_RGBA8)
	canvas.fill(Color("#dbe6bc"))
	canvas.blend_rect(tiny, Rect2i(0, 0, 72, 34), Vector2i(24, 43))
	var exam := Image.load_from_file("res://assets/candidates/village_exam_desk_v1/exam_desk.png")
	exam.resize(46, 21, Image.INTERPOLATE_LANCZOS)
	canvas.blend_rect(exam, Rect2i(0, 0, 46, 21), Vector2i(126, 56))
	var enlarged := tiny.duplicate() as Image
	enlarged.resize(144, 68, Image.INTERPOLATE_NEAREST)
	canvas.blend_rect(enlarged, Rect2i(0, 0, 144, 68), Vector2i(176, 24))
	assert(canvas.save_png(base + "scale_review.png") == OK)
	quit()
