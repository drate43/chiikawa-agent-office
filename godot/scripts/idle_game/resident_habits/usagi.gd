extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "usagi"
	personality = "호기심이 많고 힘이 넘쳐요. 탁 트인 길에서는 뛰고, 신나는 모임에서는 춤을 춰요. 푸딩이 보이면 크게 떠먹어요."
	outing_style = "기운이 넘치면 들판을 뛰어다니거나 아직 안 가 본 바깥길을 탐험해요. 방금 걸어 본 곳은 피하고 싶어요."
	traffic_style = "빈 길이 보이면 기세 좋게 옆으로 빠져나가요. 좁은 틈으로는 끼어들지 않아요."
	cooldown = 150.0
	motions = [
		Motion.new("double_jump", Motion.Kind.STROLL, ["explore_walk", "east_walk", "event_walk"],
			"두 번 폴짝", "산책길에 잠시 멈췄을 때",
			"두 팔을 활짝 벌렸다가 두 번 연달아 뛰어요.",
			"clip_usagi_unique_03_S",
			[240, 100, 170, 100, 110, 100, 260, 210],
			{2: "야하!", 3: "야하!", 6: "우라!"}),
		Motion.new("quick_turn", Motion.Kind.STROLL, ["east_walk", "river_lookout", "rest"],
			"두리번두리번", "동쪽 길이나 강가에서 멈췄을 때",
			"눈을 크게 뜨고 이쪽저쪽으로 고개를 휙 돌려요.",
			"clip_usagi_unique_02_S",
			[180, 100, 170, 110, 120, 100, 190, 160]),
		Motion.new("flower_lift", Motion.Kind.STROLL, ["meadow_rest", "southeast_rest", "event_walk"],
			"꽃 번쩍", "초원이나 남동쪽 풀밭에 들렀을 때",
			"분홍 꽃을 번쩍 들어 올리고 입을 동그랗게 벌려요.",
			"clip_garden_look_local_S",
			[180, 130, 120, 140, 320, 200, 120, 230]),
		Motion.new("pudding_scoop", Motion.Kind.SNACK, ["snack_basket"],
			"푸딩 한입", "간식 바구니 앞에서 둘이 나눠 먹을 때",
			"푸딩을 커다랗게 한 숟갈 떠서 단숨에 입에 넣어요.",
			"res://assets/candidates/v2_personal_motion/usagi.png",
			[180, 120, 130, 140, 240, 100, 110, 270, 140, 210, 130, 230]),
		Motion.new("usagi_dance", Motion.Kind.SOCIAL, ["event_walk", "east_walk", "meadow_rest"],
			"우사기 춤", "치이카와나 하치와레와 산책길이나 초원에 멈췄을 때",
			"발을 모으고 한쪽 팔을 옆으로 휙 뻗었다가 바로 거둬요.",
			"res://assets/candidates/v2_personal_motion/usagi_dance.png",
			[67, 33, 100, 67, 33, 33, 67, 33, 100, 67, 33, 33],
			{2: "♪", 8: "♫"}, 4),
	]
