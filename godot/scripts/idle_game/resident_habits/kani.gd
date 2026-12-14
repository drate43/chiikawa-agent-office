extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "kani"
	personality = "헌책방에서는 손님에게 책을 보여주고, 한가하면 읽던 책에 책갈피를 꽂아요. 모몽가가 다가오면 책을 덮고 반겨요."
	outing_style = "잠깐 여유가 나면 헌책방 근처에서 가볍게 산책해요. 산책 친구가 기다리면 만나러 가요."
	traffic_style = "산책 친구가 오면 나란히 지나갈 자리를 내줘요. 여럿이 오면 잠깐 기다렸다가 움직여요."
	cooldown = 115.0
	motions = [
		Motion.new("reading", Motion.Kind.STUDY, ["bookshop_visit", "rest", "meadow_rest"],
			"헌책 읽기", "헌책방에 들르거나 풀밭에서 쉴 때",
			"파란 책을 펼치고 한쪽 손으로 책장을 살그머니 넘겨요.",
			"clip_kani_v1_book_S",
			[290, 260, 450, 180, 290, 310, 160, 560]),
		Motion.new("sort_books", Motion.Kind.STUDY, ["bookshop_visit", "exam_study"],
			"책 더미 정리", "헌책방이나 공부 자리에 들렀을 때",
			"분홍색과 연두색 책 위에서 파란 책을 꺼내 표지를 보여 줘요.",
			"clip_kani_v1_sort_books_S",
			[210, 180, 240, 180, 200, 170, 190, 260]),
		Motion.new("rice_ball", Motion.Kind.SNACK, ["snack_basket"],
			"주먹밥 한입", "간식 바구니 앞에서 둘이 나눠 먹을 때",
			"주먹밥을 두 손으로 감싸 쥐고 눈을 감은 채 한입 베어 물어요.",
			"clip_kani_v1_rice_ball_S",
			[280, 130, 130, 190, 340, 230, 140, 210]),
		Motion.new("bookmark_hug", Motion.Kind.STUDY, ["meadow_rest", "bookshop_visit", "southeast_rest", "rest"],
			"책갈피 꽂기", "헌책방이나 풀밭에서 책을 볼 때",
			"작은 책에 책갈피를 끼우고 두 팔로 꼭 안아요.",
			"res://assets/candidates/v2_personal_motion/kani.png",
			[270, 190, 160, 220, 240, 270, 210, 210, 250, 390, 170, 220]),
	]
