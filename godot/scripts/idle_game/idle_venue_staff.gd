extends RefCounted

# Candidate art only. The caller places and draws these game-world figures.
const REPORT_INSPECTION_REMAINING := 0.95

const SEATED := {
	"idle": "res://assets/candidates/v2_labor_desk/seated/idle.png",
	"welcome": "res://assets/candidates/v2_labor_desk/seated/welcome.png",
	"work": "res://assets/candidates/v2_labor_desk/seated/work.png",
}

const ASSETS := {
	"ramen": {"idle": "res://assets/candidates/v2_labor_desk/ramen/idle.png",
		"welcome": "res://assets/candidates/v2_labor_desk/ramen/welcome.png",
		"work": "res://assets/candidates/v2_labor_desk/ramen/work.png"},
	"pochette": {"idle": "res://assets/candidates/v2_labor_desk/pochette/idle.png",
		"welcome": "res://assets/candidates/v2_labor_desk/pochette/welcome.png",
		"work": "res://assets/candidates/v2_labor_desk/pochette/work.png"},
	"labor": {"idle": "res://assets/candidates/v2_labor_desk/idle.png",
		"work": "res://assets/candidates/v2_labor_desk/paper.png",
		"point": "res://assets/candidates/v2_labor_desk/point.png",
		"ticket": "res://assets/candidates/v2_labor_desk/ticket.png",
		"reward": "res://assets/candidates/v2_labor_desk/reward.png"}}


static func seated_texture(pose: String) -> Texture2D:
	return pose_texture(SEATED.get(pose, SEATED.idle))


static func pose_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null and not image.is_empty():
			return ImageTexture.create_from_image(image)
	return null


# Physical counter stages are driven by the resident's action, not by accepting a queued request.
static func states(visits: Dictionary, manager_intake: bool, residents: Array = [],
		reactions: Dictionary = {}, now: float = 0.0, welcome_until: Dictionary = {}) -> Dictionary:
	var poses := {"ramen": "idle", "pochette": "idle", "labor": "point" if manager_intake else "idle"}
	for visit in visits.values():
		if not visit is Dictionary:
			continue
		var venue := String(visit.get("venue_id", ""))
		if venue not in ["ramen", "pochette"] or visit.get("place_id") == "ramen_helper":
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
	if not manager_intake and poses.labor == "point":
		result.labor.asset = ASSETS.labor.ticket
	return result


static func _labor_pose(residents: Array, reaction: Dictionary) -> String:
	for resident: Dictionary in residents:
		if resident.get("phase") == "labor_handoff":
			return "work" if float(resident.get("remaining", 0.0)) > REPORT_INSPECTION_REMAINING else "reward"
	for resident: Dictionary in residents:
		if resident.get("phase") == "labor_receipt":
			return "point"
	return "reward" if reaction.get("status") == "completed" else "idle"
