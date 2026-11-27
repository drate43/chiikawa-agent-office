extends SceneTree

const Village := preload("res://scenes/idle_village.tscn")
const Ground := preload("res://scripts/idle_game/idle_open_ground.gd")


class GroundCanvas extends Node2D:
	var mode := ""
	var bounds := Rect2()
	var texture: Texture2D
	var zones: Dictionary
	var zone_textures: Dictionary
	var drawn_modes: Array[String] = []

	func _draw() -> void:
		Ground.draw_ground(self, mode, bounds, texture, zones, zone_textures)
		drawn_modes.append(mode)


var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var world := Village.instantiate()
	var save_path := "/private/tmp/idle-visual-scale-%d.json" % OS.get_process_id()
	world.save_path = save_path
	root.add_child(world)
	world.set_process(false)
	var camera: Camera2D = world.camera_controller.camera
	camera.zoom = Vector2.ONE
	camera.global_position = Vector2(720, 405)
	camera.force_update_scroll()
	await process_frame
	_check_cast_and_facilities(world)

	var canvas := GroundCanvas.new()
	root.add_child(canvas)
	for mode in ["base", "east", "full"]:
		check(world.set_map_mode(mode), "map opens from the central village: " + mode)
		canvas.mode = mode
		canvas.bounds = world.map_bounds
		canvas.texture = world.visual_textures["ground"]
		canvas.zones = world.map_zones
		canvas.zone_textures = world.map_zone_textures
		canvas.queue_redraw()
		await process_frame
		await process_frame
	check(canvas.drawn_modes == ["base", "east", "full"], "all three terrain modes draw in Godot")
	world.queue_free()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
	print("IDLE WORLD VISUAL SCALE: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)


func _check_cast_and_facilities(world: Node2D) -> void:
	check(world.resident_nodes.size() == 8, "all eight residents are loaded")
	for actor: Node2D in world.resident_nodes:
		var bounds: Rect2 = actor.sprite_bounds()
		check(bounds.size.y > 0.0, actor.character_id + " has visible body geometry")
		var frame: Texture2D = actor.sprite.sprite_frames.get_frame_texture(actor.sprite.animation, 0)
		print("%s imported=%s visible_height=%.1f" % [actor.character_id, frame.get_size(), bounds.size.y])

	for resident: Dictionary in world.content.residents:
		var visual: Dictionary = resident.home_visual
		var anchor := Vector2(float(resident.home[0]), float(resident.home[1]))
		var pivot := Vector2(float(visual.pivot[0]), float(visual.pivot[1]))
		var size := Vector2(float(visual.size[0]), float(visual.size[1]))
		var destination := Rect2(anchor - pivot, size)
		var kind := "cave" if resident.id == "hachiware" else "home"
		var art: Texture2D = world.visual_textures[visual.asset]
		check(art.get_image() != null, resident.id + " has loaded home art")
		if resident.id in ["chiikawa", "hachiware"]:
			_check_home_opening(world, resident.id, art, destination, visual.region)
		print("%s %s texture=%s destination=%s" % [resident.id, kind, art.get_size(), destination.size])

	for venue: String in world.armor_hub.anchors:
		var staff: Node2D = world.venue_staff_sprites[venue]
		var booth: Rect2 = world.armor_hub._booth_rects[venue]
		var frame: Texture2D = staff.sprite.sprite_frames.get_frame_texture("idle_S", 0)
		check(frame.get_image() != null, venue + " has loaded staff art")
		if venue == "ramen":
			var exterior: Texture2D = world.armor_hub.BOOTHS.ramen
			var art_size := Vector2(exterior.get_image().get_used_rect().size)
			var painted_height := booth.size.y * art_size.y / exterior.get_height()
			check(painted_height >= 120.0, "ramen shop exterior stands taller than its 70px staff")
		print("%s staff texture=%s booth destination=%s" % [venue, frame.get_size(), booth.size])

	_check_tabletop(world)
	_check_workbench(world)


func _check_home_opening(world: Node2D, id: String, art: Texture2D, destination: Rect2, crop: Array) -> void:
	# Measure the painted doorway in source pixels, then project it through the authored crop.
	var source := Rect2(crop[0], crop[1], crop[2], crop[3])
	var door := Rect2(410, 342, 501, 620) if id == "chiikawa" else Rect2(419, 282, 790, 572)
	var image := art.get_image()
	check(Rect2(Vector2.ZERO, art.get_size()).encloses(source) and source.encloses(door),
		id + " doorway remains inside the displayed source crop")
	var paint := image.get_pixelv(Vector2i(door.get_center()))
	var is_door_color := paint.b > paint.r + 0.12 if id == "chiikawa" else paint.r > paint.b + 0.18
	check(paint.a > 0.9 and is_door_color, id + " guide samples the painted blue door or warm cave interior")
	var scale := destination.size / source.size
	var guide := Rect2((door.position - source.position) * scale, door.size * scale)
	for actor: Node2D in world.resident_nodes:
		if actor.character_id != id:
			continue
		var height: float = actor.sprite_bounds().size.y
		var width: float = actor.sprite_bounds().size.x
		check(guide.size.y + 2.0 >= height and guide.size.x + 2.0 >= width,
			id + " opening fits the standing resident at the authored scale")
		var view := world.get_canvas_transform()
		print("%s opening screen=%s extent=%s cast=%s" % [id,
			view * (destination.position + guide.position), guide.size * view.get_scale(), Vector2(width, height)])


func _check_tabletop(world: Node2D) -> void:
	var hub: RefCounted = world.armor_hub
	var tabletop: Vector2 = hub.tabletop_center
	var table_art: Texture2D = world.visual_textures.noodle_table
	var row := roundi(hub.NOODLE_TABLETOP_UV_Y * table_art.get_height())
	var paint := table_art.get_image().get_pixel(table_art.get_width() / 2, row)
	check(paint.a > 0.9 and paint.r > 0.8 and paint.r > paint.b, "tabletop pivot samples the painted wood")
	var view := world.get_canvas_transform()
	for node_id: int in world.content.activities.shared_meal.approaches:
		var feet: Vector2 = world.path_graph.get_point_position(node_id)
		var world_gap := feet.y - tabletop.y
		check(world_gap >= 35.0 and world_gap <= 45.0, "tabletop sits below the diner chest at both existing seats")
		var top_screen := view * tabletop
		var feet_screen := view * feet
		check(is_equal_approx(feet_screen.y - top_screen.y, world_gap * view.get_scale().y),
			"camera projection preserves tabletop-to-seat clearance")
		print("tabletop screen=%s seat screen=%s vertical_gap=%.1f" %
			[top_screen, feet_screen, feet_screen.y - top_screen.y])

func _check_workbench(world: Node2D) -> void:
	var workbench: Sprite2D
	for child: Node in world.get_children():
		if child is Sprite2D and child.texture == world.live_work_texture:
			workbench = child
			break
	check(workbench != null, "the workbench texture is drawn by the world sprite")
	if workbench == null:
		return
	var uv := Vector2(0.5, 0.34)
	var texture: Texture2D = workbench.texture
	var paint := texture.get_image().get_pixelv(Vector2i(texture.get_size() * uv))
	check(paint.a > 0.9 and paint.r > 0.8 and paint.r > paint.b, "workbench pivot samples the wooden top")
	var drawn_rect := workbench.get_rect()
	check((drawn_rect.size * workbench.scale).is_equal_approx(Vector2(170.0, 81.0)),
		"workbench is drawn at its authored size")
	var surface := workbench.to_global(drawn_rect.position + drawn_rect.size * uv)
	var view := world.get_canvas_transform()
	var surface_screen := view * surface
	for node_id: int in world.content.live_workstation.approaches:
		var feet: Vector2 = world.path_graph.get_point_position(node_id)
		var feet_screen := view * feet
		var screen_gap := feet_screen.y - surface_screen.y
		check(is_equal_approx(screen_gap, 40.0 * view.get_scale().y), "workbench top is 40px above each worker’s feet")
		print("workbench screen=%s worker screen=%s vertical_gap=%.1f" %
			[surface_screen, feet_screen, screen_gap])

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)
