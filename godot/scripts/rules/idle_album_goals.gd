extends RefCounted

const Garden := preload("res://scripts/rules/idle_garden_rules.gd")
const PAIR_TARGET := 3


# The two discoveries, completed pair counts and reunion survive replanting.
# The meal belongs to this crop only, and is never inferred from the cycle number.
static func next_scene(state: Dictionary, garden: Dictionary, seen: Dictionary,
		pair_count: int, reunited: bool) -> String:
	if state.variant != "" and not state.meal_served:
		return garden.scene_ids[state.variant]
	for variant: String in garden.variants:
		var scene: String = garden.scene_ids[variant]
		if int(seen.get(scene, 0)) == 0:
			return scene
	if not reunited:
		return "snack_share"
	if pair_count < PAIR_TARGET:
		return "friends_greet"
	return ""


static func return_hint(state: Dictionary, garden: Dictionary, materials: int,
		seen: Dictionary, pair_count: int, reunited: bool) -> String:
	if state.meal_prepared:
		return "다음 장면 · 공동 식탁에 모이는 두 사람"
	if Garden.can_prepare_shared_meal(materials, state, garden):
		return "다음 선택 · 공동 식탁 차리기"
	if not state.meal_served:
		return ""
	var scene := next_scene(state, garden, seen, pair_count, reunited)
	if scene == "snack_share":
		return "다음 장면 · 간식을 나눈 두 사람의 그늘막 재회"
	if scene == "friends_greet":
		return "다음 장면 · 새로운 짝의 동행 (%d/%d쌍)" % [pair_count, PAIR_TARGET]
	if scene.is_empty():
		return ""
	var variant := scene.trim_prefix("garden_")
	if Garden.can_plant(variant, materials, state, true, garden):
		return "다음 선택 · %s 심기" % ("꽃" if variant == "flower" else "열매")
	return ""
