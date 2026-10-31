# Task71 개발용 외곽 주거지 비교

Orca Run `run_84434cc5583f`에서 기존 지도 밖에 두 번째 주거지와 공동 쉼터를 연결했습니다. 기존 지도의 좌표를 유지하면서 실제 이동 영역을 넓혀 비교하는 실험이에요. **3200×960은 후보이며 최종 지도 크기는 확정하지 않았습니다.**

| 범위 | 좌표·면적 |
| --- | --- |
| 깨끗한 설정의 기본 지도 | `[0, 2560) × [0, 960)`, 2,457,600 제곱픽셀 |
| 개발용 확장 후보 | `[0, 3200) × [0, 960)`, 3,072,000 제곱픽셀 |
| 추가 지도 영역 | 동쪽 640×960, 614,400 제곱픽셀, 기존 대비 25% |
| 새 주거지 | `Rect2(2660, 330, 440, 360)`, 중심·쉼터 `(2860, 530)` |

배치 원본은 기존 [`village_layout.tres`](../godot/world/village_layout.tres)와 추가분만 담은 [`village_district_candidate.tres`](../godot/world/village_district_candidate.tres)입니다. 동쪽 산책길에서 새 주거지로, 새 주거지에서 기존 물터로 이어지는 두 곡선 길이 순환 경로를 만들어요. 기존 여덟 작업·생활 구역, 산책길, Task70 물터, 장애물과 에셋 좌표는 유지합니다.

## Godot GUI에서 비교하기

조작 패널에서 `Live 자동 연결 / Mock 전용` 선택기 아래에 있는 `지도 선택` 설정을 사용합니다. 모니터가 열려 있으면 닫고, H로 패널을 숨겼다면 다시 H를 눌러 복원하면 돼요. 기본 마을과 확장 마을을 선택할 때 타일·AStar·NavigationPolygon·카메라 경계·미니맵 범위가 함께 바뀝니다.

비교 시 카메라는 선택한 지도를 전체 화면에 맞추고 Follow·순회 카메라를 해제합니다. 확장 영역에 방문자가 있을 때 기존 지도를 선택하면, 먼저 실제 경로로 돌아온 뒤 축소해요. 개발 선택기는 `OS.is_debug_build()`로 제한합니다. Task72에서 명시적으로 고른 지도를 프로젝트별 로컬 설정에 저장하고 재실행 후 복원하도록 확장했어요. 설정이 없으면 기존 크기로 시작하며, 사용법과 최신 검증은 [Task72 기록](TASK72_LIVE_MAP_SELECTION.md)을 확인해 주세요. 릴리스 내보내기는 시험하지 않았습니다.

## 공동 쉼터와 상태 경계

Task80부터 공동 쉼터는 수리 중으로 시작하며, 개방 조건과 저장·입력 경계는 [공동 쉼터 복원 계약](TASK80_COMMUNITY_RESTORATION.md)을 따릅니다. 아래 방문·예약 규칙은 개방 후 적용하고, 기존 캡처는 Task71 당시 Fixture 기록으로 유지해요.

기존 [`riverside_life.gd`](../godot/scripts/riverside_life.gd)의 접근·복귀와 중단 흐름을 쉼터에서도 재사용합니다. 쉼터 인스턴스의 `visit` 하나와 기존 `RestSpot.reserve/release`가 메인 캐릭터와 주민 전체의 예약을 관리해요. 같은 방문자가 물터와 쉼터를 동시에 사용하거나, 휴식 중 다른 사회적 이동을 시작하지 못하게 했습니다.

메인 캐릭터는 기존 Codex의 명시적 Idle 증거, 명시적 Orca Idle, 또는 명시적 Mock Idle 조건을 따릅니다. Orca의 `ready`, `in_progress`, 미확인 활동을 Idle로 추론하지 않아요. 확인된 자식 주민은 연결된 자유 주민이며 입퇴장·작업·인사가 진행 중이지 않을 때만 독립적으로 방문합니다. 주민의 미확인 활동은 그대로 유지합니다.

도착 후 기존 RestSpot 연출과 메인 캐릭터의 resting 동작을 짧게 재생합니다. 주민은 기존 주민 생활 행동의 작은 몸 움직임을 사용해요. 이후 출발 지점으로 걸어서 돌아오며, 작업·승인·단절·종료·슬롯 교체·Mock/Live 전환·직접 조작은 예약과 연출을 해제합니다. Worker 진척·성공·보상을 생성하지 않습니다.

## 검증과 실제 GUI 캡처

Godot `4.7.2.stable.official.ed1daf0bf`에서 실행했습니다. 모든 입력은 **Fixture/Mock**, 실제 Provider/Orca 활동은 **Live NOT_TESTED**입니다. 별도로 실행한 900×600 Godot GUI의 창 크기와 렌더 크기를 함께 검사했어요. 캐릭터의 `Live idle` 표기도 실제 Live 입력이 아닌 합성 Fixture에서 나온 표시입니다.

```sh
godot --headless --path godot --fixed-fps 60 --script res://tests/test_expandable_district.gd
godot --path godot --max-fps 60 --resolution 900x600 --script res://tests/test_expandable_district.gd
```

집중 headless는 9,831회 검사, 실제 GUI는 9,857회 검사를 통과했고 모두 종료 코드는 0입니다. 집중 검사는 Chii와 독립 주민의 실제 왕복, 기존 경계 밖 도달, NavigationServer의 새 구역 도달, 길·장애물 간격, 공유 예약, 휴식 동작, 진척 불변, 입력 순번, 재연결과 중단을 확인합니다. 8방향 이동, 지도의 양방향 전환과 확장 영역에서 걸어 복귀한 뒤 축소하는 경우도 포함해요. 중단 단계 행렬은 합성 Fixture이며, 실제 연속 왕복과 구분합니다. 확장 지도에서 기존 Task70 물터의 왕복 검사도 별도로 통과했습니다.

[기존 전체 지도](images/captures/world/map/task71-existing-full-map.png), [확장 후보 전체 지도](images/captures/world/map/task71-expanded-full-map.png), [실제 개발 선택기](images/captures/world/map/task71-selector.png)를 비교할 수 있습니다. 다음 장면은 같은 Godot 인스턴스에서 이동을 건너뛰지 않고 연속 재생한 캡처예요. 시작 Fixture 위치 설정 이후 방문·휴식·복귀에 순간이동을 사용하지 않았습니다.

| 연속 단계 | Chii | 자유 주민 |
| --- | --- | --- |
| 출발 | [기존 마을](images/captures/world/map/task71-main-village.png) | [기존 주거지](images/captures/world/map/task71-resident-village.png) |
| 휴식 | [공동 쉼터](images/captures/world/map/task71-main-rest.png) | [독립 방문](images/captures/world/map/task71-resident-rest.png) |
| 복귀 시작 | [돌아오는 길](images/captures/world/map/task71-main-return.png) | [돌아오는 길](images/captures/world/map/task71-resident-return.png) |
| 도착 | [출발 지점 복귀](images/captures/world/map/task71-main-home.png) | [주거지 복귀](images/captures/world/map/task71-resident-home.png) |

기존 회귀 25개가 종료 코드 0으로 통과했습니다. `world`, `east_trail`, `organic_village`, `village_minimap`, `village_view_mode`, `village_day_night`, `character_cast`, `character_actions_v12`, `behavior_interactions`, `navigation_crossing`, `village_dust_trails`, `resident_hamlet`, `resident_stroll`, `resident_arrival_departure`, `resident_coding_weeding`, `resident_foraging`, `claude_child_resident`, `living_grass`, `living_foraging`, `rest_guest`, `momonga_encounter`, `shisa_encounter`, `live_idle_npc_encounter`, `mock_village_demo`, `social_moment_focus`를 실행했어요. 기본 지도에서 기존 `riverside` 검사도 통과했습니다.

다음 세 검사는 이번 수정 전후에 각각 직접 실행해 동일한 실패를 확인했습니다. 검사 조건과 해당 원인 코드는 변경하지 않았어요.

| 기존 검사 | 변경 전·후 결과 |
| --- | --- |
| `navigation_contacts` | 종료 1, `Agent 0 missed its reserved work slot` |
| `orca_world` | 종료 1, `Unknown Orca activity was inferred or assigned to the wrong actor` |
| `resident_greeting` | 종료 1, `Confirmed same-Run child failed to start a game-only approach` |

명령·종료 코드·로그는 [`task71-validation.log`](task71-validation.log)에 기록했습니다. 실제 Live 왕복과 릴리스 내보내기 검증은 남아 있습니다.

## 변경 파일

런타임 변경은 `godot/scripts/village_world.gd`, `riverside_life.gd`, `village_art.gd`, `village_minimap.gd`입니다. `godot/world/village_district_candidate.tres`와 `godot/tests/test_expandable_district.gd`를 추가했어요. 문서는 이 기록과 [`VILLAGE_EXPANSION_PLAN.md`](VILLAGE_EXPANSION_PLAN.md)의 직접 관련 부분을 갱신했고, `docs/images/captures/world/map/task71-*.png` 11개와 검증 로그를 남겼습니다.

Bridge·Adapter 코드·Task67 입력·새 캐릭터·원본·사용자 실행 중 GUI·8765 설정은 변경하지 않았습니다. 이미지 생성·Gemini·외부 업로드·Git reset/merge도 실행하지 않았어요.
