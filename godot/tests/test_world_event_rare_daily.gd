extends SceneTree

# Fake-clock simulation of the scheduler's selection rules (attempt order, cooldowns, global gap,
# phase, daily caps) over several local dates: rare scenes start at most once per date and, with
# the app open for a working day, about once per date. Readiness of an event's cast and place is a
# per-attempt probability here; the real spatial checks are covered by test_world_event_expansion.
const Rules := preload("res://scripts/rules/world_event_rules.gd")
const DAYS := 7
const OPEN_SECONDS := 8.0 * 3600.0 # one working day with the app open
const CYCLE_SECONDS := 720.0 # village_day_night.gd CYCLE_SECONDS
const STEP := 1.0
const SEEDS := [20261101, 20261102, 20261103, 20261104, 20261105, 20261106, 20261107, 20261108] # one seed is a lucky or unlucky draw (V04 swings 4.0-4.9 dates of 7 between seed sets): judge the average over more than half the dates
var failures := 0


func _initialize() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world_events.json"))
	var rare: Array = catalog.events.filter(func(event): return event.get("rare", false)).map(func(event): return event.id)
	for ready in [0.02, 0.05, 0.15]:
		var seen := {}
		for id in rare:
			seen[id] = 0
		for seed in SEEDS:
			var local := _simulate(catalog, ready, false, seed)
			for id in rare:
				var per_day: Array = local[id]
				_check(per_day.all(func(count): return count <= 1), "%s at most once per local date (ready %.2f, seed %d)" % [id, ready, seed])
				seen[id] += per_day.filter(func(count): return count == 1).size()
		for id in rare:
			var mean: float = float(seen[id]) / SEEDS.size()
			print("RARE ready=%.2f %s mean dates seen %.2f of %d" % [ready, id, mean, DAYS])
			_check(mean >= DAYS / 2.0, "%s seen on over half the dates on average (ready %.2f): %.2f of %d" % [id, ready, mean, DAYS])
	if failures == 0:
		print("WORLD EVENT RARE DAILY PASS")
	quit(1 if failures > 0 else 0)


func _check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("WORLD EVENT RARE DAILY FAIL: " + label)


# Events that start only on a state this simulation does not model: rain (V33), a finished shelter (V41) or a real worker
# in a work zone (V36, V42). The scheduler skips them while that state is absent, so they must not take attempts here.
func _needs_outside_state(event: Dictionary) -> bool:
	return event.has("weather") or event.has("restoration_stage") or event.has("worker_activity")


# Mirrors village_world_events.gd _process/try_start gates; game_day_cap simulates the old rule.
func _simulate(catalog: Dictionary, ready: float, game_day_cap: bool, seed: int) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var counts := {}
	for event in catalog.events:
		counts[event.id] = []
	var daily_used := {}
	var recent: Array = []
	var lead_started := {}
	var clock := 0.0
	for day in range(DAYS):
		var date := "2026-11-%02d" % (day + 1)
		for id in counts:
			counts[id].append(0)
		var cooldowns := {}
		var global_cooldown := 0.0
		var last_event := ""
		var attempt_remaining := float(catalog.first_attempt_seconds)
		var elapsed := 0.0
		while elapsed < OPEN_SECONDS:
			elapsed += STEP
			clock += STEP
			global_cooldown = maxf(0.0, global_cooldown - STEP)
			for id in cooldowns:
				cooldowns[id] = maxf(0.0, float(cooldowns[id]) - STEP)
			attempt_remaining -= STEP
			if attempt_remaining > 0.0 or global_cooldown > 0.0:
				continue
			attempt_remaining = float(catalog.retry_seconds)
			var phase := fmod(clock, CYCLE_SECONDS) / CYCLE_SECONDS
			var game_day := int(clock / CYCLE_SECONDS)
			for id in Rules.attempt_order(catalog.events, recent, lead_started, random):
				var event: Dictionary = catalog.events.filter(func(item): return item.id == id)[0]
				var key := Rules.day_key(event, game_day, date)
				if game_day_cap and event.get("once_per_local_date", false):
					key = "game:%d" % game_day
				if _needs_outside_state(event) or float(cooldowns.get(id, 0.0)) > 0.0 or id == last_event or (event.has("phase") and not Rules.in_phase(event.phase, phase)) or (not key.is_empty() and daily_used.get(id, "") == key) or random.randf() >= ready:
					continue
				if not key.is_empty():
					daily_used[id] = key
				cooldowns[id] = float(event.cooldown_seconds)
				var lead := Rules.lead(event)
				recent.append({"id": id, "lead": lead})
				if recent.size() > 5:
					recent.pop_front()
				lead_started[lead] = clock
				counts[id][day] += 1
				last_event = id
				# The scene runs, then the global gap and the quiet interval follow.
				global_cooldown = float(event.duration_seconds) + float(catalog.global_cooldown_seconds)
				attempt_remaining = random.randf_range(float(catalog.attempt_seconds[0]), float(catalog.attempt_seconds[1]))
				break
	return counts
