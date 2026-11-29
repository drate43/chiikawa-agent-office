extends RefCounted

# Keep lower HUD targets stationary and clickable while a resident passes behind them.
# Approaching the target with a pointer or keyboard restores its normal appearance.
const OVERLAP_ALPHA := 0.12
const POINTER_MARGIN := 12.0


static func refresh(viewport: Viewport, residents: Array, controls: Array) -> void:
	var bodies: Array[Rect2] = []
	for actor: Node2D in residents:
		if actor.is_visible_in_tree():
			bodies.append(viewport.canvas_transform * actor.sprite_bounds())
	var mouse := viewport.get_mouse_position()
	for control: Control in controls:
		if not control.is_visible_in_tree():
			continue
		var rect := control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		var alpha := 1.0
		var upper := rect.get_center().y < viewport.get_visible_rect().size.y * 0.5
		if (not upper or control is Button) and not rect.grow(POINTER_MARGIN).has_point(mouse) and not control.has_focus():
			for body in bodies:
				if body.intersects(rect):
					if upper and _move_to_clear_edge(control, rect, viewport, bodies, mouse):
						break
					alpha = OVERLAP_ALPHA
					break
		control.modulate.a = alpha


# Use the spare end of this row and keep the new target stable until the next layout.
static func _move_to_clear_edge(button: Button, rect: Rect2, viewport: Viewport, bodies: Array[Rect2], mouse: Vector2) -> bool:
	var candidate := rect
	candidate.position.x = viewport.get_visible_rect().end.x - rect.size.x - 12.0
	if candidate.position.x <= rect.position.x or candidate.grow(POINTER_MARGIN).has_point(mouse):
		return false
	for body in bodies:
		if body.intersects(candidate):
			return false
	for sibling in button.get_parent().get_children():
		if sibling is Control and sibling != button and sibling.is_visible_in_tree():
			if candidate.intersects(sibling.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, sibling.size)):
				return false
	var parent := button.get_parent_control()
	button.position += parent.get_global_transform_with_canvas().affine_inverse().basis_xform(candidate.position - rect.position)
	return true
