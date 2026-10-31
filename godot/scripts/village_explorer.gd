extends Node

# An optional visitor controlled by the user; it never occupies an Agent/Worker slot.
const EXPLORER_SCENE := preload("res://scenes/village_explorer_actor.tscn")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
var world: Node2D
var actor: CharacterBody2D
var follow_camera := false
var camera_before := {}


func toggle() -> void:
	if is_instance_valid(actor):
		stop()
	else:
		start()


func start() -> void:
	if is_instance_valid(actor):
		follow_camera = true
		return
	var character: Dictionary = world.CHARACTER_CAST[0]
	actor = EXPLORER_SCENE.instantiate()
	actor.name = "VillageExplorer"
	actor.walk_frames = character.walk
	actor.walk_scale = FrameGeometry.fit_scale(character.walk)
	actor.walk_preview = OS.get_environment("CHIIKAWA_WALK_PREVIEW") == "1"
	actor.move_speed = float(character.speed) * 1.2
	actor.position = world.ZONES.central + Vector2(0, 135)
	actor.z_index = 2
	world.add_child(actor)
	actor.ground_motion.connect(world.movement_dust.record_motion)
	var name_label := Label.new()
	name_label.text = "산책하는 주민"
	name_label.position = Vector2(-65, -125)
	name_label.size.x = 130
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", Color("#265c85"))
	name_label.add_theme_color_override("font_shadow_color", Color("#fff9e6"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor.add_child(name_label)
	for agent in world.agents:
		agent.manual_input_suspended = true
	camera_before = {"position": world.camera.global_position, "zoom": world.camera.zoom, "follow": world.camera_director.follow_selected}
	world.camera_director.release_to_manual()
	world.camera_director.follow_selected = false
	world.monitor_panel.follow_button.set_pressed_no_signal(false)
	world.camera.zoom = Vector2.ONE * maxf(world.camera.zoom.x, 1.05)
	follow_camera = true
	world.status_label.text = "체험 캐릭터 등장 · WASD/방향키: 걷기 · C: 따라가기 · P: 종료"
	world.control_panel.controls_host.find_child("VillageExplorerButton", true, false).text = "마을 산책 종료 · P"
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


func stop() -> void:
	if not is_instance_valid(actor):
		return
	actor.queue_free()
	actor = null
	follow_camera = false
	for agent in world.agents:
		agent.manual_input_suspended = false
	world.camera.global_position = camera_before.position
	world.camera.zoom = camera_before.zoom
	world.camera_director.follow_selected = camera_before.follow
	world.monitor_panel.follow_button.set_pressed_no_signal(camera_before.follow)
	world.camera.reset_smoothing()
	world.camera.force_update_scroll()
	camera_before.clear()
	world.status_label.text = "체험 종료 · P: 체험 캐릭터 다시 등장"
	world.control_panel.controls_host.find_child("VillageExplorerButton", true, false).text = "마을 산책 캐릭터 등장 · P"


func _process(delta: float) -> void:
	if is_instance_valid(actor) and follow_camera and not world.house_interior.room.visible:
		world.camera.global_position = actor.global_position
