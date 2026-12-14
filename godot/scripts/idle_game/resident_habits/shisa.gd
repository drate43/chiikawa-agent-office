extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "shisa"
	personality = "라멘 가게에서는 손님을 먼저 챙기고 그릇을 닦아요. 틈이 나면 검정 공부를 하고 쿠리만쥬가 한잔할 때 술 자격증을 물어봐요."
	outing_style = "기운이 있을 때는 먼저 일거리를 찾아요. 일을 마치고 쉬고 싶으면 강가에 들러요."
	traffic_style = "가게에서 손님을 맞을 때처럼 다가오는 주민에게 길을 내줘요. 차례를 기다리는 주민 옆에서는 서두르지 않아요."
	cooldown = 125.0
	motions = [
		Motion.new("study", Motion.Kind.EXAM, ["exam_study"],
			"검정 공부", "검정 공부 자리에 도착했을 때",
			"책을 펼쳐 두 손으로 받치고 한 장씩 읽어요.",
			"clip_shisa_v1_study_S",
			[400, 180, 310, 160, 440, 220, 210, 420]),
		Motion.new("wave", Motion.Kind.SOCIAL,
			["east_walk", "explore_walk", "event_walk", "river_lookout", "meadow_rest", "rest"],
			"반가운 손인사", "산책길이나 쉼터에서 친구를 만났을 때",
			"한 손은 가슴 앞에 모으고 다른 손을 높이 들어 인사해요.",
			"clip_shisa_v1_signature_reaction_S",
			[150, 110, 130, 150, 290, 150, 120, 190]),
		Motion.new("bowl_polish", Motion.Kind.COUNTER, ["ramen_help"],
			"그릇 닦기", "라멘 가게에서 일을 도울 때",
			"천으로 그릇을 닦고 반짝이는지 눈앞에 들어 살펴봐요.",
			"res://assets/candidates/v2_personal_motion/shisa.png",
			[220, 130, 190, 150, 140, 140, 150, 170, 200, 370, 190, 210]),
		Motion.new("bowl_serve", Motion.Kind.COUNTER, ["ramen_help"],
			"라멘 내기", "라멘 가게에서 일을 도울 때",
			"흰 수건을 두르고 두 손으로 라멘 그릇을 조심스럽게 들어요.",
			"clip_shisa_v1_serve_S",
			[220, 140, 160, 160, 330, 170, 160, 250]),
	]
