extends SceneTree

# Phase-1 (V01-V21), phase-2 (V22-V29 minus V27) and phase-3 (V27, V30-V39) events: start, finish, yield to real state, cooldown, selection policy and data.
const Base := preload("res://tests/test_world_events.gd")
const Events := preload("res://scripts/village_world_events.gd")
const Rules := preload("res://scripts/rules/world_event_rules.gd")
const Clips := preload("res://scripts/action_clips.gd")
const Ambient := preload("res://scripts/ambient_villagers.gd")
const MobActor := preload("res://scripts/ambient_villager_actor.gd")
const LAYOUT := preload("res://world/village_layout.tres")
const DISTRICT := preload("res://world/village_district_candidate.tres")
const FIXED := ["chiikawa", "hachiware", "usagi"] # cast_director FIXED_PROTAGONIST_COUNT, cast order
const PHASE_SAMPLE := {"morning": 0.05, "day": 0.3, "evening": 0.6, "night": 0.8}
# Phase-2 events whose art passed review and is connected (V27 is on canon hold; rejected art stays out).
const PHASE_TWO := ["V22", "V23", "V24", "V25", "V26", "V28", "V29"]
# 2026-11-03: V30 battle-edge creature (test_event_creature.gd); V27 kani greeting (inspired), V31/V32/V34/V37 props and
# V38/V39 special work in another zone (test_event_props.gd)
const PHASE_THREE := ["V30", "V33", "V35", "V36", "V27", "V31", "V32", "V34", "V37", "V38", "V39", "V40", "V41", "V42"]
const GEMINI_PROPS := ["V30", "V31", "V32", "V34", "V37", "V38", "V39", "V40"] # their pictures are new Gemini web drawings, not reused candidates
var checks := 0
var failures := 0
var mobs: Array = []

class Restoration extends RefCounted:
	var stages := [{"id": "rubble"}, {"id": "posts"}, {"id": "lanterns"}]
	var reached := 2
	func stage_index() -> int:
		return reached


class World extends Node:
	var agents: Array = []
	var controllers: Array = []
	var actor_keys: Array = []
	var registry := {"records": {}}
	var live_sessions := {}
	var orca_slots := {}
	var cast := Base.Cast.new()
	var riverside := Base.Visit.new()
	var district_rest := Base.Visit.new()
	var actor_visibility := Base.Visibility.new()
	var social_director := {"social_scene": {}}
	var resident_manager := {"resident_greeting": {}}
	var guest_visitors := {"momonga_encounter": {}}
	var mock_demo := {"mock_demo_phase": ""}
	var ambient_villagers
	var debug_overlay := Base.Log.new()
	var day_night := {"phase": 0.05}
	var restoration := Restoration.new() # V41 starts only once the shared shelter reached its last stage
	var weather := {"raining": true, "rain_serial": 1} # V33 starts only while it rains, once per shower
	var expanded_map := false
	var pending_existing_map := false
	var world_size := Vector2i(2048, 1152)
	var ZONE_INFO := {}
	var interactions := {} # zone -> work slots; V30's zone_quiet reads reserved_by only
	var LAYOUT := {"staff": [{"id": "pochette_armor", "position": Vector2(200, 340)}, {"id": "ramen_armor", "position": Vector2(200, 340)}], "activity_zones": {"debugging": "battle"}}
	var paths: Array = []
	var social_effects: Array[Label] = []
	func _confirmed_live_npc_idle(_index: int) -> bool:
		return false

var world := World.new()
var events := Events.new()


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("WORLD EVENT EXPANSION FAIL: " + label)


func _event(id: String) -> Dictionary:
	return events.catalog.events.filter(func(item): return item.id == id)[0]


func _primary_index(event: Dictionary) -> int:
	return events._index(String(event.actor[0] if event.actor is Array else event.actor))


func _reset() -> void:
	events.cancel_all("fixture_reset")
	events.cooldowns.clear()
	events.global_cooldown = 0.0
	events.last_event = ""
	events.recent.clear()
	events.lead_started.clear()
	events.daily_used.clear()
	events.weather_used.clear()
	world.weather["raining"] = true
	events.local_date = func(): return "2099-01-01"
	events.attempt_remaining = 99999.0
	world.pending_existing_map = false
	world.expanded_map = false
	world.live_sessions.clear()
	world.orca_slots.clear()
	world.registry.records.clear()
	world.cast.resumed.clear()
	world.debug_overlay.entries.clear()
	world.debug_overlay.village_events.clear()
	world.day_night.phase = 0.05
	world.social_director.social_scene = {}
	for zone in world.ZONE_INFO:
		world.ZONE_INFO[zone].interactionPositions = []
	for index in range(world.agents.size()):
		var actor = world.agents[index]
		actor.visible = true
		actor.sleeping = false
		actor.position = Vector2(1800, 900)
		actor.route.clear()
		actor.velocity = Vector2.ZERO
		world.actor_keys[index] = ""
		world.controllers[index].agent_activity = "idle"
		world.controllers[index].pending_activity = ""
		world.controllers[index].action_point = null
		world.controllers[index].set_process(true)
	for mob in mobs:
		world.ambient_villagers.release_observer(mob)
		mob.show()
		mob.position = Vector2(3000, 3000)
		mob.interacting = false
		mob.interaction_kind = ""
		mob.pause_remaining = 0.0
		mob.yield_target = Vector2.INF


# Arrange the event's own trigger conditions with the shipped data values.
func _setup(event: Dictionary) -> void:
	_reset()
	if event.has("phase"):
		world.day_night.phase = PHASE_SAMPLE[event.phase]
	# The previous fixture's phase (V29 night before V30 morning) must not read as a new game day.
	events.previous_day_phase = world.day_night.phase
	if event.actor is String and event.actor == "mob":
		mobs[0].position = Vector2(200, 200)
		mobs[1].position = Vector2(300, 200)
		return
	var primary := _primary_index(event)
	world.agents[primary].position = Vector2(200, 200)
	var indices := [primary]
	if not event.witnesses.is_empty():
		var witness := events._index(event.witnesses[0])
		world.agents[witness].position = Vector2(200 + maxf(100.0, float(event.min_distance) + 10.0), 200)
		indices.append(witness)
	if event.get("requires_sleep", false):
		for index in indices:
			world.agents[index].sleeping = true
			world.controllers[index].action_point = {"reserved_by": index, "food_visible": false}
	if event.get("mob_observer", "") in ["required", "optional"]:
		mobs[0].position = Vector2(330, 200)
	match String(event.get("look_at", "")):
		"mob_interacting":
			mobs[0].position = Vector2(360, 200)
			mobs[0].interacting = true
			mobs[0].interaction_kind = "flower_bush"
			mobs[0].pause_remaining = 6.0
		"worker":
			var worker := events._index("kani")
			world.agents[worker].position = Vector2(450, 200)
			world.controllers[worker].agent_activity = String(event.get("worker_activity", "coding"))


func _record(index: int) -> void:
	world.actor_keys[index] = "orca:fixture%d" % index
	world.registry.records[world.actor_keys[index]] = {"provider": "orca", "currentActivity": "idle", "lifecycle": "running", "connectionStatus": "connected", "connected": true, "lastEvent": "worker_activity", "orcaRequiresAction": false}
	world.orca_slots[world.actor_keys[index]] = index


func _mobs_free() -> bool:
	return world.ambient_villagers.claimed.is_empty() and mobs.all(func(mob): return not mob.observing)


func _run() -> void:
	root.add_child(world)
	for zone in ["central", "hamlet", "rest", "east_trail", "outer_living", "riverside"]:
		world.ZONE_INFO[zone] = {"bounds": Rect2(100, 100, 600, 400), "entryPoints": [], "interactionPositions": []}
	for character in ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"]:
		var actor := Base.Actor.new()
		actor.behavior_profile = {"character_id": character}
		actor.clips = Clips.new(character)
		actor.sprite.sprite_frames = actor.clips.frames
		actor.add_child(actor.sprite)
		world.add_child(actor)
		var controller := Base.Controller.new()
		controller.actor = actor
		world.add_child(controller)
		world.agents.append(actor)
		world.controllers.append(controller)
		world.actor_keys.append("")
		world.social_effects.append(Label.new())
		actor.add_child(world.social_effects[-1])
	world.ambient_villagers = Ambient.new()
	for index in range(2):
		var mob := MobActor.new()
		world.add_child(mob)
		mobs.append(mob)
	world.ambient_villagers.actors.assign(mobs)
	events.configure(world)
	world.add_child(events)
	var original: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var added: Array = events.catalog.events.filter(func(item): return String(item.id).begins_with("V"))
	var phase_two: Array = added.filter(func(item): return int(String(item.id).substr(1)) >= 22 and not PHASE_THREE.has(item.id))
	_check(events.catalog.events.all(func(item): return Rules.weather_invalid(item).is_empty()), "every weather field is valid")
	_check(events.catalog.events.size() == 29 + PHASE_TWO.size() + PHASE_THREE.size() and added.size() == 21 + PHASE_TWO.size() + PHASE_THREE.size(), "catalog holds the original eight, 21 phase-1, the connected phase-2 and the phase-3 events")
	_check(added.slice(0, 21).map(func(item): return item.id) == range(1, 22).map(func(n): return "V%02d" % n), "phase-1 ids V01-V21 in order")
	_check(phase_two.map(func(item): return item.id) == PHASE_TWO, "connected phase-2 ids: " + str(phase_two.map(func(item): return item.id)))
	_check(_event("V27").canon_scope == "inspired", "V27 (canon on hold) is added only as inspired")
	for event in phase_two:
		_phase_two_sheets(event)
	_validate_data(added, original)
	for event in added:
		_lifecycle(event)
		if not (event.actor is String and event.actor == "mob"):
			_yield_to_real_state(event)
	_specific_conditions()
	_selection_policy()
	_marks_and_rare()
	events.cancel_all("test_end")
	world.queue_free()
	await process_frame
	print("WORLD EVENT EXPANSION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _validate_data(added: Array, original: Dictionary) -> void:
	var zones := {}
	for zone in LAYOUT.zone_info:
		zones[zone] = true
	for zone in DISTRICT.zone_info:
		zones[zone] = true
	for event in added:
		for zone in event.zones:
			_check(zones.has(zone), event.id + " zone exists in a shipped layout: " + zone)
		_check(not String(event.canon_scope).is_empty() and event.has("source"), event.id + " declares canon scope and source")
		if event.canon_scope == "official_synopsis_only":
			_check(String(event.source).begins_with("https://"), event.id + " official scope cites a source")
		var wording := "미승인 로컬 후보(Gemini 웹 생성)" if PHASE_TWO.has(event.id) or GEMINI_PROPS.has(event.id) else "미승인 로컬 후보 재사용"
		_check(String(event.asset_review).begins_with(wording), event.id + " keeps the unapproved local candidate wording")
		_check(event.get("visual_optional", false) or event.visuals.has(String(event.actor[0] if event.actor is Array else event.actor)), event.id + " has its lead visual or declares none")
		for character in event.visuals:
			var visual: Dictionary = event.visuals[character]
			if visual.has("sheet"):
				_check(FileAccess.file_exists(visual.sheet.path), event.id + " sheet exists: " + visual.sheet.path)
				continue
			var behavior := String(visual.behavior)
			_check(behavior not in ["celebrating", "receive_reward"] and not String(visual.variant).begins_with("codex_"), event.id + " never reuses real result art: " + character)
			if behavior == "studying":
				_check(not event.zones.has("study"), event.id + " studying art stays outside the study zone")
			if behavior == "waiting":
				_check(not event.zones.has("central"), event.id + " waiting art stays outside reception")
			var clips = world.agents[events._index(character)].clips
			_check(clips.has_animation("clip_%s_S" % visual.variant), event.id + " reused clip exists: " + String(visual.variant))
	for legacy in original.events.slice(0, 8):
		var current := _event(legacy.id)
		_check(current.cooldown_seconds == legacy.cooldown_seconds and current.source == legacy.source and current.title == legacy.title, legacy.id + " keeps id, cooldown and source")


# Sheet art: loads, four frames per row, foot pivot inside the cell, overlay restored after the event.
func _phase_two_sheets(event: Dictionary) -> void:
	for character in event.visuals:
		var visual: Dictionary = event.visuals[character]
		if not visual.has("sheet"):
			continue
		var sheet: Dictionary = visual.sheet
		var image := Image.load_from_file(sheet.path)
		_check(image != null and not image.is_empty(), event.id + " sheet loads: " + character)
		if image == null or image.is_empty():
			continue
		var cell: int = int(sheet.cell_size)
		_check(int(sheet.columns) == 4 and image.get_width() == cell * 4 and image.get_height() == cell, event.id + " sheet is one row of four %dpx frames: %s" % [cell, character])
		_check(float(sheet.foot_pivot[0]) < cell and float(sheet.foot_pivot[1]) < cell and float(sheet.scale) > 0.5 and float(sheet.scale) < 1.5, event.id + " pivot and scale stay sane: " + character)
		for frame in range(4):
			var used := image.get_region(Rect2i(frame * cell, 0, cell, cell)).get_used_rect()
			_check(used.size.x > 0 and used.position.x > 0 and used.position.y > 0 and used.end.x < cell and used.end.y <= int(sheet.foot_pivot[1]) + 1, event.id + " frame %d is whole and stands on the pivot: %s" % [frame, character])
	_setup(event)
	_check(events.try_start(event.id), event.id + " sheet setup")
	if events.active.is_empty():
		return
	events._process(0.8)
	for participant in events.active.participants:
		var character: String = participant.actor.behavior_profile.character_id
		if event.visuals.has(character) and event.visuals[character].has("sheet"):
			var overlay: AnimatedSprite2D = participant.overlay
			_check(is_instance_valid(overlay) and overlay.sprite_frames.get_frame_count("default") == 4 and overlay.is_playing(), event.id + " plays four sheet frames: " + character)
			_check(not participant.actor.sprite.visible, event.id + " hides the regular sprite during the sheet: " + character)
	events._process(float(event.duration_seconds))
	_check(events.active.is_empty(), event.id + " sheet event completes")
	for participant_index in range(world.agents.size()):
		_check(world.agents[participant_index].sprite.visible and world.agents[participant_index].get_children().filter(func(child): return child is AnimatedSprite2D and child != world.agents[participant_index].sprite and not child.is_queued_for_deletion()).is_empty(), event.id + " restores sprite and drops overlays %d" % participant_index)
	events.cancel_all("fixture")


func _lifecycle(event: Dictionary) -> void:
	var id: String = event.id
	var mob_event: bool = event.actor is String and event.actor == "mob"
	_setup(event)
	var before: Dictionary = world.registry.duplicate(true)
	var agent_count: int = world.agents.size()
	_check(events.try_start(id), id + " starts when its conditions hold")
	if events.active.is_empty():
		return
	_check(events.active.participants.size() <= 2, id + " at most two characters")
	_check(events.active.observers.size() <= (2 if mob_event else 1), id + " at most one mob beside two characters")
	_check(events.active.participants.size() + events.active.observers.size() <= 3, id + " at most three on screen")
	_check(world.debug_overlay.village_events.size() == 1 and world.debug_overlay.village_events[0].status == "시작", id + " logs a staged start")
	_check(not events.try_start("C"), id + " blocks a simultaneous event")
	events._process(0.8)
	_check(not events.active.is_empty() and events.active.phase == "action", id + " reaches its action phase")
	if not mob_event:
		var primary := _primary_index(event)
		if event.visuals.has(event.actor if event.actor is String else ""):
			var overlay: AnimatedSprite2D = events.active.participants[0].overlay
			_check(is_instance_valid(overlay) and not world.agents[primary].sprite.visible, id + " shows its reused art")
	events._process(float(event.duration_seconds))
	_check(events.active.is_empty(), id + " completes")
	_check(world.debug_overlay.village_events.size() == 2 and world.debug_overlay.village_events[1].status == "종료", id + " logs completion")
	_check(world.registry == before and world.agents.size() == agent_count, id + " writes no registry record or cast change")
	_check(_mobs_free(), id + " releases every resident")
	for index in range(world.agents.size()):
		_check(world.controllers[index].is_processing(), id + " returns controller %d" % index)
		_check(world.agents[index].sprite.visible, id + " restores sprite %d" % index)
	# Same-event repeat interval is its own cooldown, independent of the global gap.
	events.last_event = ""
	events.global_cooldown = 0.0
	_check(not events.try_start(id), id + " cooldown blocks an immediate repeat")
	events._process(float(event.cooldown_seconds) - float(event.duration_seconds) - 1.0)
	events.global_cooldown = 0.0
	_check(not events.try_start(id), id + " still cooling one second before its cooldown")
	events._process(2.0)
	events.global_cooldown = 0.0
	if not Rules.day_key(event, events.game_day, events.local_date.call()).is_empty():
		_check(not events.try_start(id), id + " once per day even after its cooldown")
		events.game_day += 1
		events.local_date = func(): return "2099-01-02" # rare scenes count local dates
	if event.has("weather"):
		_check(not events.try_start(id), id + " once per shower even after its cooldown")
		world.weather["rain_serial"] += 1 # a new shower
	_check(events.try_start(id), id + " repeats only after %d seconds" % event.cooldown_seconds)
	events.cancel_all("fixture")
	# Work slots stay free: the same spot next to an interaction point refuses the event.
	_setup(event)
	if not event.get("requires_sleep", false):
		world.ZONE_INFO.hamlet.interactionPositions = [Vector2(210, 200)]
		_check(not events.try_start(id), id + " never stands on a work slot")
		_check(_mobs_free(), id + " refused start leaves residents free")
	if mob_event:
		_setup(event)
		_check(events.try_start(id), id + " map-change setup")
		world.expanded_map = true
		events._process(0.01)
		_check(events.active.is_empty() and _mobs_free(), id + " map change cancels and releases residents")
		_setup(event)
		_check(events.try_start(id), id + " resident-leaves setup")
		mobs[1].hide()
		events._process(0.01)
		_check(events.active.is_empty() and _mobs_free(), id + " a resident leaving cancels")


# New work, approval wait and disconnection all end the staged event at once.
func _yield_to_real_state(event: Dictionary) -> void:
	var id: String = event.id
	for mutation in ["new_work", "approval", "disconnect", "map"]:
		_setup(event)
		var primary := _primary_index(event)
		if mutation == "disconnect" and event.get("require_unassigned", false):
			continue
		if mutation == "disconnect":
			_record(primary)
		_check(events.try_start(id), id + " " + mutation + " setup")
		if events.active.is_empty():
			continue
		events._process(0.8)
		var overlay = events.active.participants[0].overlay
		var target: int = events.active.participants[-1].index
		match mutation:
			"new_work":
				world.controllers[primary].pending_activity = "coding"
				world.agents[primary].route = PackedVector2Array([Vector2(999, 888)])
			"approval": world.controllers[target].pending_activity = "waiting_approval"
			"disconnect": world.registry.records[world.actor_keys[primary]].connected = false
			"map": world.pending_existing_map = true
		events._process(0.01)
		_check(events.active.is_empty(), id + " yields on " + mutation)
		_check(overlay == null or overlay.is_queued_for_deletion(), id + " removes its art on " + mutation)
		_check(_mobs_free(), id + " releases residents on " + mutation)
		if not event.get("requires_sleep", false):
			_check(world.controllers[primary].is_processing() and world.agents[primary].sprite.visible, id + " returns control on " + mutation)
		if mutation == "new_work":
			_check(world.agents[primary].route == PackedVector2Array([Vector2(999, 888)]), id + " keeps the real destination")


func _specific_conditions() -> void:
	for event in events.catalog.events.filter(func(item): return item.has("phase") and String(item.id).begins_with("V")):
		_setup(event)
		for phase in PHASE_SAMPLE:
			if phase == event.phase:
				continue
			world.day_night.phase = PHASE_SAMPLE[phase]
			_check(not events.try_start(event.id), event.id + " refused outside " + event.phase + ": " + phase)
	for id in ["V01", "V02", "V04", "V06", "V07", "V10", "V12", "V21", "V22", "V24", "V25", "V26", "V28"]:
		var event := _event(id)
		_setup(event)
		world.agents[events._index(event.witnesses[0])].position = Vector2(1800, 900)
		_check(not events.try_start(id), id + " needs its named witness")
	# V01/V03: both still; a later move cancels.
	for id in ["V01", "V03"]:
		_setup(_event(id))
		world.agents[_primary_index(_event(id))].route = PackedVector2Array([Vector2(260, 260)])
		_check(not events.try_start(id), id + " refuses a walking lead")
	_setup(_event("V01"))
	world.agents[1].route = PackedVector2Array([Vector2(260, 260)])
	_check(not events.try_start("V01"), "V01 refuses a walking listener")
	world.agents[1].route.clear()
	_check(events.try_start("V01"), "V01 still pair starts")
	world.agents[1].route = PackedVector2Array([Vector2(260, 260)])
	events._process(0.01)
	_check(events.active.is_empty() and world.agents[1].route.size() == 1, "V01 listener walking away cancels and keeps its route")
	# V05: already asleep only; anyone waking ends it, and the sleep reservation is untouched.
	_setup(_event("V05"))
	world.agents[1].sleeping = false
	_check(not events.try_start("V05"), "V05 never puts an awake companion to sleep")
	_setup(_event("V05"))
	var clears: int = world.controllers[0].clears
	_check(events.try_start("V05"), "V05 asleep pair starts")
	_check(world.controllers[0].clears == clears and world.controllers[0].action_point != null, "V05 keeps the existing sleep reservation")
	world.agents[1].sleeping = false
	events._process(0.01)
	_check(events.active.is_empty(), "V05 one waking cancels")
	# Mob roles.
	_setup(_event("V15"))
	mobs[0].position = Vector2(3000, 3000)
	_check(not events.try_start("V15"), "V15 needs a nearby resident")
	_setup(_event("V15"))
	_check(events.try_start("V15") and events.active.observers == [mobs[0]] and mobs[0].observing, "V15 claims the listening resident")
	mobs[0].hide()
	events._process(0.01)
	_check(events.active.is_empty() and _mobs_free(), "V15 resident leaving cancels")
	for id in ["V03", "V09", "V11", "V14", "V20"]:
		_setup(_event(id))
		mobs[0].position = Vector2(3000, 3000)
		_check(events.try_start(id) and events.active.observers.is_empty(), id + " runs without the optional resident")
		events.cancel_all("fixture")
	_setup(_event("V16"))
	mobs[0].interacting = false
	_check(not events.try_start("V16"), "V16 needs a resident reacting to flowers")
	_setup(_event("V16"))
	mobs[0].pause_remaining = 3.0
	_check(not events.try_start("V16"), "V16 refuses a reaction that would end mid-event")
	_setup(_event("V16"))
	_check(events.try_start("V16") and not mobs[0].observing and events.active.observers.is_empty(), "V16 watches without claiming the resident")
	mobs[0].interacting = false
	events._process(0.01)
	_check(events.active.is_empty(), "V16 resident moving on cancels")
	_setup(_event("V17"))
	mobs[1].position = Vector2(500, 200)
	_check(not events.try_start("V17"), "V17 needs two residents within 160px")
	# V18: glance only, unassigned lead, cancels when the worker changes.
	_setup(_event("V18"))
	world.controllers[events._index("kani")].agent_activity = "waiting_approval"
	_check(not events.try_start("V18"), "V18 approval wait is not work")
	_setup(_event("V18"))
	_record(0)
	_check(not events.try_start("V18"), "V18 lead with a session is skipped")
	_setup(_event("V18"))
	var start: Vector2 = world.agents[0].position
	_check(events.try_start("V18") and events.active.participants.size() == 1, "V18 single glancing lead")
	events._process(0.8)
	_check(world.agents[0].position == start and world.agents[0].route.is_empty(), "V18 never approaches")
	_check(world.controllers[events._index("kani")].is_processing() and not events.has_actor(world.agents[events._index("kani")]), "V18 never takes the worker")
	world.controllers[events._index("kani")].agent_activity = "testing"
	events._process(0.01)
	_check(events.active.is_empty(), "V18 worker change cancels")
	# V36: only a debugging worker (battle-zone work) counts; a coding worker or an approval wait does not start it.
	_setup(_event("V36"))
	world.controllers[events._index("kani")].agent_activity = "coding"
	_check(not events.try_start("V36"), "V36 ignores a coding worker")
	_setup(_event("V36"))
	world.controllers[events._index("kani")].agent_activity = "debugging"
	_check(events.try_start("V36") and events.active.participants.size() == 1, "V36 starts for a debugging worker")
	_check(world.controllers[events._index("kani")].is_processing() and not events.has_actor(world.agents[events._index("kani")]), "V36 never takes the worker")
	world.controllers[events._index("kani")].agent_activity = "coding"
	events._process(0.01)
	_check(events.active.is_empty(), "V36 worker change cancels")
	# V41: needs the shared shelter at its lanterns stage (and night); an earlier stage never starts it.
	_setup(_event("V41"))
	world.restoration.reached = 1
	_check(not events.try_start("V41"), "V41 waits for the finished shelter")
	world.restoration.reached = 2
	_check(events.try_start("V41"), "V41 starts once the shelter is finished")
	events.cancel_all("fixture")
	# V19/V20 stay in front of their shop (layout staff, read only); V20 glances at it without moving.
	for id in ["V19", "V20"]:
		_setup(_event(id))
		world.agents[0].position = Vector2(600, 200)
		_check(not events.try_start(id), id + " refused away from its shop")
		_setup(_event(id))
		world.agents[0].position = Vector2(200, 300)
		_check(not events.try_start(id), id + " refused right on the staff spot")
	_setup(_event("V20"))
	_check(events.try_start("V20") and events.active.look_point == Vector2(200, 340), "V20 faces the ramen staff")
	events.cancel_all("fixture")
	# V22 waves from afar: a close companion is refused and nobody walks toward the other.
	_setup(_event("V22"))
	world.agents[events._index("hachiware")].position = Vector2(320, 200)
	_check(not events.try_start("V22"), "V22 refuses a companion closer than 160px")
	_setup(_event("V22"))
	var wave_positions: Array = world.agents.map(func(agent): return agent.position)
	_check(events.try_start("V22"), "V22 starts 160-300px apart")
	events._process(2.0)
	_check(world.agents.map(func(agent): return agent.position) == wave_positions and world.agents.all(func(agent): return agent.route.is_empty()), "V22 never approaches")
	events.cancel_all("fixture")
	# V29 only for a lead without a session.
	_setup(_event("V29"))
	_record(0)
	_check(not events.try_start("V29"), "V29 lead with a session is skipped")
	_setup(_event("V10"))
	world.controllers[events._index("rakko")].action_point = {"food_visible": true}
	_check(not events.try_start("V10"), "V10 refuses where food is visible")
	_setup(_event("V12"))
	world.social_director.social_scene = {"id": "real"}
	_check(not events.try_start("V12"), "a running social scene keeps priority")
	_setup(_event("V02"))
	_event("V02").enabled = false
	_check(not events.try_start("V02"), "enabled false switches an event off")
	_event("V02").erase("enabled")


func _selection_policy() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 20261031
	var pool: Array = events.catalog.events
	var recent: Array = []
	var started := {}
	var lead_counts := {}
	var repeats := 0
	var lead_repeats := 0
	var previous := ""
	for step in range(1000):
		var order: Array = Rules.attempt_order(pool, recent, started, random)
		_check(not order.is_empty(), "selection always has a candidate")
		var id: String = order[0]
		var lead := Rules.lead(_event(id))
		if id == previous:
			repeats += 1
		if recent.slice(-2).any(func(entry): return entry.lead == lead):
			lead_repeats += 1
		previous = id
		recent.append({"id": id, "lead": lead})
		if recent.size() > 5:
			recent.pop_front()
		started[lead] = float(step)
		lead_counts[lead] = int(lead_counts.get(lead, 0)) + 1
	_check(repeats == 0, "1000 picks: no event repeats back to back")
	_check(lead_repeats == 0, "1000 picks: no lead within its last two")
	var counts: Array = lead_counts.values()
	_check(counts.max() <= counts.min() * 1.5, "1000 picks: lead shares stay within 1.5x: " + str(lead_counts))
	# Weight inside one lead, and disabled or zero-weight events never come up.
	var weighted := [{"id": "W3", "actor": "x", "weight": 3}, {"id": "W1", "actor": "x", "weight": 1}, {"id": "W0", "actor": "x", "weight": 0}, {"id": "OFF", "actor": "x", "enabled": false}]
	var first := {}
	for step in range(4000):
		var order: Array = Rules.attempt_order(weighted, [], {}, random)
		first[order[0]] = int(first.get(order[0], 0)) + 1
		_check(not order.has("W0") and not order.has("OFF"), "zero weight and disabled stay out")
	var ratio := float(first.get("W3", 0)) / maxf(1.0, float(first.get("W1", 0)))
	_check(ratio > 2.5 and ratio < 3.5, "weight 3 comes first about three times as often: %.2f" % ratio)
	# Recent events are demoted, never dropped: the base screen has few leads that can act.
	var demoted: Array = Rules.attempt_order([{"id": "a", "actor": "x"}, {"id": "b", "actor": "y"}, {"id": "c", "actor": "z"}], [{"id": "a", "lead": "x"}, {"id": "q", "lead": "y"}], {}, random)
	_check(demoted == ["c", "b", "a"], "fresh first, then recent lead, then recent id: " + str(demoted))
	var rested: Array = Rules.attempt_order([{"id": "a", "actor": "x"}, {"id": "b", "actor": "y"}], [], {"x": 10.0, "y": 5.0}, random)
	_check(rested == ["b", "a"], "the lead that rested longest goes first")
	_check(Rules.in_phase("day", 0.18) and not Rules.in_phase("day", 0.55) and Rules.in_phase("evening", 0.55) and Rules.in_phase("night", 0.99) and not Rules.in_phase("night", 0.0), "phase windows")
	_check(Rules.working("coding") and not Rules.working("waiting_approval") and not Rules.working("idle"), "work activities exclude waits")


func _labels() -> Array:
	return world.social_effects.map(func(label): return label.text)


# Reaction marks appear only in the response phase and leave the shared cue label clean; rare events are capped per event.
func _marks_and_rare() -> void:
	var catalog: Dictionary = events.catalog
	_check(String(catalog.reaction_mark) == "!" and float(catalog.reaction_mark_seconds) >= 1.0 and float(catalog.reaction_mark_seconds) <= 2.0, "default reaction mark and 1-2 s duration")
	var rare: Array = catalog.events.filter(func(item): return item.get("rare", false))
	_check(rare.size() >= 2 and rare.size() <= 3, "two or three rare scenes: " + str(rare.map(func(item): return item.id)))
	for event in rare:
		_check(event.get("once_per_local_date", false) and not event.get("once_per_day", false) and float(event.weight) < 1.0, event.id + " rare is once per local date with a low weight")
		_check(not event.actor is Array and FIXED.has(event.actor) and event.witnesses.all(func(character): return FIXED.has(character)), event.id + " rare needs only the fixed protagonists")
	var started: Array = []
	var listener := func(id, participants, text): started.append([id, participants, text])
	events.world_event_started.connect(listener)
	var event := _event("V01")
	_setup(event)
	var witness := events._index("hachiware")
	_check(events.try_start("V01"), "V01 mark setup")
	_check(started == [["V01", ["chiikawa", "hachiware"], event.title]], "world_event_started carries id, characters and title: " + str(started))
	events._process(0.8)
	_check(_labels().all(func(text): return text.is_empty()), "no mark before the response phase")
	events._process(float(event.duration_seconds) * 0.65 - 0.7)
	_check(events.active.phase == "response" and world.social_effects[witness].text == "♪", "witness shows the event's own mark at the response: " + world.social_effects[witness].text)
	events._process(float(catalog.reaction_mark_seconds) + 0.05)
	_check(not events.active.is_empty() and world.social_effects[witness].text.is_empty(), "mark clears after its seconds while the event goes on")
	events.cancel_all("fixture")
	# Default mark on a lone lead, and a cancel mid-mark leaves no label behind.
	event = _event("V03")
	_setup(event)
	_check(events.try_start("V03"), "V03 mark setup")
	events._process(0.8)
	events._process(float(event.duration_seconds) * 0.65 - 0.7)
	_check(world.social_effects[events._index("usagi")].text == "!", "lone lead shows the default mark")
	events.cancel_all("fixture")
	_check(_labels().all(func(text): return text.is_empty()), "cancel clears the mark")
	# Another module's text on the label is never wiped by the event.
	_setup(event)
	_check(events.try_start("V03"), "V03 foreign-label setup")
	events._process(0.8)
	events._process(float(event.duration_seconds) * 0.65 - 0.7)
	world.social_effects[events._index("usagi")].text = "인사 (게임 연출)"
	events.cancel_all("fixture")
	_check(world.social_effects[events._index("usagi")].text == "인사 (게임 연출)", "foreign label text survives")
	world.social_effects[events._index("usagi")].text = ""
	# Rare start shows the rare cue on the lead.
	event = _event("V04")
	_setup(event)
	_check(events.try_start("V04"), "V04 rare setup")
	_check(world.social_effects[_primary_index(event)].text == String(catalog.rare_mark), "rare start shows the rare cue")
	events._process(float(event.duration_seconds) + 0.1)
	_check(_labels().all(func(text): return text.is_empty()), "rare event completes without leftover labels")
	# The daily cap is per event: another rare scene used today does not block this one.
	_setup(_event("V05"))
	events.daily_used = {"V04": Rules.day_key(_event("V04"), events.game_day, events.local_date.call())}
	_check(events.try_start("V05"), "V04 used today leaves V05 free")
	events.cancel_all("fixture")
	_setup(_event("V05"))
	events.daily_used = {"V05": Rules.day_key(_event("V05"), events.game_day, events.local_date.call())}
	_check(not events.try_start("V05"), "V05 used today blocks only itself")
	events.world_event_started.disconnect(listener)
