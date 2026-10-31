# Task75 확인된 Orca 자식 주민의 토벌

확인된 자식 주민의 `debugging`은 토벌 구역으로 이동만 하고 실제 대상을 예약하거나 공격하지 않았습니다. 기존 주민 작업 경로에 토벌을 연결해, 공용 대상을 예약하고 도착한 뒤 기존 주민 몸체로 짧은 공격을 재생하도록 보완했어요.

활동의 근거는 기존 [`orca_adapter.ts`의 `toolActivity`](../bridge/orca_adapter.ts)입니다. 공식 `worker-read --source auto`의 도구 기록에서 확인한 명시적 디버거 명령만 `debugging`으로 분류하며, 기존 Adapter 테스트의 `lldb --version` 사례도 실행했습니다. 일반 `ready`·`in_progress` 상태로 토벌을 추정하지 않아요. 같은 Run의 `parentDispatchId`, 연결 상태, 승인 요청 판별도 기존 계약을 따릅니다.

구역과 실행 조건은 [`resident_manager.gd`의 `update_orca_resident`](../godot/scripts/resident_manager.gd), 공용 예약과 공격은 [`temporary_resident.gd`의 `set_foraging`·`_tick_foraging`](../godot/scripts/temporary_resident.gd)에 있습니다. 실제 피격·퇴장·재등장 시간의 원본은 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)입니다. Task75에서는 변경하지 않았으며, 현재 두 배우의 예약 계약은 [Task82](TASK82_COOPERATIVE_HUNTING.md)를 따라요.

토벌 구역에서 기존 피격·퇴장·3초 재등장 주기가 있는 지점은 `battle_00` 하나입니다. 주민은 이 기존 대상을 세 메인 캐릭터와 같은 예약 풀에서 사용합니다. 현재 예약 위치와 대기 조건은 [Task82 구현 계약](TASK82_COOPERATIVE_HUNTING.md)을 따라요. 다른 메인 캐릭터의 정적 훈련 지점은 기존 동작을 유지합니다. 실제 관측에서는 재등장 시점과 주민의 기존 재시도 주기가 겹치면 사용 가능한 대상을 다음 재시도에서 예약했으며, 3초 재등장 자체는 그대로였습니다.

대상의 기존 `prepare`·`attack`·`react` 순서에 주민 몸체의 움직임을 맞췄습니다. 주기가 끝나면 공격과 예약을 해제하고, 활동이 여전히 `debugging`일 때만 다음 대상을 기다려요. 이 연출은 레지스트리의 활동·진행률·성공·실패를 갱신하지 않으며, 게임에서 대상을 쓰러뜨려도 실제 버그 해결을 뜻하지 않습니다.

활동 변경·승인 요청·단절·완료·실패·취소·제거는 기존 작업 해제를 사용합니다. 단절 시에는 공격을 중단하고 예약을 반환한 뒤 현 위치에 정지해요. `unknown`은 기존 집으로 도보 귀가해 산책을 재개하고, 완료는 기존 도보 퇴장, 실패·취소는 기존 즉시 제거 정책을 따릅니다. coding·researching·testing과 기본·확장 지도, 세 메인 슬롯, 기존 에셋은 그대로 유지했습니다.

## 실행한 검증

Godot 4.7.2에서 새 집중 테스트와 기존 회귀를 실행했습니다. 테스트만 격리 포트 `18775`와 프로세스별 지도 설정 파일을 사용했으며, 사용자 GUI와 8765 서비스는 조작하지 않았어요. Bridge·Adapter, 에셋, Gemini 입력은 변경하지 않았습니다.

```sh
CHIIKAWA_BRIDGE_PORT=18775 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_debugging_hunt.gd
CHIIKAWA_BRIDGE_PORT=18775 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_debugging_hunt.gd -- --expanded
CHIIKAWA_BRIDGE_PORT=18775 godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script res://tests/test_resident_debugging_hunt.gd -- --gui
node bridge/test_orca_adapter.ts
```

기본 지도 headless는 677회, 확장 지도 headless는 1,522회, 실제 별도 GUI는 686회 검사를 통과했고 모두 종료 코드 0이었습니다.

새 [`집중 테스트`](../godot/tests/test_resident_debugging_hunt.gd)는 연속 입장·도보 이동·대상 점유 대기·예약 충돌·중복 스냅샷·공격/피격 순서·퇴장·재등장·재시도·두 주민의 독립 위치 예약·세 메인 슬롯 보존·활동 전환·승인 요청·단절 정지·재연결·귀가·완료·실패·취소·제거를 확인해요. 각 연출 전후 레지스트리를 비교해 실제 작업 결과를 만들지 않는지도 검사합니다.

변경 전 새 집중 테스트는 주민 작업 연결 누락으로 실패했습니다. [재현 로그](task75-focused-before.log), [기본 지도 headless](task75-headless.log), [확장 지도 headless](task75-headless-expanded.log), [별도 GUI](task75-gui.log), [공식 활동 분류 Adapter 테스트](task75-adapter.log)를 남겼어요.

기존 회귀 15개는 변경 전후 각각 12개 PASS와 같은 실패 3개였습니다. [변경 전](task75-before.log)과 [변경 후](task75-after.log)의 종료 코드·실패 문구가 일치하는지는 [비교 JSON](task75-regression-comparison.json)에서 확인할 수 있어요.

| 기존 검사 | 변경 전 | 변경 후 |
| --- | --- | --- |
| `agent_monitor` | Mock activity/history did not update independently | 동일 실패 |
| `navigation_contacts` | Agent 0 missed its reserved work slot | 동일 실패 |
| `resident_greeting` | Confirmed same-Run child failed to start a game-only approach | 동일 실패 |

PASS한 기존 회귀는 `hunting_target_cycle`, `resident_testing_exam`, `resident_coding_weeding`, `resident_foraging`, `resident_stroll`, `resident_district_homes`, `orca_world`, `behavior_interactions`, `live_map_selection`, `expandable_district`, `claude_child_resident`, `resident_arrival_departure`입니다.

## 실제 별도 GUI 캡처

모든 캡처는 합성 Orca 입력을 사용한 **Fixture**이며, 화면에도 Fixture와 Live NOT_TESTED를 표시했습니다. 실제 별도 창과 viewport가 모두 900×600인지 검사하고, 같은 주민을 입장부터 작업·귀가·완료 퇴장까지 순간이동 없이 연속 실행했어요. 경로·크기·SHA256은 [캡처 목록](task75-captures.json)에 기록했습니다.

| 장면 | 캡처 |
| --- | --- |
| Before: 기존 도로 입장 | [before-road-entry](images/captures/activities/hunting/task75-fixture-before-road-entry.png) |
| Mid: 토벌 구역 도보 이동 | [mid-walking](images/captures/activities/hunting/task75-fixture-mid-walking.png) |
| Mid: 주민 몸체의 공격 | [mid-attack](images/captures/activities/hunting/task75-fixture-mid-attack.png) |
| Mid: 기존 대상 피격 반응 | [mid-hit](images/captures/activities/hunting/task75-fixture-mid-hit.png) |
| After: 대상 퇴장 | [after-target-exit](images/captures/activities/hunting/task75-fixture-after-target-exit.png) |
| After: 기존 대상 재등장 | [after-respawn](images/captures/activities/hunting/task75-fixture-after-respawn.png) |
| After: Orca 단절 후 정지 | [after-frozen-disconnect](images/captures/activities/hunting/task75-fixture-after-frozen-disconnect.png) |
| After: Bridge 단절 후 정지 | [after-frozen-bridge](images/captures/activities/hunting/task75-fixture-after-frozen-bridge.png) |
| After: 자기 집으로 도보 귀가 | [after-home-return](images/captures/activities/hunting/task75-fixture-after-home-return.png) |
| After: 완료 후 도보 퇴장 | [after-exit](images/captures/activities/hunting/task75-fixture-after-exit.png) |

실제 중첩 Orca 자식 Worker의 공식 활동 근거와 게임 반응을 함께 관측하지 못했으므로 **nested Orca Live NOT_TESTED**입니다. Fixture 결과를 Live 성공으로 보고하지 않습니다.

## 변경 파일과 산출물

런타임 변경은 `godot/scripts/temporary_resident.gd`, `godot/scripts/village_world.gd` 두 파일이며 [변경 전후 패치](task75-runtime.patch)를 남겼습니다. `godot/tests/test_resident_debugging_hunt.gd`를 추가했고, 이 문서와 [Task73 작업 복귀 설명](TASK73_RESIDENT_DISTRICT_HOMES.md)의 관련 문장 한 곳만 갱신했어요.

산출물은 이 문서에서 연결한 `docs/task75-*.log` 8개(문서 검사 로그 포함), `task75-runtime.patch`, `task75-regression-comparison.json`, `task75-captures.json`, `task75-fixture-*.png` 10개입니다. 기존 프로젝트 전체가 untracked 상태였으므로 reset·merge·commit 없이 해당 파일만 직접 보완했습니다.

정확한 변경·추가 파일 목록은 [파일 목록](task75-files.json)에 정리했습니다. 문서 말투 검사도 [로그](task75-doc-check.log)에 남겼어요.
