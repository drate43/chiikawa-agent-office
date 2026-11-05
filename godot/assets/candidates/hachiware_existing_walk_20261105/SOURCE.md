# 하치와레 기존 걷기 시트 재사용

새 마을 로컬 PoC의 `v3_walk.res`는 [기존 4프레임 후보](../hachiware_walk_gpt_v3/manifest.json)를 새로 그리지 않고 [빌더](../../../tests/build_idle_hachiware_existing_walk.gd)로 재패키징한 결과입니다. N·NE·E·SE·S는 기존 PNG를 사용하고, W·NW·SW는 대응 방향을 좌우 반전했습니다. 각 방향은 4프레임·8fps입니다. 기존 `walk_placeholder.res`의 방향별 표시 높이와 발 기준 y=114에 맞춰 크기만 정렬했으며, 원본 파일은 수정하지 않았습니다.

- `v3_walk.res` SHA-256: `ae60eaa26bd820e4b24972d430d8abe70f7d00f0524c6a5ead96f2c72544b47e`
- [1배속 0/100/200ms 화면](../../../../docs/evidence/idle_game_20261105/hachiware_existing_v3_walk_1x_triptych.png)에서 방향과 발 위상을 확인했습니다.
- 원본 매니페스트의 `visual_rework_required`는 유지합니다. 이 결과는 로컬 PoC용 미승인 후보이며 배포 승인 에셋이 아닙니다.
