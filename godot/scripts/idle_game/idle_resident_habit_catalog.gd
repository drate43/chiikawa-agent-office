extends RefCounted

# Local presentation of observed character traits. Phase timing and locations are V2 choices.
# A beat is [animation, existing frame index, seconds, optional cue].
const HABITS := {
	"kurimanju": {
		"actions": ["rest", "meadow_rest", "southeast_rest", "snack_basket"],
		"cooldown": 105.0,
		"beats": [
			["kurimanju_sip", 0, 0.45],
			["kurimanju_sip", 1, 0.6],
			["kurimanju_sip", 2, 0.32],
			["kurimanju_sip", 3, 0.26],
			["kurimanju_sip", 4, 0.53],
			["kurimanju_sip", 5, 0.45],
		],
	},
	"chiikawa": {
		"actions": ["rest", "meadow_rest", "exam_study"],
		"cooldown": 130.0,
		"beats": [
			["clip_studying_S", 0, 0.45], ["clip_studying_S", 1, 0.4],
			["clip_studying_S", 2, 0.25], ["clip_studying_S", 3, 0.6],
			["clip_studying_S", 4, 0.45],
		],
	},
	"hachiware": {
		"actions": ["rest", "river_lookout", "meadow_rest", "southeast_rest"],
		"cooldown": 145.0,
		"beats": [
			["sing", 0, 0.4], ["sing", 1, 0.45, "♪"],
			["sing", 2, 0.55, "♪"], ["sing", 3, 0.55, "♪"],
			["sing", 0, 0.35],
		],
	},
	"usagi": {
		"actions": ["explore_walk", "east_walk", "event_walk"],
		"cooldown": 150.0,
		"beats": [
			["clip_usagi_unique_01_S", 0, 0.27], ["clip_usagi_unique_01_S", 1, 0.23],
			["clip_usagi_unique_01_S", 2, 0.23],
			["clip_usagi_unique_01_S", 3, 0.23, "야하!"],
			["clip_usagi_unique_01_S", 4, 0.38],
		],
	},
	"shisa": {
		"actions": ["rest", "exam_study", "river_lookout"],
		"cooldown": 125.0,
		"beats": [
			["clip_shisa_v1_study_S", 0, 0.5], ["clip_shisa_v1_study_S", 1, 0.42],
			["clip_shisa_v1_study_S", 2, 0.35], ["clip_shisa_v1_study_S", 3, 0.42],
			["clip_shisa_v1_study_S", 4, 0.45],
		],
	},
	"kani": {
		"actions": ["bookshop_visit", "rest", "meadow_rest"],
		"cooldown": 115.0,
		"beats": [
			["clip_kani_v1_book_S", 0, 0.55], ["clip_kani_v1_book_S", 1, 0.45],
			["clip_kani_v1_book_S", 2, 0.28], ["clip_kani_v1_book_S", 3, 0.55],
		],
	},
	"rakko": {
		"actions": ["snack_basket", "rest", "river_lookout", "southeast_rest"],
		"cooldown": 155.0,
		"beats": [
			["coffee", 0, 0.5], ["coffee", 1, 0.55],
			["coffee", 2, 0.65], ["coffee", 3, 0.55],
		],
	},
	"momonga": {
		"actions": ["rest", "explore_walk", "east_walk", "event_walk"],
		"cooldown": 135.0,
		"nearby_observer": true,
		"beats": [
			["clip_momonga_v1_cute_pose_S", 0, 0.35], ["clip_momonga_v1_cute_pose_S", 1, 0.55],
			["clip_momonga_v1_cute_pose_S", 2, 0.35], ["clip_momonga_v1_cute_pose_S", 3, 0.55],
		],
	},
}

const RUNTIME_SHEETS := {
	"sing": ["res://assets/candidates/ambient_hachiware_sing_20261031/sheet.png", 77.0 / 80.0],
	"coffee": ["res://assets/candidates/ambient_rakko_coffee_20261029/sheet.png", 1.0],
}
