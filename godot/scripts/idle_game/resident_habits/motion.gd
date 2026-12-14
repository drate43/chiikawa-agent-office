extends Resource

const ArmorRequests := preload("res://scripts/idle_game/idle_armor_requests.gd")
const SHEET_FRAMES := 12

enum Kind { LEISURE, STROLL, SOCIAL, STUDY, EXAM, SNACK, ROADSIDE_SNACK, COUNTER }

# These are safety bounds. A resident's profile chooses a subset and its own order.
const REST_STOPS := ["rest", "river_lookout", "meadow_rest", "southeast_rest"]
const WALK_STOPS := ["east_walk", "event_walk", "explore_walk"]
const PLACES := {
	Kind.LEISURE: REST_STOPS,
	Kind.STROLL: REST_STOPS + WALK_STOPS,
	Kind.SOCIAL: REST_STOPS + WALK_STOPS + ["forest_observe"],
	Kind.STUDY: REST_STOPS + ["exam_study", "bookshop_visit"],
	Kind.EXAM: ["exam_study"],
	Kind.SNACK: ["snack_basket"],
	Kind.ROADSIDE_SNACK: REST_STOPS + WALK_STOPS + ["snack_basket"],
	Kind.COUNTER: ["ramen_help"],
}

var key: String
var kind: Kind
var actions: Array[String]
var title: String
var scene: String
var note: String
var source: String
var milliseconds: Array[int]
var cues: Dictionary[int, String]
var cycles: int
var preferred_actions: Array[String]


func _init(motion_key: String, motion_kind: Kind, settings: Array[String],
		label: String, occasion: String, description: String, asset: String, timing: Array[int],
		lines: Dictionary[int, String] = {}, repeats := 1, preferred: Array[String] = []) -> void:
	key = motion_key
	kind = motion_kind
	actions = settings
	title = label
	scene = occasion
	note = description
	source = asset
	milliseconds = timing
	cues = lines
	cycles = repeats
	preferred_actions = preferred


func validation_error(owner: String) -> String:
	if key.is_empty() or title.is_empty() or scene.is_empty() or note.is_empty():
		return "missing motion key or album description"
	if actions.is_empty() or not PLACES.has(kind):
		return "no valid place"
	if kind == Kind.ROADSIDE_SNACK and owner != "kurimanju":
		return "only Kurimanju carries a roadside snack"
	for action in actions:
		if action not in PLACES[kind] or actions.count(action) != 1:
			return "incompatible or duplicate place " + action
		if action == "ramen_help" and owner != ArmorRequests.REQUESTS.ramen_help.resident_id:
			return "not the counter helper"
	for action in preferred_actions:
		if action not in actions:
			return "preferred place unavailable: " + action
	if source.begins_with("res://"):
		var stem := source.get_file().get_basename()
		if source.get_extension() != "png" or (stem != owner and not stem.begins_with(owner + "_")):
			return "foreign motion sheet"
		if milliseconds.size() != SHEET_FRAMES:
			return "incorrect sheet timing"
	elif not source.begins_with("clip_") or not source.ends_with("_S") or milliseconds.size() != 8:
		return "invalid clip or timing"
	elif ("_v1_" in source or "_unique_" in source) and not source.begins_with("clip_" + owner + "_"):
		return "foreign character clip"
	if cycles < 1 or milliseconds.min() <= 0:
		return "invalid playback duration"
	for index in cues:
		if index < 0 or index >= milliseconds.size():
			return "cue outside the motion"
	return ""


# The world and album share this single resolved sequence.
func entry(owner: String, cooldown: float) -> Dictionary:
	var sheet := source.begins_with("res://")
	var result := {"resident_id": owner, "key": key, "title": title, "scene": scene, "note": note,
		"actions": actions, "cooldown": cooldown, "nearby_observer": kind == Kind.SOCIAL}
	if sheet:
		result.sheet = source
		result.preferred_actions = preferred_actions if not preferred_actions.is_empty() else [actions.front()]
	var beats: Array[Array] = []
	for step in milliseconds.size() * cycles:
		var frame := step % milliseconds.size()
		var beat := [key if sheet else source, frame, float(milliseconds[frame]) / 1000.0]
		if cues.has(frame):
			beat.append(cues[frame])
		beats.append(beat)
	result.beats = beats
	return result
