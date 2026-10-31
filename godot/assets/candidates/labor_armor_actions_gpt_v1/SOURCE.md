# 노동 갑옷 단계 포즈 후보

공식 정면 참고를 기준으로 기본 자세를 정렬하고, 내장 image_gen으로 서류 확인·게시판 안내·보수 주머니 전달 포즈를 각각 생성했습니다. 기본 자세는 공식 참고의 로컬 가공본이며 새 세 포즈는 게임용 재구성(`inspired`)입니다. 모두 로컬 미승인 후보이며 배포 승인 에셋이 아닙니다.

원본은 `references/local/armor/`와 `art/characters/labor_armor/<pose>_gpt_v1/source.png`에 보존했습니다. `manifest.json`에 참고·입력·출력 경로와 SHA-256을 기록했습니다. 후처리는 알파64 미만 잔여 픽셀 제거, 비율 유지 축소, 128px 캔버스에 118px 신장·발바닥126px 정렬입니다.

`village_layout.tres`의 labor_armor 항목이 포즈 경로의 원본입니다. `staff_npcs.gd`는 비활동 중 8초 주기의 마지막2초에 서류 자세, 승인·작업 안내 때 안내 자세, 보수 도착 때 주머니 자세를 사용하고 기본 자세로 돌아갑니다. 에이전트 기록·상태는 변경하지 않습니다.

세 생성 원본과 contact.png에서 팔다리 수·투구·실루엣·투명도·정렬을 확인했습니다. `test_staff_pose_actions.gd`가 서류·안내·보수·복귀·NPC 격리를 검사합니다. 마을 전체 GUI의 그림체 일관성은 별도 화면 확인 대상입니다. 생성 요청은 [PROMPTS.md](PROMPTS.md)에 있습니다.
