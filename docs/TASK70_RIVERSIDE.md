# Task70 동쪽 강변 공동 물터

기존 동쪽 산책길에 작은 공동 물터를 연결하고, 메인 캐릭터와 자유 주민이 걸어가 물을 긷고 돌아오는 생활 행동을 추가했습니다. 최초 구현은 Godot 도형으로 물·둑·나무 발판·물통·물결을 그렸습니다. 이후 물 표면은 [이미지 후보](../godot/assets/candidates/village_riverside_water_v1/REPORT.md)로 교체하고 발판은 기존 벤치 그림의 목재 부분을 재사용했습니다. 물 긷기 동작과 동적 물통·물결은 유지했습니다. 현재 배치는 원작의 확정 장소가 아닌 확장 실험용입니다.

## 구현과 관측 상태의 경계

- 배치 원본은 [`village_layout.tres`](../godot/world/village_layout.tres)입니다. 기존 구역·소품을 옮기지 않고 `east_trail`에 길 하나와 `riverside`를 연결했어요. 기존 `WORLD_SIZE` 안에 들어가므로 월드 경계를 확장하지 않았습니다. 최종 맵 크기는 아직 정하지 않았어요.
- [`riverside_life.gd`](../godot/scripts/riverside_life.gd)의 `visit` 하나가 메인 캐릭터와 주민 전체의 공유 예약입니다. 접근·물 긷기·복귀 중 다른 방문자는 같은 물터를 예약할 수 없어요. 기존 Worker 작업용 상호작용 슬롯과 `STATE_ZONES`는 유지합니다.
- 메인 캐릭터는 기존 Codex `session_idle` 증거와 실제 `currentActivity == idle`이 모두 맞거나, Orca의 관측 활동이 명시적으로 `idle`이거나, 명시적으로 Idle을 지정한 Mock일 때 방문합니다. Orca의 `ready`·`in_progress`·작업 상태·미확인 활동을 Idle 근거로 사용하지 않아요.
- 임시 주민은 기존 연결·부모 관계 검증을 거친 자유 주민만 방문합니다. `running`이며 활동이 `unknown` 또는 `idle`이고, 입퇴장·작업·인사가 진행 중이지 않아야 해요. 미확인 주민의 방문은 자유 시간 게임 행동이며 관측 활동을 Idle로 바꾸지 않습니다.
- 경로는 기존 AStar 곡선 길을 사용합니다. 메인 캐릭터는 기존 NavigationAgent 이동을, 주민은 기존 주민 이동을 사용해요. 도착 후 짧게 물통과 물결이 움직이고 출발 지점까지 돌아갑니다. Worker 활동·성공·보상·진척은 생성하지 않습니다.
- 작업·승인 대기·단절·종료·슬롯 교체·Mock/Live 전환 시 예약과 연출을 정리합니다. 최신 Idle/중립 스냅샷은 방문 경로를 다시 만들지 않고, 오래된 Provider 입력은 기존 순번 필터를 따릅니다. 재연결은 같은 주민 인스턴스에서 새로 방문할 수 있어요.
- 자동 방문은 기존 시연·인사와 겹치지 않으며, 중립 상태가 지속된 뒤 시작합니다. 방문 시계는 월드 처리에 연결해 기존 테스트와 시연의 월드 정지 동작을 따릅니다. 직접 방향키로 움직이면 메인 방문 예약도 해제합니다.

## 실행 결과

Godot `4.7.2.stable.official.ed1daf0bf`에서 확인했습니다. 모든 입력은 **Fixture/Mock**이며 실제 Orca/Codex Live 방문은 **NOT_TESTED**입니다. Claude Live를 실행하지 않았어요.

```sh
godot --headless --path godot --fixed-fps 60 --script res://tests/test_riverside.gd
godot --path godot --max-fps 60 --resolution 900x600 --script res://tests/test_riverside.gd
```

집중 headless 검사는 PASS·종료 0입니다. 마을→산책길→물터→마을의 연속 이동, 메인·주민의 공유 예약, 물통·물결 진행, 진척 불변, 중복·오래된 입력, 작업·승인·단절·종료와 재연결을 검사했어요. 명시적 Orca Idle의 방문 허용과 미확인 활동 복귀 시 즉시 해제도 headless에서 확인했습니다. 접근·물 긷기·복귀 각 단계의 작업·승인·Provider 단절·종료·Bridge 단절은 별도 합성 단계 행렬로 검사합니다. 합성 단계 행렬과 실제 왕복 이동은 테스트에서 구분했어요.

별도 실제 900×600 Godot GUI도 PASS·종료 0입니다. 메인 캐릭터와 주민 각각 출발·물 긷기·복귀·도착을 같은 인스턴스에서 연속 재생했고, 실제 창과 렌더 결과의 크기를 함께 확인했어요. 최초 Fixture 위치 설정 이후 왕복 이동을 위해 순간이동하거나 합성 시간으로 이동을 건너뛰지 않았습니다. 캡처는 외부 업로드 없이 로컬에 저장했어요.

캡처 오른쪽 위에 `Task70 FIXTURE / Live NOT_TESTED`를 표시하도록 GUI 테스트를 보완한 뒤 같은 연속 시나리오를 다시 실행해 PASS·종료 0을 확인했습니다. 화면의 캐릭터 `Live idle` 라벨은 실제 Provider 입력이 아니라 테스트 Fixture가 만든 표시입니다.

| 연속 단계 | 메인 캐릭터 | 자유 주민 |
| --- | --- | --- |
| 출발 | [마을](images/captures/world/riverside/task70-main-village.png) | [주거지](images/captures/world/riverside/task70-resident-village.png) |
| 물 긷기 | [물통·물결](images/captures/world/riverside/task70-main-water.png) | [물통·물결](images/captures/world/riverside/task70-resident-water.png) |
| 돌아오는 길 | [복귀 시작](images/captures/world/riverside/task70-main-return.png) | [복귀 시작](images/captures/world/riverside/task70-resident-return.png) |
| 출발 지점 도착 | [마을 복귀](images/captures/world/riverside/task70-main-home.png) | [주거지 복귀](images/captures/world/riverside/task70-resident-home.png) |

## 기존 회귀

기존 검사는 다음 명령 형태로 각각 실행했습니다. 구역 수가 늘어 영향을 받은 네 테스트는 구역 개수와 기존 산책길의 경로 인덱스만 갱신했어요. 기존 구역 위치·활동 매핑·여덟 방향 이동·작업 예약 조건은 유지했습니다.

```sh
godot --headless --path godot --fixed-fps 60 --script res://tests/test_<검사명>.gd
```

| 결과 | 검사명 |
| --- | --- |
| PASS·종료 0 | `world`, `east_trail`, `organic_village`, `village_minimap`, `village_view_mode`, `village_day_night` |
| PASS·종료 0 | `character_cast`, `character_actions_v12`, `behavior_interactions`, `navigation_crossing`, `village_dust_trails` |
| PASS·종료 0 | `resident_hamlet`, `resident_stroll`, `resident_arrival_departure`, `resident_coding_weeding`, `resident_foraging`, `claude_child_resident` |
| PASS·종료 0 | `living_grass`, `living_foraging`, `rest_guest`, `momonga_encounter`, `shisa_encounter`, `live_idle_npc_encounter`, `mock_village_demo`, `social_moment_focus` |
| 기존 실패·종료 1 | `navigation_contacts`: 변경 전·후 모두 `Agent 0 missed its reserved work slot` |
| 기존 실패·종료 1 | `orca_world`: 변경 전·후 모두 `Unknown Orca activity was inferred or assigned to the wrong actor` |
| 기존 실패·종료 1 | `resident_greeting`: 변경 전·후 모두 `Confirmed same-Run child failed to start a game-only approach` |

`navigation_contacts`는 수정 전에 독립 실행하고 수정 후 다시 실행했습니다. 추가로 발견한 두 기존 실패는 작업 시작 시 보관한 원래 월드·레이아웃을 별도 임시 프로젝트에서 실행해 같은 실패를 확인했어요. 이 세 실패의 코드·검사 기대값은 변경하지 않았습니다. 첫 구현의 자동 방문이 Mock 시연 종료와 수동 시계의 시사 테스트를 방해한 문제는 월드 시계 연결과 중립 대기 시간으로 해결했고, 두 검사는 최종 PASS입니다.

## 변경 파일과 남은 범위

런타임 변경은 `godot/scripts/village_world.gd`, 신규 `godot/scripts/riverside_life.gd`와 Godot UID, `godot/world/village_layout.tres`입니다. 신규 집중 테스트는 `godot/tests/test_riverside.gd`이며, 기존 검사 갱신은 `test_east_trail.gd`, `test_organic_village.gd`, `test_resident_hamlet.gd`, `test_village_minimap.gd`입니다. 문서는 이 파일과 [`VILLAGE_EXPANSION_PLAN.md`](VILLAGE_EXPANSION_PLAN.md)의 직접 관련 문단을 갱신했고, 위 PNG 8개를 추가했습니다.

Bridge·Adapter·대시보드·기존 에셋·원본·후보 이미지·Task67 Gemini 파일은 변경하지 않았습니다. 새 이미지 생성·외부 업로드·Git reset/merge도 수행하지 않았어요. 기존 세 캐릭터·게스트·입퇴장과 사용자 카메라/미니맵 기능은 해당 회귀로 확인했습니다. 남은 범위는 실제 Live 방문 관측과 위 기존 실패 세 건이며, 맵 전체 완성·원작 장소 확정은 이번 범위에 포함하지 않습니다.
