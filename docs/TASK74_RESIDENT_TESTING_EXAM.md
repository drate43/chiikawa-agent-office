# Task74 확인된 Orca 자식 주민의 시험 필기

확인된 자식 주민의 `testing`을 기존 시험장의 공용 좌석과 종이 필기 연출에 연결했습니다. 세 메인 캐릭터와 같은 예약 풀에서 실제 빈 좌석을 고르고, 기존 길찾기로 도착한 뒤 같은 자리에 앉아 필기를 반복해요. 새 이미지나 시험 결과는 만들지 않았어요.

활동 근거의 원본은 [`orca_adapter.ts`의 `toolActivity`](../bridge/orca_adapter.ts)입니다. 공식 `worker-read --source auto`에서 확인한 테스트 명령을 `testing`으로 분류하는 기존 계약을 그대로 사용해요. `ready`, `in_progress`, 일반 Task 상태나 Worker 성공만으로 시험 활동·합격을 추정하지 않습니다. 부모 확인과 주민 배정도 기존 같은 Run의 `parentDispatchId` 검증을 따릅니다.

조건과 구역 선택은 [`resident_manager.gd`의 `update_orca_resident`](../godot/scripts/resident_manager.gd)에 있습니다. [`temporary_resident.gd`의 `set_foraging`·`_on_forage_cycle`](../godot/scripts/temporary_resident.gd)에 기존 시험 좌석을 전달하며, 좌석 반복 조건은 해당 함수에서 관리해요. 이후 추가된 독서는 [Task76](TASK76_RESIDENT_PLANNING_STUDY.md)을 참고해 주세요. 공용 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)의 `ExamDesk`가 기존 종이와 연필을 움직입니다. researching·coding 주기와 메인 캐릭터의 시험·확인된 결과 반응은 유지했습니다.

활동 변경·승인 요청·단절·완료·실패·취소·제거는 기존 작업 해제를 사용합니다. 연결이 끊기면 자리와 연출을 해제하고 현 위치에서 정지해요. 중립 활동은 기존 집 귀가·산책으로 돌아가며, 완료는 도보 퇴장, 실패·취소는 기존 즉시 제거 정책을 따릅니다. 구현 범위에서 Bridge·Adapter·지도·깊이 설정을 변경하지 않았습니다.

## 실제 검증

Godot 4.7.2에서 아래 명령을 실행했어요. 테스트 프로세스만 미사용 포트 18774를 사용하며 실행 중인 8765 서비스와 기존 GUI는 조작하지 않았습니다. 새 Fixture의 지도 설정 파일도 프로세스별로 분리해 실제 지도 선택을 덮지 않습니다.

```sh
CHIIKAWA_BRIDGE_PORT=18774 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_testing_exam.gd
CHIIKAWA_BRIDGE_PORT=18774 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_testing_exam.gd -- --expanded
CHIIKAWA_BRIDGE_PORT=18774 godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script res://tests/test_resident_testing_exam.gd -- --gui
```

집중 headless는 기본 지도에서 380회, 확장 지도에서 558회 검사를 통과했습니다. 최종 별도 GUI도 396회 검사와 종료 코드 0으로 통과했어요.

집중 Fixture는 기본 2560 지도와 확장 3200 지도에서 입장·실제 좌석 도착·세 메인 캐릭터와 두 주민의 예약 분리·반복 필기·중복 스냅샷·자원 포화와 재시도·귀가·승인 요청·활동 전환·단절 정지·재연결·종료 및 제거를 확인해요. 연출 주기 전후 레지스트리도 비교해 실제 작업 상태나 성공을 만들지 않는지 검사합니다. [기본 headless](task74-headless.log)와 [확장 headless](task74-headless-expanded.log), [별도 GUI 실행](task74-gui.log)에 결과를 남겼습니다.

관련 기존 회귀는 9개가 PASS였고, 아래 세 실패는 원래 런타임 사본에서도 같은 메시지로 재현됐어요. 원본을 reset하지 않고 임시 프로젝트에 변경 전 스크립트를 복사해 비교했습니다. 비교 로그는 [변경 전 고정 FPS 실행](task74-baseline-fixed.log), [원본 런타임의 알려진 실패](task74-known-failures-before.log), [변경 후 회귀](task74-regression.log)에서 확인할 수 있어요.

| 기존 검사 | 변경 전 | 변경 후 |
| --- | --- | --- |
| `agent_monitor` | Mock activity/history did not update independently | 동일 실패 |
| `navigation_contacts` | Agent 0 missed its reserved work slot | 동일 실패 |
| `resident_greeting` | Confirmed same-Run child failed to start a game-only approach | 동일 실패 |

`node bridge/test_orca_adapter.ts`도 PASS였어요. 기존 worker-read의 테스트 명령 분류와 `official_worker_transcript` 근거를 실제 기존 테스트로 확인했으며, [Adapter 로그](task74-adapter-test.log)를 남겼습니다.

PASS한 회귀는 `behavior_interactions`, `resident_coding_weeding`, `resident_stroll`, `orca_world`, `resident_district_homes`, `live_map_selection`, `living_foraging`, `expandable_district`, `claude_child_resident`입니다. 초기 일반 FPS 탐색 로그인 [baseline](task74-baseline.log)은 실제 8765 snapshot과 실행 속도의 영향을 받아 별도로 보존하며, 전후 비교 결론에는 동일한 고정 FPS·격리 포트 결과만 사용했습니다.

## 실제 별도 GUI 캡처

모든 화면은 합성 Orca 입력을 사용한 **Fixture**이며 화면에도 해당 표기를 넣었어요. 같은 주민을 순간이동시키지 않고 900×600 창에서 입장부터 작업·귀가·재작업·단절·퇴장까지 연속 실행했습니다. 창과 viewport 크기를 함께 검사합니다. 8장의 경로·크기·SHA256은 [캡처 목록](task74-captures.json)에 기록했어요.

| 장면 | 캡처 |
| --- | --- |
| 기존 도로 입장 | [road-entry](images/captures/activities/exam/task74-fixture-road-entry.png) |
| 시험장 도보 이동 | [walking](images/captures/activities/exam/task74-fixture-walking.png) |
| 세 메인 캐릭터와 주민의 독립 좌석 필기 | [writing](images/captures/activities/exam/task74-fixture-writing.png) |
| 같은 좌석의 반복 필기 | [repeat](images/captures/activities/exam/task74-fixture-repeat.png) |
| 작업 후 집 귀가 | [home-return](images/captures/activities/exam/task74-fixture-home-return.png) |
| Orca 단절 후 정지 | [frozen-disconnect](images/captures/activities/exam/task74-fixture-frozen-disconnect.png) |
| Bridge 단절 후 정지 | [frozen-bridge](images/captures/activities/exam/task74-fixture-frozen-bridge.png) |
| 완료 확정 후 도보 퇴장 | [exit](images/captures/activities/exam/task74-fixture-exit.png) |

현재 위임 환경에서 실제 중첩 Orca 자식 Worker의 공식 활동 근거를 함께 관측하지 못했으므로 **nested Orca Live NOT_TESTED**입니다. Fixture 성공을 Live 성공으로 보고하지 않습니다.

런타임 변경은 두 스크립트뿐이며 [변경 전후 패치](task74-runtime.patch)에서 확인할 수 있어요. 새 집중 테스트는 [`test_resident_testing_exam.gd`](../godot/tests/test_resident_testing_exam.gd)이며, 기존 계약 문서는 Task73의 작업 복귀 설명 한 문장만 갱신했습니다. 전체 프로젝트가 처음부터 untracked였으므로 기존 파일을 삭제하거나 reset·commit하지 않았습니다.
