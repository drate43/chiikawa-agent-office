# 마을 러프 시안 v1

- 파일: [`rough.png`](rough.png) — 2143×734 RGB PNG, SHA-256 `834e7b579f0b1913428792e253e92a20aaee24025e586512d5ae473d3c2b37b0`.
- 제작: Codex 내장 이미지 생성 도구 1회. 현재 Godot 전체 지도 화면과 공식 라이선스 게임 Chiikawa Pocket의 공개 화면을 참고했습니다. 후자는 화면 색·밀도의 보조 참고이며 원작 지리의 증거가 아닙니다.
- 표현: 연녹색 지면, 느슨한 생활길, 둥근 나무와 작은 생활 소품, 외곽의 위험 공간, 동쪽 물터. 기존의 뾰족 지붕 판타지 마을 시안은 참조하지 않았습니다.
- 확인: PNG 형식·크기·SHA-256 확인. RGB 시안이며 투명한 런타임 배경 레이어가 아닙니다.
- 미확인: 원작 만화·애니메이션의 실제 배경 장면과 형태별 대조, `village_layout.tres` 좌표 및 활동 구역과 정확한 일치, 세 캐릭터와 같은 배율에서의 시각 비교.

**상태: 비교용 러프 후보로 보존.** 이 이미지에는 기존 지도와 좌표가 다른 길·집·나무·물터가 포함되어 이중 윤곽이 생겼습니다. 현재 Godot PoC는 이 시안 대신 [지면 전용 후보](../village_ground_v1/REPORT.md)를 표시합니다. 고증 승인이나 릴리스 등록 전입니다. 단계별 제작 절차는 [`VILLAGE_CANON_RESEARCH.md`](../../../../docs/VILLAGE_CANON_RESEARCH.md)를 따릅니다.

- 검증: `godot --headless --path godot --fixed-fps 60 --script res://tests/test_world.gd`에서 `WORLD PASS`. 실제 Godot GUI의 `test_mock_village_demo.gd`에서 `MOCK VILLAGE DEMO PASS`와 1280×720 [화면 캡처](../../../../docs/images/captures/world/concepts/village-rough-v1-gui.png)를 확보했습니다. Live Worker 입력은 시험하지 않았습니다.
- 시각적 한계: 위 캡처는 이 러프를 22%로 겹쳐 그렸던 **교체 전** 화면입니다. 그림의 길·나무·집·물터가 기존 지도와 정확히 겹치지 않았습니다.
