extends RefCounted

# Game-only reservations. Caller owns paths, timing, rendering and AI priority.
const VENUES := ["ramen", "pochette", "home"]
var _visits := {}


# place_id identifies the physical venue; homes use distinct IDs per household.
# Returns a reserved seat index, or -1 when unavailable.
func reserve(resident_id: String, venue_id: String, place_id: String, seat_count: int) -> int:
	if resident_id.is_empty() or place_id.is_empty() or venue_id not in VENUES or seat_count <= 0 or _visits.has(resident_id):
		return -1
	var taken: Array = []
	for visit in _visits.values():
		if visit.place_id == place_id:
			# A place has one identity and capacity for the entire reservation lifetime.
			if visit.venue_id != venue_id or visit.seat_count != seat_count:
				return -1
			taken.append(visit.seat)
	for seat in range(seat_count):
		if not taken.has(seat):
			_visits[resident_id] = {"resident_id": resident_id, "venue_id": venue_id,
				"place_id": place_id, "seat": seat, "seat_count": seat_count, "phase": "approaching"}
			return seat
	return -1


func arrive(resident_id: String) -> bool:
	if not _visits.has(resident_id) or _visits[resident_id].phase != "approaching":
		return false
	_visits[resident_id].phase = "staying"
	return true


func depart(resident_id: String) -> bool:
	if not _visits.has(resident_id) or _visits[resident_id].phase != "staying":
		return false
	_visits[resident_id].phase = "departing"
	return true


func finish(resident_id: String) -> bool:
	if not _visits.has(resident_id) or _visits[resident_id].phase != "departing":
		return false
	_visits.erase(resident_id)
	return true


# AI assignment or a failed/interrupted path can cancel at any phase.
func cancel(resident_id: String) -> bool:
	return _visits.erase(resident_id)


# Visits are not persisted: a restart begins outside with no reservations.
func reset() -> void:
	_visits.clear()


# UI can show a room only for a staying visit; approach/departure remain outside.
func snapshot() -> Dictionary:
	return _visits.duplicate(true)
