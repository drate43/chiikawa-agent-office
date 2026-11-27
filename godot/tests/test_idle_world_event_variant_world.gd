extends SceneTree

const SCENE := preload("res://scenes/idle_village.tscn")
const Variants := preload("res://scripts/rules/event_variant_rules.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("IDLE WORLD EVENT VARIANT WORLD FAIL: " + message)

func _run() -> void:
	for variant_id in ["base", "shy_step_back", "listen_quietly"]:
		var path := "/private/tmp/idle-v01-variant-%s-%d.json" % [variant_id, OS.get_process_id()]
		var village := SCENE.instantiate()
		village.save_path = path
		village.live_bridge_enabled = false
		root.add_child(village)
		village.set_process(false)
		village.life_events.configure({"events": []})
		village.world_event_catalog.events = village.world_event_catalog.events.filter(
			func(event: Dictionary) -> bool: return event.id == "V01")
		village.world_events.configure(village.world_event_catalog, village.world_event_adapter.capabilities())
		for index in range(village.resident_states.size()):
			var state: Dictionary = village.resident_states[index]
			state.phase = "recover"
			state.remaining = 1000.0
			village.resident_states[index] = state
		for id in ["chiikawa", "hachiware"]:
			var index := 0 if id == "chiikawa" else 1
			var node := 53 if id == "chiikawa" else 38
			var state: Dictionary = village.resident_states[index]
			state.action = "rest"
			state.phase = "act"
			state.remaining = 1000.0
			state.goal_id = node
			state.position = village.path_graph.get_point_position(node)
			village.resident_states[index] = state
			village.resident_nodes[index].position = state.position
		village.game_seconds = 150.0
		var definition: Dictionary = village.world_event_catalog.events[0]
		_check(Variants.candidates(definition.performance).size() == 3, "V01 has two reusable endings")
		var before: int = village.materials
		var started: Dictionary = village.world_events.start("V01", village._world_event_observations(),
			village._world_event_context("V01"), village.game_seconds, true, variant_id)
		_check(started.status == "started" and started.event.get("variant_id") == variant_id,
			variant_id + " reserves its own commands")
		if started.status == "started":
			var next: Dictionary = village.world_events.choose_variant(definition, "chiikawa", 0.25)
			_check(next.id != variant_id, "the same ending is not selected twice in a row")
		for step in range(400):
			village.tick_game(0.25)
			if village.world_events.snapshot().is_empty():
				break
		var completed := false
		for entry in village.journal.snapshot().entries:
			if entry.action == "ambient_V01" and entry.status == "completed":
				completed = true
		_check(completed and village.materials == before,
			variant_id + " completes without game material reward")
		village.queue_free()
		await process_frame
		for suffix in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(path + suffix)
	print("IDLE WORLD EVENT VARIANT WORLD: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
