extends SceneTree

const OUTPUT := "res://assets/samples/"


func _initialize() -> void:
	var reference := _draw_character(Color(0.68, 0.72, 0.78), 0, 0)
	reference.save_png(OUTPUT + "sample_reference.png")
	var sheet := Image.create(512, 1024, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.TRANSPARENT)
	for direction in range(8):
		for frame in range(4):
			var cell := _draw_character(Color.from_hsv(float(direction) / 8.0, 0.65, 0.95), direction, frame)
			sheet.blit_rect(cell, Rect2i(0, 0, 128, 128), Vector2i(frame * 128, direction * 128))
	sheet.save_png(OUTPUT + "sample_walk_8dir.png")
	var invalid := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	invalid.fill(Color.MAGENTA)
	invalid.save_png(OUTPUT + "invalid_sheet.png")
	print("Generated three synthetic PNG assets")
	quit()


func _draw_character(accent: Color, direction: int, frame: int) -> Image:
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	var bounce := frame % 2 * 3
	for y in range(16, 105):
		for x in range(20, 108):
			var head := Vector2(x - 64, y - (51 - bounce)).length() < 32
			var body := pow(float(x - 64) / 25.0, 2) + pow(float(y - (88 - bounce)) / 23.0, 2) < 1.0
			if head or body:
				image.set_pixel(x, y, Color(0.94, 0.91, 0.8))
	for y in range(4, 14):
		for x in range(4, 18):
			image.set_pixel(x, y, accent)
	for dot in range(frame + 1):
		for y in range(5, 11):
			for x in range(87 + dot * 9, 93 + dot * 9):
				image.set_pixel(x, y, Color(0.15, 0.15, 0.17))
	for y in range(45 - bounce, 51 - bounce):
		for x in [51, 73]:
			image.set_pixel(x, y, Color(0.12, 0.12, 0.14))
	for x in range(58, 70):
		image.set_pixel(x, 67 - bounce, Color(0.42, 0.25, 0.28))
	for x in range(39, 53):
		image.set_pixel(x, 111 - bounce, accent)
	for x in range(75, 89):
		image.set_pixel(x, 111 - bounce, accent)
	# The direction index is encoded as a second colored strip (1 to 8 pixels).
	for x in range(4, 5 + direction):
		for y in range(16, 20):
			image.set_pixel(x, y, accent)
	return image
