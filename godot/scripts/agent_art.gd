extends RefCounted

# Cast actor overlays and fallback motion: the carried travel prop, the hunting weapon line, the gathered berry
# and the reaction bubble are drawn on the canvas passed in (called from that canvas's draw), and the fallback
# AnimationPlayer action tracks are built here. Static helpers, no actor state.
# Caller: mock_agent.gd. Poses come from rules/actor_pose_rules.gd.
const REWARD_BASKET_TEXTURE := preload("res://assets/candidates/village_pantry_basket_20261030/basket.png")
const ACTION_MARKERS := {
	"hunting": ["prepare", "attack", "react"],
	"studying": ["open_book", "page_turn", "think"],
	"exam": ["exam_start", "writing", "waiting"],
}
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const INK := Color("#6c543e")
const WEAPON_INK := Color("#514335")
const BUBBLE_COLORS := {
	"test_passed": Color("#71bd78"), "test_failed": Color("#d77770"), "thought": Color("#b9cceb"),
	"notice": Color("#f6e8a7"), "approval_wait": Color("#9cc3e8"), "startled": Color("#e58f6a"), "nap": Color("#d9d2ef"),
}
const BUBBLE_DEFAULT := Color("#f2d872")


static func draw_weapon(canvas: CanvasItem, pose: Dictionary) -> void:
	if pose.is_empty():
		return
	canvas.draw_line(pose.start, pose.end, WEAPON_INK, 6.0, true)
	canvas.draw_line(pose.start, pose.end, pose.color, 3.5, true)
	if not pose.fork.is_empty():
		canvas.draw_polyline(pose.fork, WEAPON_INK, 6.0, true)
		canvas.draw_polyline(pose.fork, pose.color, 3.5, true)


static func draw_gathered_berry(canvas: CanvasItem, pose: Dictionary) -> void:
	if pose.is_empty() or pose.stage == "reach":
		return
	if pose.stage == "basket": # gathering variety: the berry bundle lifted for a look (GatheringVarietyRules)
		draw_travel_prop(canvas, "berries", pose.facing, false, 0.0, pose.lift)
		return
	var at: Vector2 = pose.position
	canvas.draw_circle(at, 2.8, Color("#75413a"))
	canvas.draw_circle(at, 2.0, Color("#d85e58"))
	canvas.draw_circle(at + Vector2(-0.6, -0.7), 0.6, Color("#ffe8cc"))


static func draw_gathered_marron(canvas: CanvasItem, pose: Dictionary) -> void:
	if pose.is_empty() or not pose.has("position"):
		return
	var at: Vector2 = pose.position
	canvas.draw_circle(at, 4.1, Color("#895530"))
	canvas.draw_circle(at + Vector2(-0.6, -0.8), 3.0, Color("#bb8250"))
	canvas.draw_arc(at + Vector2(-0.6, -0.8), 2.4, PI * 1.1, PI * 1.8, 8, Color("#f0ca8d"), 1.0)


# transfer_remaining: seconds left of the 0.4s hand-over shrink (0 when carrying normally); lift raises it (px).
static func draw_travel_prop(canvas: CanvasItem, kind: String, facing: String, moving: bool, transfer_remaining: float, lift: float = 0.0) -> void:
	if kind.is_empty():
		return
	var side := -1.0 if facing in ["W", "NW", "SW", "N", "NE"] else 1.0
	var bob := sin(Time.get_ticks_msec() * 0.008) * 1.5 if moving else 0.0
	var pos := Vector2(side * 27.0, -20.0 + bob - lift)
	var scale_value := maxf(0.2, transfer_remaining / 0.4) if transfer_remaining > 0.0 else 1.0
	canvas.draw_set_transform(pos + Vector2(0, 10.0 * (1.0 - scale_value)), 0.0, Vector2.ONE * scale_value)
	if kind == "berries":
		var wrap := PackedVector2Array([Vector2(-10, -1), Vector2(-6, 8), Vector2(6, 8), Vector2(10, -1), Vector2(3, 2), Vector2(-3, 2)])
		canvas.draw_colored_polygon(wrap, Color("#f4e7bf"))
		canvas.draw_polyline(wrap + PackedVector2Array([wrap[0]]), INK, 1.5)
		for berry in [Vector2(-5, -3), Vector2(1, -5), Vector2(6, -2)]:
			canvas.draw_circle(berry, 3.0, Color("#d97670"))
	elif kind == "marron":
		var wrap := PackedVector2Array([Vector2(-10, -1), Vector2(-6, 8), Vector2(6, 8), Vector2(10, -1), Vector2(3, 2), Vector2(-3, 2)])
		canvas.draw_colored_polygon(wrap, Color("#f4e7bf"))
		canvas.draw_polyline(wrap + PackedVector2Array([wrap[0]]), INK, 1.5)
		for piece in [Vector2(-5, -3), Vector2(1, -5), Vector2(6, -2)]:
			canvas.draw_circle(piece, 3.0, Color("#ac7342"))
	elif kind == "reward":
		canvas.draw_circle(Vector2(0, -3), 6.0, Color("#efc774"))
		canvas.draw_texture_rect(REWARD_BASKET_TEXTURE, Rect2(-15, -12, 30, 23), false)
	elif kind in ["weed", "weed_tool"]:
		for tip in [Vector2(-7, -12), Vector2(0, -15), Vector2(7, -11)]:
			canvas.draw_line(Vector2(0, 7), tip, Color("#5e985e"), 2.0)
		if kind == "weed":
			canvas.draw_line(Vector2(-5, 2), Vector2(5, 2), Color("#b58c5d"), 3.0)
	else:
		canvas.draw_rect(Rect2(-10, -9, 20, 17), Color("#fff5db"))
		canvas.draw_rect(Rect2(-10, -9, 20, 17), INK, false, 1.5)
		match kind:
			"book":
				canvas.draw_line(Vector2(0, -7), Vector2(0, 7), INK, 1.0)
				canvas.draw_line(Vector2(-7, -3), Vector2(-2, -3), Color("#78a778"), 1.2)
			"paper":
				for y in [-4, 0, 4]:
					canvas.draw_line(Vector2(-6, y), Vector2(6, y), Color("#8a9ba2"), 1.0)
			"sticker":
				canvas.draw_circle(Vector2.ZERO, 5.0, Color("#eaa86b"))
			"staff":
				canvas.draw_line(Vector2(-7, 6), Vector2(7, -7), Color("#7796bd"), 2.5)
	canvas.draw_set_transform(Vector2.ZERO)


static func draw_reaction_bubble(canvas: CanvasItem, kind: String) -> void:
	if kind.is_empty():
		return
	var color: Color = BUBBLE_COLORS.get(kind, BUBBLE_DEFAULT)
	canvas.draw_circle(Vector2(35, -92), 9.0, color)
	if kind == "nap":
		canvas.draw_string(ThemeDB.fallback_font, Vector2(30, -87), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#5b4f86"))
	canvas.draw_circle(Vector2(24, -82), 3.0, color)
	if kind == "approval_wait":
		for dot in [-5, 0, 5]:
			canvas.draw_circle(Vector2(35 + dot, -92), 1.4, Color("#3f5f86"))
	elif kind == "startled":
		canvas.draw_line(Vector2(35, -98), Vector2(35, -92), Color("#7a3a22"), 2.0)
		canvas.draw_circle(Vector2(35, -88), 1.3, Color("#7a3a22"))


# Rest variety marker (RestVarietyRules.mark): "note" draws a ♪ in the reaction bubble's place; "" draws nothing.
# Sleeping actor: three "z" drift up and fade over 3 s, one after another (drawn text, the default font has the Latin z).
# Looks only: the sleep state itself is unchanged (made-up timing, 2026-11-04).
static func draw_sleep_mark(canvas: CanvasItem, seconds: float) -> void:
	var font := ThemeDB.fallback_font
	for index in range(3):
		var phase := fposmod(seconds / 3.0 - float(index) / 3.0, 1.0)
		var size := 14 + index * 3
		var color := Color("#5b4a7a")
		color.a = sin(phase * PI) * 0.9
		canvas.draw_string(font, Vector2(16.0 + index * 5.0 + phase * 8.0, -42.0 - phase * 24.0), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func draw_rest_mark(canvas: CanvasItem, mark: String) -> void:
	if mark.is_empty():
		return
	if mark == "yawn":
		var ink := Color("#7a6b89", 0.82)
		canvas.draw_arc(Vector2(33, -88), 7.0, PI * 0.2, PI * 0.8, 10, ink, 2.0)
		canvas.draw_arc(Vector2(44, -94), 4.0, PI * 0.2, PI * 0.8, 8, ink, 1.5)
		return
	if mark == "sky":
		var glint := Color("#e7c86e", 0.9)
		for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			canvas.draw_line(Vector2(36, -94) + direction * 4.0, Vector2(36, -94) + direction * 8.0, glint, 1.5)
		return
	if mark != "note":
		return
	var color := Color("#f3e3f0")
	canvas.draw_circle(Vector2(35, -92), 9.0, color)
	canvas.draw_circle(Vector2(24, -82), 3.0, color)
	var ink := Color("#7a4a6e")
	canvas.draw_set_transform(Vector2(33, -88), -0.35, Vector2(1.0, 0.75))
	canvas.draw_circle(Vector2.ZERO, 2.6, ink) # drawn shape: the fallback font may lack the ♪ glyph
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	canvas.draw_line(Vector2(35.2, -89), Vector2(35.2, -98), ink, 1.6)
	canvas.draw_line(Vector2(35.2, -98), Vector2(39, -95), ink, 1.6)


# Looping fallback tracks per action ("<style>_<action>", plus "_<marker>" stages and exam pass/fail) on the
# Sprite path, keyed from the sprite's resting position and scale when the actor is built.
static func build_action_library(style: String, base_position: Vector2, base_scale: Vector2) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	for action in ["grass_pull", "hunting", "studying", "exam"]:
		var poses: Array[Vector2] = BehaviorStyles.vectors(style, action + "_poses")
		var tilts: Array = BehaviorStyles.value(style, action + "_tilts")
		var keys := []
		for index in range(4):
			keys.append([base_position + poses[index], float(tilts[index])])
		library.add_animation(style + "_" + action, _sprite_motion(1.25, keys, base_scale))
		if ACTION_MARKERS.has(action):
			for index in range(3):
				_add_stage_motion(library, style + "_" + action + "_" + ACTION_MARKERS[action][index], base_position, base_scale, poses[index], poses[index + 1], float(tilts[index]), float(tilts[index + 1]))
		if action == "exam":
			_add_stage_motion(library, style + "_exam_pass", base_position, base_scale, Vector2.ZERO, Vector2(0, -8), 0.0, -0.06)
			_add_stage_motion(library, style + "_exam_fail", base_position, base_scale, Vector2.ZERO, Vector2(0, 4), 0.0, 0.08)
	return library


# Holds from_* at the first and last key and to_* at the two middle keys.
static func _add_stage_motion(library: AnimationLibrary, name: String, base_position: Vector2, base_scale: Vector2, from_pos: Vector2, to_pos: Vector2, from_tilt: float, to_tilt: float) -> void:
	var keys := []
	for index in range(4):
		var end_pose := index in [1, 2]
		keys.append([base_position + (to_pos if end_pose else from_pos), to_tilt if end_pose else from_tilt])
	library.add_animation(name, _sprite_motion(0.6, keys, base_scale))


# keys: four [position, rotation] pairs spread evenly over length; scale stays at base_scale.
static func _sprite_motion(length: float, keys: Array, base_scale: Vector2) -> Animation:
	var animation := Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR
	var position_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(position_track, NodePath("Sprite:position"))
	var rotation_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(rotation_track, NodePath("Sprite:rotation"))
	var scale_track := animation.add_track(Animation.TYPE_VALUE)
	animation.track_set_path(scale_track, NodePath("Sprite:scale"))
	for index in range(4):
		var at := animation.length * float(index) / 3.0
		animation.track_insert_key(position_track, at, keys[index][0])
		animation.track_insert_key(rotation_track, at, keys[index][1])
		animation.track_insert_key(scale_track, at, base_scale)
	return animation
