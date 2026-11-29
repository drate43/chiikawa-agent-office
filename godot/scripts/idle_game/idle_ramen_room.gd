extends RefCounted

# Coordinates in the interior view's 504 × 300 canvas, measured on the candidate plate.
const BACKGROUND := "res://assets/candidates/ramen_counter_room_20261128/room.png"
const COUNTER_EDGE_Y := 153.0
const OWNER_FEET := Vector2(216, 202)
const HELPER_CENTER := Vector2(313, 130)
const DINER_CENTERS := [Vector2(278, 191), Vector2(171, 191), Vector2(384, 186)]
const SERVE := &"clip_shisa_v1_serve_S"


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
