# 숲 통나무 후보 v1

- 생성일: 2026-10-26. 사용자 제공 2026년 극장판 숲 장면의 가로로 놓인 통나무와 기존 마을 나무의 선·색을 이미지 생성 도구에 참고 입력으로 사용했습니다. 공식 장면을 잘라 쓰지 않았습니다.
- 출력: [log.png](log.png), 1851×850 RGBA PNG, SHA-256 `82301d5cfc82c838c60d678c0ca445eb8a19b7e36cd80695c44aa0f4dcca20fc`.
- 적용: `village_layout.tres`의 채집 숲 `Vector2(465, 120)`에 한 개. `village_prop.gd`가 150×50 게임 픽셀로 그리고 112×26px 충돌을 설정합니다. `world_builder.gd`가 양 끝을 내비게이션 장애물로 등록합니다.
- 범위: 게임용 장식 후보이며 실제 극장판 장면의 장소를 현재 마을의 공식 지도로 주장하지 않습니다. 릴리스 승인 에셋으로 승격하지 않았습니다.
- 검증: `test_world.gd`의 기존 경로·도착 검증과 `test_village_tile_background.gd` 기본·확장 지도 검증 통과. [900×600 숲 GUI 캡처](../../../../docs/images/captures/world/concepts/village-canon-style-forest.png)에서 통나무가 길과 채집 지점을 가리지 않는 것을 확인했습니다.
