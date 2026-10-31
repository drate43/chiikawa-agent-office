# Task76 확인된 Orca 자식 주민의 독서

확인된 `planning` 주민을 기존 서재의 공유 좌석과 책 연출에 연결했습니다. 도착한 뒤 책을 펼치고 읽고 페이지를 넘기며, 계획 활동이 유지되면 같은 좌석에서 반복해요. 런타임 변경은 두 스크립트의 6개 줄이며 [변경 전후 패치](task76-runtime.patch)에 남겼습니다.

활동 근거는 기존 [`orca_adapter.ts`의 `toolActivity`](../bridge/orca_adapter.ts)가 원본입니다. 실제 Plan·TodoWrite·EnterPlanMode·ExitPlanMode 도구 호출만 확인하며 일반 Task 상태, `ready`, `in_progress`는 계획 근거가 아니에요. Bridge와 Adapter 런타임은 변경하지 않았습니다. [Adapter 검사](task76-adapter.log)는 이 네 도구의 분류와 도구 완료가 Worker 완료를 만들지 않는지 확인합니다.

활성 조건과 구역 연결은 [`resident_manager.gd`의 `update_orca_resident`](../godot/scripts/resident_manager.gd), 좌석 예약·반복·정리는 [`temporary_resident.gd:42`](../godot/scripts/temporary_resident.gd#L42)를 참고해 주세요. 책 소품과 펼치기·페이지 넘기기·생각하기 마커는 기존 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)를 재사용합니다. 시각적 반복 전후 레지스트리를 비교해 계획 진척이나 작업 성공이 생성되지 않는지도 검사해요.

## 검증

아래 명령은 테스트 전용 포트 18776과 프로세스별 지도 설정 파일을 사용합니다. 별도 GUI Fixture에서 같은 주민이 입장·독서·귀가·재작업·단절·퇴장까지 연속으로 움직이며, 실제 창과 viewport가 모두 900×600인지 검사해요.

```sh
CHIIKAWA_BRIDGE_PORT=18776 godot --headless --fixed-fps 60 --path godot --script tests/test_resident_planning_study.gd
CHIIKAWA_BRIDGE_PORT=18776 godot --headless --fixed-fps 60 --path godot --script tests/test_resident_planning_study.gd -- --expanded
CHIIKAWA_BRIDGE_PORT=18776 godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script tests/test_resident_planning_study.gd -- --gui
node bridge/test_orca_adapter.ts
```

집중 검사는 세 메인 캐릭터와 두 주민의 좌석 분리, 좌석 포화·해제 후 재시도, 실제 도착 후 책 시작, 펼치기·페이지 넘기기 마커, 중복 스냅샷의 반복 유지, unknown 귀가, 기존 네 작업 모드 전환, 승인 요청, Orca·Bridge 단절 정지, 완료·실패·취소·제거, 지도 전환 시 책·몸 Tween 정리를 확인합니다. 기본→확장과 확장→기본 모두 기존 집 예약 및 이사 경로를 사용해요.

최종 headless는 기본 지도 775회, 확장 지도 863회 검사를 통과했습니다. 실제 별도 GUI는 789회 검사와 종료 코드 0을 기록했어요. 기존 7개 회귀는 변경 전후 모두 PASS입니다(`resident_testing_exam`, `resident_debugging_hunt`, `resident_coding_weeding`, `resident_foraging`, `resident_district_homes`, `live_map_selection`, `behavior_interactions`). GUI 전용 `study_exam_gui`는 headless에서 변경 전후 150초 제한 시간에 도달했으며, 실제 GUI에서는 [세 캐릭터 전환 검사](task76-main-study-gui.log)를 통과했습니다. 이 기존 검사는 수정하지 않았어요.

결과 로그는 [기본 headless](task76-headless.log), [확장 headless](task76-headless-expanded.log), [별도 GUI](task76-gui.log), [기존 검사 변경 전](task76-baseline.log), [변경 후](task76-regression.log)에 있습니다. 구현 전 새 집중 검사의 좌석 예약 실패도 [재현 로그](task76-red.log)로 보존했습니다.

| 연속 Fixture 장면 | 캡처 |
| --- | --- |
| 입장 전 | [before](images/captures/activities/study/task76-fixture-before.png) |
| 서재 도보 이동 | [walking](images/captures/activities/study/task76-fixture-walking.png) |
| 세 메인 캐릭터와 독립 좌석 독서 | [reading](images/captures/activities/study/task76-fixture-reading.png) |
| 같은 책의 페이지 반복 | [page](images/captures/activities/study/task76-fixture-page.png) |
| 집 귀가 후 산책 | [home-return](images/captures/activities/study/task76-fixture-home-return.png) |
| 단절 후 정지 | [Orca](images/captures/activities/study/task76-fixture-frozen-disconnect.png), [Bridge](images/captures/activities/study/task76-fixture-frozen-bridge.png) |
| 완료 확정 후 퇴장 | [exit](images/captures/activities/study/task76-fixture-exit.png) |

캡처 크기와 SHA256은 [목록](task76-captures.json)에서 확인할 수 있어요. 실제 중첩 자식의 도구 활동을 관측하는 환경은 제공되지 않아 **nested Orca Live NOT_TESTED**입니다. 새 에셋·외부 업로드·사용자 GUI·8765 서비스·깊이 설정은 변경하지 않았으며, 기존 untracked 파일을 보존했습니다.

변경 파일은 `godot/scripts/temporary_resident.gd`, `godot/scripts/village_world.gd`, `godot/tests/test_resident_planning_study.gd`, `bridge/test_orca_adapter.ts`와 이 문서입니다. 기존 문서는 [Task73 집 예약](TASK73_RESIDENT_DISTRICT_HOMES.md)의 작업 목록과 [Task74 시험](TASK74_RESIDENT_TESTING_EXAM.md)의 반복 조건 설명만 현재 구현 링크로 맞췄어요. 로그·패치·캡처는 위 링크에서 확인할 수 있습니다.
