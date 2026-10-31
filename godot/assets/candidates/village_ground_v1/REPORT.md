# 마을 지면 후보 v1

- 원본: [`ground.png`](ground.png), 2142×734 RGB PNG, SHA-256 `d41d3058c91a4de9642f8b79522c0fd062660f425ca87af72b83ac2e5fd11c79`.
- 제작: Codex 내장 이미지 도구로 [러프 시안](../village_rough_v1/REPORT.md)을 한 번 편집했습니다. 길·집·나무·물터·소품을 제거하고 연녹색 풀밭 질감만 남겼습니다. 공식 원작 배경 이미지는 아닙니다.
- 용도: 로컬 Godot PoC에서 기존 실제 길·구역·소품보다 뒤에 128px 지면 타일로 배치하는 질감입니다. 원본 PNG는 수정하지 않습니다.
- 검수: 그림에 눈에 띄는 길·집·물터는 없습니다. 2560×960 기본 지도는 3200×960 캔버스의 왼쪽 부분을, 3200×960 확장 지도는 전체를 사용합니다. 좌표와 이동·충돌은 기존 `village_layout.tres`가 원본입니다.
- 실제 화면: [기본 2560×960](../../../../docs/images/captures/world/concepts/village-ground-v1-base.png), [확장 3200×960](../../../../docs/images/captures/world/concepts/village-ground-v1-expanded.png). 두 캡처는 900×600 Godot GUI의 로컬 화면입니다. 러프에 있던 별도 길·집·물터의 이중 윤곽은 보이지 않습니다.
- 검증: `test_world.gd`, `test_village_day_night.gd` Headless 통과. `test_live_map_selection.gd`는 샌드박스의 `user://` 쓰기 제한에서 실패했고 실제 로컬 권한 재실행에서 `TASK72 WRITE PASS`였습니다. GUI `preview_village_ground.gd`와 `test_mock_village_demo.gd`가 통과했습니다. Live Worker 입력은 확인하지 않았습니다.
- 상태: **미승인 후보**. 원작 장면 대조, 최종 색·밀도 승인, 릴리스 등록 전입니다.
