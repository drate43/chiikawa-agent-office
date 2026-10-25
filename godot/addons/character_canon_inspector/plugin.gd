@tool
extends EditorPlugin

const InspectorPanel = preload("res://addons/character_canon_inspector/inspector_panel.gd")

var panel: Control


func _enter_tree() -> void:
	panel = InspectorPanel.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(panel)
	panel.hide()


func _exit_tree() -> void:
	if is_instance_valid(panel):
		panel.queue_free()


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(panel):
		panel.visible = visible


func _get_plugin_name() -> String:
	return "Canon Inspector"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_editor_theme().get_icon("Node", "EditorIcons")
