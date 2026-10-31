# GPT 수풀 시안 v1 — 게임 화면 적용

- 입력: [현재 Godot 화면](../../../../docs/images/captures/world/concepts/village-bush-v1-before.png)의 수풀 크기·배치와 [GPT 나무 후보](../village_tree_v1/REPORT.md)의 낮은 채도·부드러운 잎 질감. 공식 수풀 원화는 확인되지 않아 원작 고증 완료 자료로 취급하지 않습니다.
- 출력: `attempt1.png`, 1536×1024 RGBA PNG, SHA-256 `ac04e5f1575a1554dc299d2cc7d626f019f2b9b29429c0b6ad1a5ae3d0fa391a`. 네 모서리 알파는 0입니다. 원본을 수정하지 않았습니다.
- 기술 검수: 본체의 알파 8 초과 영역은 `(432, 354)`부터 `(1105, 765)`까지입니다. 바깥에는 낮은 알파의 녹색 번짐이 있어 전체 PNG를 그리지 않고 본체 영역만 `draw_texture_rect_region`으로 사용합니다.
- 배치: `village_prop.gd`에서 수풀 종류 전체에 사용합니다. 표시 기준 크기는 58×39 게임 픽셀이며 개체별 크기만 0.94~1.06배로 달리합니다. 길 좌표, Navigation, 캐릭터 행동은 유지합니다.
- GUI 비교: [적용 전](../../../../docs/images/captures/world/concepts/village-bush-v1-before.png)과 [적용 후](../../../../docs/images/captures/world/concepts/village-bush-v1-after.png)를 1440×810 Godot GUI에서 확인했습니다. 기존 나무 후보·캐릭터와 함께 볼 때 크기와 채도는 맞지만, 전체 수풀 교체나 원작 고증 승인 결과는 아닙니다.
- 전체 배치: [기본 지도](../../../../docs/images/captures/world/concepts/village-foliage-all-base.png), [확장 지도](../../../../docs/images/captures/world/concepts/village-foliage-all-expanded.png). 원작 고증 승인과 릴리스 에셋 승격은 별도 검수가 필요합니다.
