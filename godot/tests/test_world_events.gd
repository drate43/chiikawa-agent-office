extends SceneTree

const Events := preload("res://scripts/village_world_events.gd")
const Rules := preload("res://scripts/rules/world_event_rules.gd")
const Clips := preload("res://scripts/action_clips.gd")
var checks := 0
var failures := 0

class Actor extends Node2D:
	var behavior_profile := {}
	var clips
	var sprite := AnimatedSprite2D.new()
	var display_scale := 1.0
	var controlled := false
	var sleeping := false
	var task_state := "idle"
	var reaction_kind := ""
	var unique_action := ""
	var social_destination := Vector2.INF
	var route := PackedVector2Array()
	var route_index := 0
	var velocity := Vector2.ZERO
	func face_toward(_target: Vector2) -> void:
		pass

class Controller extends Node:
	var agent_activity := "idle"
	var pending_activity := ""
	var manager_visit_activity := ""
	var action_point
	var actor
	var clears := 0
	func clear_assignment() -> void:
		clears += 1
		action_point = null
		actor.route.clear()
	func _can_sleep() -> bool:
		return actor.sleeping and action_point != null

class Cast extends RefCounted:
	var active_manager_visits := {}
	var requested_manager_visits := {}
	var resumed: Array = []
	func stop_waiting_roam(_index: int) -> void:
		pass
	func start_waiting_roam(index: int) -> void:
		resumed.append(index)

class Visit extends RefCounted:
	func owns(_key: String) -> bool:
		return false

class Visibility extends RefCounted:
	var hidden := {}
	func is_hidden(key: String) -> bool:
		return hidden.has(key)

class Log extends RefCounted:
	var entries: Array = []
	var village_events: Array = []
	func log_staged(key: String, message: String) -> void:
		entries.append([key, message])
	func log_village_event(event_id: String, title: String, characters: Array, status: String, reason: String = "") -> void:
		village_events.append({"event_id": event_id, "title": title, "characters": characters.duplicate(), "status": status, "reason": reason})

class Ambient extends RefCounted:
	var observer: Node2D
	var releases := 0
	func claim_observer(_origin: Vector2, _distance: float) -> Node2D:
		return observer
	func release_observer(_actor: Node2D) -> void:
		releases += 1

class World extends Node:
	var agents: Array = []
	var controllers: Array = []
	var actor_keys: Array = []
	var registry := {"records": {}}
	var live_sessions := {}
	var orca_slots := {}
	var cast := Cast.new()
	var riverside := Visit.new()
	var district_rest := Visit.new()
	var actor_visibility := Visibility.new()
	var social_director := {"social_scene": {}}
	var resident_manager := {"resident_greeting": {}}
	var guest_visitors := {"momonga_encounter": {}}
	var mock_demo := {"mock_demo_phase": ""}
	var ambient_villagers := Ambient.new()
	var debug_overlay := Log.new()
	var day_night := {"phase": 0.05}
	var expanded_map := false
	var pending_existing_map := false
	var world_size := Vector2i(2048, 1152)
	var ZONE_INFO := {}
	var paths: Array = []
	var social_effects: Array[Label] = []
	func _confirmed_live_npc_idle(index: int) -> bool:
		var key: String = actor_keys[index]
		var record: Dictionary = registry.records.get(key, {})
		return live_sessions.get(key, -1) == index and record.get("provider") == "codex" and record.get("currentActivity") == "idle" and record.get("lastEvent") == "session_idle" and record.get("lifecycle") == "waiting" and record.get("connected", false) and record.get("connectionStatus") == "connected"

var world := World.new()
var events := Events.new()

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("WORLD EVENTS FAIL: " + label)

func _reset() -> void:
	events.cancel_all("fixture_reset")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.recent.clear()
	events.lead_started.clear()
	events.daily_used.clear()
	events.attempt_remaining = 9999.0
	world.pending_existing_map = false
	world.expanded_map = false
	world.live_sessions.clear()
	world.orca_slots.clear()
	world.registry.records.clear()
	world.actor_visibility.hidden.clear()
	world.cast.resumed.clear()
	world.debug_overlay.entries.clear()
	world.debug_overlay.village_events.clear()
	world.day_night.phase = 0.05
	world.ambient_villagers.observer = null
	world.paths.clear()
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		actor.visible = true
		actor.controlled = false
		actor.sleeping = false
		actor.position = Vector2(200 + index * 80, 200)
		actor.route.clear()
		actor.route_index = 0
		actor.velocity = Vector2.ZERO
		actor.task_state = "idle"
		world.actor_keys[index] = ""
		world.controllers[index].agent_activity = "idle"
		world.controllers[index].pending_activity = ""
		world.controllers[index].action_point = null
		world.controllers[index].set_process(true)

func _pair(first: String, second: String = "") -> void:
	for actor in world.agents:
		actor.position = Vector2(1800, 900)
	world.agents[events._index(first)].position = Vector2(200, 200)
	if not second.is_empty():
		world.agents[events._index(second)].position = Vector2(300, 200)

func _record(provider: String = "orca") -> void:
	world.actor_keys[0] = provider + ":fixture"
	world.registry.records[world.actor_keys[0]] = {"provider": provider, "currentActivity": "idle", "lifecycle": "waiting" if provider in ["codex", "claude"] else "running", "connectionStatus": "connected", "connected": true, "lastEvent": "session_idle" if provider in ["codex", "claude"] else "worker_activity", "orcaRequiresAction": false}
	if provider in ["codex", "claude"]:
		world.live_sessions[world.actor_keys[0]] = 0
	else:
		world.orca_slots[world.actor_keys[0]] = 0

func _run() -> void:
	root.add_child(world)
	for zone in ["central", "hamlet", "rest", "east_trail", "outer_living"]:
		world.ZONE_INFO[zone] = {"bounds": Rect2(100, 100, 600, 400), "entryPoints": [], "interactionPositions": []}
	for character in ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]:
		var actor := Actor.new()
		actor.behavior_profile = {"character_id": character}
		actor.clips = Clips.new(character)
		actor.sprite.sprite_frames = actor.clips.frames
		actor.add_child(actor.sprite)
		world.add_child(actor)
		var controller := Controller.new()
		controller.actor = actor
		world.add_child(controller)
		world.agents.append(actor)
		world.controllers.append(controller)
		world.actor_keys.append("")
		world.social_effects.append(Label.new())
		actor.add_child(world.social_effects[-1])
	events.configure(world)
	world.add_child(events)
	_check(not events.is_processing(), "manual process contract")
	# The original eight keep their pinned behavior in isolation; the added events have their own test.
	var legacy_ids := ["A", "B", "C", "D", "E", "F", "G", "H"]
	_check(events.catalog.events.slice(0, 8).map(func(item): return item.id) == legacy_ids, "original eight catalog entries keep their ids and order")
	events.catalog.events = events.catalog.events.filter(func(item): return legacy_ids.has(item.id))
	_check(events.catalog.events.size() == 8, "all eight catalog entries")
	# Every event uses its shipped candidate frames; no idle stand-in for the four new sheets.
	for event in events.catalog.events:
		_reset()
		var witness: String = event.witnesses[0] if not event.witnesses.is_empty() else "chiikawa" if event.id == "A" else ""
		_pair(event.actor, witness)
		var primary: int = events._index(event.actor)
		var old_status: String = event.asset_status
		if event.id in ["D", "F", "G", "H"]:
			event.asset_status = "assets_pending"
			_check(not events.try_start(event.id), event.id + " pending artwork blocks runtime")
			event.asset_status = old_status
		if event.id == "B":
			world.agents[primary].sleeping = true
			world.controllers[primary].action_point = {"reserved_by": primary, "food_visible": false}
		if event.id == "D":
			world.agents[events._index("rakko")].route = PackedVector2Array([Vector2(340, 200)])
		if event.id == "F":
			world.agents[primary].route = PackedVector2Array([Vector2(200, 240)])
			world.agents[primary].velocity = Vector2(0, 100)
		var before: Dictionary = world.registry.duplicate(true)
		var cleared: int = world.controllers[primary].clears
		_check(events.try_start(event.id), event.id + " eligible start")
		_check(world.debug_overlay.village_events.size() == 1 and world.debug_overlay.village_events[0].status == "시작", event.id + " unassigned event starts in shared staged log")
		_check(events.active.get("participants", []).size() <= 2, event.id + " participant cap")
		_check(not events.try_start("A"), event.id + " simultaneous event blocked")
		if event.id == "B":
			_check(world.controllers[primary].clears == cleared and world.controllers[primary].action_point != null, "B preserves existing sleep assignment")
		events._process(0.8)
		_check(not events.active.is_empty(), event.id + " survives visual phase")
		var sheet_overlay: AnimatedSprite2D
		if event.id in ["D", "F", "G", "H"]:
			sheet_overlay = events.active.participants[0].overlay
			_check(is_instance_valid(sheet_overlay), event.id + " actual sheet overlay created")
			_check(not world.agents[primary].sprite.visible, event.id + " original sprite hidden only during staging")
			var frames: SpriteFrames = sheet_overlay.sprite_frames
			_check(frames.get_frame_count("default") == 4, event.id + " four actual frames loaded")
			_check(is_equal_approx(frames.get_animation_speed("default"), float(event.visuals[event.actor].sheet.fps)), event.id + " configured frame rate")
			var texture: AtlasTexture = frames.get_frame_texture("default", 0)
			_check(texture.atlas.get_size() == Vector2(640, 160), event.id + " actual sheet dimensions")
			var sheet_image := Image.load_from_file(event.visuals[event.actor].sheet.path)
			_check(texture.atlas.get_image().get_data() == sheet_image.get_data(), event.id + " loaded pixels match candidate PNG")
			_check(sheet_overlay.position == Vector2(0, -48), event.id + " shared foot pivot and ground sink")
			await create_timer(0.55).timeout
			_check(sheet_overlay.frame > 0, event.id + " actual AnimatedSprite frame advanced")
		events._process(20.0)
		_check(events.active.is_empty(), event.id + " normal completion")
		_check(world.debug_overlay.village_events.size() == 2 and world.debug_overlay.village_events[1].status == "종료", event.id + " unassigned event finishes in shared staged log")
		if event.id in ["D", "F", "G", "H"]:
			_check(world.agents[primary].sprite.visible, event.id + " normal finish restores original sprite")
			_check(sheet_overlay.is_queued_for_deletion(), event.id + " normal finish removes sheet overlay")
		_check(world.registry == before, event.id + " observed records unchanged")
		_check(not events.try_start(event.id), event.id + " cooldown enforced")
	for event in events.catalog.events:
		if event.id not in ["D", "F", "G", "H"]:
			continue
		_reset()
		_pair(event.actor, event.witnesses[0] if not event.witnesses.is_empty() else "")
		var primary: int = events._index(event.actor)
		if event.id == "D":
			world.agents[events._index("rakko")].route = PackedVector2Array([Vector2(340, 200)])
		if event.id == "F":
			world.agents[primary].route = PackedVector2Array([Vector2(200, 240)])
			world.agents[primary].velocity = Vector2(0, 100)
		_check(events.try_start(event.id), event.id + " actual-sheet cancellation setup")
		events._process(0.8)
		var overlay: AnimatedSprite2D = events.active.participants[0].overlay
		world.controllers[primary].pending_activity = "coding"
		world.agents[primary].route = PackedVector2Array([Vector2(999, 888)])
		events._process(0.01)
		_check(events.active.is_empty() and overlay.is_queued_for_deletion(), event.id + " new work removes actual overlay")
		_check(world.agents[primary].sprite.visible and world.controllers[primary].is_processing(), event.id + " cancel restores sprite and controller")
		_check(world.agents[primary].route == PackedVector2Array([Vector2(999, 888)]), event.id + " cancel preserves actual destination")
	# F uses actual navigation velocity, never a fixture-facing label or distant route direction.
	for velocity in [Vector2(0, 100), Vector2(100, 100), Vector2(-100, 100)]:
		_reset()
		_pair("usagi", "chiikawa")
		var carrier = world.agents[events._index("usagi")]
		carrier.route = PackedVector2Array([Vector2(200, 400)])
		carrier.velocity = velocity
		var original_route: PackedVector2Array = carrier.route.duplicate()
		_check(events.try_start("F"), "F actual south-family movement starts: " + str(velocity))
		_check(carrier.route == original_route and carrier.velocity == velocity, "F start preserves route and current movement")
		events._process(0.01)
		_check(not events.active.is_empty(), "F supported actual movement continues")
		var overlay: AnimatedSprite2D = events.active.participants[0].overlay
		# Navigation may turn sideways to avoid an actor even while the final waypoint stays south.
		carrier.velocity = Vector2(100, 0)
		events._process(0.01)
		_check(events.active.is_empty() and overlay.is_queued_for_deletion(), "F sideward navigation step cancels the staged sheet")
		_check(carrier.route == original_route and carrier.velocity == Vector2(100, 0), "F direction cancel preserves actual route and movement")
		_check(carrier.sprite.visible and world.cast.resumed.is_empty(), "F cancellation restores walking sprite without rerouting")
	for velocity in [Vector2(0, -100), Vector2(-100, -100), Vector2(100, -100), Vector2(-100, 0), Vector2(100, 0), Vector2.ZERO]:
		_reset()
		_pair("usagi", "chiikawa")
		var carrier = world.agents[events._index("usagi")]
		carrier.route = PackedVector2Array([Vector2(200, 400)])
		carrier.velocity = velocity
		_check(not events.try_start("F"), "F unsupported actual vector refuses start: " + str(velocity))
		_check(carrier.route == PackedVector2Array([Vector2(200, 400)]) and carrier.velocity == velocity, "F refused start preserves navigation")
	_reset()
	_pair("usagi", "chiikawa")
	var stopped_carrier = world.agents[events._index("usagi")]
	stopped_carrier.route = PackedVector2Array([Vector2(200, 400)])
	stopped_carrier.velocity = Vector2(0, 100)
	_check(events.try_start("F"), "F stop-cancellation setup")
	stopped_carrier.velocity = Vector2.ZERO
	events._process(0.01)
	_check(events.active.is_empty() and stopped_carrier.route == PackedVector2Array([Vector2(200, 400)]), "F stopping cancels without inventing movement")
	# Event-specific negative conditions use the same shipped trigger entry point.
	for event_id in ["A", "B", "C", "D", "E", "F", "G", "H"]:
		_reset()
		for actor in world.agents:
			actor.position = Vector2(1800, 900)
		_check(not events.try_start(event_id), event_id + " unavailable location skips without gathering")
	_reset()
	_pair("hachiware")
	_check(not events.try_start("B"), "B cannot put an awake actor to sleep")
	world.day_night.phase = 0.5
	_check(not events.try_start("G"), "G cannot start outside morning")
	world.day_night.phase = 0.05
	_check(events.try_start("G"), "G morning starts")
	events.cancel_all("fixture")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	_check(not events.try_start("G"), "G once per game day independent of ordinary cooldown")
	# Correct idle provenance and immediate cancellation from independently observed fields.
	for provider in ["codex", "orca", "claude"]:
		for field in ["currentActivity", "lifecycle", "connectionStatus", "lastEvent", "orcaRequiresAction"]:
			_reset()
			_pair("chiikawa", "hachiware")
			_record(provider)
			_check(events.try_start("C"), provider + " explicit idle allowed")
			_check(world.debug_overlay.village_events.size() == 1 and world.debug_overlay.village_events[0].status == "시작" and world.debug_overlay.entries.size() == 1, provider + " event is in its selected session log and the F2 village list")
			var record: Dictionary = world.registry.records[world.actor_keys[0]]
			record[field] = {"currentActivity": "coding", "lifecycle": "completed", "connectionStatus": "disconnected", "lastEvent": "session_end", "orcaRequiresAction": true}[field]
			var latest: Dictionary = world.registry.duplicate(true)
			world.agents[0].route = PackedVector2Array([Vector2(999, 888)])
			events._process(0.01)
			_check(events.active.is_empty(), provider + " cancel " + field)
			_check(world.agents[0].route == PackedVector2Array([Vector2(999, 888)]), "cancel preserves newest destination")
			_check(world.registry == latest and world.cast.resumed == [1], "cancel preserves observed state and resumes only unchanged companion")
	_reset()
	_pair("chiikawa", "hachiware")
	_check(events.try_start("C"), "activity change companion recovery setup")
	events.cancel_actor(world.agents[0], "activity_changed")
	_check(world.cast.resumed == [1], "activity change does not resume its target before its new assignment")
	_reset()
	_pair("chiikawa", "hachiware")
	_check(events.try_start("C"), "shared log retains start ownership setup")
	_record("orca")
	events.cancel_actor(world.agents[0], "activity_changed")
	_check(world.debug_overlay.village_events.size() == 2 and world.debug_overlay.village_events[1].status == "중단" and world.debug_overlay.village_events[1].reason == "activity_changed", "event keeps its shared log after a session arrives")
	_check(world.debug_overlay.village_events[0].characters == ["chiikawa", "hachiware"] and world.debug_overlay.entries.is_empty(), "shared event records its original participants without a session entry")
	for mutation in ["reservation", "route", "approval", "disconnect", "map"]:
		_reset()
		_pair("chiikawa", "hachiware")
		_check(events.try_start("C"), mutation + " companion protection setup")
		match mutation:
			"reservation": world.controllers[1].action_point = {"reserved_by": 1}
			"route": world.agents[1].route = PackedVector2Array([Vector2(555, 444)])
			"approval": world.controllers[1].pending_activity = "waiting_approval"
			"disconnect":
				world.actor_keys[1] = "orca:companion"
				world.orca_slots[world.actor_keys[1]] = 1
				world.registry.records[world.actor_keys[1]] = {"connected": false, "connectionStatus": "disconnected"}
			"map": world.pending_existing_map = true
		events.cancel_actor(world.agents[0], "activity_changed")
		_check(world.cast.resumed.is_empty(), mutation + " prevents companion rerouting")
		if mutation == "reservation":
			_check(world.controllers[1].action_point == {"reserved_by": 1}, "new reservation remains intact")
		if mutation == "route":
			_check(world.agents[1].route == PackedVector2Array([Vector2(555, 444)]), "new companion route remains intact")
	# Claude's exact normalized session_idle is distinct from Stop completion and input/approval.
	for changes in [
		{"lastEvent": "turn_completed"}, {"lastEvent": "turn_interrupted"},
		{"lastEvent": "approval"}, {"lastEvent": "input_required"},
		{"currentActivity": "waiting_input"}, {"currentActivity": "waiting_approval"},
		{"currentActivity": "unknown"}, {"currentActivity": "coding"},
		{"connected": false}, {"connectionStatus": "disconnected"},
		{"lifecycle": "running"}, {"lifecycle": "completed"},
		{"requiresAction": true}, {"orcaRequiresAction": true}
	]:
		_reset()
		_pair("chiikawa", "hachiware")
		_record("claude")
		var record: Dictionary = world.registry.records[world.actor_keys[0]]
		record.merge(changes, true)
		var before: Dictionary = world.registry.duplicate(true)
		_check(not events.try_start("C"), "Claude non-idle/blocked state refused: " + str(changes))
		_check(world.registry == before, "Claude eligibility preserves source observations")
	_reset()
	_pair("chiikawa", "hachiware")
	_record("claude")
	var claude_record: Dictionary = world.registry.records[world.actor_keys[0]]
	claude_record["confidence"] = "heuristic"
	var claude_before: Dictionary = world.registry.duplicate(true)
	_check(events.try_start("C"), "Claude normalized session_idle allowed without upgrading confidence")
	events._process(0.8)
	_check(not events.active.is_empty() and world.registry == claude_before, "Claude event preserves heuristic source and waiting lifecycle")
	claude_record.connected = false
	events._process(0.01)
	_check(events.active.is_empty(), "Claude connected=false cancels even before connectionStatus catches up")
	for activity in ["unknown", "waiting_approval"]:
		_reset()
		_pair("chiikawa", "hachiware")
		_record()
		world.registry.records[world.actor_keys[0]].currentActivity = activity
		_check(not events.try_start("C"), activity + " cannot participate")
	for mutation in ["controlled", "hidden", "invisible", "rekey", "pending", "map", "assignment"]:
		_reset()
		_pair("chiikawa", "hachiware")
		_check(events.try_start("C"), mutation + " setup")
		match mutation:
			"controlled": world.agents[0].controlled = true
			"hidden": world.actor_visibility.hidden[world.actor_keys[0]] = true
			"invisible": world.agents[0].visible = false
			"rekey": world.actor_keys[0] = "changed"
			"pending": world.controllers[0].pending_activity = "coding"
			"map": world.expanded_map = true
			"assignment": world.live_sessions[world.actor_keys[0]] = 0
		events._process(0.01)
		_check(events.active.is_empty(), mutation + " cancels immediately")
	_reset()
	_pair("momonga")
	var observer := Node2D.new()
	world.add_child(observer)
	observer.position = Vector2(300, 200)
	world.ambient_villagers.observer = observer
	var releases: int = world.ambient_villagers.releases
	_check(events.try_start("A"), "anonymous nearby observer allowed")
	_check(events.has_actor(observer), "observer is event participant")
	events.cancel_all("map_changed")
	_check(world.ambient_villagers.releases == releases + 1, "observer released on map cancel")
	_check(not events.has_actor(observer), "observer lease cleared")
	_reset()
	_pair("chiikawa", "hachiware")
	world.paths.append(PackedVector2Array([Vector2(100, 200), Vector2(400, 200)]))
	_check(not events.try_start("C"), "stationary event cannot block connecting path")
	world.paths.clear()
	world.ZONE_INFO.hamlet.interactionPositions.append(Vector2(200, 200))
	_check(not events.try_start("C"), "work slot cannot become event spot")
	world.ZONE_INFO.hamlet.interactionPositions.clear()
	world.ZONE_INFO.central.requestBoard = {"position": Vector2(200, 200)}
	_check(not events.try_start("C"), "reception cannot become event spot")
	world.ZONE_INFO.central.erase("requestBoard")
	_check(Rules.morning(0.05) and not Rules.morning(0.5), "G morning window")
	# Pins for the per-ID branches before they move into data fields.
	_reset()
	_pair("chiikawa", "rakko")
	_check(not events.try_start("D"), "D refuses a stationary witness")
	world.agents[events._index("rakko")].route = PackedVector2Array([Vector2(340, 260)])
	_check(events.try_start("D"), "D passing witness starts")
	_check(world.agents[events._index("rakko")].route == PackedVector2Array([Vector2(340, 260)]), "D passing witness keeps its route")
	_check(not world.controllers[events._index("chiikawa")].is_processing() and not world.controllers[events._index("rakko")].is_processing(), "D takes both controllers")
	_reset()
	_pair("shisa", "kurimanju")
	world.agents[events._index("kurimanju")].route = PackedVector2Array([Vector2(300, 260)])
	_check(events.try_start("E"), "E witness may be passing")
	_check(world.agents[events._index("kurimanju")].route == PackedVector2Array([Vector2(300, 260)]), "E passing witness keeps its route")
	_reset()
	_pair("shisa", "kurimanju")
	_check(events.try_start("E"), "E stationary witness also starts")
	_reset()
	_pair("chiikawa", "hachiware")
	world.agents[1].route = PackedVector2Array([Vector2(300, 260)])
	_check(events.try_start("C"), "C witness on a non-road route starts")
	_check(world.agents[1].route.is_empty(), "C witness route is cleared by the takeover")
	_reset()
	_pair("rakko")
	world.controllers[events._index("rakko")].action_point = {"food_visible": true}
	_check(not events.try_start("H"), "H refuses while food is visible")
	world.controllers[events._index("rakko")].action_point = {"food_visible": false}
	_check(events.try_start("H"), "H starts without visible food")
	_reset()
	_pair("momonga", "usagi")
	var fallback_observer := Node2D.new()
	world.add_child(fallback_observer)
	fallback_observer.position = Vector2(320, 200)
	world.ambient_villagers.observer = fallback_observer
	var fallback_releases: int = world.ambient_villagers.releases
	_check(events.try_start("A"), "A accepts any eligible character as witness")
	_check(events.active.participants.size() == 2 and events.active.participants[1].actor == world.agents[events._index("usagi")] and not events.has_actor(fallback_observer), "A prefers a character witness over the mob fallback")
	_check(world.ambient_villagers.releases == fallback_releases, "A never claims a mob when a character witnessed")
	_reset()
	_pair("momonga")
	_check(not events.try_start("A"), "A without witness or mob does not start")
	fallback_observer.queue_free()
	# Retry only failed attempts. First attempt, success spacing and cooldown gates stay intact.
	_reset()
	for actor in world.agents:
		actor.position = Vector2(1800, 900)
	events.attempt_remaining = float(events.catalog.first_attempt_seconds)
	_check(events.attempt_remaining == 45.0, "initial attempt remains 45 seconds")
	events._process(44.9)
	_check(events.active.is_empty() and events.attempt_remaining > 0.0, "no attempt before initial delay")
	events._process(0.11)
	_check(events.active.is_empty() and events.attempt_remaining == 1.0, "failed attempt schedules one-second reevaluation")
	_pair("hachiware")
	events._process(0.9)
	_check(events.active.is_empty(), "new eligibility does not bypass retry timer")
	events._process(0.11)
	_check(events.active.get("id") == "G", "eligible window lasting 1.01 seconds starts before the old five-second retry")
	var success_spacing: float = events.attempt_remaining
	_check(success_spacing >= 75.0 and success_spacing <= 120.0, "successful attempt restores 75-120 second interval")
	events._process(20.0)
	_check(events.active.is_empty() and events.attempt_remaining == success_spacing, "successful interval remains paused during event as before")
	_check(events.global_cooldown == 45.0, "successful finish keeps global 45-second cooldown")
	_pair("momonga", "chiikawa")
	events.attempt_remaining = 0.0
	events._process(0.0)
	_check(events.active.is_empty() and events.attempt_remaining == 1.0, "reevaluation cannot bypass global cooldown")
	_check(events.global_cooldown == 45.0, "failed reevaluation does not reset or shorten global cooldown")
	events._process(5.0)
	_check(events.active.is_empty() and events.global_cooldown == 40.0, "repeated retries obey remaining global cooldown")
	events._process(40.0)
	_check(events.active.get("id") == "A", "eligible distinct event starts after global cooldown")
	_reset()
	_pair("hachiware")
	events.cooldowns.G = 30.0
	events.attempt_remaining = 0.0
	events._process(0.0)
	_check(events.active.is_empty() and events.attempt_remaining == 1.0 and events.cooldowns.G == 30.0, "retry preserves individual cooldown")
	events._process(5.0)
	_check(events.active.is_empty() and events.cooldowns.G == 25.0, "repeated retry cannot bypass individual cooldown")
	events._process(25.0)
	_check(events.active.get("id") == "G", "same eligibility starts only after individual cooldown expires")
	events.cancel_all("test_end")
	world.queue_free()
	await process_frame
	print("WORLD EVENTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
