# 공부 공간 탁자 후보 v1

기존 공부 공간의 다각형 탁자만 게임용 이미지로 교체했습니다. 공부 책은 기존 `StudyBook` 오브젝트가 별도로 표시하므로 새 그림에 포함하지 않았습니다. 원작 공부 장소의 확정 가구라고 주장하지 않습니다.

- 제작: Codex 내장 이미지 모델 1회. [기존 벤치](../village_bench_canon_style_v1/bench.png)의 목재 색·선과 [게임의 공부 공간 화면](../../../../docs/images/captures/world/concepts/village-canon-style-forest.png)을 참고했습니다.
- 생성 원본: [`source.png`](source.png), SHA-256 `0b708174b15d12e43589c58eff6dff24357749fe85d1944af28b6660227e98e4`.
- 표시 후보: [`table.png`](table.png), 96×48 RGBA, SHA-256 `99d5e06b727e4082e9fcccc7047f700f8a54d8bb36edab2effe63c6b22fa4288`. 원본의 알파 10/255 이하 희미한 배경 빛을 제거하고 88×32 물체를 중앙에 배치했습니다.
- 적용: [`village_art.gd`](../../../scripts/village_art.gd)의 기존 공부 구역 탁자 위치입니다. 상호작용 좌표와 책 이미지는 유지했습니다.
- 검증: `test_world.gd`, `test_village_tile_background.gd`, `test_resident_planning_study.gd`가 종료 코드 0으로 통과했습니다. [공부 공간 Godot GUI 화면](../../../../docs/images/captures/world/concepts/village-study-furniture-v1-900x600.png)에서 2배 화면 크기로 확인했습니다. 실제 Live 공부 장면은 이번 후보 검증에 포함하지 않았습니다.

이 이미지는 로컬 후보이며 릴리스 승인 에셋으로 승격하지 않았습니다.
