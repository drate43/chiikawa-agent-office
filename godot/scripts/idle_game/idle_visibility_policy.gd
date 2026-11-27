extends RefCounted

# Presentation only: these decisions never change sessions, queues or simulation state.
# Dictionaries contain IDs mapped to true when the user has hidden them.
static func session_visible(hidden_sessions: Dictionary, key: String) -> bool:
	return not bool(hidden_sessions.get(key, false))


static func resident_visible(hidden_residents: Dictionary, resident_id: String) -> bool:
	return not bool(hidden_residents.get(resident_id, false))


# The current lease supplies the key; an old preference must not stand in for a lease.
static func lease_cue_visible(hidden_sessions: Dictionary, hidden_residents: Dictionary, resident_id: String, lease_key: String) -> bool:
	return not lease_key.is_empty() and resident_visible(hidden_residents, resident_id) and session_visible(hidden_sessions, lease_key)
