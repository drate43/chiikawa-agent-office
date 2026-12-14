extends SceneTree

const Adapter := preload("res://scripts/idle_game/idle_world_event_adapter.gd")
const Resident := preload("res://scripts/idle_game/idle_resident.gd")
var checks := 0
var failures := 0
var blocked := false


class Clips extends RefCounted:
	var by_variant := {"waiting": [{"id": "exact_waiting", "directions": {"S": "idle_S"}, "required_props": []}]}
	var display_scales := {}
	var body_heights := {}


	func animation_for(_behavior: String, _direction: String, _variant: String = "") -> String:
		return "idle_S"


class Actor extends Node2D:
	var sprite := AnimatedSprite2D.new()
	var clips: RefCounted
	var standing_scale := 1.0
	var materials := 9


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE WORLD EVENT ADAPTER FAIL: " + message)


func _command(kind: String, index: int, extra: Dictionary = {}) -> Dictionary:
	var command := {"token": "world-event:test:1:%d" % index, "do": kind, "who": "lead", "actor_ids": ["chiikawa"]}
	command.merge(extra, true)
	return command


func _guard(_id: String, points: PackedVector2Array) -> bool:
	return not blocked and not points.is_empty()


func _run() -> void:
	var image := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	var path := "/private/tmp/idle-native-event-%d.png" % OS.get_process_id()
	_check(image.save_png(path) == OK, "synthetic sheet is isolated from user assets")
	var sheet := {"path": path, "columns": 4, "cell_size": 16, "fps": 4.0, "scale": 1.0, "foot_pivot": [8, 14]}
	var actor := Actor.new()
	var frames := SpriteFrames.new()
	var texture := ImageTexture.create_from_image(image.get_region(Rect2i(0, 0, 16, 16)))
	frames.add_frame("default", texture)
	for prefix in ["idle_", "walk_"]:
		for direction in ["N", "S", "E", "W"]:
			frames.add_animation(prefix + direction)
			frames.add_frame(prefix + direction, texture)
	actor.sprite.sprite_frames = frames
	actor.sprite.position = Vector2(3, -4)
	actor.sprite.play("idle_S")
	actor.add_child(actor.sprite)
	root.add_child(actor)
	var graph := AStar2D.new()
	graph.add_point(0, Vector2.ZERO)
	graph.add_point(1, Vector2(82, 0))
	graph.add_point(2, Vector2(82, 82))
	graph.connect_points(0, 1)
	graph.connect_points(1, 2)
	var prop_host := Node2D.new()
	root.add_child(prop_host)
	var adapter := Adapter.new()
	adapter.configure({"chiikawa": actor})
	_check(not adapter.capabilities().steps.has("walk_to") and not adapter.capabilities().steps.has("appear"), "capabilities do not claim missing path or prop adapters")
	adapter.configure({"chiikawa": actor}, graph, _guard, prop_host)
	_check(adapter.capabilities().steps.size() == 9, "real graph guard and prop parent enable nine actual step kinds")
	var event := {"event_id": "world-event:test:1", "definition": {"creature": {"sheet": sheet}},
		"bindings": {"lead": {"id": "chiikawa", "position": Vector2.ZERO}}}
	var command := _command("face", 0, {"target_position": Vector2.RIGHT * 100})
	var result := adapter.submit([command], event)
	_check(result[0].status == "started" and actor.sprite.animation == "idle_E", "face actually selects directional actor animation")
	_check(adapter.tick(0).is_empty(), "zero-time tick never creates completion ack")
	_check(adapter.tick(0.01).get(command.token) == "done", "face completion follows applied sprite state")
	_check(adapter.tick(0.01).is_empty(), "ack is delivered once")
	_check(adapter.submit([command], event)[0].status == "duplicate", "duplicate tokens do not replay commands")
	command = _command("say", 1, {"text": "함께 쉬어요", "seconds": 1.0})
	adapter.submit([command], event)
	var label: Label
	for node in actor.get_children():
		if node is Label:
			label = node
	_check(label != null and label.text == "함께 쉬어요" and label.visible, "say creates a visible actual label")
	_check(adapter.tick(0.5).is_empty() and label.visible, "say waits its display duration")
	_check(adapter.tick(0.5).get(command.token) == "done" and not label.visible, "say acknowledges after presentation and hides its own label")
	command = _command("hop", 2, {"count": 1})
	adapter.submit([command], event)
	adapter.tick(0.2)
	var effect := actor.get_node("IdleWorldEventVisual") as AnimatedSprite2D
	_check(effect.position.y < -4 and actor.sprite.position == Vector2(3, -4), "hop offsets an owned sprite without touching original actor geometry")
	_check(adapter.tick(0.25).get(command.token) == "done" and effect.position == Vector2(3, -4), "hop restores base offset before done")
	command = _command("shake", 3, {"seconds": 0.5})
	adapter.submit([command], event)
	adapter.tick(0.1)
	_check(is_zero_approx(effect.rotation), "a resident holds its pose during the reaction beat")
	_check(adapter.tick(0.4).get(command.token) == "done" and is_zero_approx(effect.rotation), "shake restores rotation before done")
	command = _command("clip", 4, {"visual": {"sheet": sheet}, "seconds": 1.0})
	adapter.submit([command], event)
	var overlay := actor.get_node("IdleWorldEventVisual") as AnimatedSprite2D
	_check(overlay != null and not actor.sprite.visible, "clip uses actual atlas overlay and leases original sprite")
	adapter.tick(0.5)
	_check(overlay.frame == 2, "clip frame advances with elapsed simulation time")
	_check(adapter.tick(0.5).get(command.token) == "done", "visible atlas playback produces completion after duration")
	adapter.clear()
	_check(actor.sprite.visible and actor.sprite.animation == "idle_S" and actor.sprite.position == Vector2(3, -4), "release restores original actor presentation")
	_check(actor.get_child_count() == 1, "release frees owned overlay and label")
	command = _command("walk_to", 5, {"target": "stage", "target_position": Vector2(82, 82), "timeout": 4.0})
	adapter.submit([command], event)
	_check(adapter.tick(0.5).is_empty() and actor.position == Vector2(41, 0), "walk advances along first graph edge and does not acknowledge early")
	adapter.tick(0.5)
	_check(actor.position == Vector2(82, 0), "walk reaches graph corner rather than cutting diagonal")
	_check(adapter.tick(1.0).get(command.token) == "arrived" and actor.position == Vector2(82, 82), "arrival ack follows exact graph destination")
	adapter.clear()
	_check(actor.position == Vector2(82, 82), "release never teleports reached feet back to stale life state")
	actor.position = Vector2.ZERO
	command = _command("walk_to", 19, {"target": "stage", "target_position": Vector2(82, 82),
		"timeout": 0.75, "speed_scale": 0.5})
	result = adapter.submit([command], event)
	_check(result[0].status == "started" and is_equal_approx(float(result[0].timeout_seconds), 4.5),
		"walk budget measures both graph edges at actual scaled speed plus a half-second margin")
	_check(adapter.tick(0.75).is_empty(), "short catalog deadline cannot cancel a measured safe route early")
	_check(adapter.tick(3.25).get(command.token) == "arrived" and actor.position == Vector2(82, 82),
		"extended budget still requires actual route arrival")
	adapter.clear()
	actor.position = Vector2.ZERO
	adapter.submit([command], event)
	_check(adapter.tick(4.75).get(command.token) == "failed", "arrival after measured route budget still fails")
	adapter.clear()
	actor.position = Vector2.ZERO
	event.bindings.stage = {"id": "zone:battle", "position": Vector2(82, 82)}
	command = _command("walk_to", 20, {"target": "stage", "target_id": "zone:battle",
		"target_position": Vector2(82, 82), "offset": [0, -16], "timeout": 4.0})
	_check(adapter.submit([command], event)[0].status == "started", "bound stage admits its existing 24-pixel endpoint tolerance")
	_check(adapter.tick(3).get(command.token) == "arrived" and actor.position == Vector2(82, 66),
		"stage walk reaches the graph before its exact short local endpoint")
	adapter.clear()
	actor.position = Vector2.ZERO
	command.offset = [0, -32]
	_check(adapter.submit([command], event)[0].status == "unsupported", "stage offset beyond existing tolerance stays rejected")
	adapter.clear()
	event.bindings.erase("stage")
	command.offset = [0, -16]
	_check(adapter.submit([command], event)[0].status == "unsupported", "unbound stage cannot enable off-graph movement")
	adapter.clear()
	event.bindings.stage = {"id": "zone:battle", "position": Vector2(82, 82)}
	actor.position = Vector2(138, 82)
	command.offset = [56, -16]
	_check(adapter.submit([command], event)[0].status == "started", "arrived stage companion can make a bounded 16-pixel adjustment")
	_check(adapter.tick(1).get(command.token) == "arrived" and actor.position == Vector2(138, 66),
		"stage companion reaches its exact local adjustment")
	adapter.clear()
	for invalid in [
		{"from": Vector2(163, 82), "offset": [79, 0]},
		{"from": Vector2(161, 82), "offset": [89, 0]},
		{"from": Vector2(138, 82), "offset": [56, -25]},
	]:
		actor.position = invalid.from
		command.offset = invalid.offset
		_check(adapter.submit([command], event)[0].status == "unsupported",
			"stage adjustment rejects start/end outside 80 pixels or movement beyond 24 pixels: " + str(invalid))
		adapter.clear()
	actor.position = Vector2(138, 82)
	command.offset = [56, -16]
	blocked = true
	_check(adapter.submit([command], event)[0].status == "unsupported", "stage local adjustment cannot bypass the route guard")
	adapter.clear()
	blocked = false
	event.bindings.erase("stage")
	actor.position = Vector2.ZERO
	command = _command("walk_to", 6, {"target_position": Vector2(82, 40), "timeout": 3.0})
	result = adapter.submit([command], event)
	_check(result[0].status == "unsupported" and adapter.tick(0.1).get(command.token) == "failed", "off-graph target is unsupported, never snapped or acknowledged as arrived")
	adapter.clear()
	command = _command("walk_to", 17, {"target": "lead", "target_position": Vector2(82, 40), "timeout": 4.0})
	_check(adapter.submit([command], event)[0].status == "started", "nearby relative event endpoint uses a bounded local step")
	_check(adapter.tick(2.0).get(command.token) == "arrived" and actor.position == Vector2(82, 40),
		"relative endpoint arrives exactly rather than snapping to the graph")
	adapter.clear()
	actor.position = Vector2.ZERO
	command = _command("walk_to", 18, {"target": "staff", "target_position": Vector2(82, 82), "fraction": 0.5, "timeout": 4.0})
	_check(adapter.submit([command], event)[0].status == "started", "fractional approach starts")
	_check(adapter.tick(2.0).get(command.token) == "arrived" and actor.position == Vector2(41, 41),
		"fraction stops partway to the observed target")
	adapter.clear()
	actor.position = Vector2.ZERO
	blocked = true
	command = _command("walk_to", 7, {"target_position": Vector2(82, 0), "timeout": 3.0})
	_check(adapter.submit([command], event)[0].status == "unsupported", "reserved graph route is rejected by the world guard")
	adapter.clear()
	blocked = false
	command = _command("walk_to", 8, {"target_position": Vector2(82, 0), "timeout": 3.0})
	adapter.submit([command], event)
	adapter.tick(0.1)
	blocked = true
	_check(adapter.tick(0.1).get(command.token) == "failed", "reservation change while moving cancels before next displacement")
	adapter.clear()
	blocked = false
	command = _command("appear", 9, {"who": "creature", "actor_ids": ["creature"], "target_position": Vector2(120, 100), "seconds": 1.0})
	adapter.submit([command], event)
	var prop := prop_host.get_node("IdleWorldEventProp") as Node2D
	adapter.tick(0.5)
	_check(prop != null and prop.position == Vector2(120, 100) and is_equal_approx(prop.modulate.a, 0.5), "appear fades a real candidate prop at its supplied anchor")
	_check(adapter.tick(0.5).get(command.token) == "done" and prop.modulate.a == 1.0, "appear ack waits for visible prop")
	command = _command("shake", 110, {"who": "creature", "actor_ids": ["creature"], "seconds": 0.5})
	adapter.submit([command], event)
	adapter.tick(0.1)
	var prop_effect := prop.get_node("IdleWorldEventVisual") as AnimatedSprite2D
	_check(not is_zero_approx(prop_effect.rotation), "the event creature can still tremble")
	_check(adapter.tick(0.4).get(command.token) == "done" and is_zero_approx(prop_effect.rotation), "the creature returns to its original angle")
	command = _command("vanish", 10, {"who": "creature", "actor_ids": ["creature"], "seconds": 1.0})
	adapter.submit([command], event)
	adapter.tick(0.5)
	_check(is_equal_approx(prop.modulate.a, 0.5), "vanish fades actual prop")
	_check(adapter.tick(0.5).get(command.token) == "done" and not prop.visible, "vanish ack follows hidden owned prop")
	adapter.clear()
	_check(prop_host.get_node_or_null("IdleWorldEventProp") == null, "cleanup removes owned prop")
	command = _command("clip", 11, {"visual": {"sheet": {"path": path + ".missing"}}, "seconds": 1.0})
	_check(adapter.submit([command], event)[0].status == "unsupported" and adapter.tick(0.1).get(command.token) == "failed", "missing clip never produces done via fallback art")
	adapter.clear()
	command = _command("wait", 12, {"seconds": 1.0})
	adapter.submit([command], event)
	actor.hide()
	_check(adapter.tick(1).get(command.token) == "failed", "hidden actor cannot manufacture viewed completion")
	actor.show()
	adapter.clear()
	command = _command("wait", 13, {"seconds": 1.0})
	command.token = "another-event:13"
	_check(adapter.submit([command], event)[0].reason == "event_token_mismatch" and adapter.tick(2).is_empty(), "foreign event tokens cannot create acknowledgments")
	actor.clips = Clips.new()
	command = _command("clip", 15, {"visual": {"behavior": "waiting", "variant": "missing_exact_pose"}, "seconds": 0.5})
	_check(adapter.submit([command], event)[0].status == "unsupported" and adapter.tick(1).get(command.token) == "failed", "same-activity fallback cannot claim a missing named event pose")
	adapter.clear()
	command = _command("clip", 16, {"visual": {"behavior": "waiting", "variant": "exact_waiting"}, "seconds": 0.5})
	_check(adapter.submit([command], event)[0].status == "started", "available exact variant is accepted")
	_check(adapter.tick(0.5).get(command.token) == "done", "exact available clip completes through actual sprite playback")
	adapter.clear()
	_check(actor.materials == 9, "native commands never alter virtual economy")
	adapter.clear()
	var native := Resident.new()
	native.character_id = "chiikawa"
	root.add_child(native)
	native.sprite.sprite_frames = frames
	native.sprite.play("idle_S")
	native.current_action = "home"
	adapter.configure({"chiikawa": native}, graph, _guard, prop_host)
	command = _command("shake", 14, {"seconds": 0.5})
	adapter.submit([command], event)
	adapter.tick(0.1)
	native._process(0.1)
	effect = native.get_node("IdleWorldEventVisual") as AnimatedSprite2D
	_check(is_zero_approx(effect.rotation) and is_zero_approx(native.sprite.rotation), "neither the event nor the real resident rotates the body")
	_check(adapter.tick(0.4).get(command.token) == "done", "real resident effect completes through the same ack path")
	adapter.clear()
	_check(native.sprite.visible and native.get_node_or_null("IdleWorldEventVisual") == null, "real resident is restored on release")
	native.free()
	actor.free()
	prop_host.free()
	DirAccess.remove_absolute(path)
	print("IDLE WORLD EVENT ADAPTER: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
