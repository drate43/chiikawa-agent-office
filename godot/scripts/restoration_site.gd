extends Node2D

# Default-map view of the fictional shared-shelter restoration: stage layers drawn with existing shapes
# and the existing bench texture, plus a short celebration when a stage rises. No session writes.
const BENCH_TEXTURE := preload("res://assets/candidates/village_bench_canon_style_v1/bench.png")
const CELEBRATE_SECONDS := 4.0
const INK := Color("#304e35")
var world
var celebrate_left := 0.0


func _ready() -> void:
	position = world.LAYOUT.zones.rest + Vector2(150, -150)
	z_index = -1 # Characters walking past stay in front of the site.
	world.restoration.stage_advanced.connect(celebrate)


func _process(delta: float) -> void:
	visible = not world.expanded_map
	if celebrate_left > 0.0:
		celebrate_left = maxf(0.0, celebrate_left - delta)
		queue_redraw()


func celebrate(stage: Dictionary) -> void:
	celebrate_left = CELEBRATE_SECONDS
	var line := String(stage.get("toast", ""))
	world.status_label.text = "공동 쉼터 · %s\n%s" % [stage.get("name", ""), line]
	world.debug_overlay.log_village_event("restoration_" + String(stage.get("id", "")), "공동 쉼터 · " + String(stage.get("name", "")), [], "completed")
	world.district_rest.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var stage: int = world.restoration.stage_index()
	var pop := 1.0 + 0.12 * sin(celebrate_left * 9.0) * (celebrate_left / CELEBRATE_SECONDS)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pop)
	if stage == 0:
		# Same repair barrier language as the expanded-map site.
		for x in [-40, 40]:
			draw_line(Vector2(x, -45), Vector2(x, 10), Color("#89684b"), 6.0)
		draw_line(Vector2(-52, -30), Vector2(52, -30), Color("#e4b955"), 12.0)
		for x in range(-46, 50, 18):
			draw_line(Vector2(x, -35), Vector2(x + 9, -25), Color("#795d42"), 4.0)
	if stage >= 1:
		draw_set_transform(Vector2(0, 6), 0.0, Vector2(pop, pop * 0.35))
		draw_circle(Vector2.ZERO, 62, Color("#cdb08a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * pop)
	if stage >= 2:
		for x in [-44, 44]:
			draw_line(Vector2(x, 4), Vector2(x, -52), Color("#89684b"), 7.0)
	if stage >= 3:
		draw_colored_polygon(PackedVector2Array([Vector2(-62, -48), Vector2(0, -86), Vector2(62, -48)]), Color("#c7714d"))
		draw_line(Vector2(-64, -48), Vector2(64, -48), Color("#8a4a35"), 4.0)
	if stage >= 4:
		draw_texture_rect_region(BENCH_TEXTURE, Rect2(Vector2(-35, -24), Vector2(70, 33)), Rect2(368, 324, 983, 356))
	if stage >= 5:
		for offset in [Vector2(-58, 18), Vector2(-40, 26), Vector2(42, 24), Vector2(60, 16)]:
			draw_line(offset, offset + Vector2(0, -9), Color("#5f8a4a"), 2.0)
			for petal in [Vector2(-3, -9), Vector2(3, -9), Vector2(0, -12), Vector2(0, -6)]:
				draw_circle(offset + petal, 3.0, Color("#fff2d6"))
			draw_circle(offset + Vector2(0, -9), 2.0, Color("#e4b35c"))
	if stage >= 6:
		for x in [-50, 50]:
			draw_line(Vector2(x, -48), Vector2(x, -38), Color("#705b44"), 2.0)
			draw_circle(Vector2(x, -33), 9.0, Color(1.0, 0.86, 0.45, 0.35))
			draw_circle(Vector2(x, -33), 5.0, Color("#ffd36e"))
	if celebrate_left > 0.0:
		var t := CELEBRATE_SECONDS - celebrate_left
		for i in range(10):
			var angle := TAU * i / 10.0
			draw_circle(Vector2(cos(angle), sin(angle)) * (30.0 + t * 26.0) + Vector2(0, -40), 3.5, Color(["#f2a7b8", "#ffd36e", "#a9d7f0"][i % 3]))
	draw_set_transform(Vector2.ZERO)
	var current: Dictionary = world.restoration.stages[stage]
	var count: int = world.restoration.credited.size()
	var title := "공동 쉼터 · %s" % current.get("name", "")
	if stage + 1 < world.restoration.stages.size():
		title += " (%d/%d)" % [count, int(world.restoration.stages[stage + 1].at)]
	draw_string(ThemeDB.fallback_font, Vector2(-90, 46), title, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, INK)
	draw_string(ThemeDB.fallback_font, Vector2(-110, 62), "가상 마을 복원 · 생산성 지표 아님", HORIZONTAL_ALIGNMENT_CENTER, 220, 12, INK)
