extends Node

signal transition_requested(activity: String)
signal behavior_changed(state: String)
signal next_action_requested(activity: String)
signal activity_started(activity: String, zone: String)
signal staged_event(text: String) # game-made reaction, routed to debug_overlay.log_staged
signal assignment_cleared

const EVENT_AGGREGATION_SECONDS := 1.5
const MINIMUM_DWELL_SECONDS := 6.0
const REACTION_SECONDS := 0.45
const ALERT_SECONDS := 1.8
const REST_SLEEP_SECONDS := 10.0
const STYLE_SOURCE := "game_reinterpretation"
const STYLES := ["cautious", "cheerful", "energetic"]
const BehaviorStyles := preload("res://scripts/behavior_styles.gd")
const GatheringVarietyRules := preload("res://scripts/rules/gathering_variety_rules.gd")
const ForestWorkRules := preload("res://scripts/rules/forest_work_rules.gd")
const RestVarietyRules := preload("res://scripts/rules/rest_variety_rules.gd")
const ACTIVITY_ACTIONS := {
	"coding": "grass_pull", "researching": "gathering", "planning": "studying",
	"reviewing": "sticker_work", "testing": "exam", "debugging": "hunting",
	"completed": "receive_reward", "idle": "resting",
	"waiting_approval": "waiting", "unknown": "idle", # their own catalog behaviors for clip lookup; motion stays the resting placeholder
}

var agent_activity := "idle"
var manager_visit_activity := ""
var behavior_state := "Resting"
var zone_name := "rest"
var action_point
var pending_activity := ""
var pending_force := false
var aggregation_remaining := 0.0
var dwell_remaining := 0.0
var reaction_remaining := 0.0
var notice_remaining := 0.0
var cheer_remaining := 0.0
var arrival_remaining := 0.0
var completed_cycles := 0
var foraged_items := 0
var weed_bundle_pending := false
var last_foraging_cycle := 0
var gathering_visits := 0 # seeds the per-visit gathering gesture (GatheringVarietyRules.plan)
var forest_work := "" # this bush visit's ForestWorkRules.kind; "observe" yields no berry
var rest_visits := 0 # seeds the per-visit rest gesture (RestVarietyRules.plan)
var idle_meal_started := false
var rest_idle_seconds := 0.0
# Set by agent_slots while an open session naps at home (long rest); keeps the nap pose outside a RestSpot.
var long_rest := false
var pending_next_point := false
var waiting_for_resource := false
var last_test_result_sequence := -1
var pending_test_result := ""
var pending_test_sequence := -1
var current_animation := "idle"
var current_action_type := "resting"
var event_log: Array[String] = []
var agent_index := -1
var actor: CharacterBody2D
var style := "cautious"


func setup(index: int, character: CharacterBody2D) -> void:
	agent_index = index
	actor = character
	style = String(actor.behavior_profile.personality) if actor.behavior_profile != null else STYLES[index % STYLES.size()]
	actor.arrived.connect(_on_arrived)
	actor.delivery_reached.connect(_on_delivery_reached)
	actor.navigation_failed.connect(clear_assignment)


func request_activity(activity: String, immediate: bool = false) -> void:
	agent_activity = activity
	if activity != "idle" and actor.sleeping:
		actor.set_sleeping(false)
		actor.play_unique_action("waking_up")
		current_action_type = "waking_up"
		current_animation = "waking_up"
		dwell_remaining = maxf(dwell_remaining, actor.unique_action_duration)
	if activity != "idle" and action_point != null and action_point.kind == "RestSpot" and action_point.animation_state == "working":
		action_point.stop_work()
	if activity != "testing":
		pending_test_result = ""
		pending_test_sequence = -1
	if activity == actor.task_state and pending_activity.is_empty() and (action_point != null or manager_visit_activity == activity):
		return
	pending_activity = activity
	pending_force = immediate
	aggregation_remaining = 0.0 if immediate else EVENT_AGGREGATION_SECONDS
	_log("Activity: " + activity)
	_try_transition()


func begin_navigation(activity: String, zone: String, target, route: PackedVector2Array) -> void:
	if activity != "coding":
		weed_bundle_pending = false
	manager_visit_activity = ""
	waiting_for_resource = false
	actor.bind_action_point(null)
	dwell_remaining = 0.0
	if action_point != null and action_point != target:
		action_point.release(agent_index)
	elif action_point == target:
		action_point.stop_work()
	action_point = target
	last_foraging_cycle = target.cycle_sequence
	idle_meal_started = false
	zone_name = zone
	current_animation = "walk"
	current_action_type = ""
	_set_state("Navigating")
	actor.show_reaction("notice")
	notice_remaining = float(BehaviorStyles.value(style, "notice_seconds"))
	actor.assign_task(activity, PackedVector2Array() if actor.global_position.distance_to(target.action_position) < 15.0 else route)
	actor.set_carry_kind("weed" if activity == "coding" and weed_bundle_pending else "berries" if activity == "idle" and foraged_items > 0 and target.kind == "RestSpot" else "")
	_log("예약: " + target.interaction_id)


func begin_manager_visit(activity: String, route: PackedVector2Array) -> void:
	# A game-only waypoint. The observed activity stays intact; no work point is reserved yet.
	clear_assignment()
	agent_activity = activity
	manager_visit_activity = activity
	zone_name = "central"
	current_animation = "walk"
	current_action_type = ""
	_set_state("Navigating")
	actor.show_reaction("notice")
	notice_remaining = float(BehaviorStyles.value(style, "notice_seconds"))
	actor.assign_task(activity, route)


func clear_assignment() -> void:
	weed_bundle_pending = false
	actor.set_carry_kind("")
	actor.delivery_waypoint = Vector2.INF
	actor.delivery_pause_remaining = 0.0
	if not manager_visit_activity.is_empty():
		agent_activity = "idle" # The next observed work snapshot may retry after a failed waypoint.
	manager_visit_activity = ""
	waiting_for_resource = false
	rest_idle_seconds = 0.0
	actor.set_sleeping(false)
	actor.bind_action_point(null)
	if action_point != null:
		action_point.release(agent_index)
	action_point = null
	pending_activity = ""
	pending_force = false
	pending_test_result = ""
	pending_test_sequence = -1
	aggregation_remaining = 0.0
	dwell_remaining = 0.0
	notice_remaining = 0.0
	actor.route.clear()
	actor.task_state = "idle"
	current_animation = "idle"
	current_action_type = "resting"
	if actor.reaction_kind == "approval_wait":
		actor.clear_reaction()
	_set_state("Resting")
	assignment_cleared.emit()


func _process(delta: float) -> void:
	if _can_sleep():
		rest_idle_seconds += delta
		if rest_idle_seconds >= REST_SLEEP_SECONDS and not actor.sleeping:
			actor.set_sleeping(true)
			current_action_type = "sleeping"
			var sleep_clip: String = actor.action_animation_for("sleeping", actor.facing)
			current_animation = sleep_clip if not sleep_clip.is_empty() else "sleeping"
	else:
		rest_idle_seconds = 0.0
		if actor.sleeping and not long_rest:
			actor.set_sleeping(false)
	if behavior_state == "Navigating" and actor.route.is_empty() and actor.task_state == "idle":
		clear_assignment()
		return
	aggregation_remaining = maxf(0.0, aggregation_remaining - delta)
	dwell_remaining = maxf(0.0, dwell_remaining - delta)
	cheer_remaining = maxf(0.0, cheer_remaining - delta)
	if notice_remaining > 0.0:
		notice_remaining = maxf(0.0, notice_remaining - delta)
		if notice_remaining == 0.0 and actor.reaction_kind == "notice":
			actor.clear_reaction()
	if behavior_state == "Arriving":
		arrival_remaining -= delta
		if arrival_remaining <= 0.0:
			_start_work()
	if behavior_state == "Reacting":
		reaction_remaining -= delta
		if reaction_remaining <= 0.0:
			if actor.task_state == "testing" and current_animation.begins_with("exam_"):
				current_animation = "actions/" + style + "_exam"
			_set_state("Working" if actor.task_state != "idle" else "Resting")
	if pending_next_point and dwell_remaining <= 0.0 and behavior_state == "Working":
		pending_next_point = false
		next_action_requested.emit(actor.task_state)
	_try_transition()


func _can_sleep() -> bool:
	return agent_activity == "idle" and actor.task_state == "idle" and behavior_state == "Resting" and pending_activity.is_empty() and action_point != null and action_point.kind == "RestSpot" and action_point.reserved_by == agent_index and action_point.animation_state == "working" and not action_point.food_visible and actor.route.is_empty() and actor.social_destination == Vector2.INF and actor.velocity.length_squared() <= 1.0 and not actor.controlled


func _try_transition() -> void:
	if pending_activity.is_empty() or aggregation_remaining > 0.0:
		return
	if dwell_remaining > 0.0:
		var pending_action: String = String(ACTIVITY_ACTIONS.get(pending_activity, "resting"))
		var pending_variant := String(actor.behavior_profile.behavior_variants.get(pending_action, "")) if actor.behavior_profile != null else ""
		var pending_animation: String = actor.clips.animation_for(pending_action, actor.facing, pending_variant)
		if actor.clip_interrupt_priority(pending_animation) <= actor.clip_interrupt_priority(current_animation):
			return
	if action_point != null and behavior_state in ["Working", "Reacting"] and actor.task_state == "coding" and action_point.kind == "Weed" and action_point.animation_state == "working" and action_point.motion_phase < 0.8:
		# Finish the visible tug before changing zones; the observed activity is already updated.
		return
	if behavior_state in ["Arriving", "Reacting"] and not pending_force:
		return
	var next := pending_activity
	pending_activity = ""
	pending_force = false
	transition_requested.emit(next)


func _on_arrived(_state: String) -> void:
	if action_point == null:
		return
	_set_state("Arriving")
	arrival_remaining = float(BehaviorStyles.value(style, "arrival_seconds"))
	actor.face_toward(action_point.global_position)
	if action_point.kind == "Weed":
		var front_action: String = actor.action_animation_for("grass_pull", "S")
		actor.facing = "S" if not front_action.is_empty() and actor.sprite.sprite_frames.has_animation(front_action) else action_point.facing_direction
	current_animation = "idle_" + actor.facing
	_log("도착: " + action_point.interaction_id)


func _start_work() -> void:
	if action_point == null:
		return
	if action_point.kind == "Weed" and weed_bundle_pending:
		actor.begin_carry_transfer()
		weed_bundle_pending = false
	if actor.task_state == "idle" and idle_meal_started:
		return
	activity_started.emit(actor.task_state, zone_name)
	current_action_type = String(ACTIVITY_ACTIONS.get(actor.task_state, "resting"))
	current_animation = "object_" + action_point.kind
	_set_state("Resting" if actor.task_state in ["idle", "waiting_approval", "unknown"] else "Working")
	if actor.task_state == "completed":
		actor.show_reaction("completed")
	if actor.task_state in ["waiting_approval", "unknown"]:
		current_animation = "approval_wait" if actor.task_state == "waiting_approval" else "idle_" + actor.facing
		if actor.task_state == "waiting_approval":
			actor.show_reaction("approval_wait")
	else:
		actor.bind_action_point(action_point, current_action_type)
		if actor.task_state == "completed" and zone_name == "central":
			action_point.start_reward_pickup(agent_index)
		else:
			var action_speed: float = float(actor.behavior_profile.animation_speed) if actor.behavior_profile != null else 1.0
			if actor.task_state == "idle":
				start_idle_rest(action_point, agent_index)
				if action_point.food_visible: # eating clip lookup; same-activity resting clip still stands in
					current_action_type = "eating"
					actor.active_action_type = "eating"
				else:
					rest_visits += 1
					actor.vary_resting(RestVarietyRules.plan(hash([_character_id(), agent_index, rest_visits, "rest"]) & 0x7fffffff))
				idle_meal_started = true
			else:
				action_point.start_work(agent_index, action_speed)
				if current_action_type == "gathering":
					gathering_visits += 1
					forest_work = ForestWorkRules.kind(hash([_character_id(), agent_index, gathering_visits, "forest"]) & 0x7fffffff)
					actor.observe_forest(forest_work == "observe")
					actor.vary_gathering({} if forest_work == "observe" else GatheringVarietyRules.plan(hash([_character_id(), agent_index, gathering_visits]) & 0x7fffffff))
		var action_animation: String = actor.action_animation_for(current_action_type, actor.facing)
		if not action_animation.is_empty() and actor.sprite.sprite_frames.has_animation(action_animation):
			current_animation = action_animation
		elif actor.task_state == "coding" and action_point.kind == "Weed" and actor.facing == "N":
			current_animation = actor.grass_animation
		elif current_action_type in ["hunting", "studying", "exam"]:
			current_animation = "actions/" + style + "_" + current_action_type
	dwell_remaining = maxf(MINIMUM_DWELL_SECONDS, actor.clip_minimum_duration(current_animation))
	completed_cycles = 0
	pending_next_point = false
	_log("상호작용: " + action_point.interaction_id)
	if actor.task_state == "testing" and not pending_test_result.is_empty():
		var result := pending_test_result
		var sequence := pending_test_sequence
		pending_test_result = ""
		pending_test_sequence = -1
		apply_verified_test_result(result, sequence)


func _on_delivery_reached() -> void:
	if not weed_bundle_pending:
		return
	actor.set_carry_kind("weed")
	actor.begin_carry_transfer()
	weed_bundle_pending = false
	_log("잡초를 수거대에 내려놓음")


# Shared rest visits use the same one-item meal and existing food Tween.
func start_idle_rest(point, reservation_id: int) -> void:
	if agent_activity != "idle" or not pending_activity.is_empty() or point.reserved_by != reservation_id:
		return
	var speed: float = float(actor.behavior_profile.animation_speed) if actor.behavior_profile != null else 1.0
	point.start_work(reservation_id, speed, foraged_items > 0)
	if point.food_visible:
		actor.set_carry_kind("berries")
		actor.begin_carry_transfer()
		foraged_items -= 1


func on_interaction_cycle(interaction_id: String) -> void:
	if action_point == null or action_point.interaction_id != interaction_id or action_point.reserved_by != agent_index:
		return
	if action_point.kind == "Weed" and actor.task_state == "coding" and agent_activity == "coding":
		weed_bundle_pending = true
		actor.set_carry_kind("weed")
	if action_point.kind == "GatheringBush":
		if action_point.cycle_sequence <= last_foraging_cycle:
			return
		last_foraging_cycle = action_point.cycle_sequence
		if actor.task_state == "researching" and agent_activity == "researching" and behavior_state in ["Working", "Reacting"] and action_point.reserved_by == agent_index and forest_work != "observe":
			foraged_items = 1
	if action_point.regrow_seconds > 0.0 and action_point.reservation_state == "depleted":
		actor.bind_action_point(null)
		action_point.release(agent_index)
		action_point = null
		current_animation = "idle_" + actor.facing
		current_action_type = ""
		_set_state("Resting")
		if agent_activity == actor.task_state and agent_activity in ["coding", "researching", "debugging"] and pending_activity.is_empty():
			waiting_for_resource = true
			next_action_requested.emit(agent_activity)
		return
	completed_cycles += 1
	if completed_cycles >= 5 and actor.task_state in ["coding", "researching"]:
		pending_next_point = true
	if behavior_state == "Working" and actor.task_state in ["coding", "researching", "planning", "debugging"]:
		_set_state("Reacting")
		var weight: float = float(actor.behavior_profile.reaction_weights.get("work", 1.0)) if actor.behavior_profile != null else 1.0
		reaction_remaining = REACTION_SECONDS * weight * float(BehaviorStyles.value(style, "reaction_factor"))
		actor.show_reaction("thought" if actor.task_state == "planning" else "work")
		_log("작업 반응: " + interaction_id)
		if actor.task_state == "debugging" and _character_id() in ["chiikawa", "usagi"]:
			_play_character_unique("02")


func apply_verified_test_result(result: String, event_sequence: int) -> void:
	if agent_activity != "testing" or not result in ["passed", "failed"] or event_sequence <= last_test_result_sequence or event_sequence <= pending_test_sequence:
		return
	if actor.task_state != "testing" or behavior_state in ["Navigating", "Arriving"]:
		pending_test_result = result
		pending_test_sequence = event_sequence
		return
	last_test_result_sequence = event_sequence
	_set_state("Reacting")
	current_animation = "exam_" + result
	actor.show_reaction("test_" + result)
	if result == "passed":
		_play_character_unique("03")
	reaction_remaining = maxf(0.9, actor.reaction_clip_minimum)
	_log("확인된 실제 도구 테스트 결과: " + result)


# Confirmed whole-task failure: a short startled reaction in place; the caller starts the next flow.
func play_alert() -> void:
	_set_state("Reacting")
	actor.show_reaction("startled")
	reaction_remaining = maxf(ALERT_SECONDS, actor.reaction_clip_minimum)
	_log("작업 실패 반응 (게임 연출)")
	staged_event.emit("작업 실패 반응 (게임 연출)")


func show_cheer() -> void:
	if not bool(BehaviorStyles.value(style, "cheers_friends")) or behavior_state != "Working" or cheer_remaining > 0.0:
		return
	_set_state("Reacting")
	reaction_remaining = 0.6
	cheer_remaining = float(actor.behavior_profile.cooldowns.get("cheer", 1.0)) if actor.behavior_profile != null else 1.0
	actor.show_reaction("cheer")
	if _character_id() == "hachiware":
		_play_character_unique("02")
	_log("주변 응원 (게임 연출)")
	staged_event.emit("주변 응원 (게임 연출)")


func _character_id() -> String:
	return String(actor.behavior_profile.character_id) if actor != null and actor.behavior_profile != null else ""


func _play_character_unique(slot: String) -> void:
	var character_id := _character_id()
	if character_id in ["chiikawa", "hachiware", "usagi"]:
		actor.play_unique_action(character_id + "_unique_" + slot)


func _set_state(next: String) -> void:
	if behavior_state == next:
		return
	behavior_state = next
	if next != "Reacting":
		actor.clear_reaction()
	behavior_changed.emit(next)


func _log(entry: String) -> void:
	event_log.append(entry)
	if event_log.size() > 6:
		event_log.pop_front()
