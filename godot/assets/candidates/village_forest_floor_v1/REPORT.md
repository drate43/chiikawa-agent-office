# 숲 바닥 그림 조각 v1

- 입력: [현재 지면 후보](../village_ground_v1/REPORT.md)의 낮은 채도와 수채 질감을 색·화면 밀도 기준으로 사용했습니다. 정확한 원작 숲 바닥 원화는 확인되지 않았습니다.
- 출력: `forest_floor.png`, 1536×1024 RGBA PNG, SHA-256 `b1b1e99ebdfdcb0fe765a6da2fc5bf1601abc9cd266304f7cc2fd14f1a43bfa8`. 네 모서리 알파는 0이며, 알파 16 초과 본체 범위는 `(80, 231)`~`(1489, 808)`입니다. 원본 PNG는 수정하지 않았습니다.
- 배치: `village_tile_background.gd`에서 본체 영역만 140×66 게임 픽셀로 축소해 채집 숲·토벌 숲·동쪽 산책길의 타일 레이어에 반복 배치합니다. 기존 길과 가까운 위치는 건너뛰고, 좌우 반전과 0.34 투명도로 바탕에 섞습니다. 길·구역·충돌·Navigation은 그대로입니다.
- GUI 확인: [채집 숲 근접 화면](../../../../docs/images/captures/world/concepts/village-forest-floor-v1.png)에서 길 위에 새 그림이 덮이지 않는지 확인했습니다. 원작 고증 승인이나 릴리스 에셋 승격은 별도입니다.
