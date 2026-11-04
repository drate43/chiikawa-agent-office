extends RefCounted

# Plays an event's optional performance.steps (docs/EVENT_PERFORMANCE_PLAN_2026-11-01.md) with state-neutral
# means only: idle routes, the event overlay, Tweens on sprite offsets and cue labels, and its own creature prop. The real-state guard in
# village_world_events.gd stays as strict as before; this file never touches the fields that guard reads.

const Rules := preload("res://scripts/rules/world_event_rules.gd")
const WHO := ["lead", "witness", "mob", "mob2", "both", "creature", "staff"] # mob2: the second resident of a mob pair (V17)
# staff: the event's staff_anchor figure (staff_npcs.gd). It never moves: it only speaks, with its welcome gesture (V33).
const STAFF_DO := ["say"]
const DO := ["walk_to", "clip", "hop", "shake", "face", "say", "wait", "appear", "vanish"]
const TARGETS := ["lead", "witness", "mob", "staff", "worker", "away", "stage", "creature"] # stage: event.stage_point (village_world_events._stage_points)
const MOB_DO := ["face", "say"]
# creature: a scene-owned prop (event.creature.sheet, V30) inside the zone stage's bounds, or the event zones' bounds when
# the event has no stage (V31 falling konjac, V32 ice, V34 screen). It only fades in, slides by Tween (a fall, a drift
# on water or a fixed screen is a walk_to offset), shakes and fades out: no navigation, reservation or real state;
# stop() frees it. Others may only face it. It never stands near the request board or reward counter.
const CREATURE_DO := ["appear", "walk_to", "shake", "vanish"]
const CREATURE_TARGETS := ["stage", "lead", "witness"]
const HOP_SECONDS := 0.45
const HOP_HEIGHT := 12.0
const SPOT_TOLERANCE := 8.0
const SPOT_CLEARANCE := 68.0 # cast_director _roam_clearing_available entry/interaction gap

var events # village_world_events.gd
var world
var active: Dictionary
var groups: Array = [] # each: steps starting together (a step plus the following with_previous ones)
var group := 0
var group_elapsed := 0.0
var tweens: Array = []
var bodies: Array = [] # nodes whose offset a Tween moved
var speeds := {} # actor -> original move_speed
var labels: Array = [] # [label, text] this performance wrote
var mob_labels: Array = []
var walking := {} # actor -> step
var creature: Node2D # the event creature while it exists (foot point; its sprite is the only child)


func _init(p_events) -> void:
	events = p_events
	world = p_events.world


# "" when the steps are usable, else why not (the event then keeps its legacy glance).
static func invalid(event: Dictionary) -> String:
	var steps = event.get("performance", {}).get("steps") if event.get("performance") is Dictionary else null
	if not steps is Array or steps.is_empty():
		return "performance.steps must be a non-empty array"
	var has_witness: bool = not event.get("witnesses", []).is_empty() or event.get("witness_any", false)
	if event.has("stage") and not Rules.stage_invalid(event.stage).is_empty():
		return Rules.stage_invalid(event.stage)
	var appeared := false
	for step in steps:
		if not step is Dictionary or not WHO.has(step.get("who")) or not DO.has(step.get("do")):
			return "unknown who/do: %s" % [step]
		if step.who in ["mob", "mob2"] and not MOB_DO.has(step.do):
			return "mob only faces or speaks: %s" % [step]
		if step.who == "staff" and not STAFF_DO.has(step.do):
			return "staff only speaks: %s" % [step]
		if step.who == "creature":
			var sheet = event.get("creature", {}).get("sheet") if event.get("creature") is Dictionary else null
			if not sheet is Dictionary or not ["path", "columns", "cell_size", "fps", "foot_pivot"].all(func(key): return sheet.has(key)):
				return "creature steps need event.creature.sheet: %s" % [step]
			if event.has("stage") and not event.stage.has("zone"):
				return "creature steps need a zone stage or none: %s" % [step]
			if not CREATURE_DO.has(step.do) or (step.do == "walk_to" or step.do == "appear") and not CREATURE_TARGETS.has(step.get("target")):
				return "creature only appears/walks to stage, lead or witness, shakes or vanishes: %s" % [step]
			if step.do != "appear" and not appeared:
				return "creature step before it appears: %s" % [step]
			appeared = step.do != "vanish" and (appeared or step.do == "appear")
		elif step.do in ["appear", "vanish"] or (step.get("target") == "creature" and step.do != "face"):
			return "only the creature appears or vanishes; others only face it: %s" % [step]
		if step.get("target") == "creature" and not event.has("creature"):
			return "creature target without an event creature: %s" % [step]
		if step.who in ["witness", "both"] and not has_witness:
			return "witness step without a witness: %s" % [step]
		if step.do in ["walk_to", "face"] and not TARGETS.has(step.get("target")):
			return "unknown target: %s" % [step]
		if step.get("target") == "stage" and not event.has("stage"):
			return "stage target without an event stage: %s" % [step]
		if step.do == "face" and step.target == "away":
			return "face cannot target away"
		if step.do == "walk_to" and (not float(step.get("timeout", 0.0)) > 0.0 or (step.target == "away" and not float(step.get("distance", 0.0)) > 0.0)):
			return "walk_to needs a timeout (and away a distance): %s" % [step]
		if step.has("aside") and not (step.do == "walk_to" and step.target == "away" and TARGETS.has(step.aside)):
			return "aside is an away walk's sideways reference target: %s" % [step]
		if step.has("offset") and not (step.offset is Array and step.offset.size() == 2):
			return "offset is [x, y]: %s" % [step]
		if step.do == "clip" and not (step.get("visual") is Dictionary and (step.visual.has("sheet") or step.visual.has("variant"))):
			return "clip needs a sheet or variant visual: %s" % [step]
		if step.do == "say" and not _has_say_text(step):
			return "say needs text: %s" % [step]
		if step.do in ["clip", "say", "wait", "shake", "appear", "vanish"] and not float(step.get("seconds", 0.0)) > 0.0:
			return "%s needs seconds: %s" % [step.do, step]
	return ""


static func _has_say_text(step: Dictionary) -> bool:
	if not String(step.get("text", "")).is_empty():
		return true
	var by_actor = step.get("text_by_actor")
	if not by_actor is Dictionary or by_actor.is_empty():
		return false
	for value in by_actor.values():
		if not value is String or String(value).is_empty():
			return false
	return true


# Participant slots a step addresses (0 lead, 1 witness).
static func slots(who: String) -> Array:
	return {"lead": [0], "witness": [1], "both": [0, 1]}.get(who, [])


static func step_seconds(step: Dictionary) -> float:
	match String(step.do):
		"walk_to":
			return float(step.timeout)
		"hop":
			return HOP_SECONDS * int(step.get("count", 1))
		"face":
			return 0.0
	return float(step.seconds)


# Worst case length: groups run one after another, a group lasts as long as its longest step.
static func planned_seconds(event: Dictionary) -> float:
	var total := 0.0
	var longest := 0.0
	for step in event.performance.steps:
		if not step.get("with_previous", false):
			total += longest
			longest = 0.0
		longest = maxf(longest, step_seconds(step))
	return total + longest


# Resolves every walk_to spot from the start positions. false (the event does not start) when a spot is
# off the navigation mesh or on an entry/work slot.
func prepare(event: Dictionary, actors: Array, observers: Array, subject: Node2D) -> bool:
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_iteration_id(map) == 0:
		return false
	var mob: Node2D = observers[0] if not observers.is_empty() else subject if subject != null and not world.agents.has(subject) else null
	var places := {}
	for actor in actors:
		places[actor] = actor.global_position
	var flips := {}
	var creature_at := Vector2.INF # the creature's planned foot point so far
	var bounds := Rect2()
	if event.get("stage", {}).has("zone"):
		bounds = world.ZONE_INFO[event.stage.zone].bounds if world.ZONE_INFO.has(event.stage.zone) else Rect2()
	else: # no stage: the prop stays on the event's own zones
		for zone in event.get("zones", []):
			if world.ZONE_INFO.has(zone):
				bounds = world.ZONE_INFO[zone].bounds if not bounds.has_area() else bounds.merge(world.ZONE_INFO[zone].bounds)
	groups.clear()
	for source in event.performance.steps:
		var step: Dictionary = source.duplicate(true)
		step.subject = creature_at if step.get("target") == "creature" else _target(String(step.get("target", "")), event, actors, mob, subject)
		if step.who == "creature":
			step.actors = [] # driven by _creature_step, never by the walking/route code below
			step.sheet = event.creature.sheet
			if step.do in ["appear", "walk_to"]:
				# A fixed offset (no side flip) inside the stage zone: a prop on the zone's own ground, no mesh needed.
				var base := _position(step.subject, places)
				var offset := Vector2(float(step.get("offset", [0, 0])[0]), float(step.get("offset", [0, 0])[1]))
				creature_at = base + offset if base != Vector2.INF else Vector2.INF
				if creature_at == Vector2.INF or not bounds.has_point(creature_at) or _near_desk(creature_at):
					return false
				step.spot = creature_at
		# A missing optional resident (V03) simply skips its steps.
		elif step.who == "mob":
			step.actors = [mob] if mob != null else []
		elif step.who == "mob2":
			step.actors = [observers[1]] if observers.size() > 1 else []
		elif step.who == "staff": # a map without that staff figure skips its lines
			var figure = world.staff_npcs.figures.get(String(event.get("staff_anchor", "")), {}).get("node") if world.get("staff_npcs") != null else null
			step.actors = [figure] if figure != null else []
		else:
			step.actors = slots(step.who).filter(func(slot): return slot < actors.size()).map(func(slot): return actors[slot])
		if step.has("aside"):
			step.aside_point = _position(_target(String(step.aside), event, actors, mob, subject), places)
		if step.do == "walk_to":
			step.spots = {}
			for actor in step.actors:
				var from: Vector2 = places[actor]
				var spot := _spot(step, actor, from, places, actors, mob, flips)
				if spot == Vector2.INF:
					return false
				step.spots[actor] = spot
				places[actor] = spot
		if step.get("with_previous", false) and not groups.is_empty():
			groups[-1].append(step)
		else:
			groups.append([step])
	return true


func _target(name: String, event: Dictionary, actors: Array, mob: Node2D, subject: Node2D):
	match name:
		"lead":
			return actors[0] if not actors.is_empty() else null
		"witness":
			return actors[1] if actors.size() > 1 else null
		"mob":
			return mob
		"worker":
			return subject
		"staff":
			return events._staff_position(String(event.get("staff_anchor", "")))
		"stage":
			return event.get("stage_point", Vector2.INF)
	return null


func _position(subject, places: Dictionary) -> Vector2:
	if subject is Vector2:
		return subject
	if subject is Node2D:
		return places.get(subject, subject.global_position)
	return Vector2.INF


func _spot(step: Dictionary, actor: Node2D, from: Vector2, places: Dictionary, actors: Array, mob: Node2D, flips: Dictionary) -> Vector2:
	if step.target == "away":
		var others: Array = actors.filter(func(other): return other != actor).map(func(other): return places[other])
		if mob != null:
			others.append(mob.global_position)
		var away := Vector2.RIGHT
		for other in others:
			if other.distance_to(from) > 1.0:
				away = other.direction_to(from)
				break
		var aside: bool = step.get("aside_point", Vector2.INF) != Vector2.INF
		if aside: # sideways to the reference (V20 leaves the shop front without walking back)
			away = step.aside_point.direction_to(from).rotated(PI / 2.0)
		# Away first; turn aside when that side is off the mesh.
		for direction in [away, away.rotated(PI / 2.0), away.rotated(-PI / 2.0), -away] if not aside else [away, -away]:
			var spot: Vector2 = from + direction * float(step.distance)
			if _spot_free(spot, false):
				return spot
		return Vector2.INF
	var target := _position(step.subject, places)
	if target == Vector2.INF:
		return Vector2.INF
	var spot: Vector2
	if step.has("fraction"):
		var fraction := float(step.fraction)
		spot = from.lerp(target, fraction)
		# Shop booth art covers its rect (staff stand inside it): stop at its front, not under the art.
		while fraction > 0.0 and world.ambient_villagers != null and world.ambient_villagers.in_booth(spot, 20.0):
			fraction = maxf(0.0, fraction - 0.05)
			spot = from.lerp(target, fraction)
	else:
		# One side per walker: the side nearer its start, kept for its later steps (a circle around stays a circle).
		if not flips.has(actor):
			flips[actor] = 1.0 if from.x >= target.x else -1.0
		var offset := Vector2(float(step.get("offset", [0, 0])[0]) * flips[actor], float(step.get("offset", [0, 0])[1]))
		spot = target + offset
		# V19's staff+(0,-100) was 56 px inside the pochette booth art: keep going the same way past its wall.
		while offset != Vector2.ZERO and offset.length() < 400.0 and world.ambient_villagers != null and world.ambient_villagers.in_booth(spot, 20.0):
			offset += offset.normalized() * 8.0
			spot = target + offset
	return spot if _spot_free(spot, step.target != "staff") else Vector2.INF


# The request board and reward counter belong to real work's request -> reward loop; props keep the actors' 96 px gap.
func _near_desk(spot: Vector2) -> bool:
	for info in world.ZONE_INFO.values():
		for name in ["requestBoard", "rewardCounter"]:
			if info.has(name) and info[name].position.distance_to(spot) < 96.0:
				return true
	return false


func _spot_free(spot: Vector2, avoid_staff: bool) -> bool:
	var map: RID = world.navigation_region.get_navigation_map()
	if NavigationServer2D.map_get_closest_point(map, spot).distance_to(spot) > SPOT_TOLERANCE:
		return false
	# Offset/away spots near a booth landed under its art (pochette front, 2026-11-02 3차 수정).
	if world.ambient_villagers != null and world.ambient_villagers.in_booth(spot, 20.0):
		return false
	for info in world.ZONE_INFO.values():
		for point: Vector2 in info.get("interactionPositions", []) + info.get("entryPoints", []):
			if point.distance_to(spot) < SPOT_CLEARANCE:
				return false
	if avoid_staff:
		for staff in world.LAYOUT.staff:
			if staff.position.distance_to(spot) < 96.0:
				return false
	return true


func begin(p_active: Dictionary) -> void:
	active = p_active
	active.phase = "performance"
	group = 0
	group_elapsed = 0.0
	_start_group()


func is_walking(actor: Node2D) -> bool:
	return walking.has(actor)


# "running", "done" or "timeout" (a walk that never arrived).
func tick(delta: float) -> String:
	while group < groups.size():
		group_elapsed += delta
		delta = 0.0
		var finished := true
		for step in groups[group]:
			if step.do == "walk_to" and step.who != "creature": # the creature's slide is timed like a clip
				for actor in step.actors:
					if is_same(walking.get(actor), step) and actor.route.is_empty():
						_arrived(actor, step)
				if step.actors.any(func(actor): return is_same(walking.get(actor), step)):
					if group_elapsed >= float(step.timeout):
						return "timeout"
					finished = false
			elif group_elapsed < step_seconds(step):
				finished = false
			elif step.do in ["clip", "say"] and not step.get("ended", false):
				step.ended = true
				_end(step)
		if not finished:
			return "running"
		group += 1
		group_elapsed = 0.0
		_start_group()
	return "done"


func _participant(actor: Node2D) -> Dictionary:
	for participant in active.participants:
		if participant.actor == actor:
			return participant
	return {}


func _start_group() -> void:
	if group >= groups.size():
		return
	for step in groups[group]:
		if step.who == "creature":
			_creature_step(step)
		for actor in step.actors:
			if not is_instance_valid(actor):
				continue
			match String(step.do):
				"walk_to":
					# The overlay hides the walking sprite, so a front clip would slide along; drop it first.
					events._hide_visual(_participant(actor))
					if not speeds.has(actor):
						speeds[actor] = actor.move_speed
					actor.move_speed = float(speeds[actor]) * float(step.get("speed_scale", 1.0))
					actor.face_toward(step.spots[actor])
					actor.assign_task("idle", PackedVector2Array([step.spots[actor]]))
					walking[actor] = step
				"clip":
					var participant := _participant(actor)
					events._hide_visual(participant)
					events._show_visual(participant, step.visual)
				"face":
					var point := _position(step.subject, {})
					if point != Vector2.INF:
						if world.agents.has(actor):
							actor.face_toward(point)
						else:
							actor.observer_origin = point # observing residents turn to this every tick
				"say":
					_say(actor, _say_text(actor, step))
					if step.who == "staff":
						world.staff_npcs.gesture(String(actor.name), "point") # its welcome pose, back to idle by itself
				"hop":
					var body := _body(actor)
					var tween: Tween = world.create_tween()
					for _hop in range(int(step.get("count", 1))):
						tween.tween_property(body, "offset:y", -HOP_HEIGHT / body.scale.y, HOP_SECONDS * 0.45)
						tween.tween_property(body, "offset:y", 0.0, HOP_SECONDS * 0.55)
					_keep(tween, body)
				"shake":
					var body := _body(actor)
					var tween: Tween = world.create_tween()
					for _turn in range(maxi(1, int(float(step.seconds) / 0.1))):
						tween.tween_property(body, "offset:x", (4.0 if _turn % 2 == 0 else -4.0) / body.scale.x, 0.05)
						tween.tween_property(body, "offset:x", 0.0, 0.05)
					_keep(tween, body)


func _creature_step(step: Dictionary) -> void:
	if step.do == "appear":
		if not is_instance_valid(creature):
			creature = Node2D.new()
			creature.name = "EventCreature"
			creature.add_child(events.sheet_sprite(step.sheet, true))
			world.agents[0].get_parent().add_child(creature) # the cast's layer, so it sorts with them
		creature.position = step.spot
		creature.modulate.a = 0.0
		creature.show()
	if not is_instance_valid(creature):
		return
	var sprite: AnimatedSprite2D = creature.get_child(0)
	var tween: Tween = world.create_tween()
	match String(step.do):
		"appear", "walk_to":
			# The stand-in sheet walks west; flip it to face where it goes (appear: toward the lead's planned spot).
			var toward: Vector2 = step.spot if step.do == "walk_to" else _position(step.subject, {})
			if toward != Vector2.INF and absf(toward.x - creature.position.x) > 1.0:
				sprite.flip_h = toward.x > creature.position.x
			if step.do == "appear":
				tween.tween_property(creature, "modulate:a", 1.0, float(step.seconds))
			else:
				tween.tween_property(creature, "position", step.spot, float(step.timeout))
		"shake":
			for turn in range(maxi(1, int(float(step.seconds) / 0.1))):
				tween.tween_property(sprite, "offset:x", (4.0 if turn % 2 == 0 else -4.0) / sprite.scale.x, 0.05)
				tween.tween_property(sprite, "offset:x", 0.0, 0.05)
		"vanish":
			tween.tween_property(creature, "modulate:a", 0.0, float(step.seconds))
			tween.tween_callback(creature.hide)
	_keep(tween, sprite)


func _arrived(actor: Node2D, step: Dictionary) -> void:
	walking.erase(actor)
	if speeds.has(actor):
		actor.move_speed = speeds[actor]
	var point := _position(step.subject, {})
	if step.target != "away" and point != Vector2.INF:
		actor.face_toward(point)


func _end(step: Dictionary) -> void:
	for actor in step.actors:
		if not is_instance_valid(actor):
			continue
		if step.do == "clip":
			events._hide_visual(_participant(actor))
		else:
			_unsay(actor, _say_text(actor, step))


func _say_text(actor: Node2D, step: Dictionary) -> String:
	var by_actor = step.get("text_by_actor")
	if by_actor is Dictionary and world.agents.has(actor):
		var character_id := String(actor.behavior_profile.character_id)
		if by_actor.has(character_id):
			return String(by_actor[character_id])
	return String(step.get("text", ""))


func _body(actor: Node2D) -> Node2D:
	var overlay = _participant(actor).get("overlay")
	return overlay if is_instance_valid(overlay) else actor.sprite


func _keep(tween: Tween, body: Node2D) -> void:
	tweens.append(tween)
	if not bodies.has(body):
		bodies.append(body)


func _say(actor: Node2D, text: String) -> void:
	var index: int = world.agents.find(actor) if actor is CharacterBody2D else -1 # a staff figure is a plain Node2D (typed-array find errors)
	if index >= 0:
		world.social_effects[index].text = text
		world.social_effects[index].set_meta("event_cue", text)
		labels.append([world.social_effects[index], text])
		return
	# Residents have no cue label; a temporary one in the same style.
	var label := Label.new()
	label.text = text
	label.position = Vector2(-78, -160.0 if "display_size" in actor else -118.0) # over a staff figure's 130 px art
	label.size.x = 156.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("#714d83"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actor.add_child(label)
	mob_labels.append(label)


func _unsay(actor: Node2D, text: String) -> void:
	var index: int = world.agents.find(actor) if actor is CharacterBody2D else -1 # a staff figure is a plain Node2D (typed-array find errors)
	if index >= 0:
		if world.social_effects[index].text == text:
			world.social_effects[index].text = ""
			world.social_effects[index].set_meta("event_cue", false)
		return
	for label in mob_labels:
		if is_instance_valid(label) and label.get_parent() == actor and label.text == text:
			label.queue_free()


# Ends or cancels: every route, speed, offset, Tween and label this performance set goes back. Overlays are
# the participants' and _finish drops them.
func stop() -> void:
	for tween in tweens:
		if tween.is_valid():
			tween.kill()
	tweens.clear()
	for body in bodies:
		if is_instance_valid(body):
			body.offset = Vector2.ZERO
	bodies.clear()
	for actor in walking:
		if is_instance_valid(actor):
			actor.route.clear()
			actor.route_index = 0
			actor.velocity = Vector2.ZERO
	walking.clear()
	for actor in speeds:
		if is_instance_valid(actor):
			actor.move_speed = speeds[actor]
	speeds.clear()
	for entry in labels:
		if is_instance_valid(entry[0]) and entry[0].text == entry[1]:
			entry[0].text = ""
			entry[0].set_meta("event_cue", false)
	labels.clear()
	for label in mob_labels:
		if is_instance_valid(label):
			label.queue_free()
	mob_labels.clear()
	if is_instance_valid(creature):
		if creature.get_parent() != null:
			creature.get_parent().remove_child(creature) # gone from the tree now, freed at frame end
		creature.queue_free()
	creature = null
	group = groups.size()
