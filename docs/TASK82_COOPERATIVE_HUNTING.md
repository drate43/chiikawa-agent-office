# Task82 협동 토벌 v1

기존 대상은 예약을 한 배우에게만 허용해서 치이카와·하치와레 또는 메인 배우·임시 주민이 같은 몬스터를 함께 공격할 수 없었습니다. 기존 토벌 대상에 독립 예약 위치를 하나 연결해, 두 배우가 각자 이동하고 기존 공격 연출을 함께 재생하도록 바꿨어요.

## 구현 계약

예약·공격·피격·퇴장·재등장 계약의 원본은 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)이며, 협동 위치 구성은 [`world_builder.gd`](../godot/scripts/world_builder.gd)의 `setup_interactions`, 메인 배우의 예약 우선순위는 [`cast_director.gd`](../godot/scripts/cast_director.gd)의 `find_action_point`에 있습니다. 정적 훈련 대상과 다른 활동 매핑은 유지하며, 별도의 전투 시스템이나 에셋을 추가하지 않았습니다.

| 동작 | 계약을 구현한 위치 |
| --- | --- |
| 기존 몬스터의 서로 다른 두 위치 | `world_builder.gd`의 `setup_interactions` |
| 각 위치의 독립 예약·해제 | `reserve`, `release` |
| 배우별 공격 중복 억제와 짧은 피격 | `record_hunting_attack`, `_emit_work_marker` |
| 도착 차이와 한 배우의 이탈 처리 | `start_work`, `_complete_cycle`, `release` |
| 기존 재등장 타이머 | `_process`, `HUNTING_RESPAWN_SECONDS` |

첫 배우는 혼자면 기존 한 주기를 마칩니다. 두 번째 배우가 이미 예약하고 이동 중이면 첫 배우는 자기 위치에서 기다려요. 두 번째 배우가 도착하면 먼저 도착한 배우도 기존 공격을 다시 재생하지만, 같은 배우의 같은 대상 주기 공격은 다시 피격으로 세지 않습니다. 참여 배우들의 공격이 끝나면 두 위치를 먼저 비활성화하고 각각의 기존 완료 콜백을 호출해요.

활동의 근거는 기존 Bridge·Adapter가 전달하는 명시적 `debugging`입니다. `ready`·`in_progress`·같은 Run에 속했다는 사실만으로 참여를 만들지 않아요. 기존 승인 요청·활동 변경·연결 단절·완료 정책을 통해 해당 배우의 예약과 타임라인만 해제하며, 다른 위치의 배우는 계속할 수 있습니다. 실제 연결 전체가 끊긴 경우에는 기존 정책대로 그 연결에 속한 배우들이 모두 정지해요.

토벌 연출은 레지스트리·진행률·실제 Worker 성공을 변경하지 않습니다. 실제 버그 해결이나 Worker끼리의 코드 협업을 나타내지 않아요. Bridge·Adapter·8765 서비스·사용자 GUI·이미지 에셋을 변경하지 않았으며, 기본 2560 지도와 확장 3200 지도를 유지했습니다.

## 실행한 검증

Godot 4.7.2에서 [집중 테스트](../godot/tests/test_cooperative_hunting.gd), 기존 solo 주기, 주민 작업 다섯 가지를 실행했습니다. 테스트는 프로세스별 지도 설정과 격리 포트 `19882`를 사용해요. 최종 headless 8회가 모두 종료 코드 0으로 통과했고, 기본·확장 지도 집중 검사는 각각 40개 항목을 확인했습니다. 전체 명령·종료 코드·출력은 [최종 검증 로그](task82-validation.log)에 있어요.

```sh
CHIIKAWA_BRIDGE_PORT=19882 godot --headless --path godot --fixed-fps 60 --script res://tests/test_cooperative_hunting.gd
CHIIKAWA_BRIDGE_PORT=19882 godot --headless --path godot --fixed-fps 60 --script res://tests/test_cooperative_hunting.gd -- --expanded
CHIIKAWA_BRIDGE_PORT=19882 godot --path godot --disable-vsync --resolution 900x600 --fixed-fps 60 --script res://tests/test_cooperative_hunting.gd -- --gui
```

집중 검사는 두 참가자와 공격, 서로 다른 예약 위치, 공격 시 몸체 간격, 중복·비예약 공격 거절, 한 명의 이탈, 대상의 한 번 퇴장과 재등장, 남은 배우의 solo 연출, 활동·승인·단절·완료 시 해제, 작업 복귀를 확인합니다. 기존 회귀는 `hunting_target_cycle`, `resident_debugging_hunt`, `resident_coding_weeding`, `resident_foraging`, `resident_testing_exam`, `resident_planning_study`입니다. 기존 토벌 검사의 한 명 독점 관련 기대값만 현재 계약에 맞췄으며, 중단·재등장·예약 보호 검사는 유지했어요.

## 별도 GUI 캡처와 한계

[GUI 로그](task82-gui.log)의 실행은 사용자 창과 별개의 실제 Godot 창에서 62개 검사를 통과했습니다. 창과 viewport가 모두 900×600인지 검사했으며, 같은 배우들을 순간이동 없이 연속 실행해 이동·공격·몬스터 반응·퇴장·재등장·작업 복귀를 캡처했어요. 확장 지도 Fixture에서는 주민의 도로 입장 동안 중립 메인 배우의 기존 배정을 해제해 현재 위치에서 기다리게 했습니다. GUI도 같은 Fixture 설정을 사용해요.

| 장면 | 치이카와·하치와레 | 메인·임시 주민 |
| --- | --- | --- |
| 이동 | [도보 이동](images/captures/activities/hunting/task82-fixture-cast-walking.png) | [도로 입장](images/captures/activities/hunting/task82-fixture-resident-road-entry.png) |
| 공동 공격 | [두 메인 배우](images/captures/activities/hunting/task82-fixture-cast-joint-attack.png) | [메인과 주민](images/captures/activities/hunting/task82-fixture-resident-joint-attack.png) |
| 몬스터 피격 | [공격 반응](images/captures/activities/hunting/task82-fixture-cast-monster-hit.png) | [공격 반응](images/captures/activities/hunting/task82-fixture-resident-monster-hit.png) |
| 대상 퇴장 | [퇴장](images/captures/activities/hunting/task82-fixture-cast-departure.png) | [퇴장](images/captures/activities/hunting/task82-fixture-resident-departure.png) |
| 재등장 | [재등장](images/captures/activities/hunting/task82-fixture-cast-respawn.png) | [재등장](images/captures/activities/hunting/task82-fixture-resident-respawn.png) |

주민의 기존 작업 복귀도 [별도 캡처](images/captures/activities/hunting/task82-fixture-work-return.png)로 남겼습니다. 경로·크기·SHA256은 [캡처 목록](task82-captures.json), 전체 변경 파일과 산출물은 [파일 목록](task82-files.json)에서 확인할 수 있습니다.

**모든 캡처는 합성 관측 입력을 사용하는 Fixture이며 Live는 NOT_TESTED입니다.** 실제로 debugging이 확인된 Worker 두 명을 함께 관측하지 못했으므로 Live 성공으로 보고하지 않습니다. 일반 Run 상태를 debugging 근거로 사용하지 않았어요. 기존 solo 테스트 로그에는 격리 포트의 Bridge 연결 재시도 경고가 남아 있지만, 테스트 자체는 종료 코드 0으로 통과했습니다. 런타임 변경은 [패치](task82-runtime.patch)에 남겼습니다. 전체 프로젝트가 기존부터 untracked 상태여서 reset·merge·commit 없이 관련 파일만 수정했습니다.
