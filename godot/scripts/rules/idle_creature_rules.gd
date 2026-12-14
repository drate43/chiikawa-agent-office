extends RefCounted

# The sheet identifies the actor. Other events use the same "creature" slot for
# inanimate props (e.g. food, request notices and a movie screen).
const PROFILES := {
	"wild_beast": ["Watchful and easily startled.", "watch", "dash", "check"],
	"moss_pebble": ["A stone that moves in short, uneven steps.", "check", "watch"],
	"anoko": ["Curious at first, wary of getting too close.", "watch", "check", "stalk"],
	"bug": ["Tiny and quick to take cover.", "dash", "check", "watch"],
	"dekatsuyo": ["Heavy-footed but responsive when imitated.", "stalk", "watch", "amble"],
	"mask": ["Moves quietly, then withdraws abruptly.", "stalk", "watch"],
	"ode": ["Calm, patient and friendly around a snack.", "amble", "watch"],
	"goblin": ["Four companions move together, pausing to confer over a mushroom.", "check", "watch"],
	"star_trio": ["Three lights that drift together.", "glide", "amble"],
	"kabuto": ["A beetle exploring the grass.", "check", "amble", "dash"],
	"yamanba": ["Pauses as someone tries to greet her.", "watch", "check"],
	"kendama": ["Keeps a lively rhythm with nearby jumps.", "check", "dash"],
	"elephant": ["A dream visitor that holds eye contact.", "watch", "stalk", "glide"],
}
# Distinguish encounters that share art but have different story beats.
const SCENE_CONTEXT := {
	"X18": "You see a passerby on the morning forest path and confer before leaving.",
	"W11": "Briefly block the riverside path together and make room for the visitors.",
	"W17": "Four of you gather at a prized mushroom while two visitors quietly back away.",
	"X14": "Two friends are keeping their distance and one is protecting the other.",
	"X22": "Someone has just noticed you by their feet.",
	"X25": "Spotted during a practice encounter, you reveal that you can move.",
	"X26": "You have been detected by sound and are escaping across open ground.",
	"X27": "Hold the visitor in sight just before they are recalled.",
	"X28": "The observer still thinks you are an ordinary stone.",
	"X29": "Rustling grass has given away your hiding spot.",
	"X30": "Already heading into the distance, keep going while the visitor turns home.",
	"W01": "Approach the two friends cautiously, then retreat as they reassure each other.",
	"W02": "The group stops to let you cross. Get clear of the path.",
	"W04": "The observer is quietly watching your path and has time to follow you.",
	"W05": "A visitor calls for your attention, but you pass by without engaging.",
	"W16": "You must leave the meadow before a visitor can enjoy a snack.",
}
const REACTIONS := {
	"watch": "Stop to watch before moving off.",
	"check": "Move a little, pause to listen, then continue.",
	"dash": "Scurry past and hurry away.",
	"withdraw": "Keep moving steadily away without stopping.",
	"stalk": "Creep forward cautiously and retreat quickly.",
	"amble": "Take an unhurried stroll past the onlookers.",
	"glide": "Start gently, drift across, then slow down.",
}


static func species(definition: Dictionary) -> String:
	var sheet: Dictionary = definition.get("creature", {}).get("sheet", {})
	var key := String(sheet.get("path", "")).get_file().get_basename()
	if key == "goblin_group":
		return "goblin"
	return key if PROFILES.has(key) else ""


static func choices(kind: String, scene: String, previous := "") -> Array[String]:
	var result: Array[String] = []
	if not PROFILES.has(kind):
		return result
	result.assign(PROFILES[kind].slice(1))
	match scene:
		"W04":
			result.erase("dash")
		"X27":
			result.erase("stalk")
		"X30":
			result.assign(["withdraw", "amble"])
		"X26", "X29", "W02", "W16":
			result.erase("watch")
	if result.size() > 2:
		result.erase(previous)
	return result


static func prompt(kind: String, event: Dictionary, sky: Dictionary, near: bool,
		previous: String, options: Array[String]) -> String:
	# Authored event titles and in-game observations only. Never send bindings,
	# user text, ticket identifiers, bridge state or the underlying save.
	var lines := PackedStringArray([
		"You are the visiting creature. " + String(PROFILES[kind][0]),
		"Scene: %s. %s, %s." % [event.definition.title, sky.period, "rain" if sky.raining else "clear"],
		"%d onlookers, %s." % [event.resident_ids.size(), "close by" if near else "at a distance"],
	])
	if SCENE_CONTEXT.has(event.id):
		lines.append(SCENE_CONTEXT[event.id])
	if REACTIONS.has(previous):
		lines.append("Last encounter: " + String(REACTIONS[previous]))
	for i in options.size():
		lines.append("%s. %s" % ["ABCDE"[i], REACTIONS[options[i]]])
	return "\n".join(lines)


# Only the timing of an already approved path changes. Preserve the route, the
# destination, the command's original timeout and the adapter's speed ceiling.
static func motion(action: String, departing: bool, distance: float, speed: float, timeout: float) -> Dictionary:
	if action not in REACTIONS or distance <= 0.0 or speed <= 0.0:
		return {}
	var factor := 1.0
	var hold := 0.0
	var fraction := 0.0
	match action:
		"watch":
			if departing:
				factor = 1.15
			else:
				hold = 0.45
		"check":
			fraction = 0.4 if not departing else 0.65
			hold = 0.36 if not departing else 0.22
		"dash":
			factor = 1.2 if not departing else 1.45
		"withdraw":
			factor = 1.12
		"stalk":
			factor = 1.36 if departing else 0.73
		"amble":
			factor = 0.78 if departing else 0.7
		"glide":
			factor = 0.84
	var slack := maxf(0.0, timeout - distance / speed - 0.35)
	var duration := minf(distance / (speed * factor), distance / speed + slack)
	if hold > slack:
		# Short practice beats have little spare time. Spend part of the
		# original travel interval watching, never extend the command.
		var extra := minf(hold - slack, minf(duration * 0.28, maxf(0.0, duration - distance / 240.0)))
		duration -= extra
		hold = slack + extra
	var glide := action == "glide"
	# Smoothstep peaks at 1.5 times the average speed.
	duration = maxf(duration, distance * (1.5 if glide else 1.0) / 240.0)
	if duration + hold > timeout or (hold == 0.0 and not glide and is_equal_approx(duration, distance / speed)):
		return {}
	return {"duration": duration, "hold": hold, "at": duration * fraction,
		"speed": distance / duration, "glide": glide}


static func _travel_time(motion: Dictionary, t: float) -> float:
	t -= clampf(t - float(motion.at), 0.0, float(motion.hold))
	if not motion.glide or t >= float(motion.duration):
		return t
	var p := t / float(motion.duration)
	return t * p * (3.0 - 2.0 * p)


static func travel_budget(motion: Dictionary, elapsed: float, delta: float) -> float:
	# Integrate across pause boundaries even when a frame spans both sides.
	return float(motion.speed) * maxf(0.0, _travel_time(motion, elapsed) - _travel_time(motion, maxf(0, elapsed - delta)))
