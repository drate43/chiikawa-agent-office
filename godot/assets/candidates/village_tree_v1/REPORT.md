# GPT 나무 시안 v1 — 게임 화면 적용

- 입력: [현재 Godot 시작 화면](../../../../docs/images/captures/world/concepts/village-tree-v1-before.png)의 색·크기·나무 실루엣. 공식 나무 원화는 확인되지 않아 원작의 확정 형태로 취급하지 않습니다.
- 출력: `tree.png`, 1374×1145 RGBA PNG, SHA-256 `27e629252f5b162b4eddca815113391508792a1633a33e841200a00012ac0845`. 네 모서리 알파는 0이며, 알파 16 초과 영역은 `(381, 312)`부터 `(989, 956)`까지입니다. 원본은 수정하지 않았습니다.
- 배치: `village_prop.gd`에서 [세로형·가로형 후보](../village_tree_variants_v1/REPORT.md)와 함께 나무 종류 전체에 섞어 사용합니다. 이 원형 나무의 표시 기준 크기는 100×104 게임 픽셀입니다. 기존 그림자·충돌·Navigation은 유지합니다.
- GUI 비교: [적용 전](../../../../docs/images/captures/world/concepts/village-tree-v1-before.png), [적용 후](../../../../docs/images/captures/world/concepts/village-tree-v1-after.png). 기존 캐릭터·길과 함께 1440×810 Godot GUI에서 확인했습니다. 화면 상단의 나무는 카메라 경계로 일부 가려지므로 전체 실루엣의 최종 고증 판정은 보류합니다.
- 전체 배치: [기본 지도](../../../../docs/images/captures/world/concepts/village-foliage-all-base.png), [확장 지도](../../../../docs/images/captures/world/concepts/village-foliage-all-expanded.png). 이 그림은 공식 나무 원화를 재현한 에셋으로 승인된 것이 아니므로 릴리스 에셋 승격은 별도 검수가 필요합니다.
