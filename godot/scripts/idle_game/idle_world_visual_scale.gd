extends RefCounted

# Furniture retains its authored dimensions. Align the painted surface to the user's feet.
const TABLETOP_RISE := 40.0


static func tabletop_destination(size: Vector2, surface: Vector2, surface_uv_y: float) -> Rect2:
	return Rect2(surface - size * Vector2(0.5, surface_uv_y), size)
