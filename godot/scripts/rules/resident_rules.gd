extends RefCounted

# Pure temporary-resident target decisions. Caller: resident_manager.gd (update_orca_resident).
# Tests: tests/test_rules_unit.gd.
const RESOURCE_ZONES := {"coding": "meadow", "researching": "forest_marron", "testing": "exam", "debugging": "battle", "planning": "study"}
const RESOURCE_LABELS := {"coding": "주민 · 잡초 뽑기 (게임)", "researching": "주민 · 마롱글라세 채취 (게임)", "testing": "주민 · 시험 필기 (게임)",
	"debugging": "주민 · 토벌 (게임)", "planning": "주민 · 독서 (게임)"}


static func confirmed_resource(lifecycle: String, activity: String, record: Dictionary) -> bool:
	return lifecycle == "running" \
		and (activity == "researching" or (activity in RESOURCE_ZONES and record.get("provider") == "orca")) \
		and record.get("worldRole") == "resident" \
		and record.get("connectionStatus") == "connected" \
		and not record.get("orcaRequiresAction", false)


static func resource_zone(activity: String) -> String:
	return RESOURCE_ZONES.get(activity, "forest_marron")


static func resource_label(activity: String) -> String:
	return RESOURCE_LABELS.get(activity, "주민 · 채집 (게임)")


# state_zones is the world's STATE_ZONES (activity -> zone).
static func target_zone(lifecycle: String, activity: String, state_zones: Dictionary, requires_action: bool = false) -> String:
	if activity == "waiting_approval" or requires_action:
		return state_zones.get("waiting_approval", "central")
	if lifecycle == "waiting" or activity in ["unknown", "idle"]:
		return "hamlet"
	return state_zones[activity]


static func confirmed_success(record: Dictionary) -> bool:
	return record.get("provider") == "orca" and record.get("lifecycle") == "completed" and record.get("orcaOutcome") == "succeeded" and record.get("lastEvent") == "worker_completed"


static func status_text(lifecycle: String, activity: String, activity_label: String) -> String:
	return "임시 주민 · " + ("조치 필요" if lifecycle == "waiting" else "상태 미확인" if activity == "unknown" else activity_label)


# Idle/unknown with nothing to do: the resident strolls instead of walking to a work zone.
static func is_neutral(lifecycle: String, activity: String) -> bool:
	return lifecycle == "running" and activity in ["unknown", "idle"]


static func indoor_return(neutral: bool, activity: String, home_index: int, expanded_map: bool, pending_existing_map: bool, requires_action: bool) -> bool:
	return neutral and activity == "idle" and home_index == 0 and expanded_map and not pending_existing_map and not requires_action
