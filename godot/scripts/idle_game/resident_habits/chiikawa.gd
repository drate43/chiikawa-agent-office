extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "chiikawa"
	personality = "낯선 곳에서는 조심해요. 조용한 자리에서는 풀뽑기 검정을 공부하고, 하치와레와 우사기를 만나면 수줍게 다가가요."
	outing_style = "일을 마치고 피곤하면 조용한 풀밭에서 쉬어요. 기운이 나면 가까운 산책길이나 친구와 함께할 일을 찾아요."
	traffic_style = "마주 오는 친구가 있으면 수줍게 멈춰 먼저 보내요. 친구도 멈춰 있으면 살짝 옆으로 비켜요."
	cooldown = 130.0
	motions = [
		Motion.new("workbook", Motion.Kind.STUDY, ["rest", "meadow_rest", "exam_study"],
			"한 줄씩 짚기", "공부 자리나 초원에서 쉴 때",
			"초록 문제집을 펴고 한 줄씩 짚다가 입을 살짝 벌려요.",
			"clip_studying_S",
			[340, 190, 200, 440, 560, 140, 200, 440]),
		Motion.new("little_dance", Motion.Kind.LEISURE, ["meadow_rest", "river_lookout", "southeast_rest", "rest"],
			"들썩들썩 춤", "풀밭이나 강가에서 한숨 돌릴 때",
			"두 눈을 감고 손을 번갈아 올려요. 어깨가 리듬을 타고 들썩여요.",
			"clip_celebrating_S",
			[210, 140, 180, 140, 200, 140, 190, 270]),
		Motion.new("shy_greeting", Motion.Kind.SOCIAL,
			["east_walk", "event_walk", "explore_walk", "river_lookout", "rest", "meadow_rest"],
			"수줍은 인사", "산책길이나 쉼터에서 친구를 만났을 때",
			"두 손을 살짝 모은 채 눈을 꼭 감고 고개를 숙여요.",
			"clip_canon_friend_S",
			[160, 120, 120, 160, 310, 150, 110, 210]),
		Motion.new("ribbon_hug", Motion.Kind.LEISURE, ["meadow_rest", "southeast_rest", "rest"],
			"쿠키 선물 준비", "풀밭에 앉아 쉬는 동안",
			"파란 리본을 펼쳐 쿠키 봉투에 묶고 두 손으로 꼭 안아요.",
			"res://assets/candidates/v2_personal_motion/chiikawa.png",
			[240, 180, 220, 230, 270, 360, 200, 190, 270, 400, 190, 300]),
	]
