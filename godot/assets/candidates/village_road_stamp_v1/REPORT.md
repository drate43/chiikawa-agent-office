# GPT 길 표면 후보 — 로컬 PoC

- 원본: GPT 이미지 생성 결과를 `road_stamp.png`로 복사했습니다. 원본을 편집하지 않았습니다.
- SHA-256: `226f67147fdd3647b69362ca3d39cbb9056de8dce03fd86f343a10dcbafa85fd`
- 입력 맥락: 기존 Godot 마을의 연한 베이지색 길, [마을 고증 조사](../../../../docs/VILLAGE_CANON_RESEARCH.md)의 낮은 채도·낮은 화면 밀도 방향. 공식 배경 그림을 직접 입력하거나 복제하지 않았습니다.
- 기술 검사: 1983×793 RGBA PNG, 네 모서리 알파 0, 중앙 알파 253, 그림 형태의 잘림 없음. 가장자리에 작은 유색 픽셀이 있어 게임에서는 낮은 불투명도(0.16)와 작은 크기로만 사용합니다.
- 적용: `village_tile_background.gd`가 기존 길 좌표를 따라 8방향 타일로 배치합니다. Navigation·길 좌표·충돌은 변경하지 않았습니다. 후보 폴더에서 로컬 PoC에만 사용하며 승인된 릴리스 에셋이 아닙니다.
- 비교: [기존 기본 지도](../../../../docs/images/captures/world/concepts/village-ground-v1-base.png), [적용 기본 지도](../../../../docs/images/captures/world/concepts/village-road-stamp-v1-base.png), [적용 확장 지도](../../../../docs/images/captures/world/concepts/village-road-stamp-v1-expanded.png). 900×600 Godot GUI에서 확인했습니다. 전체 축소 화면에서는 질감이 매우 은은하며, 원작 고증 승인으로 해석하지 않습니다.
