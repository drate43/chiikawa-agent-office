extends RefCounted

const OUTDOOR_TRAVEL := [
	"rest", "explore_walk", "east_walk", "event_walk", "river_lookout", "southeast_rest", "meadow_rest",
]
const OUTDOOR_VISITS := ["forest_observe", "bookshop_visit", "exam_study"]
const INDOOR_VISITS := ["eat", "pochette_visit", "ramen_help"]


static func capture(action: String, phase: String) -> String:
	if phase in ["travel", "act"] and (action in OUTDOOR_VISITS or action in INDOOR_VISITS):
		return action
	# After arrival, other outdoor activities can finish their own rewards.
	if phase == "travel" and (action == "home" or action in OUTDOOR_TRAVEL):
		return action
	return ""


static func may_resume(action: String, period: String, raining: bool) -> bool:
	if action == "home":
		return true
	if period == "night":
		return false
	if action in INDOOR_VISITS:
		return true
	return not raining and (action in OUTDOOR_VISITS or action in OUTDOOR_TRAVEL)
