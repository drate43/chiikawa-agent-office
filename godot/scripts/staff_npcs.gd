extends Node2D

# Non-agent staff NPCs (e.g. the labor armor at the request board). Entries come from
# village_layout.tres `staff`: {id, zone, position, look, reacts_to, texture?}. They only
# decorate the village: never in the registry, a slot, the monitor or any agent state.
# `texture` (optional res:// path) swaps the shape placeholder for a local candidate sprite.
const LOOKS := {
	"labor_armor": {"body": Color("#aeb4bc"), "dark": Color("#6d747d"), "light": Color("#d3d8de")},
	"pochette_armor": {"body": Color("#b9bcc2"), "dark": Color("#6d747d"), "light": Color("#d9dade")},
	"ramen_armor": {"body": Color("#ead84a"), "dark": Color("#73622e"), "light": Color("#fff078")},
}
const GESTURE_SECONDS := 1.0
# Code motion for staff with a single still picture (no `poses`): tidying sway, a side step and back, a look
# around (left/right flip). Staff with pose pictures (all three armors since 2026-11-03) keep only their pose cycle and bob.
const SWAY_RADIANS := 0.06
const SWAY_SECONDS := 3.2 # one left-right-left cycle
const STEP_PIXELS := 12.0
const STEP_EVERY_SECONDS := 9.0 # the last STEP_SECONDS of each cycle step out and back
const STEP_SECONDS := 1.6
const LOOK_EVERY_SECONDS := 6.5 # the last LOOK_SECONDS of each cycle face the other way
const LOOK_SECONDS := 1.2

var world: Node2D
var figures := {}


class Figure extends Node2D:
	var look := {}
	var texture: Texture2D
	var pose_textures := {}
	var pose := "idle"
	var idle_elapsed := 0.0
	var display_size := Vector2.ZERO
	var bob := 0.0
	var gesture := 0.0
	var gestures_played := 0
	var motion_elapsed := 0.0
	var sway := 0.0
	var step := 0.0
	var flipped := false
	var idle_tween: Tween
	var gesture_tween: Tween

	func _process(delta: float) -> void:
		idle_elapsed += delta
		if pose_textures.is_empty():
			motion_elapsed += delta # own clock: idle_elapsed restarts after each gesture
			var t := motion_elapsed
			sway = sin(t * TAU / SWAY_SECONDS) * SWAY_RADIANS
			var step_phase := (fmod(t, STEP_EVERY_SECONDS) - (STEP_EVERY_SECONDS - STEP_SECONDS)) / STEP_SECONDS
			step = sin(clampf(step_phase, 0.0, 1.0) * PI) * STEP_PIXELS
			flipped = fmod(t, LOOK_EVERY_SECONDS) >= LOOK_EVERY_SECONDS - LOOK_SECONDS
			queue_redraw()
		if gesture_tween != null and gesture_tween.is_running():
			return
		var next_pose := "paper" if fmod(idle_elapsed, 8.0) >= 6.0 and pose_textures.has("paper") else "idle"
		if pose != next_pose:
			pose = next_pose
			queue_redraw()

	func _draw() -> void:
		if texture != null:
			var current_texture: Texture2D = pose_textures.get(pose, texture)
			var size := display_size if display_size != Vector2.ZERO else current_texture.get_size()
			draw_set_transform(Vector2(step, -bob), gesture * 0.07 + sway, Vector2(-1.0 if flipped else 1.0, 1.0))
			draw_texture_rect(current_texture, Rect2(Vector2(-size.x * 0.5, -size.y), size), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var body: Color = look.body
		var dark: Color = look.dark
		var y := -bob
		draw_rect(Rect2(-9, y - 18, 7, 18), body)
		draw_rect(Rect2(2, y - 18, 7, 18), body)
		draw_rect(Rect2(-12, y - 44, 24, 28), body)
		draw_rect(Rect2(-12, y - 44, 24, 5), dark)
		draw_line(Vector2(-12, y - 40), Vector2(-17, y - 24), dark, 5.0)
		var hand := Vector2(17, y - 24).lerp(Vector2(20, y - 56), gesture)
		draw_line(Vector2(12, y - 40), hand, dark, 5.0)
		draw_circle(Vector2(0, y - 54), 11.0, body)
		draw_rect(Rect2(-7, y - 57, 14, 4), dark)
		draw_rect(Rect2(-12, y - 66, 24, 5), look.light)


func _ready() -> void:
	for entry in world.LAYOUT.staff:
		var figure := Figure.new()
		figure.name = String(entry.id)
		figure.position = entry.position
		figure.look = LOOKS[entry.look]
		if entry.has("texture"):
			figure.texture = load(String(entry.texture))
			figure.display_size = entry.get("display_size", Vector2.ZERO)
		for pose in entry.get("poses", {}):
			figure.pose_textures[pose] = load(String(entry.poses[pose]))
		add_child(figure)
		figures[String(entry.id)] = {"node": figure, "entry": entry}
		figure.idle_tween = figure.create_tween().set_loops()
		figure.idle_tween.tween_method(func(value: float) -> void: _set_bob(figure, value), 0.0, 1.5, 0.9).set_trans(Tween.TRANS_SINE)
		figure.idle_tween.tween_method(func(value: float) -> void: _set_bob(figure, value), 1.5, 0.0, 0.9).set_trans(Tween.TRANS_SINE)


# Called when a character settles at its activity spot (behavior_controller.activity_started).
func on_arrival(activity: String, zone: String, key: String = "") -> void:
	for id in figures:
		var entry: Dictionary = figures[id].entry
		if entry.zone == zone and entry.reacts_to.has(activity):
			gesture(id, "reward" if activity == "completed" else "point")
			if not key.is_empty():
				world.debug_overlay.log_staged(key, "담당 NPC 손짓 (게임 연출): " + id)


func gesture(id: String, pose: String = "point") -> void:
	var figure: Figure = figures[id].node
	if figure.gesture_tween != null:
		figure.gesture_tween.kill()
	figure.gestures_played += 1
	figure.pose = pose if figure.pose_textures.has(pose) else "idle"
	figure.gesture_tween = figure.create_tween()
	figure.gesture_tween.tween_method(func(value: float) -> void: _set_gesture(figure, value), 0.0, 1.0, GESTURE_SECONDS * 0.4)
	figure.gesture_tween.tween_method(func(value: float) -> void: _set_gesture(figure, value), 1.0, 0.0, GESTURE_SECONDS * 0.6)
	figure.gesture_tween.tween_callback(func() -> void:
		figure.pose = "idle"
		figure.idle_elapsed = 0.0
		figure.queue_redraw())


func _set_bob(figure: Figure, value: float) -> void:
	figure.bob = value
	figure.queue_redraw()


func _set_gesture(figure: Figure, value: float) -> void:
	figure.gesture = value
	figure.queue_redraw()
