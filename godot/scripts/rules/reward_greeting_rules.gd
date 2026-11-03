extends RefCounted

# Pure decisions for the reward greeting (docs/IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md proposal 4): when a
# confirmed completion picks up its reward, one strolling or napping companion walks over to welcome it.
# Caller: cast_reward_greeting.gd. Tests: tests/test_reward_greeting.gd, tests/test_cast_rules_unit.gd. Game-only staging, no session state.
const LONG_TASK_MS := 15.0 * 60.0 * 1000.0
# Short tasks greet only sometimes so frequent small completions do not turn into constant crowds.
const SHORT_TASK_CHANCE := 0.2
const COOLDOWN_SECONDS := 90.0
const MAX_DISTANCE := 1400.0
# The waiting greeter waves once the recipient comes this close (or its wait runs out).
const WAVE_DISTANCE := 110.0


# "roam" for a stroller with no reaction, "nap" for a long-rest sleeper lying still, else "".
static func candidate_kind(roaming: bool, reacting: bool, sleeping: bool, long_rest: bool, walking: bool) -> String:
	if roaming and not reacting and not sleeping:
		return "roam"
	if long_rest and sleeping and not walking:
		return "nap"
	return ""


static func should_wave(wait_remaining: float, recipient_visible: bool, recipient_distance: float) -> bool:
	return wait_remaining <= 0.0 or (recipient_visible and recipient_distance < WAVE_DISTANCE)


# Milliseconds the task ran, from the record's taskProgress.startedAt; 0 when unknown.
static func task_ms(record: Dictionary, now_ms: float) -> float:
	var progress = record.get("taskProgress", {})
	var started := float(progress.get("startedAt", 0)) if progress is Dictionary else 0.0
	return maxf(0.0, now_ms - started) if started > 0.0 else 0.0


static func should_greet(task_duration_ms: float, since_last_seconds: float, roll: float) -> bool:
	if since_last_seconds < COOLDOWN_SECONDS:
		return false
	return task_duration_ms >= LONG_TASK_MS or roll < SHORT_TASK_CHANCE


# candidates: [{index, position, kind: "roam" | "nap", can_wake}]. Nearest within MAX_DISTANCE wins;
# a napper only counts when it has waking_up art. -1 when nobody qualifies.
static func pick_greeter(candidates: Array, meet_at: Vector2) -> int:
	var best := -1
	var best_distance := MAX_DISTANCE
	for candidate in candidates:
		if candidate.kind == "nap" and not candidate.get("can_wake", false):
			continue
		if candidate.kind not in ["roam", "nap"]:
			continue
		var distance: float = Vector2(candidate.position).distance_to(meet_at)
		if distance <= best_distance:
			best = int(candidate.index)
			best_distance = distance
	return best
