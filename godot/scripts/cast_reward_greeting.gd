extends Node

# Proposal 4 (docs/IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md): a strolling or napping companion welcomes the
# reward carrier. The carrier leaves the counter at once, so they meet at its home spot (meet_at). The
# greeter waves with the social greet marker and goes back to roaming or its nap. Game-only staging.
# Decisions: rules/reward_greeting_rules.gd. Runs inside cast_director._process (set_process(false) here),
# and cast_director keeps the old names (reward_greeting, try_reward_greeting, ...) as forwards.
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const RewardGreetingRules := preload("res://scripts/rules/reward_greeting_rules.gd")
# Greeting bubble per character; quiet or cry-only characters get their canon sound (docs/CANON_LINES_CHECK_2026-11-02.md).
const REWARD_GREET_LINES := {"usagi": "야하!", "chiikawa": "와아…", "kurimanju": "!"}
const REWARD_GREET_DEFAULT := "반가워!"
var world
# One companion welcoming a reward at a time: {index, recipient, kind, phase, meet_at, remaining, timeout}.
var reward_greeting := {}
var last_s := -INF
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.randomize()


func try_reward_greeting(recipient: int, meet_at: Vector2) -> bool:
	if not reward_greeting.is_empty() or meet_at == Vector2.INF:
		return false
	var now_s := Time.get_ticks_msec() / 1000.0
	var record: Dictionary = world.registry.records.get(world.actor_keys[recipient], {})
	var duration := RewardGreetingRules.task_ms(record, Time.get_unix_time_from_system() * 1000.0)
	if not RewardGreetingRules.should_greet(duration, now_s - last_s, random.randf()):
		return false
	var candidates := []
	for index in range(world.agents.size()):
		var actor: CharacterBody2D = world.agents[index]
		# A napper inside its home (venue home_sleep, seated) is hidden but still a nap candidate at its door,
		# unless the viewer hid it with V.
		var inside_home: bool = world.venue_visits.seated(index) and not world.actor_visibility.is_hidden(world.actor_keys[index])
		if index == recipient or (not actor.visible and not inside_home) or not greeter_free(index):
			continue
		var kind := RewardGreetingRules.candidate_kind(world.cast.waiting_roam.has(index), not actor.reaction_kind.is_empty(), actor.sleeping, world.controllers[index].long_rest, not actor.route.is_empty())
		if kind == "roam":
			candidates.append({"index": index, "position": actor.global_position, "kind": "roam"})
		elif kind == "nap":
			var clip: String = actor.clips.animation_for("waking_up", actor.facing) if actor.clips != null else ""
			candidates.append({"index": index, "position": actor.global_position, "kind": "nap", "can_wake": not clip.is_empty() and actor.sprite.sprite_frames.has_animation(clip)})
	var greeter := RewardGreetingRules.pick_greeter(candidates, meet_at)
	if greeter < 0:
		return false
	var kind: String = candidates.filter(func(candidate): return candidate.index == greeter)[0].kind
	last_s = now_s
	reward_greeting = {"index": greeter, "recipient": recipient, "kind": kind, "phase": "", "meet_at": meet_at, "remaining": 0.0, "timeout": 60.0}
	var greeter_actor: CharacterBody2D = world.agents[greeter]
	if kind == "nap":
		world.venue_visits.release(greeter) # out at the door first, then the waking_up clip
		greeter_actor.clear_reaction()
		greeter_actor.set_sleeping(false)
		greeter_actor.play_unique_action("waking_up")
		reward_greeting.phase = "wake"
		reward_greeting.remaining = minf(greeter_actor.unique_action_duration, 3.0)
	else:
		world.cast.stop_waiting_roam(greeter)
		_approach()
	world.debug_overlay.log_staged(world.actor_keys[greeter], "보수 받은 동료를 맞이하러 감 (게임 연출)")
	return true


func greeter_free(index: int) -> bool:
	var key: String = world.actor_keys[index]
	if world.world_events != null and world.world_events.has_actor(world.agents[index]):
		return false
	if world.guest_visitors.momonga_encounter.get("index", -1) == index or world.social_director.social_scene.get("indices", []).has(index) or world.resident_manager.resident_greeting.get("index", -1) == index:
		return false
	return not world.riverside.owns(key) and not world.district_rest.owns(key) and world.controllers[index].agent_activity in ["idle", "unknown"]


func _approach() -> void:
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	# HOME_OVERFLOW[0] beside a door is a spot the home tests already check as reachable; the other side when
	# that one is in a booth (the spot beside the last door would be the pochette counter).
	var stand: Vector2 = reward_greeting.meet_at + world.cast.HOME_OVERFLOW[0]
	if world.ambient_villagers.in_booth(stand, 20.0):
		stand = reward_greeting.meet_at - world.cast.HOME_OVERFLOW[0]
	var route: PackedVector2Array = world.cast._home_route(actor.global_position, stand)
	world.controllers[index].clear_assignment()
	actor.assign_task("idle", route)
	reward_greeting.phase = "approach"


func _process(delta: float) -> void:
	if reward_greeting.is_empty():
		return
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	if not actor.visible or not greeter_free(index) or (reward_greeting.kind == "nap" and not world.controllers[index].long_rest):
		end_reward_greeting(false)
		return
	reward_greeting.timeout -= delta
	if reward_greeting.timeout <= 0.0:
		end_reward_greeting(true)
		return
	reward_greeting.remaining -= delta
	match reward_greeting.phase:
		"wake":
			if reward_greeting.remaining <= 0.0:
				_approach()
		"approach":
			if actor.route.is_empty():
				reward_greeting.phase = "wait"
				reward_greeting.remaining = 20.0
		"wait":
			var recipient: CharacterBody2D = world.agents[reward_greeting.recipient]
			if RewardGreetingRules.should_wave(reward_greeting.remaining, recipient.visible, recipient.global_position.distance_to(actor.global_position)):
				_wave()
		"greet":
			if reward_greeting.remaining <= 0.0:
				end_reward_greeting(true)


func _wave() -> void:
	var index: int = reward_greeting.index
	var actor: CharacterBody2D = world.agents[index]
	var recipient: CharacterBody2D = world.agents[reward_greeting.recipient]
	actor.face_toward(recipient.global_position if recipient.visible else reward_greeting.meet_at)
	actor.show_reaction("social_greet")
	reward_greeting.bubble = String(REWARD_GREET_LINES.get(String(actor.behavior_profile.character_id), REWARD_GREET_DEFAULT))
	world.social_effects[index].text = reward_greeting.bubble
	# Same lift hop as the social greet phase (social_director.gd), and Hachiware's cheer clip as in show_cheer.
	var style: String = world.controllers[index].style
	var tween: Tween = world.create_tween()
	tween.tween_property(actor, "social_lift", float(BehaviorStyles.value(style, "social_lift")), float(BehaviorStyles.value(style, "social_lift_seconds")))
	tween.tween_property(actor, "social_lift", 0.0, 0.25)
	reward_greeting.tween = tween
	if actor.behavior_profile != null and String(actor.behavior_profile.character_id) == "hachiware":
		actor.play_unique_action("hachiware_unique_02")
	reward_greeting.phase = "greet"
	reward_greeting.remaining = 1.8
	world.debug_overlay.log_staged(world.actor_keys[index], "보수 받은 동료를 반김 (게임 연출)")
	# The bubble has no tag, so F2's staged section keeps the mark even for a keyless free villager.
	world.debug_overlay.log_village_event("reward_greeting", "보수 받은 동료 맞이", [String(actor.behavior_profile.character_id), String(recipient.behavior_profile.character_id)], "반김")


# return_back: resume the stroll or walk home to the nap (tick_long_rest re-sleeps on arrival).
# false when a real state change, event or scene took the greeter over.
func end_reward_greeting(return_back: bool) -> void:
	if reward_greeting.is_empty():
		return
	var index: int = reward_greeting.index
	var kind: String = reward_greeting.kind
	var bubble: String = String(reward_greeting.get("bubble", ""))
	if reward_greeting.has("tween"):
		reward_greeting.tween.kill()
	reward_greeting.clear()
	var actor: CharacterBody2D = world.agents[index]
	actor.social_lift = 0.0
	if actor.reaction_kind == "social_greet":
		actor.clear_reaction()
	if bubble != "" and world.social_effects[index].text == bubble:
		world.social_effects[index].text = ""
	if not return_back:
		return
	if kind == "nap":
		world.cast.walk_home(index)
	else:
		world.cast.start_waiting_roam(index)
