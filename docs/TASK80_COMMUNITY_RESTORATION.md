# Task80 공동 쉼터 복원 v1

확장 후보 지도의 기존 공동 쉼터 한 곳을 수리 중으로 시작하도록 바꿨습니다. 서로 다른 Orca Worker 성공 두 건을 새로 관찰하면 개방해요. 화면에는 `가상 마을 복원 · 실제 업무 생산성 지표 아님`을 표시합니다.

기본 지도에서는 v2부터 휴식 공간 옆 복원 현장 표식으로 진척을 보여 줍니다(아래 [v2 다단계](#v2-다단계-복원-2026-11-01)). 개방 후에는 기존 메인 캐릭터와 자유 주민이 기존 휴식 자격, `RestSpot.reserve/release`, 접근·휴식·복귀 동작을 그대로 사용해요. 기존 보수 수령과 Worker 진척은 변경하지 않았습니다.

개방 뒤 게임 채집물 나눔은 [Task81 나눔 바구니](TASK81_SHARED_PANTRY.md)에서 이어집니다. 명시적 Idle 주민의 식사는 [Task83](TASK83_RESIDENT_SHARED_PANTRY.md)에서 이어집니다. 기존 복원 진척과 임시 주민 휴식 계약은 그대로 유지해요.

## v2 다단계 복원 (2026-11-01)

[방치형 점검](IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md) 제안 ⑤를 반영했습니다. 단계 수·필요 누적 완료 수·이름·축하 문구는 [`restoration_stages.json`](../godot/data/restoration_stages.json)이 원본이며, 단계를 늘리려면 이 파일에 행만 추가합니다. 현재는 수리 중 → 터 다지기 → 기둥 세우기(휴식 개방, 기존 2건 계약 유지) → 지붕 올리기 → 벤치 놓기 → 꽃밭 가꾸기 → 등불 달기·완성의 7단계입니다.

- 입력: 기존 Orca 성공에 더해 최상위 Claude·Codex 세션의 확인된 완료를 출처 가중 없이 같은 수로 셉니다. 하위 에이전트·Mock·처음부터 완료인 재생·연결 끊김 뒤 완료는 세지 않습니다. 연결은 월드가 Bridge `session_update`를 `agent_slots` 처리 뒤에 받아 `observe_session`에 넘기는 한 곳뿐입니다.
- 표시: 기본 지도는 [`restoration_site.gd`](../godot/scripts/restoration_site.gd)가 휴식 공간 오른쪽 위에 단계별 도형(터·기둥·지붕·꽃·등불)과 기존 벤치 그림을 겹쳐 그리고, 단계 이름과 다음 단계까지의 수를 적습니다. 확장 지도에서는 이 표식을 숨기고 기존 쉼터 제목에 단계 이름을 씁니다.
- 축하: 단계가 오르면 상태 줄에 단계 문구("어, 지붕이 올라갔네!" 등)를 띄우고, F2 공용 연출 목록에 `restoration_<단계 id>` 사건으로 남기며, 표식이 4초간 튀고 꽃잎 점이 퍼집니다.
- 경제 제외(10-30 결정)는 그대로입니다. 재화·접속 보상·점수는 없고, 진척은 실제 완료 관찰에만 오르며 마지막 단계에서 멈춥니다.
- 검증: [`test_restoration_stages.gd`](../godot/tests/test_restoration_stages.gd)가 단계 전이·출처 합산·중복 방지·상한·JSON 재적재·손상 복구·v1 이전·기본 지도 표시·축하·Bridge 입력 격리를 확인합니다. 실제 GUI 캡처와 Live Claude·Codex 완료 확인은 아직 하지 않았습니다.

## 입력과 저장 계약

조건과 저장 형식의 원본은 [`community_restoration.gd`](../godot/scripts/community_restoration.gd)이며, 입력 연결은 [`agent_slots.gd`](../godot/scripts/agent_slots.gd)의 `on_orca_snapshot`, 표시와 방문 제한은 [`riverside_life.gd`](../godot/scripts/riverside_life.gd)에 있습니다.

| 입력 | 가상 복원 기여 |
| --- | --- |
| 같은 연결에서 먼저 확인한 `in_progress` dispatchId가 이후 `outcome=succeeded` | 서로 다른 ID당 한 번, 누적 두 건에서 개방(v2 단계 데이터의 `opens_rest`) |
| 같은 프로세스에서 먼저 `running`·`waiting`으로 본 최상위 Claude·Codex 세션이 이후 `lifecycle=completed` (v2) | 세션 키당 한 번, Orca와 같은 수로 합산 |
| 최초부터 완료인 스냅샷·History 패널 입력·저장된 ID 재등장 | 없음 |
| 실패·취소·중단·포기·미확인 입력, `workerState=succeeded`만 있는 입력 | 없음 |
| 중복 스냅샷·다른 Run에서 같은 dispatchId 재등장 | 추가 기여 없음 |
| 단절 또는 스냅샷에서 사라진 뒤 완료만 재등장 | 없음, 활동 중 관찰을 다시 요구 |
| Mock 모드 | 없음 |
| Fixture | 명시적 Fixture 실행에서만 처리, Live 파일 접근 없음 |

기존 registry의 변경 판정과 종료 상태 역행 방지를 그대로 거친 뒤 복원에 전달합니다. History는 이 연결에 들어오지 않아요. Provider 세션을 추정해서 연결하거나 작업 내용·프롬프트·인증 정보를 저장하지 않습니다.

프로젝트 경로별 저장 기본값은 `village_world.gd`의 `restoration_save_path`를 확인해 주세요. Live와 Fixture는 서로 다른 파일 접미사(v2: `.live.json`·`.fixture.json`)를 강제하며 파일에는 기여한 ID를 마지막 단계의 필요 수까지만 저장합니다. 재실행 시 활동 관찰 상태는 복원하지 않으므로 과거 완료를 신규 성공으로 계산하지 않아요. 읽을 수 없는 저장 파일은 `.corrupt`로 옮긴 뒤 v1 `.cfg`가 있으면 그 진척으로, 없으면 수리 중으로 시작하고, 저장 실패는 경고를 남깁니다.

## 검증

엔진은 Godot `4.7.2.stable.official.ed1daf0bf`입니다. Fixture 집중 검사는 [`test_community_restoration.gd`](../godot/tests/test_community_restoration.gd)이며 기존 Task71의 실제 왕복 검사를 재사용해요. 모든 Fixture 캡처에 `FIXTURE · Live NOT_TESTED`를 표시합니다.

```sh
TASK80_FIXTURE_ID=restoration-check CHIIKAWA_BRIDGE_PORT=19780 godot --headless --path godot --fixed-fps 60 --script res://tests/test_community_restoration.gd
TASK80_FIXTURE_ID=restoration-check CHIIKAWA_BRIDGE_PORT=19780 godot --headless --path godot --fixed-fps 60 --script res://tests/test_community_restoration.gd -- --stage=restore
CHIIKAWA_BRIDGE_PORT=19780 godot --path godot --disable-vsync --resolution 900x600 --fixed-fps 60 --script res://tests/test_community_restoration.gd
CHIIKAWA_BRIDGE_PORT=19780 godot --headless --path godot --fixed-fps 60 --script res://tests/test_community_restoration.gd -- --stage=restore
```

첫 두 명령과 뒤의 두 명령을 각각 순서대로 실행합니다. 별도 프로세스 복원 검사는 기본 지도에서 진척을 숨긴 뒤 확장 지도에서 저장된 현장을 개방하는 것까지 확인해요. 테스트는 전용 Fixture 저장 파일을 사용합니다.

| 연속 GUI 단계 | 캡처 |
| --- | --- |
| 수리 중·첫 기여·개방 | [0/2](images/captures/world/community/task80-under-repair.png), [1/2](images/captures/world/community/task80-progress.png), [개방](images/captures/world/community/task80-open.png) |
| 치이카와 왕복 | [출발](images/captures/world/community/task80-main-village.png), [휴식](images/captures/world/community/task80-main-rest.png), [복귀](images/captures/world/community/task80-main-return.png), [도착](images/captures/world/community/task80-main-home.png) |
| 임시 주민 왕복 | [출발](images/captures/world/community/task80-resident-village.png), [휴식](images/captures/world/community/task80-resident-rest.png), [복귀](images/captures/world/community/task80-resident-return.png), [도착](images/captures/world/community/task80-resident-home.png) |

별도 900×600 GUI에서 창과 렌더 크기를 함께 검사하고, 초기 Fixture 배치 이후 왕복 이동에는 순간이동을 사용하지 않습니다. 단계 사이에 같은 게임 인스턴스가 계속 실행되며 실제 예약·휴식 동작·반환을 확인해요. 검사 명령·출력·종료 코드는 [검증 로그](task80-validation.log)를 확인해 주세요.

최종 집중 headless는 5,492회, GUI는 5,512회 검사와 별도 재시작 복원을 통과했습니다. GUI 캡처 이후 보강한 실제 History payload와 사라진 dispatch 제외 조건은 최종 headless에서 확인했어요. 일부 기존 회귀 로그에는 연결 전 `Unable to set TCP no delay option` 경고가 있지만, 아래 회귀 검사는 모두 종료 코드 0입니다.

작업·이동·보수·생활 회귀는 `test_world`, `test_behavior_interactions`, `test_reward_loop`, `test_idle_rest`, `test_village_life`, `test_navigation_crossing`, `test_live_idle_npc_encounter`, `test_orca_world`를 실행했습니다. 기존 확장 지도·지도 선택·주민 집 검사도 개방된 Fixture 전제에 맞추어 확인해요. Bridge·Adapter·8765·사용자 GUI·기존 이미지와 에셋은 변경하지 않았습니다.

수정한 기존 테스트는 [`test_expandable_district.gd`](../godot/tests/test_expandable_district.gd), [`test_live_map_selection.gd`](../godot/tests/test_live_map_selection.gd), [`test_resident_district_homes.gd`](../godot/tests/test_resident_district_homes.gd)이며, 기존 왕복 검사를 위한 개방 전제를 Fixture로 격리했습니다. 나머지 변경 파일은 위의 런타임 세 파일, 새 집중·Live 관찰 테스트 두 파일, 이 문서·검증 로그·캡처 11개와 Task71·72·73의 계약 링크입니다.

## 실제 Orca Live 확인 절차

**구현 Worker의 보고 시점에는 Live가 NOT_TESTED였습니다.** 이후 코디네이터가 아래 절차로 Live를 확인했으며 결과는 문서 끝에 기록했습니다. 중첩 깊이 제한 때문에 코디네이터가 별도 최상위 Worker 두 개를 시작해야 합니다. [`test_community_restoration_live.gd`](../godot/tests/test_community_restoration_live.gd)는 실제 Bridge 입력만 관찰하고 Worker를 만들거나 완료를 합성하지 않아요.

① 프로젝트 루트에서 기존 토큰 파일이 있는지만 확인합니다. 내용을 출력하지 말고, `19781`이 비어 있는지 확인한 뒤 별도 Bridge를 시작해 주세요. 기존 8765 Bridge는 그대로 둡니다.

```sh
test -s godot/.agent_bridge_token
lsof -nP -iTCP:19781 -sTCP:LISTEN
CHIIKAWA_BRIDGE_PORT=19781 CHIIKAWA_CODEX_LOGS=0 CHIIKAWA_ORCA_HISTORY_PATH=/tmp/task80-live-history.json node bridge/server.ts > /tmp/task80-live-bridge.log 2>&1 &
task80_bridge_pid=$!
```

`test`가 실패하거나 포트가 사용 중이면 여기서 중단합니다. 아래 GUI는 Run `run_8c77039a8bcc`만 관찰하며, 프로젝트의 실제 복원 진척과 지도 설정 대신 프로세스별 검증 파일을 사용해요.

```sh
CHIIKAWA_BRIDGE_PORT=19781 godot --path godot --disable-vsync --resolution 900x600 --script res://tests/test_community_restoration_live.gd -- --run-id=run_8c77039a8bcc > /tmp/task80-live-gui.log 2>&1
```

② 별도 코디네이터 터미널에서 로그의 `RESTORATION LIVE READY`를 확인한 뒤 아래 명령을 서로 다른 읽기 전용 작업 내용으로 두 번 실행합니다. 현재 Run에 바인딩된 코디네이터에서 실행하며, 각 Worker가 완료될 때마다 Orca 완료 메시지를 수신·해제합니다.

```sh
orca orchestration worker-start --spec '읽기 전용 검증입니다. 프로젝트 AGENTS.md와 godot/scripts/community_restoration.gd에서 REQUIRED 값만 확인하고 보고해 주세요. 파일 수정·자식 Worker·GUI·Bridge 조작 없이 10초 이상 진행 상태를 유지한 뒤 정상 worker_done succeeded로 끝내 주세요.' --worktree current --agent codex --model gpt-6.1-sol --effort medium --json
```

③ 서로 다른 실제 dispatchId 두 개가 `in_progress → succeeded`로 관찰되어야 합니다. 첫 Worker 뒤 1/2, 두 번째 뒤 개방 캡처와 `RESTORATION LIVE PASS`·종료 0을 확인하고 그때만 Live 통과로 기록해 주세요. 타임아웃·과거 완료만 수신·필요 조건 누락은 통과가 아니며, Live 휴식 왕복은 이 관찰 스크립트의 검사 범위에 포함되지 않습니다.

④ 시작한 Bridge PID만 `kill "$task80_bridge_pid"`로 종료합니다. 생성한 Worker는 코디네이터의 정상 정리 절차를 따르고, 사용자 Bridge·GUI와 기존 토큰 파일은 건드리지 마세요.

## 코디네이터의 실제 Live E2E 결과

위 Worker 보고 이후 같은 Run `run_8c77039a8bcc`에서 코디네이터가 이 절차를 실행했습니다. 기존 8765 대신 격리 포트 `19781`의 Bridge와 별도 900×600 Godot GUI를 사용했고, 두 읽기 전용 Codex Worker의 실제 Orca 완료를 관찰했습니다.

| 순서 | Task / Dispatch | 실제 관측 |
| --- | --- | --- |
| 첫 성공 | `task_16125c6e976a` / `ctx_69c9a5f67446` | `in_progress → succeeded`, 복구 `1/2` |
| 두 번째 성공 | `task_fbf2a91202a9` / `ctx_3a3f54be6dbc` | `in_progress → succeeded`, 복구 `2/2` 및 쉼터 개방 |

GUI 출력은 `RESTORATION LIVE CREDIT: ["ctx_69c9a5f67446"]`, 이어서 두 ID를 포함한 `RESTORATION LIVE CREDIT`, 마지막으로 `RESTORATION LIVE PASS: two actual distinct succeeded dispatches`였으며 종료 코드는 0입니다. 장면은 [수리 중](images/captures/world/community/task80-live-under-repair.png), [첫 기여](images/captures/world/community/task80-live-progress.png), [개방](images/captures/world/community/task80-live-open.png)에 남겼습니다. 세 파일 모두 실제 GUI에서 저장된 900×600 RGBA PNG입니다. 두 Worker의 터미널은 정상 완료 후 Orca로 해제했고 테스트 Bridge의 포트가 닫힌 것을 확인했습니다.

이 Live 검증은 **실제 성공 이벤트 → 가상 복구 개방**까지입니다. 개방 뒤 캐릭터와 주민의 휴식 왕복은 위 Fixture GUI에서 확인했으며 Live Worker가 휴식 동작을 한 것으로 보고하지 않습니다. 검증 전용 저장 경로를 사용했으므로 사용자 마을의 복구 진행도는 변경하지 않았습니다.
