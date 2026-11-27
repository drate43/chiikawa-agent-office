extends SceneTree

const Policy := preload("res://scripts/idle_game/idle_visibility_policy.gd")
var failures := 0

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var hidden_sessions := {"claude:a": true}
	var hidden_residents := {}
	var state := {"records": {"claude:a": {"lastEvent": "approval"}, "codex:b": {"lastEvent": "tool_started"}},
		"queue": ["claude:a", "codex:b"], "resources": 3, "slots": {0: {"key": "claude:a"}}}
	var original := state.duplicate(true)
	check(not Policy.session_visible(hidden_sessions, "claude:a"), "A session hidden")
	check(Policy.resident_visible(hidden_residents, "chiikawa"), "A hide preserves resident")
	check(not Policy.lease_cue_visible(hidden_sessions, hidden_residents, "chiikawa", "claude:a"), "A cue hidden")
	check(state == original and state.records["claude:a"].lastEvent == "approval", "approval, queue and resources unchanged")
	state.slots[0].key = "codex:b"
	check(Policy.lease_cue_visible(hidden_sessions, hidden_residents, "chiikawa", state.slots[0].key), "B cue survives A hide")
	check(not Policy.lease_cue_visible(hidden_sessions, hidden_residents, "chiikawa", ""), "no cue after lease ends")
	check(Policy.resident_visible(hidden_residents, "chiikawa"), "autonomous resident stays visible")
	hidden_residents["chiikawa"] = true
	check(not Policy.resident_visible(hidden_residents, "chiikawa") and not Policy.lease_cue_visible(hidden_sessions, hidden_residents, "chiikawa", "codex:b"), "resident toggle hides resident and cue")
	check(Policy.session_visible(hidden_sessions, "codex:b"), "resident toggle preserves session preference")
	hidden_residents.erase("chiikawa")
	hidden_sessions.erase("claude:a")
	check(Policy.resident_visible(hidden_residents, "chiikawa") and Policy.lease_cue_visible(hidden_sessions, hidden_residents, "chiikawa", "claude:a"), "toggling restores resident and A cue")
	check(state.records == original.records and state.queue == original.queue and state.resources == original.resources, "visibility never changes simulation or records")
	print("IDLE VISIBILITY POLICY: %s" % ("PASS" if failures == 0 else "%d FAIL" % failures))
	quit(0 if failures == 0 else 1)
