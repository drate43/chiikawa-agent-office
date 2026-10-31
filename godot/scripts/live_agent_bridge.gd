extends Node

signal session_update(session: Dictionary)
signal snapshot_received(active_keys: Array)
signal orca_snapshot_received(runs: Array, connection: String)
signal orca_history_received(history: Dictionary)
signal connection_changed(connected: bool)

const TOKEN_FILE := "res://.agent_bridge_token"
const INBOUND_BUFFER_SIZE := 128 * 1024

var socket := WebSocketPeer.new()
var retry_clock := 0.0
var was_open := false


func _init() -> void:
	socket.inbound_buffer_size = INBOUND_BUFFER_SIZE


static func bridge_endpoint() -> String:
	var port := OS.get_environment("CHIIKAWA_BRIDGE_PORT")
	return "127.0.0.1:%s" % (port if not port.is_empty() else "8765")


static func token_file_path() -> String:
	var configured := OS.get_environment("CHIIKAWA_BRIDGE_TOKEN_PATH")
	return configured if not configured.is_empty() else TOKEN_FILE


func _process(delta: float) -> void:
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not was_open:
			was_open = true
			connection_changed.emit(true)
		while socket.get_available_packet_count() > 0:
			var message: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if typeof(message) != TYPE_DICTIONARY:
				continue
			if message.get("type") == "session" and typeof(message.get("session")) == TYPE_DICTIONARY:
				session_update.emit(message["session"])
			elif message.get("type") == "snapshot":
				var keys: Array = []
				for session in message.get("sessions", []):
					if typeof(session) == TYPE_DICTIONARY:
						keys.append(String(session.get("key", "")))
				snapshot_received.emit(keys)
				for session in message.get("sessions", []):
					if typeof(session) == TYPE_DICTIONARY:
						session_update.emit(session)
				if typeof(message.get("orcaRuns")) == TYPE_ARRAY:
					orca_snapshot_received.emit(message["orcaRuns"], String(message.get("orcaConnection", "disconnected")))
				if typeof(message.get("orcaHistory")) == TYPE_DICTIONARY:
					orca_history_received.emit(message["orcaHistory"])
			elif message.get("type") == "orca_snapshot" and typeof(message.get("runs")) == TYPE_ARRAY:
				orca_snapshot_received.emit(message["runs"], String(message.get("connection", "disconnected")))
				if typeof(message.get("orcaHistory")) == TYPE_DICTIONARY:
					orca_history_received.emit(message["orcaHistory"])
	else:
		if was_open:
			was_open = false
			connection_changed.emit(false)
		retry_clock -= delta
		var token_path := token_file_path()
		if state == WebSocketPeer.STATE_CLOSED and retry_clock <= 0.0 and FileAccess.file_exists(token_path):
			retry_clock = 2.0
			var token := FileAccess.get_file_as_string(token_path).strip_edges()
			if not token.is_empty():
				socket = WebSocketPeer.new()
				socket.inbound_buffer_size = INBOUND_BUFFER_SIZE
				socket.handshake_headers = PackedStringArray(["Authorization: Bearer " + token])
				socket.connect_to_url("ws://%s/stream" % bridge_endpoint())
