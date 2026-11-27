extends SceneTree

const View := preload("res://scripts/idle_game/idle_life_event_view.gd")
var checks := 0
var failures := 0


class Clips extends RefCounted:
	var display_scales := {"waiting": 1.25}
	var body_heights := {}


	func animation_for(_behavior: String, _direction: String, _variant: String) -> String:
		return "waiting"


class Actor extends Node2D:
	var character_id := "chiikawa"
	var sprite := AnimatedSprite2D.new()
	var cue_label := Label.new()
	var cue_remaining := 0.0
	var clips: RefCounted
	var standing_scale := 1.0
	var materials := 7
	var action := "rest"


	func show_cue(text: String, seconds: float) -> void:
		cue_label.text = text
		cue_label.visible = true
		cue_remaining = seconds


func _initialize() -> void:
	call_deferred("_run")


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE LIFE EVENT VIEW FAIL: " + message)


func _event(sheet: Dictionary, phase: String = "preview") -> Dictionary:
	return {"event_id": "life-event:test:1", "id": "V23", "phase": phase,
		"title": "치이카와 하품·기지개", "resident_ids": ["chiikawa"],
		"elapsed": 1.0, "visuals": {"chiikawa": {"sheet": sheet}},
		"definition": {"duration_seconds": 5.0}}


func _run() -> void:
	var path := "/private/tmp/idle-event-view-%d.png" % OS.get_process_id()
	var image := Image.create(64, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	_check(image.save_png(path) == OK, "synthetic sheet fixture is created outside user data")
	var sheet := {"path": path, "columns": 4, "cell_size": 16, "fps": 4.0,
		"scale": 2.0, "foot_pivot": [8, 14]}
	var actor := Actor.new()
	actor.position = Vector2(80, 90)
	actor.sprite.position = Vector2(3, 4)
	actor.sprite.scale = Vector2(0.5, 0.5)
	var frames := SpriteFrames.new()
	frames.add_frame("default", ImageTexture.create_from_image(image.get_region(Rect2i(0, 0, 16, 16))))
	actor.sprite.sprite_frames = frames
	actor.sprite.play("default")
	actor.add_child(actor.sprite)
	actor.add_child(actor.cue_label)
	actor.show_cue("원래 생활 문구", 100.0)
	root.add_child(actor)
	var original_transform := actor.sprite.transform
	var view := View.new()
	var event := _event(sheet)
	view.apply(event, [actor])
	_check(actor.cue_label.text.contains("생활 장면") and actor.sprite.visible, "preview shows a life cue without replacing actor art")
	_check(actor.get_node_or_null("IdleLifeEventVisual") == null, "preview has no sheet overlay")
	event.phase = "action"
	view.apply(event, [actor])
	var overlay := actor.get_node_or_null("IdleLifeEventVisual") as AnimatedSprite2D
	_check(overlay != null and not actor.sprite.visible, "action sheet replaces only original sprite")
	_check(overlay.sprite_frames.get_frame_count("default") == 4, "one-row PNG becomes four atlas frames")
	_check(overlay.sprite_frames.get_frame_texture("default", 2).region == Rect2(32, 0, 16, 16), "atlas rectangles match source cells")
	_check(overlay.scale == Vector2(2, 2) and overlay.position == Vector2(0, -10), "source scale and foot pivot preserve ground anchor")
	_check(overlay.frame == 0, "action begins on frame zero")
	event.elapsed = 1.5
	view.apply(event, [actor])
	_check(actor.get_node("IdleLifeEventVisual") == overlay and overlay.frame == 2, "same phase updates elapsed-based animation without replacing nodes")
	event.elapsed = 2.0
	view.apply(event, [actor])
	_check(overlay.frame == 0, "sheet loops while scene action remains active")
	_check(actor.position == Vector2(80, 90) and actor.materials == 7 and actor.action == "rest", "visual overlay never changes movement, economy or action state")
	_check(actor.sprite.transform == original_transform and actor.sprite.animation == "default", "original animation and geometry remain untouched")
	event.phase = "reaction"
	view.apply(event, [actor])
	_check(actor.get_node_or_null("IdleLifeEventVisual") == null and actor.sprite.visible, "reaction removes sheet and restores original visibility")
	_check(actor.cue_label.text == "잠깐 몸을 폈어요", "reaction describes the fictional observed action")
	view.clear()
	_check(actor.cue_label.text == "원래 생활 문구" and actor.cue_label.visible, "clear restores surviving prior cue")
	_check(actor.sprite.visible and actor.sprite.transform == original_transform, "clear restores actor presentation")
	view.clear()
	_check(actor.get_child_count() == 2, "repeated cleanup is harmless and leaves no overlays")
	view.apply(_event(sheet, "action"), [actor])
	actor.show_cue("실제 AI 승인 필요", 4.0)
	view.apply({"phase": "cancelled"}, [actor])
	_check(actor.sprite.visible and actor.cue_label.text == "실제 AI 승인 필요", "cancellation preserves newer provider cue")
	actor.sprite.visible = false
	view.apply(_event(sheet, "action"), [actor])
	view.apply({}, [actor])
	_check(not actor.sprite.visible, "originally hidden sprite stays hidden after release")
	actor.sprite.visible = true
	for damage in [{"path": path + ".missing"}, {"fps": 0}, {"scale": NAN},
			{"columns": 5}, {"foot_pivot": [8]}, {"cell_size": -1}]:
		var bad := sheet.duplicate(true)
		bad.merge(damage, true)
		view.apply(_event(bad, "action"), [actor])
		overlay = actor.get_node_or_null("IdleLifeEventVisual") as AnimatedSprite2D
		_check(overlay != null and overlay.sprite_frames == frames and actor.cue_label.text == "후아…", "missing or invalid sheet falls back to existing animation and cue")
		view.clear()
	frames.add_animation("waiting")
	frames.add_frame("waiting", frames.get_frame_texture("default", 0))
	actor.clips = Clips.new()
	var waiting := _event({}, "action")
	waiting.id = "C"
	waiting.visuals.chiikawa = {"behavior": "waiting", "variant": "waiting"}
	view.apply(waiting, [actor])
	overlay = actor.get_node_or_null("IdleLifeEventVisual") as AnimatedSprite2D
	_check(overlay.animation == "waiting" and overlay.scale == Vector2(1.25, 1.25), "C resolves existing waiting clip and its declared display scale")
	_check(actor.sprite.animation == "default", "fallback waiting never replaces the original actor animation")
	view.clear()
	actor.sprite.sprite_frames = null
	view.apply(_event({}, "action"), [actor])
	_check(actor.sprite.visible and actor.cue_label.text == "후아…", "missing original frames keeps actor and uses cue only")
	view.clear()
	view.apply(_event(sheet, "action"), [])
	_check(actor.get_child_count() == 2, "missing participant nodes are safely ignored")
	view.clear()
	view.apply(_event(sheet, "action"), [actor])
	actor.free()
	view.clear()
	_check(true, "cleanup tolerates freed participant nodes")
	DirAccess.remove_absolute(path)
	print("IDLE LIFE EVENT VIEW: %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	print("AGENT_RESULT=" + JSON.stringify({"status": "PASS" if failures == 0 else "FAIL", "checks": checks, "failures": failures}))
	quit(0 if failures == 0 else 1)
