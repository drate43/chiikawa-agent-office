extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const FrameGeometry := preload("res://scripts/frame_geometry.gd")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("IDLE WAKE FAIL: " + message)


func _run() -> void:
	var save_path := "/private/tmp/idle-wake-%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(save_path)
	var village := SCENE.instantiate()
	village.save_path = save_path
	village.live_bridge_enabled = false
	root.add_child(village)
	village.set_process(false)
	var room_sprite := AnimatedSprite2D.new()
	root.add_child(room_sprite)
	var contact := Vector2(230, 175)
	for resident in village.resident_nodes:
		resident.pose_home_view(room_sprite, contact, 0.6, false, true)
		_check(room_sprite.visible and room_sprite.animation == "idle_S" and not room_sprite.flip_h,
			"awake room resident keeps their standing pose and faces the room normally")
		resident.pose_home_view(room_sprite, contact, 0.6, true, true)
		_check(room_sprite.visible and room_sprite.animation == "clip_context_sleeping_S" and room_sprite.flip_h,
			"sleep uses the resident's explicit lying pose and room orientation")
		var frame := room_sprite.sprite_frames.get_frame_texture(room_sprite.animation, 0)
		var pivot := FrameGeometry.RUNTIME_FOOT_PIVOT if frame.get_width() == FrameGeometry.RUNTIME_FRAME_SIZE else FrameGeometry.FOOT_PIVOT
		_check((room_sprite.position + (pivot - frame.get_size() * 0.5) * room_sprite.scale).is_equal_approx(contact),
			"the room view preserves the contact point when switching to sleep")
	room_sprite.queue_free()
	village.environment_elapsed_offset = 180.0
	OS.set_environment("CHIIKAWA_WEATHER", "clear")
	village.materials = 2
	_check(village.place_prop("cushion"), "nap uses a placed cushion")
	village.cushion_owner = 1
	var state: Dictionary = village.resident_states[1]
	state.action = "cushion"
	state.phase = "act"
	state.remaining = 0.1
	state.goal_id = int(village.content.activities.cushion.approaches[0])
	state.position = village.path_graph.get_point_position(state.goal_id)
	village.resident_nodes[1].position = state.position
	village.resident_nodes[1].play_action("cushion", Vector2.DOWN)
	var materials_before: int = village.materials
	village.tick_game(0.25)
	_check(village.resident_states[1].phase == "wake", "nap transitions into a visible wake phase")
	_check(village.resident_nodes[1].sprite.animation == "clip_waking_up_S",
		"wake uses the existing V1 clip")
	_check(village.materials == materials_before, "waking gives no material")
	village.tick_game(2.25)
	_check(village.resident_states[1].phase != "wake", "wake ends before the next life activity")
	village.queue_free()
	await process_frame
	DirAccess.remove_absolute(save_path)
	print("IDLE WAKE: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
