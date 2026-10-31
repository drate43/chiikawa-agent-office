# Task77 navigation_contacts 실패 조사와 수정

`Agent 0 missed its reserved work slot`은 첫 슬롯 도착 실패가 아니었습니다. Agent 0은 physics frame 231에 첫 예약 지점 `meadow_00`에 도착해 작업했고, 검사 시점에는 잡초 재생 후 두 번째 지점 `meadow_06`으로 이동하고 있었어요. 기존 검사는 살아 있는 잡초 순환이 도입되기 전처럼 1800프레임 뒤 모두 정지하고 예약을 유지해야 한다고 가정했습니다.

## 실패 상태와 판단 근거

Godot 4.7.2, physics 60Hz, `--fixed-fps 60`, 외부 Bridge가 없는 격리 포트 19777로 기본 맵을 먼저 재현했습니다. 계측한 전후 실행은 프로세스별 지도 설정 경로를 사용하며 테스트의 Bridge polling을 끕니다. 기존 8765 서비스와 사용자 GUI는 조작하지 않았어요. 시작 배치와 1800프레임 실행은 기존 테스트 그대로예요.

| 관측 지점 | 실제 값 |
| --- | --- |
| 첫 도착 | Agent 0, frame 231, `(115.8532, 594.8989)`, `meadow_00`까지 10.314px |
| 10명 첫 도착 | frame 179–474, `meadow_00`–`meadow_09`, 각 예약 소유자와 도착 위치 확인 |
| 검사 직전 Agent 0 | `(300.423, 774.6024)`, task/activity `coding`, BehaviorController `Navigating` |
| 현재 경로 | `[(500,790),(203,790),(203,696)]`, route_index 1, repath_attempts 0 |
| 현재 예약 | `meadow_06`, owner 0, `occupied`, animation `idle`, cycle_sequence 1 |
| 첫 예약 지점 | `meadow_00`, owner 5, `occupied`; Agent 0 작업 이후 다른 캐릭터에게 재배정 |
| 다른 메인 캐릭터 | 1/2/3 자원 대기, 4/5/7/8/9 다음 예약 지점 이동, 6 도착 중 |
| 경쟁 주민 | `orca_residents=[]`; 원래 재현에는 주민 없음 |
| 최소 발 중심 거리 | 46.013011932373px, 기존 허용 하한 46px 충족 |
| 이동 실패 신호 | 전체 1800프레임에서 0회 |

[Headless 실패 상태](task77-baseline-contacts.log)와 [GUI 실패 상태](task77-baseline-gui.log)에 모든 캐릭터의 위치·경로·양보·배정·이벤트와 모든 풀밭 슬롯의 예약·재생 상태를 기록했습니다. 단일 순간의 화면으로 경로 결함을 추정하지 않고 첫 도착과 자원 재사용까지 추적했어요.

자원 소모와 대기는 기존 [living_grass 테스트](../godot/tests/test_living_grass.gd)가 요구하는 동작입니다. 계약 원본은 [InteractionObject](../godot/scripts/interaction_object.gd)의 소모·재생, [BehaviorController](../godot/scripts/behavior_controller.gd)의 `on_interaction_cycle`, [CastDirector](../godot/scripts/cast_director.gd)의 `on_resource_available`입니다. 이들 런타임 파일은 수정하지 않았어요.

수정 전후의 주기별 상태 로그 147줄이 모두 동일했고, 같은 900×600 GUI의 frame 90/449/1799 PNG도 각 쌍의 SHA256이 동일했어요. 이번 시나리오에서는 충돌·경로·슬롯 결함이 실패 원인이라는 증거가 없으며, 기존 검사의 최종 정지 상태 요구가 실패를 발생시켰어요. 모든 가능한 이동 시나리오의 결함 부재를 주장하지는 않습니다.

## 변경 범위

- [test_navigation_contacts.gd](../godot/tests/test_navigation_contacts.gd)는 고유한 첫 슬롯 예약, 예약 소유자, 도착 거리, 실제 첫 작업 시작, 관측 활동 유지, navigation_failed 부재, 기존 충돌 거리 하한을 검사해요. 자원 순환 뒤에도 첫 슬롯에 정지해 있어야 한다는 조건만 제거했습니다. 선택적 `NAVIGATION_TRACE=1`은 실패 분석용 상태를 출력합니다.
- [test_navigation_diagnostic.gd](../godot/tests/test_navigation_diagnostic.gd)에도 같은 첫 도착 이벤트 기준을 적용했습니다. 실제 이동 실패 신호와 기존 10초 무진행 교착 판정은 유지해요.
- [REAL_AGENT_INTEGRATION.md](REAL_AGENT_INTEGRATION.md)의 기존 Task10 기록 옆에 이번 계약 보정 보고서 링크를 추가했습니다.

원본과 변경분은 [테스트 패치](task77-tests.patch), 기존 assertion을 유지한 계측 재현은 [baseline 계측 패치](task77-baseline-instrumentation.patch)에 보존했습니다. 전체 디렉터리가 작업 시작부터 untracked였으며 기존 파일을 삭제하거나 reset/merge하지 않았어요.

## 실행 명령과 결과

프로젝트 루트에서 아래 명령을 실행했습니다. before는 baseline 계측 패치를 적용한 소스이며, after는 최종 테스트 소스입니다.

```sh
# Before exit 1 / After exit 0, 동일 포트·FPS·1800프레임
CHIIKAWA_BRIDGE_PORT=19777 NAVIGATION_TRACE=1 godot --headless --fixed-fps 60 --path godot --script res://tests/test_navigation_contacts.gd

# Before exit 1 / After exit 0, 각각 별도 창에서 시작→종료 연속 실행
CHIIKAWA_BRIDGE_PORT=19777 NAVIGATION_TRACE=1 TASK77_CAPTURE_LABEL=before godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script res://tests/test_navigation_contacts.gd
CHIIKAWA_BRIDGE_PORT=19777 NAVIGATION_TRACE=1 TASK77_CAPTURE_LABEL=after godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script res://tests/test_navigation_contacts.gd

# Expanded contacts exit 0
CHIIKAWA_BRIDGE_PORT=19779 NAVIGATION_TRACE=1 godot --headless --fixed-fps 60 --path godot --script res://tests/test_navigation_contacts.gd -- --expanded
```

GUI는 실제 창과 viewport가 900×600인지 검사했고 같은 실행에서 이동·도착 뒤 작업·다음 예약 이동을 캡처했습니다. [캡처 목록과 해시](task77-captures.json), [수정 전 이동](images/captures/ui/navigation/task77-before-0090.png), [수정 후 도착 구간](images/captures/ui/navigation/task77-after-0449.png), [수정 후 두 번째 예약 이동](images/captures/ui/navigation/task77-after-1799.png)을 확인할 수 있어요. PNG에는 기존 Mock 캐릭터를 사용했으며 새 이미지 에셋을 만들거나 바꾸지 않았습니다. Orca Live 동작은 검증 범위가 아닙니다.

[회귀 명령·종료 코드](task77-regressions.json)와 [추가 확장 맵 회귀](task77-extra-regressions.json)에 정확한 명령을 기록했습니다. 각 출력은 같은 접두사의 `task77-after-*.log`에 있습니다.

| 검사 | 결과 |
| --- | --- |
| contacts headless 기본/확장, 기본 GUI | PASS, 첫 예약 10곳 모두 도착·작업 |
| navigation_diagnostic 기본/확장 | PASS |
| world, navigation_crossing | PASS, 8방향 입력·스프라이트와 교행 충돌 검사 포함 |
| behavior_interactions, living_grass | PASS |
| 주민 coding, researching | PASS, 메인/주민 공유 예약 검증 포함 |
| 주민 debugging, planning, testing 기본/확장 | PASS |
| resident_stroll, expandable_district, live_map_selection | PASS |
| agent_monitor before/after | 동일 FAIL: Mock activity/history did not update independently |
| resident_greeting before/after | 동일 FAIL: Confirmed same-Run child failed to start a game-only approach |

두 비교용 실패는 격리 포트 19778·고정 60FPS에서 전후 동일했습니다. [monitor before](task77-baseline-agent_monitor.log)/[after](task77-after-agent_monitor.log), [greeting before](task77-baseline-resident_greeting.log)/[after](task77-after-resident_greeting.log)에 근거를 남겼으며 해당 구현과 기대값은 변경하지 않았어요.

수정한 검사의 음성 대조도 실행했습니다. 최종 contacts 스크립트의 `var minimum_distance` 앞에 각각 `world.agents[0].move_speed = 0.0` 또는 `initial_points[0].reserved_by = 99999`를 넣은 임시 복사본을 `/private/tmp/task77/negative-{no-movement,wrong-owner}.gd`로 실행했어요. 명령은 `CHIIKAWA_BRIDGE_PORT=19779 godot --headless --fixed-fps 60 --path godot --script /private/tmp/task77/negative-no-movement.gd`와 같은 형식이며, 두 실행 모두 exit 1입니다. [이동 불가 출력](task77-negative-no-movement.log)과 [예약 소유자 오류 출력](task77-negative-wrong-owner.log)에서 실제 도착이나 예약이 깨지면 통과하지 않는 것을 확인했습니다.

남은 사항은 기존 monitor/greeting 실패입니다. 새 런타임 수정은 필요하지 않았으며 Bridge/Adapter, 주민 5개 활동 구현, 8방향 이동 및 맵 구현은 그대로 유지했습니다.
