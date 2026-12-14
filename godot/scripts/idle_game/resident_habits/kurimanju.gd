extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "kurimanju"
	personality = "한적한 곳에 자리를 잡고 안주를 한입 먹고 한 모금 마셔요. 마신 직후에만 길게 숨을 내쉬고 시사의 질문에는 귀를 기울여요."
	outing_style = "안주와 술을 챙겨 한적한 강변이나 풀밭으로 가요. 숙취가 있으면 재첩국으로 속을 풀어요. 충분히 쉬었다면 느긋하게 걸어요."
	traffic_style = "걷던 주민이 지나가도록 느긋하게 기다려요. 상대가 서 있다면 여유 있게 돌아가요."
	cooldown = 105.0
	motions = [
		Motion.new("cup", Motion.Kind.ROADSIDE_SNACK, ["rest", "snack_basket"],
			"캔 기울이기", "쉼터에 앉거나 간식을 나눌 때",
			"주황색 캔을 기울여 한 모금 마시고 얼굴을 잔뜩 찡그려요.",
			"clip_kurimanju_v1_sip_S",
			[440, 280, 230, 370, 190, 360, 520, 440], {5: "캬아~", 6: "캬아~"}),
		Motion.new("shiitake", Motion.Kind.ROADSIDE_SNACK, ["meadow_rest"],
			"표고버섯 구이", "풀밭에서 한잔할 때",
			"한 손에 작은 팬을 들고 다른 손으로 구운 표고버섯을 집어 먹어요. 풀밭에서는 이어서 캔을 들어요.",
			"clip_eating_S",
			[350, 180, 145, 210, 240, 190, 260, 370]),
		Motion.new("nibble", Motion.Kind.ROADSIDE_SNACK, ["river_lookout", "meadow_rest"],
			"곤약 꼬치 한입", "강가나 풀밭에서 쉴 때",
			"꼬치 손잡이를 쥐고 맨 위의 곤약을 빼 먹어요. 강가나 풀밭에서는 한 모금 마셔요.",
			"clip_kurimanju_v1_snack_S",
			[200, 140, 170, 250, 260, 200, 190, 270]),
		Motion.new("clam_soup", Motion.Kind.ROADSIDE_SNACK, ["river_lookout"],
			"재첩국 한 모금", "강가에 도착해 쉬고 있을 때",
			"재첩 껍데기를 두 손으로 받쳐 들고 국물을 마셔요.",
			"clip_kurimanju_v1_shell_S",
			[380, 230, 160, 290, 260, 230, 195, 420]),
		Motion.new("deep_breath", Motion.Kind.STROLL, ["east_walk", "event_walk", "explore_walk", "river_lookout"],
			"잠시 숨 고르기", "강가나 산책길에 잠시 멈췄을 때",
			"가던 길을 잠깐 멈추고 한 손을 내밀어요.",
			"clip_kurimanju_v1_signature_reaction_S",
			[150, 130, 150, 170, 320, 240, 140, 190]),
		Motion.new("stump_snack", Motion.Kind.ROADSIDE_SNACK, ["southeast_rest"],
			"그루터기에서 한잔", "남동쪽 풀밭에서 쉴 때",
			"그루터기에 앉아 빨간 포장을 벗긴 안주를 베어 물고, 반대쪽 손의 은색 캔을 기울여요.",
			"res://assets/candidates/v2_personal_motion/kurimanju_stump.png",
			[420, 200, 260, 310, 590, 270, 500, 270, 300, 340, 290, 470],
			{8: "캬아~", 9: "캬아~"}),
		Motion.new("sausage_sip", Motion.Kind.ROADSIDE_SNACK,
			["meadow_rest", "snack_basket", "rest", "east_walk", "event_walk", "explore_walk", "river_lookout"],
			"소시지와 한 모금", "길가나 쉼터에 앉거나 간식을 나눌 때",
			"소시지를 한입 베어 물고 다른 손에 든 주황색 캔을 기울여요.",
			"res://assets/candidates/v2_personal_motion/kurimanju.png",
			[240, 160, 160, 210, 170, 230, 290, 180, 370, 430, 200, 240],
			{8: "캬아~", 9: "캬아~"}, 1, ["east_walk", "event_walk", "explore_walk"]),
	]
