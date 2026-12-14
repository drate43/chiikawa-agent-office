extends Resource

const Motion := preload("res://scripts/idle_game/resident_habits/motion.gd")

var id: String
var personality: String
var outing_style: String
var traffic_style: String
var cooldown: float
var motions: Array[Motion]


func validation_error() -> String:
	if id.is_empty() or personality.is_empty() or outing_style.is_empty() or traffic_style.is_empty() or cooldown <= 0.0 or motions.is_empty():
		return "missing resident, personality, outing style, traffic style, cooldown or motions"
	var seen := {}
	for motion in motions:
		if seen.has(motion.key):
			return "duplicate motion " + motion.key
		seen[motion.key] = true
		var issue := motion.validation_error(id)
		if not issue.is_empty():
			return motion.key + ": " + issue
	return ""
