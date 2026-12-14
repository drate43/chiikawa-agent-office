extends RefCounted

const Catalog := preload("res://scripts/idle_game/idle_resident_habit_catalog.gd")
const Rules := preload("res://scripts/rules/idle_qwen_rules.gd")
const LocalQwen := preload("res://scripts/idle_game/idle_local_qwen.gd")
const Outing := preload("res://scripts/idle_game/idle_kurimanju_outing.gd")
const WAIT := "waiting"
const DEFER := "defer"
const BUSY_MS := 350

var _client: LocalQwen
var _id := ""
var _since := 0
var _sent := -1
var _context := []


func cancel(id: String) -> void:
	if id.is_empty() or id != _id:
		return
	if _sent >= 0:
		_client.take("habit/" + id)
	_id = ""
	_client = null
	_context = []
	_sent = -1


# One village habit can play at a time. Never take ownership of the resident
# while waiting. The caller checks the place, live work and legal motions every tick.
func choose(world: Node, state: Dictionary, visit: Array, choices: Array[Dictionary],
		nearby: bool, recent: String, observer := "") -> String:
	var id: String = state.id
	var client: LocalQwen = world.resident_qwen
	if not world.settings.resident_qwen or not client.ready or choices.is_empty():
		cancel(id)
		return ""
	var actions: Array[String] = []
	var labels: Array[String] = []
	for habit in choices:
		if habit.has("sheet") and not ResourceLoader.exists(habit.sheet):
			continue
		if habit.key in Outing.BITES and state.action in Outing.OUTINGS \
				and Outing.with_sip(habit, state.remaining).is_empty():
			continue
		actions.append(habit.key)
		labels.append(habit.title)
		if actions.size() == 5:
			break
	if actions.is_empty():
		cancel(id)
		return ""
	if actions.size() == 1:
		actions.append(DEFER)
		labels.append("이번에는 하던 일을 이어가요.")
	var slot := "habit/" + id
	var sky: Dictionary = world._environment_state()
	var context := [visit, nearby, observer, recent, actions, sky.period, sky.raining]
	var now := Time.get_ticks_msec()
	if _id != id:
		cancel(_id)
		_id = id
		_client = client
		_context = context
		_since = now
	if _client != client or _context != context:
		cancel(id)
		return ""
	if _sent < 0:
		if not client.available(slot):
			if now - _since < BUSY_MS:
				return WAIT
			cancel(id)
			return ""
		var prompt := "%s. %s\nActivity: %s. Observer nearby: %s. Last gesture: %s. Pick a fitting gesture, favor variety." % [
			id, Catalog.profiles[id].personality, state.action, nearby, recent if not recent.is_empty() else "none"]
		prompt += "\n%s, %s. Hunger %.0f%%. Fatigue %.0f%%." % [sky.period, "rain" if sky.raining else "clear",
			Rules.Needs.need_bonus("eat", state, world.game_seconds) * 100 / 3.2,
			Rules.Needs.need_bonus("rest", state, world.game_seconds) * 100 / 2.5]
		if Catalog.profiles.has(observer):
			prompt += "\nNearby: %s. %s" % [observer, Rules.relationship_fact(id, observer)]
		for i in actions.size():
			prompt += "\n%s. %s (%s)" % ["ABCDE"[i], labels[i], actions[i]]
		client.submit(slot, context, actions, "", prompt)
		_sent = now
		return WAIT
	if not client.has_reply(slot) and now - _sent < LocalQwen.RESPONSE_MS:
		return WAIT
	var answer := client.take(slot)
	_sent = -1
	cancel(id)
	if answer.get("context") != context or answer.get("action") not in actions:
		return ""
	return answer.action
