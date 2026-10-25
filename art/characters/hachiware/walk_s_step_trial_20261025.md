# 하치와레 정면 발 교대 포즈 시험 실패

- Orca Run: `run_89bb6a347591`; Antigravity Dispatch: `ctx_6a02098838e8` (`failed`)
- 입력: `references/local/hachiware/front_official.png`, `godot/assets/candidates/hachiware_actions_v2/raw/front_idle.png`
- 생성: Antigravity `generate_image` 1회. 원본 아티팩트는 `/Users/ymkim/Library/Application Support/orca/antigravity-chat/antigravity-acp/brain/83636fbe-fc33-40e0-a259-46ec32128eba/hachiware_left_step_1792857429949.jpg`입니다. 1024×1024 RGB JPEG이며 알파 채널이 없습니다. SHA-256: `be67b314ecfa6735b4c28e587fe43b2d0aa4fc3040c7736b3a0ff502eb3227ac`.
- 검수용 보존 파일: [rejected_left_step_20261025.jpg](walk/rejected_left_step_20261025.jpg). 생성 원본과 SHA-256이 같습니다. `art/`는 앱 릴리스에서 제외합니다.
- 판정: **신체 구조 실패**. 화면 오른쪽 하단의 발이 몸통과 자연스럽게 연결되지 않고 고리처럼 그려졌으며, 양쪽 귀 하단 외곽선도 끊겨 있습니다. 양팔을 옆으로 벌린 점은 개선됐지만 정상 보행 프레임으로 사용할 수 없습니다.
- 조치: 재생성을 중단했습니다. 이 원본은 PNG 후보로 승격하지 않았고 Godot 에셋·코드도 변경하지 않았습니다. 기술적 PNG 검수와 원작 고증 승인은 모두 미수행입니다.

첫 번째 정면 중립 후보의 검수 결과는 [generation_report.md](../../../godot/assets/candidates/hachiware_walk_s_test_20261025/generation_report.md)에 남겼습니다.
