extends SceneTree

const Requests := preload("res://scripts/idle_game/idle_armor_requests.gd")

var failures := 0
var checks := 0


func _initialize() -> void:
	_check_lifecycle()
	_check_ramen_help()
	_check_restart()
	_check_retention()
	print("IDLE ARMOR REQUESTS %s (%d checks)" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)


func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("IDLE ARMOR REQUESTS FAIL: " + message)


func _check_lifecycle() -> void:
	var model := Requests.new()
	_check(model.accept("chiikawa", "unknown", 1.0).is_empty(), "unknown staff cannot issue a request")
	var labor := model.accept("chiikawa", "labor", 2.0)
	_check(labor.get("status") == "accepted" and labor.get("action") == "work" \
		and labor.get("status_title") == "수락" and labor.get("source") == "virtual_life", "labor issues a virtual work request")
	_check(model.recent_entries().is_empty(), "acceptance alone produces no outcome")
	_check(model.accept("chiikawa", "pochette", 3.0).is_empty(), "resident cannot accept two active requests")
	var visit := model.accept("hachiware", "pochette", 3.0)
	_check(visit.get("action") == "pochette_visit", "another resident can accept a shop visit")
	var meal := model.accept("usagi", "ramen", 4.0)
	_check(meal.get("action") == "eat", "ramen staff issues a meal request")
	_check(model.complete("chiikawa", "eat", 4.0).is_empty(), "an unrelated virtual action cannot complete a request")
	_check(model.complete("chiikawa", "work", 1.0).is_empty(), "a completion timestamp before acceptance cannot finish the request")
	_check(model.current("chiikawa") == labor, "rejected completion preserves the accepted request")
	labor.title = "edited"
	_check(model.current("chiikawa").get("title") != "edited", "caller cannot change stored results")
	var completed := model.complete("chiikawa", "work", 5.0, labor.request_id)
	_check(completed.get("status") == "completed" and completed.get("status_title") == "완료" \
		and completed.get("ended_at") == 5.0, "matching finished action closes request as completed")
	_check(model.current("chiikawa").is_empty() and model.complete("chiikawa", "work", 6.0, labor.request_id).is_empty(), \
		"finished request cannot complete twice")
	var cancelled := model.cancel("hachiware", "interrupted", 6.0)
	_check(cancelled.get("status") == "cancelled" and cancelled.get("status_title") == "중단" \
		and cancelled.get("reason") == "interrupted", "cancellation records an interruption")
	_check(model.complete("hachiware", "pochette_visit", 7.0, visit.request_id).is_empty(), "late callback after cancellation is rejected")
	var replacement := model.accept("hachiware", "pochette", 8.0)
	_check(replacement.get("request_id") != visit.get("request_id"), "replacement receives a fresh request ID")
	_check(model.complete("hachiware", "pochette_visit", 9.0, visit.request_id).is_empty(), \
		"late callback cannot complete a replacement for the same action")
	_check(model.complete("hachiware", "pochette_visit", 10.0, replacement.request_id).get("status") == "completed", \
		"replacement can complete through its own callback")
	_check(model.complete("usagi", "eat", 11.0).get("status") == "completed", "matching meal completes through the finished-action API")


func _check_ramen_help() -> void:
	var model := Requests.new()
	_check(model.accept("chiikawa", "ramen_help", 12.0).is_empty(), "only Shisa may accept shop assistance")
	var accepted := model.accept("shisa", "ramen_help", 13.0)
	_check(accepted.get("action") == "ramen_help" and accepted.get("title") == "시사의 가게 돕기", "Shisa gets a dedicated shop action")
	_check(model.complete("shisa", "eat", 15.0).is_empty(), "a ramen meal cannot finish shop assistance")
	_check(model.complete("shisa", "ramen_help", 21.0, accepted.get("request_id", "")).get("status") == "completed", \
		"finished shop assistance closes Shisa's request")
	var hub: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/armor_hub_content.json"))
	var village: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/idle_game/village.json"))
	var help: Dictionary = hub.activities.ramen_help
	_check(help.approaches.size() == 1 and help.approaches.all(func(node): return node not in village.activities.eat.approaches), \
		"Shisa uses a dedicated stop separate from dining customers")
	_check(help.material_reward == 0 and not help.has("scene_id") and help.actor_action == "tidy", \
		"shop assistance uses the tidy action and awards no materials or album scene")
	_check(hub.requests.ramen_help.staff_id == "ramen" and hub.requests.ramen_help.messages.size() == 3, \
		"ramen staff presents Shisa's assistance statuses")


func _check_restart() -> void:
	var model := Requests.new()
	model.accept("chiikawa", "labor", 20.0)
	var completed := model.complete("chiikawa", "work", 21.0)
	var pending := model.accept("hachiware", "pochette", 22.0)
	var saved: Variant = JSON.parse_string(JSON.stringify(model.snapshot()))
	_check(saved is Dictionary, "snapshot round-trips through JSON")
	var restored := Requests.new()
	restored.load_snapshot(saved, 23.0)
	_check(restored.current("hachiware").is_empty(), "restart leaves no pending request in memory")
	var history := restored.recent_entries()
	_check(history.size() == 2 and history[1] == completed, "restart preserves completed history and records one interruption")
	if history.size() == 2:
		_check(history[0].request_id == pending.request_id and history[0].status == "cancelled" \
			and history[0].reason == "restart" and history[0].ended_at == 23.0, "restart interruption belongs to the pending request")
	_check(restored.complete("hachiware", "pochette_visit", 24.0, pending.request_id).is_empty(), "restart cannot yield offline completion")
	restored.load_snapshot(restored.snapshot(), 25.0)
	_check(restored.recent_entries() == history, "loading the next save does not duplicate the interruption")
	restored.load_snapshot(null, 26.0)
	_check(restored.recent_entries().is_empty(), "older saves without a request field remain usable")


func _check_retention() -> void:
	var model := Requests.new()
	for index in range(Requests.MAX_HISTORY + 2):
		model.accept("chiikawa", "labor", float(index))
		model.cancel("chiikawa", "interrupted", float(index))
	var recent := model.recent_entries(1000)
	_check(recent.size() == Requests.MAX_HISTORY, "history retains only the configured number of outcomes")
	if not recent.is_empty():
		_check(recent[0].ended_at == Requests.MAX_HISTORY + 1 and recent[-1].ended_at == 2.0, \
			"history lists the newest outcomes first")
