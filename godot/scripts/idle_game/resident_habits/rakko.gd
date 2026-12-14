extends "res://scripts/idle_game/resident_habits/profile.gd"

const DRIVE_STYLE := "긴 길이나 비 오는 날에는 차를 천천히 몰며 체력을 아껴요. 가까이 친구가 있거나 길가의 흔적을 살필 때는 걸으며 주위를 둘러봐요."


func _init() -> void:
	id = "rakko"
	personality = "친구에게 방향을 알려 주고, 친구와 디저트를 나눌 때는 표정이 풀려요."
	outing_style = "여유가 있으면 숲에 흔적을 살피러 가요. 방금 숲을 살폈다면 다른 외곽 길을 둘러봐요."
	traffic_style = "길이 붐빌수록 먼저 옆으로 비켜 통로를 열어요. 한 명이 지나가는 동안은 잠깐 기다려도 좋아요."
	cooldown = 155.0
	motions = [
		Motion.new("quiet_read", Motion.Kind.STUDY, ["bookshop_visit", "exam_study", "river_lookout", "rest"],
			"차분한 독서", "헌책방에 들르거나 한숨 돌릴 때",
			"작은 파란 책을 양손에 들고 한 장씩 차분하게 넘겨요.",
			"clip_rakko_v1_read_S",
			[310, 190, 220, 170, 250, 210, 160, 320]),
		Motion.new("mentor", Motion.Kind.SOCIAL,
			["forest_observe", "east_walk", "event_walk", "river_lookout", "meadow_rest", "rest"],
			"길 알려 주기", "쉼터나 산책길에 친구가 있을 때",
			"주위를 한 번 살핀 뒤 한 손으로 갈 방향을 짚어 줘요.",
			"clip_rakko_v1_mentor_S",
			[200, 140, 180, 250, 310, 150, 130, 180]),
		Motion.new("parfait", Motion.Kind.SNACK, ["snack_basket"],
			"파르페 한입", "간식 바구니 앞에서 둘이 나눠 먹을 때",
			"파르페를 한 숟갈 떠서 눈을 감고 천천히 음미해요.",
			"clip_rakko_v1_dessert_S",
			[400, 190, 180, 350, 620, 170, 200, 470]),
		Motion.new("cake_fork", Motion.Kind.SNACK, ["snack_basket"],
			"케이크 한 조각", "간식 바구니 앞에서 둘이 나눠 먹을 때",
			"케이크를 포크로 한입 뜨자 굳은 표정이 풀려요.",
			"res://assets/candidates/v2_personal_motion/rakko.png",
			[230, 200, 150, 140, 210, 180, 200, 190, 330, 380, 160, 210]),
	]
