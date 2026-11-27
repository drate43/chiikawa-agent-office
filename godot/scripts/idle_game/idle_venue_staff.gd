extends RefCounted

# Candidate art only. The caller places and draws these game-world figures.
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


# The labor clerk gestures during the handoff at their counter.
static func states(visits: Dictionary, manager_intake: bool) -> Dictionary:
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
	var result := {}
	for staff in poses:
		result[staff] = {"pose": poses[staff], "asset": ASSETS[staff][poses[staff]]}
	return result
