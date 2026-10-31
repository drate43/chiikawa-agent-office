# 지도 선택과 재시작 복원

조작 패널에서 직접 선택한 지도를 로컬 설정에 저장하고, 다음 실행의 Live·Mock 모드에도 복원합니다. 설정이 없으면 기본 마을로 시작합니다. 확장 마을 복원은 기본 배율 0.85를 기준으로 화면 높이에 맞게 제한하며 전체 지도에 자동 축소하지 않습니다. `F` 키로 전체 지도를 화면에 맞출 수 있습니다. 지도 크기는 [`village_world.gd`](../godot/scripts/village_world.gd)의 `WORLD_SIZE`·`EXPANDED_SIZE`를 따릅니다.

## 사용법과 저장 범위

Godot 조작 패널에서 `Live 자동 연결 / Mock 전용` 아래의 `지도 선택`을 사용합니다. 모니터가 열려 있으면 닫고, H로 패널을 숨겼다면 다시 H를 눌러 주세요. 디버그 빌드와 일반 실행에서 같은 설정이 표시됩니다.

| 선택 | 동작 |
| --- | --- |
| 기본 마을 | 기본 지도 선택 |
| 확장 마을 | 외곽 주거지·공동 쉼터가 있는 지도 선택 |
| 재실행 | 마지막 명시적 선택 복원, 설정이 없거나 읽을 수 없으면 기본 지도 |

경계와 추가 배치의 원본은 [`village_world.gd`](../godot/scripts/village_world.gd)의 `WORLD_SIZE`·`EXPANDED_SIZE`와 [`village_district_candidate.tres`](../godot/world/village_district_candidate.tres)입니다. 선택한 `world_size`가 타일, AStar, NavigationPolygon, 카메라 제한, 미니맵, 주민 입퇴장 경로 검증에 사용됩니다. 지도 선택 시 기본 구역과 장애물 좌표를 유지합니다.

설정 경로의 원본은 [`village_world.gd`](../godot/scripts/village_world.gd)의 `map_settings_path`입니다. 기존 `user://dev_map_<프로젝트 해시>.cfg` 파일명을 유지하므로 이전 지도 선택도 복원됩니다. 프로젝트 절대 경로의 SHA-256을 포함해 다른 프로젝트나 체크아웃과 구분합니다. headless 실행(테스트)에서는 경로 끝에 프로세스 ID가 붙어 사용자가 저장한 선택과 공동 쉼터 복원 기록을 읽거나 쓰지 않습니다. 파일에는 `[village]`의 `map` 값만 저장하며 토큰·세션·Worker 상태는 기록하지 않습니다. 선택기 이벤트만 저장하고, 시작 시 복원이나 기본 인자를 사용하는 코드상 비교 호출은 저장하지 않습니다. 설정 파일을 삭제하면 다음 실행에서 기본 마을로 돌아갑니다.

Godot 공식 [ConfigFile 문서](https://docs.godotengine.org/en/stable/classes/class_configfile.html)와 [로컬 데이터 경로 문서](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html)를 기준으로 구현했습니다. 조회일은 2026-10-25이며 실행 엔진은 `4.7.2.stable.official.ed1daf0bf`입니다.

## 축소와 활동 상태

확장 영역의 방문자가 있는 동안 기본 지도를 선택하면, 먼저 걸어 돌아온 뒤 실제 경계를 줄입니다. 선택한 기본 지도는 대기 중에도 저장하므로 이때 종료해도 다음 실행은 기본 지도로 시작해요. 기다리는 동안 새 외곽 쉼터 방문은 막습니다.

방문 출발점이 이미 기본 경계 밖이면 기존 동쪽 산책길을 복귀 지점으로 사용합니다. 축소 대기 중 방문이 중단되어 예약이 해제되어도 경계 밖 캐릭터의 복귀 경로를 다시 확보해요. 연결이 끊긴 주민은 기존 규칙대로 정지하고, 축소는 재연결과 복귀를 기다립니다. Task73에서 외곽 집에 입장 중이던 주민은 기본 주거지로 도보 복귀하며, 진행 중인 퇴장은 유지해요. 집 예약과 최신 검증은 [Task73 기록](TASK73_RESIDENT_DISTRICT_HOMES.md)을 확인해 주세요.

공동 쉼터는 [Task80 복원 계약](TASK80_COMMUNITY_RESTORATION.md)에 따라 개방한 뒤 Task71의 자격과 `RestSpot.reserve/release` 규칙을 적용합니다. 확인된 Idle 메인과 연결된 자유 주민이 사용할 수 있어요. Orca `ready`·`in_progress`를 Idle이나 완료로 추론하지 않으며, 자유 주민의 `unknown` 활동도 그대로 유지합니다. 지도 선택과 생활 연출은 Worker 진척을 생성하지 않습니다.

## 검증

집중 검사는 [`test_live_map_selection.gd`](../godot/tests/test_live_map_selection.gd)이며 Task71의 실제 왕복 검사를 재사용합니다. 테스트는 전용 설정 파일을 사용하고, 개발자의 실제 지도 설정은 건드리지 않아요. Task71 검사도 프로세스별 전용 설정으로 격리했습니다.

```sh
CHIIKAWA_BRIDGE_PORT=19765 godot --headless --path godot --fixed-fps 60 --script res://tests/test_live_map_selection.gd
CHIIKAWA_BRIDGE_PORT=19765 godot --headless --path godot --fixed-fps 60 --script res://tests/test_live_map_selection.gd -- --stage=restore
CHIIKAWA_BRIDGE_PORT=19765 godot --headless --path godot --fixed-fps 60 --script res://tests/test_live_map_selection.gd -- --stage=base
```

각 줄은 별도 Godot 프로세스입니다. 첫 실행에서 깨끗한 기본값·Live 모드 선택기·명시적 저장·양쪽 방문자 왕복·경계 밖 축소·중단·예약 해제·연결 끊김 대기를 확인합니다. 두 번째 실행은 확장 선택 복원 후 기본 지도를 저장하고, 세 번째 실행은 기본 선택 복원 후 테스트 파일을 지워요.

실제 별도 GUI는 같은 세 명령에서 `--headless`를 빼고 `--disable-vsync --resolution 900x600`을 추가해 실행했습니다. 렌더와 OS 창 크기를 모두 검사하며 캡처에는 `FIXTURE · Live mode`와 실제 Live E2E가 별도라는 문구를 표시합니다. **Live 모드의 합성 입력 검사이며 실제 Provider/Orca Live E2E 결과는 아닙니다.** 방문 출발·휴식·복귀·도착은 이동을 건너뛰지 않고 연속 재생했고, 별도로 표시한 경계 사례에서만 초기 위치 Fixture를 사용해요.

집중 headless는 쓰기 9,477회·확장 복원 5회·기본 복원 3회, 실제 GUI는 쓰기 9,499회·확장 복원 8회·기본 복원 6회 검사를 통과했습니다. 여섯 프로세스 모두 종료 코드 0이며 최종 집중 검사 출력에 엔진 오류가 없어요. GUI 프로세스별 제한은 240초로 두었습니다.

[기본 선택](images/captures/world/map/task72-base-choice.png), [두 선택지를 펼친 GUI](images/captures/world/map/task72-expanded-choice.png), [재시작 후 확장 복원](images/captures/world/map/task72-restored-expanded.png), [다음 재시작의 기본 복원](images/captures/world/map/task72-restored-base.png)을 확인할 수 있습니다.

| 연속 단계 | 메인 | 자유 주민 |
| --- | --- | --- |
| 출발 | [기존 마을](images/captures/world/map/task72-main-village.png) | [기존 주거지](images/captures/world/map/task72-resident-village.png) |
| 휴식 | [공동 쉼터](images/captures/world/map/task72-main-rest.png) | [공동 쉼터](images/captures/world/map/task72-resident-rest.png) |
| 복귀 | [돌아오는 길](images/captures/world/map/task72-main-return.png) | [돌아오는 길](images/captures/world/map/task72-resident-return.png) |
| 도착 | [출발점 복귀](images/captures/world/map/task72-main-home.png) | [출발점 복귀](images/captures/world/map/task72-resident-home.png) |

검사 결과와 종료 코드는 [`task72-validation.log`](task72-validation.log), 관련 회귀 출력은 [`task72-regression.log`](task72-regression.log)에 기록합니다.

| 기존 검사 | 변경 전후 비교 |
| --- | --- |
| `navigation_contacts` | 종료 1 유지, `Agent 0 missed its reserved work slot` |
| `orca_world` | 활성 8765 입력에서 기존 실패 재현, 격리 포트에서는 변경 전후 종료 0 |
| `resident_greeting` | 종료 1 유지, `Confirmed same-Run child failed to start a game-only approach` |

기존 실패를 숨기기 위한 기대값 변경이나 관련 기능 수정은 하지 않았습니다. 관련 회귀는 `world`, `expandable_district`, `village_minimap`, `navigation_crossing`, `resident_arrival_departure`, `riverside`, `behavior_interactions`, `live_idle_npc_encounter`, `orca_world`가 통과했어요.

Bridge·Adapter·에셋·Task71 지도 리소스·Task67 입력·중첩 깊이는 변경하지 않았습니다. 실행 중인 사용자 GUI와 8765 Bridge도 조작하지 않았어요. 릴리스 내보내기는 검증 범위에 포함하지 않았습니다.

## 실제 Orca Live 확인

코디네이터가 같은 Run `run_977cffe03698`에서 읽기 전용 Codex Worker `ctx_5393a9a40ec1`(Task `task_b1596a3df192`)를 실행했습니다. 사용자 Bridge와 별도인 `127.0.0.1:18765`에 기존 `bridge/server.ts`를 띄우고, 별도 900×600 Godot GUI의 [`test_task72_orca_live_gui.gd`](../godot/tests/test_task72_orca_live_gui.gd)를 실제 Orca 입력으로 실행했습니다. 테스트 전용 지도 설정 파일만 사용했습니다.

- Worker 실행 중 `orca_slots`에 치이카와 슬롯 하나가 배정됐고, 선택 상세에 실제 Worker·Task·Run ID가 표시됐습니다. 세부 활동은 확인되지 않아 `unknown`으로 유지됐습니다. [실제 Live 화면](images/captures/agents/live/task72-orca-live-worker.png).
- 같은 Live 실행에서 개발 지도 선택기를 확장 후보로 바꾸자 실제 월드 경계가 `3200×960`, 카메라 오른쪽 한계가 `3200`으로 바뀌었습니다. Worker 완료를 Orca가 `succeeded`로 확인한 뒤 Godot의 완료 상태가 반영됐고, GUI 테스트는 종료 코드 0이었습니다. 출력은 `TASK72 ORCA LIVE START PASS`와 `TASK72 ORCA LIVE COMPLETE PASS`입니다.
- 검증 Worker 터미널과 격리 Bridge만 종료했습니다. 실제 Live Worker가 확장 공동 쉼터까지 왕복한 장면과 릴리스 내보내기는 **NOT_TESTED**입니다. 원래 Fixture 캡처를 Live 결과로 사용하지 않았습니다.
