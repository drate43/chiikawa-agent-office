# Task73 확장 주거지의 주민 집 배정

확장 지도의 집 두 채는 이전까지 생활 배경이었습니다. 이제 명시적으로 선택한 확장 지도에서 기존 registry가 확인한 자식 주민에게 집을 하나씩 예약해요. 새 주민은 기존 도로 입구에서 걸어오며, 기본 지도에서는 기존 주거지의 배치와 경로를 사용합니다.

## 배정과 이동

집 위치의 원본은 [`village_district_candidate.tres`](../godot/world/village_district_candidate.tres)의 `outer_living.homeOffsets`입니다. 기존 그림 좌표를 옮긴 값이며, [`village_art.gd`](../godot/scripts/village_art.gd)도 같은 값을 사용해요. 새 집이나 이미지, 캐릭터는 추가하지 않았습니다.

[`TemporaryResident.home_index`](../godot/scripts/temporary_resident.gd)는 배우 인스턴스가 소유한 예약입니다. 두 집이 차면 나머지 주민은 기본 주거지를 사용하고, 빈집이 생기면 기존 주민이 걸어서 이동해요. 중복 스냅샷·활동 변경·단절로 예약을 바꾸지 않으며, 주민 제거와 Mock 전환으로 인스턴스가 사라지면 예약도 함께 정리됩니다.

입장·이사에는 기존 passage 이동을 사용합니다. 도착하면 기존 산책, [Task80 개방 이후 공동 쉼터 왕복](TASK80_COMMUNITY_RESTORATION.md), 확인된 채집·잡초 작업, [Task74 시험 필기](TASK74_RESIDENT_TESTING_EXAM.md), [Task75 토벌](TASK75_RESIDENT_DEBUGGING_HUNT.md), [Task76 독서](TASK76_RESIDENT_PLANNING_STUDY.md)를 이어가요. [Task83 주민 바구니 식사](TASK83_RESIDENT_SHARED_PANTRY.md)도 배정된 집으로 걸어 돌아옵니다. 작업에서 중립 활동으로 돌아오거나 인사를 마치면 예약한 집으로 걸어 돌아옵니다. 첫 번째 집의 명시적 Idle 실내 진입과 문을 통한 복귀는 [Task84](TASK84_VILLAGE_HOUSE_INTERIOR.md)를 확인해 주세요. 완료 또는 명시적 Claude `session_end`는 기존 Task68 퇴장 경로를 따르며, 실패·취소·중단은 기존 즉시 제거 정책을 유지합니다.

| 상황 | 처리 |
| --- | --- |
| 기본 지도 | 기존 주거지 기준점·배치 offset·zone 경로 |
| 확장 선택·복원 | 기존 registry의 주민만 빈집 배정, 도로에서 입장 또는 현재 위치에서 도보 이사 |
| 반복 스냅샷·작업·휴식 | 집 예약 유지, 기존 활동과 자원 예약 사용 |
| 단절·재연결 | 현 위치 정지, 집 예약 유지, 같은 인스턴스와 남은 passage 재개 |
| 지도 축소 | 외곽 집 예약 해제 후 기본 주거지로 도보 복귀, 복귀 완료까지 확장 경계 유지 |
| 단절 중 축소 | 단절 주민은 정지, 재연결·복귀까지 지도 전환 대기 |
| 입장 중 축소·이사 중 완료 | 현재 위치에서 복귀 또는 퇴장 경로로 전환 |
| 완료·session_end | 걸어서 퇴장할 때까지 기존 집 예약 유지, 제거 후 빈집 재사용 |

Orca의 부모 관계는 기존 같은 Run의 `parentDispatchId` 확인을 그대로 따릅니다. Provider Session ID로 부모를 추정하지 않으며, Bridge·Adapter를 수정하지 않았어요. `unknown`은 관측 상태에서 그대로 유지하고, 게임 이동으로 Worker 진척이나 성공을 생성하지 않습니다.

## 검증

모든 입력은 **Fixture**입니다. 현재 깊이에서 실제 중첩 Orca Live를 실행할 수 없어 **Live NOT_TESTED**로 남깁니다. Godot `4.7.2.stable.official.ed1daf0bf`에서 실행했어요.

```sh
godot --headless --fixed-fps 60 --path godot --script res://tests/test_resident_district_homes.gd
godot --path godot --fixed-fps 60 --max-fps 60 --resolution 900x600 --script res://tests/test_resident_district_homes.gd
```

집중 headless는 1,914회 검사를 통과했어요. 집별 배정·초과 주민·안정성·부모 미확인 제외·입장·생활·작업 후 귀가·휴식 중 단절·재연결·축소·확장·완료·취소·Claude 종료·빈집 재사용을 확인해요. 입장 중 축소와 이사 중 Bridge 단절·완료는 합성 시점 검사에 포함했습니다.

기존 `test_expandable_district.gd`의 즉시 축소 기대는 주민의 퇴장·복귀를 기다린 뒤 경계를 검사하도록 바꿨습니다. 기존 조건을 삭제하지 않았으며, 새로운 도보 복귀 동작에 맞춘 검사 시점 변경입니다.

동일한 `--headless --fixed-fps 60` 명령으로 수정 전 런타임 사본과 수정 후를 비교했습니다. 원본 파일을 임시 사본으로 복사했으며 작업 폴더를 reset하거나 원복하지 않았어요.

| 기존 검사 | 변경 전 | 변경 후 |
| --- | --- | --- |
| `navigation_contacts` | 종료 1: `Agent 0 missed its reserved work slot` | 동일 실패 |
| `orca_world` | 종료 1: `Unknown Orca activity was inferred or assigned to the wrong actor` | 동일 실패 |
| `resident_greeting` | 종료 1: `Confirmed same-Run child failed to start a game-only approach` | 동일 실패 |
| `expandable_district` | PASS | 복귀 대기 반영 후 PASS |
| `live_map_selection` | PASS | PASS |

초기 고정 FPS 없는 실행에서는 `orca_world`가 PASS였고 `live_map_selection`은 40초 제한으로 종료됐습니다. 위 비교는 실행 조건을 맞춘 결과이며, 기존 실패를 이번 기능의 회귀로 합치지 않았습니다. 로그는 [초기 baseline](task73-baseline.log), [동일 조건 baseline](task73-baseline-fixed.log), [최종 회귀](task73-final-regression.log), [집중 headless](task73-headless.log), [실제 GUI](task73-gui.log)에서 확인할 수 있어요.

관련 기존 회귀 12개와 새 집중 검사, 지도 재시작 복원·기본 복원 두 단계를 합쳐 15개 실행이 종료 코드 0으로 끝났습니다. 위 세 기존 실패는 별도 실행으로 기록했어요.

실제 별도 900×600 GUI도 8,567회 검사와 종료 코드 0으로 통과했습니다. 창 크기와 렌더 크기를 함께 검사했으며, 이동 구간은 같은 주민 인스턴스를 실제 프레임으로 연속 재생했어요. 단절 정지는 별도 2초 합성 틱으로도 확인했습니다. 첫 GUI 실행에서 퇴장 직후 제거된 인스턴스를 검사하던 Fixture 오류를 수정하고, 최종 런타임으로 전체 GUI를 다시 실행한 결과입니다. 최종 GUI 로그에는 스크립트 오류가 없습니다.

| 장면 | 실제 GUI 캡처 |
| --- | --- |
| 기존 도로 입구 | [road-entry](images/captures/world/homes/task73-road-entry.png) |
| 두 집의 독립 배정 | [assigned-homes](images/captures/world/homes/task73-assigned-homes.png) |
| 기존 공동 쉼터 휴식 | [rest](images/captures/world/homes/task73-rest.png) |
| 기존 잡초 작업 | [work](images/captures/world/homes/task73-work.png) |
| 작업 후 예약한 집 복귀 | [home-return](images/captures/world/homes/task73-home-return.png) |
| 지도 축소 전 기본 주거지 복귀 | [base-return](images/captures/world/homes/task73-base-return.png) |
| 확정 완료 후 퇴장 시작 | [exit](images/captures/world/homes/task73-exit.png) |
| 빈집 재배정·Claude 종료 후 | [released](images/captures/world/homes/task73-released.png) |

작업 시작 시 프로젝트 전체가 untracked 상태였으며, 기존 파일을 삭제·reset·merge하지 않았습니다. 변경 전 사본과의 [런타임·테스트 패치](task73-runtime.patch)를 함께 남겼어요. 실제 중첩 Orca Live 검증은 계속 **NOT_TESTED**입니다.


후속 `resident_greeting` 실패는 입장 완료 전의 오래된 테스트 전제로 확인했습니다. 입장·인사·화답·집 복귀와 취소·예약 검사의 현재 근거는 [Task79 조사 기록](TASK79_RESIDENT_GREETING_FAILURE.md)에 정리했어요. 이 후속 작업에서 런타임은 변경하지 않았습니다.
