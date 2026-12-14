extends RefCounted

# Coordinates in the interior view's 504 × 300 canvas, measured on the candidate plate.
const BACKGROUND := "res://assets/candidates/v2_interior_models/ramen.png"
const COUNTER_EDGE_Y := 153.0
const OWNER_FEET := Vector2(216, 202)
const HELPER_CENTER := Vector2(313, 130)
const DINER_CENTERS := [Vector2(278, 191), Vector2(171, 191), Vector2(384, 186)]
const SERVE := &"clip_shisa_v1_serve_S"


const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const LocalQwen := preload("res://scripts/idle_game/idle_local_qwen.gd")
const STYLES := {
	"cool": "Hold the noodles above the hot soup to cool.",
	"slurp": "Eat the lifted noodles in a quick mouthful.",
	"pause": "Savor the bite, resting before the next one.",
}
var _last_style := {}
var guest := ""
var style := ""
var _visit := 0
var _sent := -1


static func meal_clip(id: String) -> String:
	match id:
		"chiikawa", "hachiware", "usagi":
			return "ramen_dining"
		"shisa":
			return "shisa_v1_noodles"
		_:
			return id + "_v1_ramen"


# Only the customer seat has a meal. Helper shifts never request a bite.
func sync(visits: Dictionary, ai: LocalQwen) -> bool:
	var seated := ""
	for visit: Dictionary in visits.values():
		if visit.place_id == "ramen_main" and visit.phase == "staying":
			seated = visit.resident_id
			break
	if guest != seated:
		if not guest.is_empty():
			ai.take("ramen/" + guest)
		guest = seated
		_visit += 1
		_sent = -1
		style = ""
	if guest.is_empty() or not style.is_empty() or not Catalog.profiles.has(guest):
		return false
	var key := "ramen/" + guest
	var context := [guest, _visit]
	if _sent < 0 and ai.available(key):
		var prompt := "%s at the ramen counter. %s Choose a pace that fits this guest.\n" % [
			guest, Catalog.profiles[guest].personality]
		var actions: Array[String] = []
		for option: String in STYLES:
			if _last_style.get(guest) != option:
				actions.append(option)
		# Rotate presentation only. The worker's returned letter indexes this same list.
		for turn in _visit % actions.size():
			actions.append(actions.pop_front())
		for i in actions.size():
			prompt += "%s. %s\n" % ["ABC"[i], STYLES[actions[i]]]
		ai.submit(key, context, actions, "", prompt)
		_sent = maxi(1, Time.get_ticks_msec())
	if _sent <= 0:
		return false
	if not ai.has_reply(key) and Time.get_ticks_msec() - _sent <= LocalQwen.RESPONSE_MS:
		return false
	var offer := ai.take(key)
	_sent = 0
	if offer.get("context") != context or offer.get("action") not in STYLES \
			or offer.get("action") not in offer.get("actions", []) or not ai.ready:
		return false
	style = offer.action
	_last_style[guest] = style
	ai.accepted += 1
	print_verbose("Ramen Qwen selected %s / %s" % [guest, style])
	return true


# Retain each resident's authored timing. Only adjust the local 512px copy.
func apply(view: AnimatedSprite2D, id: String) -> void:
	if id != guest or style.is_empty() or not view.has_meta("ramen_diner") \
			or view.animation != "clip_%s_S" % meal_clip(id) or view.has_meta("ramen_style"):
		return
	var frames := view.sprite_frames
	var anim := view.animation
	if frames.get_frame_count(anim) != 8 or frames.get_frame_texture(anim, 0).get_width() != 512:
		return
	var frame := view.frame
	var progress := view.frame_progress
	var factors: Array = {
		"cool": [1.0, 1.2, 2.2, 1.0, 1.0, 1.0, 1.0, 1.0],
		"slurp": [1.0, 0.8, 0.75, 0.65, 0.7, 0.8, 1.0, 1.0],
		"pause": [1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.25, 2.1],
	}[style]
	for i in factors.size():
		frames.set_frame(anim, i, frames.get_frame_texture(anim, i), frames.get_frame_duration(anim, i) * factors[i])
	view.set_frame_and_progress(frame, progress)
	view.set_meta("ramen_style", style)


static func seat_center(seat: int) -> Vector2:
	return DINER_CENTERS[clampi(seat, 0, DINER_CENTERS.size() - 1)]


static func place_resident(actor: AnimatedSprite2D, helper: bool, seat: int) -> void:
	actor.position = HELPER_CENTER if helper else seat_center(seat)
	actor.scale = Vector2.ONE * (0.52 if helper else 0.49)
	if not helper:
		actor.set_meta("ramen_diner", true)
	if helper and actor.sprite_frames.has_animation(SERVE):
		actor.animation = SERVE


# Keep short diner cues next to the seat so they leave the serving hands visible.
static func place_diner_message(actor: AnimatedSprite2D) -> void:
	if not actor.has_meta("ramen_diner"):
		return
	var note := actor.get_node_or_null("RoomMessage") as Label
	if note == null or not note.visible:
		return
	var note_size := note.size * note.scale * actor.scale
	var left_space := actor.position.x - 30.0
	if note_size.x <= left_space:
		note.position = Vector2(-30.0 - note_size.x, -note_size.y * 0.5) / actor.scale
