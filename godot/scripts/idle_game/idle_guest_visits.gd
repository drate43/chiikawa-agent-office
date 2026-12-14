extends TextureRect

# A recalled portrait never claims a second actor or interrupts a session.
const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Habits := preload("res://scripts/idle_game/idle_resident_habits.gd")
const Timing := preload("res://scripts/rules/idle_resident_habit_rules.gd")
const Geometry := preload("res://scripts/frame_geometry.gd")

const EVENTS := [
	{"id": "G01", "title": "치이카와와 찍은 사진", "actor": "hachiware",
		"guest": "chiikawa", "motion": "friend_photo", "zones": ["rest", "guest_stop"],
		"duration_seconds": 3.2, "cooldown_seconds": 780.0,
		"action_line": "여기서 찍었었지…", "reply": "또 같이 찍자!"},
	{"id": "G02", "title": "모몽가에게 보여 줄 책", "actor": "kani",
		"guest": "momonga", "motion": "bookmark_hug", "zones": ["rest", "guest_stop"],
		"duration_seconds": 3.2, "cooldown_seconds": 900.0,
		"action_line": "…이 책은 어떨까?", "reply": "…챙겨 둘까."},
	{"id": "G03", "title": "하치와레를 떠올리며", "actor": "chiikawa",
		"guest": "hachiware", "motion": "ribbon_hug", "zones": ["rest", "guest_stop"],
		"duration_seconds": 3.2, "cooldown_seconds": 840.0,
		"action_line": "와아…", "reply": "으응…!"},
]

var original: StyleBox
var motion := {}
var pose: AnimatedSprite2D


func begin(actor: Node2D, definition: Dictionary) -> void:
	var label: Label = actor.cue_label
	original = label.get_theme_stylebox("normal")
	var style := original.duplicate() as StyleBox
	style.content_margin_left = 35.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	label.add_theme_stylebox_override("normal", style)
	name = "GuestPortrait"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	size = Vector2(34, 34)
	var portrait: SpriteFrames = load("res://assets/candidates/%s_toon_v2/walk.res" % definition.guest)
	texture = portrait.get_frame_texture(&"idle_S", 0)
	label.add_child(self)
	for habit: Dictionary in Catalog.by_resident[definition.actor]:
		if habit.key == definition.motion:
			motion = habit
			break


func _process(_delta: float) -> void:
	# A congested label layout can suppress the bubble without hiding its node.
	visible = get_parent().self_modulate.a > 0.0


func make_pose(actor: Node2D) -> AnimatedSprite2D:
	var frames := Habits.frames_for(motion, actor.sprite.sprite_frames)
	if frames.is_empty():
		return null
	pose = AnimatedSprite2D.new()
	pose.name = "IdleLifeEventVisual"
	pose.sprite_frames = SpriteFrames.new()
	for beat in frames:
		pose.sprite_frames.add_frame("default", beat.texture)
	pose.scale = Vector2.ONE * actor.standing_scale * 0.5
	pose.position = (frames[0].texture.get_size() * 0.5 - Geometry.FOOT_PIVOT * 2.0) * pose.scale + Vector2(0, Geometry.AGENT_GROUND_SINK)
	return pose


func show_beat(phase: String, elapsed: float) -> void:
	position.y = (get_parent().size.y - size.y) / 2.0
	if phase == "action" and is_instance_valid(pose):
		var frame := Timing.beat_index(motion, elapsed)
		pose.frame = frame if frame >= 0 else motion.beats.size() - 1


func finish() -> void:
	var label := get_parent() as Label
	label.add_theme_stylebox_override("normal", original)
	label.size = label.get_combined_minimum_size()
	label.remove_child(self)
