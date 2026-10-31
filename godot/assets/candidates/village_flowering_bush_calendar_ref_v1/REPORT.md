# 작은 꽃 수풀 후보 v1

- 생성일: 2026-10-26. 사용자가 제공한 달력풍 그림의 연녹색 수풀과 세 가지 꽃 색을 참고해 투명 PNG를 생성했습니다. 첨부 그림의 발행처와 연도는 별도로 검증하지 않았고, 그림을 잘라 게임에 넣지 않았습니다.
- 출력: [bush.png](bush.png), 1530×1028 RGBA PNG, SHA-256 `0bc4d09e9a4fae39da35bd8cca768dc2acf8411eddd7b4192e0a8be3a8817b91`.
- 적용: 기존 무꽃 수풀을 모두 바꾸지 않고, 지도 리소스의 세 위치만 `flower_bush`로 지정합니다. `village_prop.gd`에서 기존 수풀과 같은 발 기준점 및 58×39 게임 픽셀로 표시합니다. 새 충돌이나 작업 구역은 추가하지 않습니다.
- 판정: 사용자 제공 이미지와 기존 게임 수풀을 함께 참고한 게임용 후보입니다. 원작의 공식 수풀 원화 또는 릴리스 승인 에셋으로 취급하지 않습니다.
- 검증: `test_world.gd`, `test_village_tile_background.gd` 통과. [동쪽 산책길 GUI 캡처](../../../../docs/images/captures/world/concepts/village-canon-style-east_trail.png)에서 기존 무꽃 수풀과 구별되고 길과 표지판을 가리지 않는 것을 확인했습니다.
