# 마을 동선과 배경 재구성

## 구역 식별성 보완

[게임 검토 가이드](../skills/chiikawa-game-review/SKILL.md)의 맵 디자이너·플레이어 관점으로 이름표 없는 화면을 검토했습니다. 기존의 작은 소품과 공통 잔디만으로는 공부·시험·스티커 구역을 구별하기 어렵다고 판정해 다음을 보완했습니다.

| 구역 | 식별 요소 |
| --- | --- |
| 공부 | 책이 놓인 목재 공간·서가·비대칭 그늘나무 |
| 시험 | 종이 안내판·짧은 대기 난간·두 줄로 벌린 좌석 |
| 스티커 작업 | 넓은 재료대·양옆 상자·색 스티커 |
| 토벌 | 작은 밟힌 흙 조각·마모 흔적·측면 바위 경계 |
| 숲 | 활동 구역 가까이 이어지는 수관과 하층 수풀 |

기존 작업 예약 위치와 이동 그래프는 유지했습니다. 장소를 구분하는 시설 구성은 게임용 재구성이며 원작의 확정 시설·지리라는 뜻은 아닙니다. [이름표 없는 1280×720 전체 화면](images/captures/world/district_identity_20261028/overview.png)과 구역별 렌더링을 확인했습니다.

기준은 V1의 완성도가 아니라 사용자 제공 원작 초원·숲 장면입니다. `references/local/chiikawa/grass_pull_user_scene.png`의 밝은 흙길과 불규칙한 풀 경계, `movie_user_apple_scene_2026.png`의 밀집한 숲 경계를 참고했습니다. 장소 간 실제 지리 관계를 원작의 확정 지도처럼 재현한 결과는 아니며, 작업·생활 동선을 위한 게임 배치입니다.

- 큰 단색 구역 타원을 없애고 중앙·주거·휴식 공간만 작은 흙마당으로 연결했습니다.
- 숲→공부→시험 연결을 표시하고 중앙→시험 대각 지름길은 숨겼습니다. 공부·시험 구간의 실제 이동 곡선은 작업 줄 아래쪽을 지나도록 조정했습니다.
- 주길 56px, 진입길 36px의 연크림 길과 불규칙한 풀 경계를 사용합니다. 겹친 road stamp는 제거했습니다.
- 집·동굴의 문까지 짧은 배경 진입로를 추가했고 숲 북·서 경계에 기존 나무 그림을 군집으로 배치했습니다. 이 수관은 배경이며 새 물리 장애물은 아닙니다.

길 선택·이동 그래프는 `world_builder.gd`, 좌표는 `village_layout.tres`, 길 그림·생활 마당·수관은 `village_art.gd`, 지면·보조 식생은 `village_tile_background.gd`가 원본입니다.

`test_daily_living_route`, `test_village_action_space`, `test_village_tile_background`가 통과했습니다. GUI 미리보기로 전체·숲·쉼터를 캡처하고 확인했습니다. 변경 전 화면은 [before-overview.png](images/captures/world/rebuild_20261028/before-overview.png), 변경 후 화면은 [전체 지도](images/captures/world/concepts/village-tile-background-overview.png)에 있습니다.
