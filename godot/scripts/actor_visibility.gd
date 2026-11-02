extends Node

# Per-key show/hide of actors, runtime only (session keys change every run). Hiding only stops
# drawing the actor and its label/bubble; movement, behavior, registry, slots, overview and the
# attention notice are untouched. Camera tour/group, minimap and Live list ask this module.
var world
var hidden := {}


func is_hidden(key: String) -> bool:
	return hidden.has(key)


func is_actor_hidden(actor: Node) -> bool:
	for index in range(world.agents.size()):
		if world.agents[index] == actor: # typed array: find() rejects resident Node2D
			return hidden.has(world.actor_keys[index])
	var key = world.resident_manager.orca_residents.find_key(actor)
	return key != null and hidden.has(key)


func set_hidden(key: String, value: bool) -> void:
	if value:
		hidden[key] = true
	else:
		hidden.erase(key)
	apply()
	if world.monitor_panel != null:
		world.overview.refresh_monitor()


func toggle(key: String) -> void:
	set_hidden(key, not hidden.has(key))


# Idempotent. Run every frame because slots re-key actors and the house interior shows residents again.
func apply() -> void:
	for key in hidden.keys():
		if not world.registry.records.has(key):
			hidden.erase(key)
	for index in range(world.agents.size()):
		world.agents[index].visible = not hidden.has(world.actor_keys[index]) and not world.ramen_visits.seated(index)
	for key in world.resident_manager.orca_residents:
		world.resident_manager.orca_residents[key].visible = not hidden.has(key) and not world.house_interior.owns(key)


func _process(_delta: float) -> void:
	if not hidden.is_empty():
		apply()


# V toggles the selected agent. Same focus rule as T/G: only while no other control has focus.
func handle_unhandled_input(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V):
		return false
	var focus_owner := get_viewport().gui_get_focus_owner()
	if world.control_panel.controls_help.visible or (focus_owner != null and focus_owner != world.monitor_panel.agent_list):
		return true
	var key: String = world.monitor_panel.selected_key
	if world.registry.records.has(key):
		toggle(key)
		world.status_label.text = "에이전트 숨김 · V: 다시 표시" if hidden.has(key) else "에이전트 표시 · V: 숨기기"
	get_viewport().set_input_as_handled()
	return true
