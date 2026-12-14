extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "momonga"
	personality = "관심받는 걸 좋아해요. 봐 주는 친구가 있으면 볼을 감싸고 쓰다듬어 달라고 해요. 카니를 보면 먼저 다가가요."
	outing_style = "관심을 받고 싶을 때는 친구를 만나러 가요. 혼자라면 동쪽 길이나 들판을 돌아봐요."
	traffic_style = "산책 친구가 다가오면 잠깐 멈춰 관심을 끌어요. 다른 주민들까지 모이면 빈 쪽으로 비켜요."
	cooldown = 135.0
	motions = [
		Motion.new("cheeks", Motion.Kind.SOCIAL, ["rest", "explore_walk", "east_walk", "event_walk"],
			"볼에 손 얹기", "쉬거나 산책할 때 누군가 다가오면",
			"양 볼에 차례로 손을 얹고 귀여운 표정을 지어요.",
			"clip_momonga_v1_cute_pose_S",
			[220, 120, 180, 330, 550, 150, 210, 390]),
		Motion.new("tail_sway", Motion.Kind.LEISURE, ["river_lookout", "meadow_rest"],
			"꼬리 살랑", "강가나 초원에 머물 때",
			"한쪽 앞발을 볼 옆에 들고 풍성한 꼬리를 흔들어요.",
			"clip_momonga_v1_tail_S",
			[220, 130, 170, 140, 220, 140, 180, 240]),
		Motion.new("rice_plate", Motion.Kind.SNACK, ["snack_basket"],
			"볶음밥 덥석", "간식 바구니 앞에서 둘이 나눠 먹을 때",
			"볶음밥 접시를 입에 바짝 대고 두 번 연달아 먹어요.",
			"clip_eating_S",
			[200, 110, 220, 110, 220, 160, 120, 220]),
		Motion.new("head_pat", Motion.Kind.SOCIAL, ["east_walk", "event_walk", "meadow_rest", "river_lookout", "rest"],
			"쓰다듬어 줘", "쉬거나 산책할 때 누군가 다가오면",
			"머리를 쓱 내밀고 꼬리를 흔들며 쓰다듬어 주길 기다려요.",
			"res://assets/candidates/v2_personal_motion/momonga.png",
			[180, 140, 180, 150, 220, 210, 230, 170, 170, 330, 160, 210]),
	]
