extends RefCounted

# Fictional village progress only. No wages, provider identities or task contents.
const REQUIRED := 2
var credited: Array[String] = []
var observed := {}
var retired := {}
var fixture_mode := false
var save_path := ""


func configure(path: String, fixture: bool) -> void:
	fixture_mode = fixture
	# Fixture can never read or overwrite the Live ledger, even with the same base path.
	save_path = path + (".fixture.cfg" if fixture else ".live.cfg")
	var settings := ConfigFile.new()
	if settings.load(save_path) == OK:
		for id in settings.get_value("restoration", "dispatch_ids", []):
			if id is String and not id.is_empty() and not credited.has(id) and credited.size() < REQUIRED:
				credited.append(id)


func is_open() -> bool:
	return credited.size() >= REQUIRED


func retain_present(runs: Array) -> void:
	var present := {}
	for run in runs:
		if run is Dictionary:
			for worker in run.get("workers", []):
				if worker is Dictionary:
					present[String(worker.get("dispatchId", ""))] = true
	for id in observed.keys():
		if not present.has(id):
			observed.erase(id)


func observe(worker: Dictionary) -> void:
	var id := String(worker.get("dispatchId", ""))
	if id.is_empty() or is_open() or credited.has(id) or retired.has(id):
		return
	var outcome := String(worker.get("outcome", "unknown"))
	var state := String(worker.get("workerState", "unknown"))
	if outcome in ["failed", "cancelled", "stopped", "abandoned"] or state in ["failed", "cancelled", "stopped", "abandoned"]:
		retired[id] = true
		observed.erase(id)
	elif outcome == "succeeded":
		# First-seen terminal snapshots (including reconnect/history replay) never credit.
		if observed.has(id):
			credited.append(id)
			var settings := ConfigFile.new()
			settings.set_value("restoration", "dispatch_ids", credited)
			if settings.save(save_path) != OK:
				push_warning("공동 쉼터의 가상 복원 진척을 저장하지 못했습니다.")
		retired[id] = true
		observed.erase(id)
	elif outcome == "in_progress" and state in ["ready", "running", "working", "blocked"]:
		observed[id] = true
