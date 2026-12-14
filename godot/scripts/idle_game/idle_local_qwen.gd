extends RefCounted

# Only the V2 launcher opts into the local worker. Never wait for it in the game loop.
const INSTALL := "Library/Application Support/ChiikawaAgentOffice/resident-qwen"
const START_MS := 45000
const RESPONSE_MS := 1600
const STALLED_MS := 10000
const VALID_MS := 3500
var ready := false
var accepted := 0
var traffic_accepted := 0
var drive_accepted := 0
var encounter_accepted := 0
var habit_accepted := 0
var pose_accepted := 0
var creature_accepted := 0
var mob_accepted := 0
var submitted := 0
var _process := {}
var _buffer := ""
var _startup_deadline := 0
var _inflight := {}
var _offers := {}


func enabled_by_launcher() -> bool:
	return OS.get_environment("CHIIKAWA_RESIDENT_QWEN") == "1"


func configure(enabled: bool) -> void:
	if not enabled or not enabled_by_launcher():
		stop()
		return
	if not _process.is_empty():
		return
	var base := OS.get_environment("HOME").path_join(INSTALL)
	var python := base.path_join("venv/bin/python")
	var script := ProjectSettings.globalize_path("res://").path_join("../tools/resident_qwen.py").simplify_path()
	var model := base.path_join("model")
	if not FileAccess.file_exists(python) or not FileAccess.file_exists(script) \
			or not FileAccess.file_exists(model.path_join("model.safetensors")):
		return
	_process = OS.execute_with_pipe(python, ["-u", script, model], false)
	_startup_deadline = Time.get_ticks_msec() + START_MS


func stop() -> void:
	ready = false
	_inflight.clear()
	_offers.clear()
	_buffer = ""
	if _process.is_empty():
		return
	var pid := int(_process.pid)
	_process.stdio.close()
	_process.stderr.close()
	if pid > 0 and OS.is_process_running(pid):
		OS.kill(pid)
	_process.clear()


func label(enabled: bool) -> String:
	if not enabled:
		return "마을 AI · 끔"
	if ready:
		return "Qwen · 주민 %d · 모브 %d · 생물 %d" % [accepted, mob_accepted, creature_accepted]
	return "마을 AI · 규칙 사용 중" if _process.is_empty() else "마을 AI · 준비 중"


func poll() -> void:
	if _process.is_empty():
		return
	var now := Time.get_ticks_msec()
	if not OS.is_process_running(_process.pid) or (not ready and now > _startup_deadline) \
			or (not _inflight.is_empty() and now > int(_inflight.sent) + STALLED_MS):
		stop()
		return
	# Drain library diagnostics separately. Only the ASCII JSON protocol is parsed.
	var errors: FileAccess = _process.stderr
	var size := mini(4096, errors.get_length())
	if size > 0:
		errors.get_buffer(size)
	var stream: FileAccess = _process.stdio
	size = mini(4096, stream.get_length())
	if size <= 0:
		return
	_buffer += stream.get_buffer(size).get_string_from_ascii()
	if _buffer.length() > 4096:
		stop()
		return
	while _buffer.contains("\n"):
		var line := _buffer.get_slice("\n", 0)
		_buffer = _buffer.substr(line.length() + 1)
		var response: Variant = JSON.parse_string(line)
		if response is Dictionary:
			_receive(response)


func _receive(response: Dictionary) -> void:
	if not ready:
		ready = is_same(response.get("ready"), true)
		if ready:
			print_verbose("Resident Qwen ready")
		return
	if _inflight.is_empty() or response.get("seq") != _inflight.seq:
		return
	var ticket := _inflight
	_inflight = {}
	var choice: Variant = response.get("index")
	if typeof(choice) not in [TYPE_FLOAT, TYPE_INT] or choice < 0 or choice >= ticket.actions.size() or choice != int(choice):
		return
	if _offers.get(ticket.id) == ticket.seq and Time.get_ticks_msec() <= int(ticket.sent) + RESPONSE_MS:
		ticket.action = ticket.actions[int(choice)]
		_offers[ticket.id] = ticket


func available(id: String) -> bool:
	return ready and _inflight.is_empty() and not _offers.has(id)


func has_reply(id: String) -> bool:
	return _offers.get(id) is Dictionary


func skip(id: String) -> void:
	_offers[id] = null


func submit(id: String, context: Array, actions: Array[String], partner: String, prompt: String) -> void:
	if not available(id) or actions.size() < 2 or actions.size() > 5:
		return
	submitted += 1
	var line := JSON.stringify({"seq": submitted, "prompt": prompt, "count": actions.size(),
		"role": id, "actions": actions}) + "\n"
	if not _process.stdio.store_buffer(line.to_utf8_buffer()):
		stop()
		return
	_inflight = {"id": id, "seq": submitted, "context": context, "actions": actions,
		"partner": partner, "sent": Time.get_ticks_msec()}
	_offers[id] = submitted


# Consume even an unfinished request. Its reply must not affect the following trip.
func take(id: String) -> Dictionary:
	var offer: Variant = _offers.get(id)
	_offers.erase(id)
	if offer is Dictionary and Time.get_ticks_msec() <= int(offer.sent) + VALID_MS:
		return offer
	return {}
