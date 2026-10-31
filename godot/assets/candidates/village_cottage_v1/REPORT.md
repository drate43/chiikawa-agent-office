# 마을 주거지 집 첫 적용 후보

- 원본 `source.png`: 1261×1247 RGBA PNG, SHA-256 `8f99162b734cdb60f898a4862b44b18b1fca8b6a36b4b81da2b3f8a70af581ef`.
- 입력: 현재 게임의 주거지 화면 `docs/images/captures/world/riverside/task70-resident-village.png`. 공식 원작 배경 자료가 아니며 공식 디자인으로 승인하지 않았습니다.
- 이전 시험 위치: `godot/scripts/village_art.gd`의 기존 주거지 왼쪽 집 한 채. 원본 이미지를 수정하지 않고 96×95 월드 픽셀로 표시했습니다. 원작 고증 조사 전에 연결한 것이어서 런타임 사용을 해제했습니다.
- 시험 당시 Godot GUI 화면: `gui_preview.png`. 두 집의 화면 크기를 비교할 수 있으나, 이 화면은 **현재 런타임 상태가 아닙니다**.
- 검증: `godot --headless --path godot --fixed-fps 60 --script res://tests/test_world.gd` 통과. `test_resident_slots_gui.gd`는 첫 화면을 저장한 뒤 기존 주민 산책 조건에서 실패했으므로 해당 전체 GUI 시나리오는 PASS가 아닙니다.

**상태:** 원작 근거 없는 로컬 마을 PoC 후보로 보관합니다. `godot/assets/generated/`에 넣지 않았고 현재 Godot 런타임이나 앱 릴리스에서 사용하지 않습니다.
