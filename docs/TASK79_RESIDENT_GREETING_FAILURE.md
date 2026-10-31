# Task79 주민 인사 실패 조사

`resident_greeting`은 입장 중인 주민에게 산책·인사 시작을 기대하며 실패했습니다. Task68의 입장 경로가 끝나기 전에 빈 `route`를 보고 반복문을 빠져나왔어요. 도착을 실제 이동으로 완료한 뒤 기존 인사 검사를 실행하도록 테스트를 고쳤으며, 런타임 변경은 없습니다.

## 관측과 원인

Godot `4.7.2.stable.official.ed1daf0bf`, 격리 포트 `19781`, 고정 60FPS로 실행했습니다. 테스트의 지도 설정은 프로세스별 `user://task79_*.cfg`로 분리하고 Bridge polling을 껐어요. 사용자 GUI·지도 설정·포트 8765는 조작하지 않았습니다.

[수정 전 계측 로그](task79-before-observed.log)의 실패는 process frame **5**, physics frame **6**입니다.

| 항목 | 실패 시 관측값 |
| --- | --- |
| 주민 위치 | `(1601.804, 585.9224)` |
| 입장 | `passage_phase=arriving`, 남은 `passage_route` 4점 |
| 산책·인사 | `route=[]`, `strolling=false`, `greeting_active=false` |
| 예약 | `home_index=-1`, `foraging_point=null` |
| 부모 | `Resting`, `route=[]`, 확인된 같은 Run의 부모 |
| 관측 상태 | 부모·자식 모두 `running / connected / unknown`, 자식 `eventSequence=1` |
| 인사 관계 검사 | `resident_manager.resident_greeting_available=true` |

`TemporaryResident._advance_movement`는 `passage_route`를 먼저 이동합니다. 기존 테스트는 두 번의 합성 0.1초 이동 뒤 산책용 `route`가 비었다는 이유로 기다림을 끝냈어요. 아직 `strolling=false`이므로 인사 시작 조건을 만족하지 못합니다. 실제 값과 이동 완료 후 PASS를 근거로 **오래된 테스트의 입장 전제**를 원인으로 판정했습니다. 비동기 스케줄 지연이나 런타임 인사 결함은 이번 재현에서 확인되지 않았어요.

계약 원본은 [Task68](TASK68_RESIDENT_ARRIVAL_DEPARTURE.md)의 입장 우선순위와 [Task73](TASK73_RESIDENT_DISTRICT_HOMES.md)의 집 배정·귀가 동작입니다. 인사 목적지나 부모 확인 조건, 화답, 이동 속도, 예약 처리는 바꾸지 않았습니다.

## 변경과 검증

[`test_resident_greeting.gd`](../godot/tests/test_resident_greeting.gd)는 입장 중 인사 금지와 입장 완료를 검사합니다. 이후 기존 산책 우선·접근·화답·귀가·중복 방지·관측 상태 보존 검사를 그대로 실행해요. 기존 19개 중단 조건을 `approach`와 `greet` 두 단계에서 검사하며, 작업 예약 소유권·취소 후 해제·걸어서 퇴장·제거 후 집 예약 해제도 확인합니다. `--expanded`는 같은 전체 검사를 Task73 집 배정 상태에서 실행해요.

[`test_resident_greeting_gui.gd`](../godot/tests/test_resident_greeting_gui.gd)는 별도 실제 900×600 창에서 기본·확장 지도와 취소 사례를 연속 실행합니다. 부모의 초기 중립 상태만 Fixture로 배치하며, 주민은 입구부터 실제 프레임으로 이동해요. 이동에는 직접 `_process` 호출이나 순간이동을 사용하지 않습니다. 화면에는 `FIXTURE`, 단계명과 `Live NOT_TESTED`를 표시하고 창 크기·렌더 크기를 모두 검사합니다.

```sh
CHIIKAWA_BRIDGE_PORT=19781 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_greeting.gd
CHIIKAWA_BRIDGE_PORT=19781 godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_greeting.gd -- --expanded
CHIIKAWA_BRIDGE_PORT=19781 godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --path godot --script res://tests/test_resident_greeting_gui.gd
```

| 실행 | 결과·근거 |
| --- | --- |
| 원본 headless | exit 1, [기존 실패](task79-before-resident_greeting.log)·[계측](task79-before-observed.log) |
| 원본 검사 순서의 별도 900×600 GUI | exit 1, [로그](task79-before-gui.log)·[Fixture 캡처](images/captures/activities/social/task79-before-fixture.png) |
| 수정 후 기본·확장 headless | exit 0, [기본](task79-after-resident_greeting.log)·[확장](task79-after-expanded.log) |
| 수정 후 실제 GUI | exit 0, 10,183개 검사, [전체 연속 로그](task79-after-gui.log) |
| 이동을 막은 음성 대조 | exit 1, [이동 검출](task79-negative-no-movement.log) |
| 화답을 지운 음성 대조 | exit 1, [화답 검출](task79-negative-no-reply.log) |

실제 GUI의 단계별 캡처는 같은 프로세스에서 생성했습니다. 기본 지도에서는 같은 주민 인스턴스가 돌아오고 퇴장한 뒤 확장 지도로 전환해 다음 주민을 검사해요.

| 연속 단계 | 기본 지도 | 확장 지도 |
| --- | --- | --- |
| 입구 | [입장](images/captures/activities/social/task79-entry.png) | [입장](images/captures/activities/social/task79-entry_district.png) |
| 부모 접근 | [접근](images/captures/activities/social/task79-approach.png) | [접근](images/captures/activities/social/task79-approach-district.png) |
| 인사·화답 | [화답](images/captures/activities/social/task79-reply.png) | [화답](images/captures/activities/social/task79-reply-district.png) |
| 집 복귀 | [귀가](images/captures/activities/social/task79-home.png) | [귀가](images/captures/activities/social/task79-home-district.png) |
| 퇴장 시작 | [퇴장](images/captures/activities/social/task79-departure.png) | [퇴장](images/captures/activities/social/task79-departure-district.png) |

확장 주거지의 새 자식마다 입장·접근을 실제 프레임으로 진행하고, [확인된 작업](images/captures/activities/social/task79-work-cancelled.png)·[Bridge 단절](images/captures/activities/social/task79-disconnect-cancelled.png)·[성공 후 퇴장](images/captures/activities/social/task79-departure-cancelled.png)으로 인사를 취소했습니다. 작업 예약 소유권과 취소 후 해제, 단절 중 120프레임 정지, 퇴장 완료 후 주민·집 예약 제거를 검사해요. GUI에서는 접근 단계의 세 사례를, headless에서는 두 인사 단계의 38개 조합을 확인합니다.

음성 대조는 최종 테스트의 임시 사본에서만 접근 이동을 중지하거나 부모 화답을 지웠습니다. 이동과 화답이 깨진 경우 기존 assertion이 실패하므로, 기대값을 낮춰 PASS로 만든 변경은 아닙니다.

관련 회귀 `resident_arrival_departure`, `resident_district_homes`, `resident_stroll`, `resident_hamlet`, `claude_child_resident`, `resident_coding_weeding`, `orca_world`는 같은 포트·60FPS에서 두 차례 모두 exit 0입니다. 첫 실행은 `task79-regression-*.log`, 취소·예약 검사를 보강한 뒤의 재실행은 `task79-regression-repeat-*.log`에 남겼어요. 두 실행 사이에도 런타임 파일은 같으며, 테스트 변경 전후의 런타임 비교로 오인하지 않습니다.

전체 변경 파일은 [정확한 파일 목록](task79-files.txt)에 기록했습니다. [테스트 변경 패치](task79-tests.patch)에 수정 전 사본과의 차이를 보존했습니다. 프로젝트 전체가 기존 untracked 상태였으며 reset·merge·삭제·정리 작업은 하지 않았어요. Bridge·Adapter·에셋·Orca 깊이를 변경하거나 이미지·Gemini 업로드를 수행하지 않았습니다.

실제 중첩 Orca Live는 **NOT_TESTED**입니다. 이번 결과는 확인된 부모·자식 관계를 입력한 Fixture이며 실제 Worker 간 협업이나 작업 진척을 뜻하지 않아요.
