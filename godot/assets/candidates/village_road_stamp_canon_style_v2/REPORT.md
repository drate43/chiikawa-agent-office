# 길 표면 색·선 통일 후보 v2

- 최종 PNG: [road_stamp.png](road_stamp.png), 1983×793 RGBA, SHA-256 `4879a13bc73d6457579e0dfa4755529af7323b94852c90b388cd2df314920a72`.
- 입력: 기존 [길 후보](../village_road_stamp_v1/road_stamp.png)(`226f67147fdd3647b69362ca3d39cbb9056de8dce03fd86f343a10dcbafa85fd`), [나무](../village_tree_canon_style_v1/tree.png)(`b9c828f66b3e2f403ba25cdee357b28958a192fe1ae061709478b86d6fc4d067`), [숲 바닥](../village_forest_floor_canon_style_v1/forest_floor.png)(`09afab846e3adb206beec80aa937ec4d7a3b4579f714c5110b131929c51062ad`). 공식 그림을 직접 복사하지 않았습니다.
- 제작: Codex 내장 이미지 생성 도구로 기존 길의 넓은 형태를 유지하고 색·선 분위기를 맞췄습니다. 첫 시안인 [`v1`](../village_road_stamp_canon_style_v1/road_stamp.png)은 게임에서 윤곽이 타원 고리로 반복되어 보였습니다. 한 번 더 편집해 어두운 외곽선을 줄이고 투명하게 흐려지는 가장자리로 바꿨습니다. 기존 PNG는 모두 보존했습니다.
- 최종 프롬프트 요지: “기존 길의 넓은 수평 형태와 옅은 모래색을 유지하고, 어두운 연속 윤곽선을 제거하며, 반복 배치에서 보이지 않도록 가장자리를 넓은 알파 그라데이션으로 처리. 문자·식물·체크무늬·검은 배경 금지.”
- 기술 검사: 실제 알파 0~254, 좌상단 완전 투명, 중앙 불투명. Godot에서 60×22로 줄이고 기존 길 좌표를 따라 8방향으로 배치합니다. 좌표·충돌·Navigation은 변경하지 않았습니다.
- GUI: [기본 지도](../../../../docs/images/captures/world/concepts/village-road-canon-style-v2-base.png), [확장 지도](../../../../docs/images/captures/world/concepts/village-road-canon-style-v2-expanded.png), [기본 배율](../../../../docs/images/captures/world/concepts/village-road-canon-style-v2-close.png). v1의 반복 윤곽은 기본 배율에서 보였고 v2에서는 눈에 띄지 않았습니다.
- 검증: `test_village_tile_background.gd`, `test_world.gd` Headless 통과, 기본·확장 지도 및 900×600 GUI 미리보기 통과. **미승인 로컬 게임 후보**입니다. 원작 속 길의 형태가 확인되지 않아 런타임 연결을 원래 길로 되돌렸습니다. 원작 배경을 고증 완료한 자료나 릴리스 승인 에셋이 아닙니다.
