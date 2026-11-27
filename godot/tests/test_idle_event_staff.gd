extends SceneTree

const Staff := preload("res://scripts/idle_game/idle_event_staff.gd")
const Adapter := preload("res://scripts/idle_game/idle_world_event_adapter.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var actors := {}
	for id in ["ramen_armor", "pochette_armor", "labor_armor"]:
		var staff := Staff.new()
		root.add_child(staff)
		check(staff.configure(id, Vector2(100, 100)) and staff.available(), id + " actor available")
		check(staff.capabilities().face_directions == ["S"] and not staff.capabilities().clip_variant, id + " explicit capabilities")
		actors[id] = staff
	var adapter := Adapter.new()
	adapter.configure(actors)
	var event := {"event_id": "V19", "definition": {}}
	var south := {"token": "V19:1", "do": "face", "actor_ids": ["pochette_armor"], "target_position": Vector2(100, 150), "seconds": 0.1}
	check(adapter.submit([south], event)[0].status == "started" and adapter.tick(0.2).get("V19:1") == "done", "face south through adapter")
	var east := {"token": "V19:2", "do": "face", "actor_ids": ["pochette_armor"], "target_position": Vector2(150, 100), "seconds": 0.1}
	check(adapter.submit([east], event)[0].status == "unsupported" and adapter.tick(0.2).get("V19:2") == "failed", "unsupported direction fails")
	var say := {"token": "V19:3", "do": "say", "actor_ids": ["pochette_armor"], "text": "환영해요", "seconds": 0.1}
	check(adapter.submit([say], event)[0].status == "started" and adapter.tick(0.2).get("V19:3") == "done", "say through adapter")
	var missing := {"token": "V19:4", "do": "clip", "actor_ids": ["pochette_armor"], "visual": {"variant": "missing"}, "seconds": 0.1}
	check(adapter.submit([missing], event)[0].status == "unsupported" and adapter.tick(0.2).get("V19:4") == "failed", "missing clip fails")
	adapter.clear()
	actors.pochette_armor.hide()
	check(not actors.pochette_armor.available(), "hidden actor unavailable")
	for actor in actors.values():
		actor.queue_free()
	print("IDLE EVENT STAFF: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
