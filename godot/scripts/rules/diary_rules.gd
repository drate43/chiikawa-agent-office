extends RefCounted

# Village picture diary: pure parse/prune/summary rules. Entries are {at, kind, id, title, names};
# kind is "event" (village life event), "done" (session completed) or "attention" (session waiting).
# Holds display names and event titles only: no prompts, commands, paths or task contents.
const MAX_AGE_SECONDS := 7 * 24 * 3600
const MAX_ENTRIES := 300
const AWAY_MIN_SECONDS := 180.0
const SUMMARY_ITEMS := 2
const RECAP_SECONDS := 600.0
const KIND_PRIORITY := {"attention": 0, "done": 1, "event": 2}
const EVENT_LINES := ["「%s」 장면이 있었대요", "「%s」 장면을 놓쳤어요", "다들 「%s」 얘기를 하고 있어요"]


# Any damage (bad JSON, wrong shape, bad fields) drops only what it touches; never throws.
static func parse(text: String) -> Array:
	# JSON.new().parse reports damage as a return code instead of printing an engine error.
	var json := JSON.new()
	var entries: Array = []
	if json.parse(text) != OK or not json.data is Array:
		return entries
	for entry in json.data:
		if valid(entry):
			entries.append(entry)
	return entries


static func valid(entry) -> bool:
	return entry is Dictionary and (entry.get("at") is float or entry.get("at") is int) \
		and KIND_PRIORITY.has(entry.get("kind")) and entry.get("title", "") is String and entry.get("names", []) is Array


# Keeps entries newer than max_age_seconds, at most max_count of the latest ones, oldest first.
static func prune(entries: Array, now: float, max_age_seconds: float = MAX_AGE_SECONDS, max_count: int = MAX_ENTRIES) -> Array:
	var kept: Array = []
	for entry in entries:
		if valid(entry) and now - float(entry.at) <= max_age_seconds:
			kept.append(entry)
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.at) < float(b.at))
	return kept.slice(maxi(0, kept.size() - max_count))


# "" when the absence was short or nothing happened; otherwise 2-3 lines: header plus the most important items.
# Only entries after `after` (the last summary shown) count, so the same scene is never summarized twice.
# recap: shown without any absence (10-minute diary page for a viewer who only watches).
static func away_summary(entries: Array, since: float, now: float, after: float = -INF, recap := false) -> String:
	if now - since < AWAY_MIN_SECONDS:
		return ""
	var happened: Array = []
	for entry in entries:
		if valid(entry) and float(entry.at) >= since and float(entry.at) > after and float(entry.at) <= now:
			happened.append(entry)
	if happened.is_empty():
		return ""
	happened.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.kind != b.kind:
			return KIND_PRIORITY[a.kind] < KIND_PRIORITY[b.kind]
		return float(a.at) > float(b.at))
	var picked := happened.slice(0, SUMMARY_ITEMS)
	# Busy work days must not push the village out: the last slot goes to the newest scene if none made it.
	var events := happened.filter(func(entry: Dictionary) -> bool: return entry.kind == "event")
	if not events.is_empty() and not picked.has(events[0]):
		picked[-1] = events[0]
	var header := "그림일기 한 장 · 지난 %s 동안 마을에서" if recap else "자리 비운 %s 동안 마을에서"
	var lines := PackedStringArray([header % duration_text(now - since) + (" (%d건)" % happened.size() if happened.size() > SUMMARY_ITEMS else "")])
	for entry in picked:
		lines.append("· " + line(entry))
	return "\n".join(lines)


static func line(entry: Dictionary) -> String:
	var names := join_names(entry.get("names", []))
	match String(entry.kind):
		"done":
			return "%s 맡은 일을 끝냈대요" % with_subject(names if not names.is_empty() else "누군가")
		"attention":
			return "%s 확인을 기다리고 있어요" % with_subject(names if not names.is_empty() else "누군가")
	var title := String(entry.title)
	var text: String = EVENT_LINES[absi(title.hash()) % EVENT_LINES.size()] % title
	return text if names.is_empty() else "%s · %s" % [text, names]


static func duration_text(seconds: float) -> String:
	var minutes := int(seconds / 60.0)
	if minutes < 60:
		return "%d분" % minutes
	var hours := floori(minutes / 60.0)
	return "%d시간" % hours if minutes % 60 == 0 else "%d시간 %d분" % [hours, minutes % 60]


# "치이카와와 하치와레", "우사기와 시사와 모몽가": particle by the final syllable's batchim.
static func join_names(names: Array) -> String:
	var text := ""
	for index in range(names.size()):
		var name := String(names[index])
		text += name if index == names.size() - 1 else name + ("과 " if _has_batchim(name) else "와 ")
	return text


static func with_subject(name: String) -> String:
	return name + ("이" if _has_batchim(name) else "가")


static func _has_batchim(word: String) -> bool:
	if word.is_empty():
		return false
	var code := word.unicode_at(word.length() - 1)
	return code >= 0xAC00 and code <= 0xD7A3 and (code - 0xAC00) % 28 != 0
