extends RefCounted

const Profile := preload("res://scripts/idle_game/resident_habits/profile.gd")
const RESIDENTS := [
	preload("res://scripts/idle_game/resident_habits/kurimanju.gd"),
	preload("res://scripts/idle_game/resident_habits/chiikawa.gd"),
	preload("res://scripts/idle_game/resident_habits/hachiware.gd"),
	preload("res://scripts/idle_game/resident_habits/usagi.gd"),
	preload("res://scripts/idle_game/resident_habits/shisa.gd"),
	preload("res://scripts/idle_game/resident_habits/kani.gd"),
	preload("res://scripts/idle_game/resident_habits/rakko.gd"),
	preload("res://scripts/idle_game/resident_habits/momonga.gd"),
]

static var profiles: Dictionary[String, Profile] = {}
# Existing world, album and pose-preview APIs are derived from the same resources.
static var by_resident := {}
static var HABITS := {}


static func _static_init() -> void:
	var owners := {}
	for script in RESIDENTS:
		var profile: Profile = script.new()
		var issue := profile.validation_error()
		if profiles.has(profile.id) or profile.id != script.resource_path.get_file().get_basename():
			issue = "profile ID is duplicated or inconsistent with its file"
		for motion in profile.motions:
			if owners.has(motion.key):
				issue = "%s is already assigned to %s" % [motion.key, owners[motion.key]]
		if not issue.is_empty():
			push_error("Resident habits %s: %s" % [profile.id, issue])
			continue
		profiles[profile.id] = profile
		var entries: Array[Dictionary] = []
		for motion in profile.motions:
			owners[motion.key] = profile.id
			entries.append(motion.entry(profile.id, profile.cooldown))
		by_resident[profile.id] = entries
		HABITS[profile.id] = entries.front()
