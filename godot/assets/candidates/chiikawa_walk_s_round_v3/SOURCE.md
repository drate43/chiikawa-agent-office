# 치이카와 걷기 v3 후보 출처

S방향 4프레임의 제작·원본 PNG 해시는 [정면 걷기 기록](../../../../art/characters/chiikawa/front_base_2025/REPORT.md)에 있습니다. [빌드 설정](build_spec.json)은 S방향에 이 프레임을 쓰고 N·NE·E·SE는 기존 `chiikawa_walk_v2_runtime/walk.res`에서 가져오며 W·NW·SW는 반전합니다. 재생성 명령과 대체 방향은 [걷기 반입 기록](../../../../docs/D6A_WALK_INGEST.md)에 있습니다.

- `walk_S_sheet.png` SHA-256: `65e58b47ac9aadc8ea2d1599675b7d252f22fce83066147fd171de95b186ba32`
- `walk.png` SHA-256: `6fae5d97cc83e07ba8ee9279851be302bb9162d5a423ba47d38e23dd66a75f8d`
- `walk.res` SHA-256: `8fef3a47187a5b2dc1c19373ca0c9892e16173d9acdd57083bb972cdd2b2ec52`

기존 시각 통과 평가는 실제 보행 확인 뒤 철회됐습니다. `animation.json`의 `manual_approved: false`·`distribution_allowed: false`대로 로컬 PoC 후보이며 릴리스 승인 에셋이 아닙니다.
