extends RefCounted

const WalkableLand := preload("res://scripts/idle_game/idle_walkable_land.gd")
const PropLayout := preload("res://scripts/idle_game/idle_prop_layout.gd")
const DIRECTIONS := 16
const MIN_DISTANCE := 22.0
const MAX_DISTANCE := 108.0


# Interest is a world position. Pass Vector2.INF when nothing nearby draws attention.
static func choose(origin: Vector2, heading: Vector2, interest: Vector2, mode: String,
		blockers: Array, seed_value: int, radius: float) -> Vector2:
	if not WalkableLand.allows_segment(origin, origin, mode, radius):
		return Vector2.INF

	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var forward := heading.normalized() if heading.is_finite() else Vector2.ZERO
	var toward_interest := origin.direction_to(interest) if interest.is_finite() else Vector2.ZERO
	var preferred := forward + toward_interest * 1.5
	var angle := random.randf_range(0.0, TAU)
	if not preferred.is_zero_approx():
		angle = preferred.angle() + random.randf_range(-PI / 3.0, PI / 3.0)

	var expanded_blockers: Array[Rect2] = []
	for rect: Rect2 in blockers:
		expanded_blockers.append(rect.grow(radius))

	var leg_length := random.randf_range(MAX_DISTANCE * 0.45, MAX_DISTANCE)
	for index in range(DIRECTIONS):
		var offset := float((index + 1) >> 1) * (1.0 if index % 2 == 0 else -1.0)
		var direction := Vector2.from_angle(angle + TAU * offset / DIRECTIONS)
		for distance: float in [leg_length, MIN_DISTANCE]:
			var candidate := origin + direction * distance
			if not WalkableLand.allows_segment(origin, candidate, mode, radius):
				continue
			if expanded_blockers.any(func(rect: Rect2) -> bool:
				return PropLayout.segment_intersects_rect(origin, candidate, rect)):
				continue
			return candidate
	return Vector2.INF
