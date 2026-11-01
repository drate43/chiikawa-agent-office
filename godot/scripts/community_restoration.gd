extends RefCounted

# Fictional village progress only. No wages, provider identities or task contents.
# Stages are data (res://data/restoration_stages.json); credit = one per newly observed confirmed completion.
signal stage_advanced(stage: Dictionary)

const STAGES_PATH := "res://data/restoration_stages.json"
var stages: Array = []
var credited: Array[String] = []
var observed := {}
var retired := {}
var fixture_mode := false
var save_path := ""


func _init() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(STAGES_PATH))
	if data is Dictionary and data.get("stages") is Array:
		for stage in data.stages:
			if stage is Dictionary and stage.has("at"):
				stages.append(stage)
	if stages.is_empty():
		push_warning("쉼터 복원 단계 데이터를 읽지 못해 기본 2단계로 시작합니다.")
		stages = [{"id": "rubble", "at": 0, "name": "수리 중", "toast": ""}, {"id": "posts", "at": 2, "name": "개방", "toast": "공동 쉼터가 열렸어요!", "opens_rest": true}]


func configure(path: String, fixture: bool) -> void:
	fixture_mode = fixture
	# Fixture can never read or overwrite the Live ledger, even with the same base path.
	save_path = path + (".fixture.json" if fixture else ".live.json")
	var ids: Array = []
	if FileAccess.file_exists(save_path):
		var json := JSON.new()
		var data = json.data if json.parse(FileAccess.get_file_as_string(save_path)) == OK else null
		if data is Dictionary and data.get("ids") is Array:
			ids = data.ids
		else:
			# Keep the damaged file for inspection instead of overwriting it on the next credit.
			DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".corrupt"))
			push_warning("공동 쉼터 복원 저장 파일이 손상되어 .corrupt로 옮기고 이전 형식 기록부터 다시 읽습니다.")
	if ids.is_empty():
		# v1 ledger (ConfigFile with up to two Orca dispatch IDs) migrates on the next save.
		var legacy := ConfigFile.new()
		if legacy.load(path + (".fixture.cfg" if fixture else ".live.cfg")) == OK:
			ids = legacy.get_value("restoration", "dispatch_ids", [])
	for id in ids:
		if id is String and not id.is_empty() and not credited.has(id) and credited.size() < goal():
			credited.append(id)


func goal() -> int:
	return int(stages[-1].at)


func stage_index() -> int:
	var index := 0
	for i in range(stages.size()):
		if credited.size() >= int(stages[i].at):
			index = i
	return index


func is_open() -> bool:
	for stage in stages:
		if stage.get("opens_rest", false):
			return credited.size() >= int(stage.at)
	return credited.size() >= goal()


func retain_present(runs: Array) -> void:
	var present := {}
	for run in runs:
		if run is Dictionary:
			for worker in run.get("workers", []):
				if worker is Dictionary:
					present[String(worker.get("dispatchId", ""))] = true
	for id in observed.keys():
		if not id.begins_with("session:") and not present.has(id):
			observed.erase(id)


func observe(worker: Dictionary) -> void:
	var id := String(worker.get("dispatchId", ""))
	if id.is_empty() or credited.size() >= goal() or credited.has(id) or retired.has(id):
		return
	var outcome := String(worker.get("outcome", "unknown"))
	var state := String(worker.get("workerState", "unknown"))
	if outcome in ["failed", "cancelled", "stopped", "abandoned"] or state in ["failed", "cancelled", "stopped", "abandoned"]:
		retired[id] = true
		observed.erase(id)
	elif outcome == "succeeded":
		# First-seen terminal snapshots (including reconnect/history replay) never credit.
		if observed.has(id):
			_credit(id)
		retired[id] = true
		observed.erase(id)
	elif outcome == "in_progress" and state in ["ready", "running", "working", "blocked"]:
		observed[id] = true


# Claude/Codex registry record after an update. Same rule as Orca: an active lifecycle seen first in this
# process, then lifecycle completed (MonitorRules' completed transition). One credit per top-level session.
func observe_session(record: Dictionary) -> void:
	if not String(record.get("provider", "")) in ["claude", "codex"] or not String(record.get("parentAgentId", "")).strip_edges().is_empty():
		return
	var key := String(record.get("key", ""))
	var id := "session:" + key
	if key.is_empty() or credited.size() >= goal() or credited.has(id):
		return
	var lifecycle := String(record.get("lifecycle", "unknown"))
	if record.get("connectionStatus", "connected") != "connected" or lifecycle in ["failed", "interrupted", "disconnected"]:
		observed.erase(id)
	elif lifecycle == "completed":
		if observed.has(id):
			_credit(id)
		observed.erase(id)
	elif lifecycle in ["running", "waiting"]:
		observed[id] = true


func _credit(id: String) -> void:
	var before := stage_index()
	credited.append(id)
	_save()
	if stage_index() > before:
		stage_advanced.emit(stages[stage_index()])


func _save() -> void:
	# Write-then-rename so a crash mid-write never leaves a half file as the ledger.
	var temp := save_path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_warning("공동 쉼터의 가상 복원 진척을 저장하지 못했습니다.")
		return
	file.store_string(JSON.stringify({"version": 2, "ids": credited}))
	file.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(temp), ProjectSettings.globalize_path(save_path)) != OK:
		push_warning("공동 쉼터의 가상 복원 진척을 저장하지 못했습니다.")
