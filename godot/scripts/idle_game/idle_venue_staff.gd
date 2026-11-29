extends RefCounted

# Candidate art only. The caller places and draws these game-world figures.
const REPORT_INSPECTION_REMAINING := 0.95

const ASSETS := {
	"ramen": {"idle": "res://assets/candidates/ramen_armor_gemini_web_20261127/idle.png",
		"welcome": "res://assets/candidates/ramen_armor_gemini_web_20261127/welcome.png",
		"work": "res://assets/candidates/ramen_armor_gemini_web_20261127/work.png"},
	"pochette": {"idle": "res://assets/candidates/pochette_armor_poses_20261103/idle.png",
		"welcome": "res://assets/candidates/pochette_armor_poses_20261103/welcome.png",
		"work": "res://assets/candidates/pochette_armor_poses_20261103/work.png"},
	"labor": {"idle": "res://assets/candidates/labor_armor_actions_gpt_v1/idle.png",
		"work": "res://assets/candidates/labor_armor_actions_gpt_v1/paper.png",
		"point": "res://assets/candidates/labor_armor_actions_gpt_v1/point.png",
		"reward": "res://assets/candidates/labor_armor_actions_gpt_v1/reward.png"}}


# Physical counter stages are driven by the resident's action, not by accepting a queued request.
static func states(visits: Dictionary, manager_intake: bool, residents: Array = [],
		reactions: Dictionary = {}, now: float = 0.0, welcome_until: Dictionary = {}) -> Dictionary:
	var poses := {"ramen": "idle", "pochette": "idle", "labor": "point" if manager_intake else "idle"}
	for visit in visits.values():
		if not visit is Dictionary:
			continue
		var venue := String(visit.get("venue_id", ""))
		if venue not in ["ramen", "pochette"]:
			continue
		var phase := String(visit.get("phase", ""))
		if phase == "approaching":
			poses[venue] = "welcome"
		elif phase == "staying" and poses[venue] != "welcome":
			poses[venue] = "work"
	if not manager_intake:
		poses.labor = _labor_pose(residents, reactions.get("labor", {}))
	for venue in ["ramen", "pochette"]:
		if poses[venue] == "work" and now < float(welcome_until.get(venue, -INF)):
			poses[venue] = "welcome"
		if poses[venue] == "idle" and reactions.get(venue, {}).get("status") == "accepted":
			poses[venue] = "welcome"
	var result := {}
	for staff in poses:
		result[staff] = {"pose": poses[staff], "asset": ASSETS[staff][poses[staff]]}
	return result


static func _labor_pose(residents: Array, reaction: Dictionary) -> String:
	for resident: Dictionary in residents:
		if resident.get("phase") == "labor_handoff":
			return "work" if float(resident.get("remaining", 0.0)) > REPORT_INSPECTION_REMAINING else "reward"
	for resident: Dictionary in residents:
		if resident.get("phase") == "labor_receipt":
			return "point"
	return "reward" if reaction.get("status") == "completed" else "idle"
