extends "res://scripts/idle_game/resident_habits/profile.gd"


func _init() -> void:
	id = "hachiware"
	personality = "치이카와와 우사기에게 먼저 말을 걸어요. 함께 쉬면 기타로 노래를 들려주고, 경치가 좋으면 친구 사진을 찍어요."
	outing_style = "치이카와와 우사기 둘 다 가까운 친구예요. 만나서 함께 노는 걸 좋아해요. 혼자일 때는 강변이나 가까운 산책길에서 구경할 거리를 찾아요."
	traffic_style = "상대가 걷기 편하게 먼저 옆으로 비켜요. 여럿이 몰릴 때는 지나갈 차례를 기다려요."
	cooldown = 145.0
	motions = [
		Motion.new("guitar", Motion.Kind.LEISURE, ["river_lookout", "meadow_rest", "southeast_rest"],
			"기타 연주", "두 친구와 놀거나 강가나 풀밭에서 쉴 때",
			"작은 의자에 앉아 기타를 쳐요. 두 번째 소절에서는 눈을 감아요.",
			"clip_canon_leisure_S",
			[260, 160, 200, 350, 200, 170, 260, 480],
			{1: "♪", 2: "♪", 4: "♫", 5: "♫", 6: "♫"}),
		Motion.new("thinking", Motion.Kind.STROLL, ["east_walk", "explore_walk", "river_lookout", "rest"],
			"고개 갸웃", "강가나 산책길에서 잠시 쉴 때",
			"볼에 한 손을 대고 양옆을 살피다가 동그랗게 입을 벌려요.",
			"clip_hachiware_unique_02_S",
			[150, 140, 260, 130, 130, 160, 250, 190]),
		Motion.new("apple_offer", Motion.Kind.SNACK, ["snack_basket"],
			"사과 건네기", "간식 바구니 앞에서 친구에게 건넬 때",
			"빨간 사과를 내밀며 다른 한 손을 가볍게 흔들어요.",
			"clip_canon_share_S",
			[230, 140, 160, 200, 360, 160, 170, 280]),
		Motion.new("friend_photo", Motion.Kind.SOCIAL, ["rest", "east_walk", "event_walk", "river_lookout", "meadow_rest"],
			"친구 사진 찍기", "산책길이나 쉼터에 친구가 있을 때",
			"파란 끈이 달린 카메라로 친구를 찍고 사진을 확인해요.",
			"res://assets/candidates/v2_personal_motion/hachiware.png",
			[230, 140, 160, 180, 300, 120, 160, 230, 240, 380, 170, 230]),
	]
