extends PanelContainer

signal history_changed

const LIMIT := 200
var entries: Array[Dictionary] = []
var gap_count := 0
var output := Label.new()


func _ready() -> void:
	custom_minimum_size = Vector2(560, 400)
	var layout := VBoxContainer.new()
	add_child(layout)
	var close := Button.new()
	close.text = "Orca 이력 닫기"
	close.pressed.connect(hide)
	layout.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(540, 360)
	layout.add_child(scroll)
	output.custom_minimum_size.x = 520
	output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(output)
	hide()
	_refresh()


func on_history(snapshot: Dictionary) -> void:
	entries.clear()
	var rows: Variant = snapshot.get("entries", [])
	if rows is Array:
		for row in rows.slice(maxi(0, rows.size() - LIMIT)):
			if not row is Dictionary or row.get("source") != "orca":
				continue
			if row.get("entityType") not in ["run", "task", "worker"]:
				continue
			var entry := {}
			for key in ["entityType", "runId", "taskId", "dispatchId", "lifecycle", "workerState", "outcome", "receivedAt"]:
				var value: Variant = row.get(key)
				if value is String and value.length() <= 160:
					entry[key] = value
			if entry.has("runId") and entry.has("receivedAt") and entry.has("lifecycle"):
				entries.append(entry)
	var gaps: Variant = snapshot.get("pollingGaps", [])
	gap_count = gaps.size() if gaps is Array else 0
	_refresh()
	history_changed.emit()


func _refresh() -> void:
	var lines: PackedStringArray = ["Orca가 관측한 이력 %d건 · 관측 공백 %d건" % [entries.size(), gap_count]]
	for index in range(entries.size() - 1, -1, -1):
		var row := entries[index]
		var identifiers: PackedStringArray = ["Run " + row.runId]
		if row.has("taskId"):
			identifiers.append("Task " + row.taskId)
		if row.has("dispatchId"):
			identifiers.append("Worker " + row.dispatchId)
		var state: PackedStringArray = [row.lifecycle]
		for field in ["workerState", "outcome"]:
			if row.has(field):
				state.append(row[field])
		lines.append("%s · %s\n%s" % [row.receivedAt, " / ".join(state), " · ".join(identifiers)])
	output.text = "\n\n".join(lines)
