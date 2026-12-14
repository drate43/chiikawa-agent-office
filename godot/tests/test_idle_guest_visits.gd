extends "res://tests/test_idle_armor_requests_world.gd"

const Guests := preload("res://scripts/idle_game/idle_guest_visits.gd")
const Life := preload("res://scripts/idle_game/idle_life_events.gd")


func _run() -> void:
	for definition: Dictionary in Guests.EVENTS:
		_scene(definition)
	_obscured()
	_offscreen()
	_interrupt(false)
	_interrupt(true)
	print("GUEST VISITS: %d/%d" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)


func _ready_guest(world: Node, id: String) -> int:
	var index: int = world.resident_states.find_custom(func(state: Dictionary): return state.id == id)
	var actor: Node2D = world.resident_nodes[index]
	world.game_seconds = 45.0
	actor.position = world.path_graph.get_point_position(53)
	actor.visible = true
	world.resident_states[index].merge({"position": actor.position, "phase": "act",
		"action": "meadow_rest", "remaining": 30.0}, true)
	world.camera_controller.frame_area(Rect2(actor.position - Vector2(450, 250), Vector2(900, 500)))
	world.camera_controller.camera.force_update_scroll()
	world._tick_life_events(.05)
	return index


func _advance_scene(world: Node, count: int) -> void:
	for i in count:
		world.game_seconds += .05
		world._tick_life_events(.05)


func _scene(definition: Dictionary) -> void:
	var world := _spawn()
	var initial: Dictionary = world.game_snapshot()
	var index := _ready_guest(world, definition.actor)
	var actor: Node2D = world.resident_nodes[index]
	var origin := actor.position
	_check(world.life_events.snapshot().get("id") == definition.id and actor.cue_label.text == definition.title,
		"an observed outdoor stop triggers " + definition.id)
	world._layout_resident_labels()
	_check(actor.cue_label.size.x <= 240 and actor.cue_label.size.y < 31 and not actor.cue_label.get_rect().intersects(actor.name_label.get_rect()),
		"guest does not overlap the name or exceed the safe display width")
	var portrait: TextureRect = actor.cue_label.get_node_or_null("GuestPortrait")
	_check(portrait != null and portrait.texture == (load("res://assets/candidates/%s_toon_v2/walk.res" % definition.guest) as SpriteFrames).get_frame_texture("idle_S", 0)
		and definition.guest in world.roster_catalog and definition.guest != definition.actor, "memory uses the named resident's portrait")
	_advance_scene(world, 21)
	var pose: AnimatedSprite2D = actor.get_node_or_null("IdleLifeEventVisual")
	_check(pose != null and not actor.sprite.visible and pose.sprite_frames.get_frame_count("default") == 12, "one grounded twelve-frame personal pose")
	_advance_scene(world, 35)
	_check(is_instance_valid(pose) and pose.frame > 0 and actor.cue_label.text == definition.action_line, "pose follows event clock")
	_advance_scene(world, 35)
	_check(actor.sprite.visible and actor.cue_label.text == definition.reply, "the guest waits for the reply")
	_advance_scene(world, 26)
	_check(not is_instance_valid(portrait) and world.life_events.snapshot().is_empty() and actor.position == origin, "visitor leaves without changing the route")
	_check(world.journal.entry_count() == 1 and world.journal.recent_entries()[0].action == "ambient_" + definition.id,
		"only observed completion enters the diary")
	_check(world.materials == initial.materials and world.discovered_scenes == initial.discovered_scenes, "visits grant no rewards")
	var resumed := Life.new()
	resumed.configure({"events": Guests.EVENTS})
	resumed.load_snapshot(world.life_events.save_snapshot(world.game_seconds), 100.0)
	_check(resumed.try_start(world._event_observations(), 209.0).is_empty(), "the cooldown survives a restart")
	_check(world.life_events.try_start(world._event_observations(), 1200.0).is_empty(), "a lone guest cannot repeat immediately")
	_dispose(world)


func _interrupt(session: bool) -> void:
	var world := _spawn()
	var index := _ready_guest(world, "hachiware")
	var actor: Node2D = world.resident_nodes[index]
	_advance_scene(world, 25)
	_check(not actor.sprite.visible, "camera pose starts before interruption")
	if session:
		actor.show_cue("승인 필요", 2.0)
		world.character_engine.interrupt_for_session(world, index)
		_check(actor.cue_label.text == "승인 필요", "the real session keeps its new cue")
	else:
		world.window_lifecycle.focused = false
		_advance_scene(world, 1)
	_check(actor.sprite.visible and not actor.cue_label.has_node("GuestPortrait") and world.life_events.snapshot().is_empty(), "cancellation releases the resident")
	_check(world.journal.entry_count() == 0, "interrupted scenes leave no journal entry")
	_dispose(world)

func _offscreen() -> void:
	var world := _spawn()
	var index := _ready_guest(world, "kani")
	var actor: Node2D = world.resident_nodes[index]
	world.camera_controller.frame_area(Rect2(1880, 270, 480, 270))
	world.camera_controller.camera.force_update_scroll()
	_advance_scene(world, 1)
	_check(world.life_events.snapshot().is_empty() and actor.sprite.visible and world.journal.entry_count() == 0,
		"a camera move away interrupts the guest without recording a scene")
	_dispose(world)

func _obscured() -> void:
	var world := _spawn()
	var index := _ready_guest(world, "chiikawa")
	var actor: Node2D = world.resident_nodes[index]
	actor.cue_label.self_modulate.a = 0.0
	_advance_scene(world, 120)
	_check(world.journal.entry_count() == 0 and actor.sprite.visible,
		"an obscured visitor leaves without a diary entry")
	_dispose(world)
