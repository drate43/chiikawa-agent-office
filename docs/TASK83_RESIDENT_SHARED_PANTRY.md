# Task83 주민의 나눔 바구니 방문

같은 Run에서 부모 관계가 확인된 Orca 자식 주민이 명시적 Idle일 때, 배정된 확장 주거지에서 개방된 공동 쉼터로 걸어가 바구니 음식 한 개를 먹고 집으로 돌아옵니다. 기존 방문·이동 그래프·단일 RestSpot 예약·식사 소품을 재사용했어요.

## 계약과 범위

주민 식사 자격과 도착 시 소비의 원본은 [`riverside_life.gd`](../godot/scripts/riverside_life.gd)의 `_resident_pantry_allowed`, `start`, `_transfer_item`, `_process`입니다. 부모 확인은 기존 [`agent_slots.gd`](../godot/scripts/agent_slots.gd)의 `on_orca_snapshot`을 그대로 사용합니다. 집 배정은 [Task73](TASK73_RESIDENT_DISTRICT_HOMES.md), 첫 번째 집 실내에서의 출발·귀가는 [Task84](TASK84_VILLAGE_HOUSE_INTERIOR.md), 개방은 [Task80](TASK80_COMMUNITY_RESTORATION.md), 메인 캐릭터 입출고는 [Task81](TASK81_SHARED_PANTRY.md)을 확인해 주세요.

주민은 소지품을 만들지 않고 도착할 때 바구니의 한 개를 직접 소비합니다. 음식 표시는 기존 `RestSpot.start_work(..., eating=true)`와 기존 주민의 제한된 몸 움직임을 사용해요. 단일 방문과 배우 인스턴스 ID 예약을 함께 검사하므로 메인 캐릭터와 주민 중 먼저 예약한 방문만 소비할 수 있습니다.

음식이 없거나 활동이 unknown이면 기존 산책·휴식을 유지합니다. unknown을 Idle로 간주하지 않아요. 식사 방문 중 작업 시작·조치 필요·승인 대기·단절·종료가 확인되면 기존 취소 경로가 이동과 식사를 멈추고 자신이 소유한 예약만 해제합니다. 도착 전 취소는 음식을 보존하며, 이미 먹은 음식은 환불하지 않습니다.

런타임 변경은 `godot/scripts/riverside_life.gd` 한 파일이며 [변경 패치](task83-runtime.patch)를 남겼습니다. 주민의 다섯 작업 활동, 지도 선택, Bridge와 Adapter, 사용자 GUI, 8765 포트는 수정하지 않았어요. 새 이미지 에셋이나 인벤토리는 추가하지 않았습니다.

## 검증

Godot `4.7.2.stable.official.ed1daf0bf`에서 아래 명령을 실행했습니다. 모든 입력은 독립된 Fixture이며 복원·지도 저장 경로도 별도로 사용해요.

```sh
CHIIKAWA_BRIDGE_PORT=19884 godot --headless --path godot --fixed-fps 60 --script res://tests/test_resident_shared_pantry.gd
CHIIKAWA_BRIDGE_PORT=19883 godot --path godot --disable-vsync --resolution 900x600 --fixed-fps 60 --max-fps 60 --script res://tests/test_resident_shared_pantry.gd
```

집중 headless는 575개 검사를 통과했습니다. 집에서 출발해 도착할 때 한 개만 소비하고 귀가하는 이동, 양방향 메인 캐릭터 예약 경쟁, 중복 스냅샷·소비, 빈 바구니·unknown, 다섯 작업 전환, 승인 필요·단절·완료·실패·취소, 식사 후 취소, 타인 소유 예약 보존을 확인했어요. 후반 취소·경쟁 검사는 합성 위치와 음식을 사용합니다.

기존 회귀 10종도 모두 종료 코드 0으로 통과했습니다. `shared_pantry`, `resident_district_homes`, `community_restoration`, `resident_foraging`, `resident_coding_weeding`, `resident_testing_exam`, `resident_debugging_hunt`, `resident_planning_study`, `orca_world`, `live_map_selection`입니다. `orca_world`에 기존 TCP no-delay 경고가 있었으며 테스트는 통과했어요.

별도 실제 900×600 GUI는 994개 검사와 261개 연속 프레임을 통과했습니다. 한 인스턴스에서 [집 출발](images/captures/activities/pantry/task83-departure.png) → [쉼터 도착](images/captures/activities/pantry/task83-arrival.png) → [식사](images/captures/activities/pantry/task83-eating.png) → [집 복귀](images/captures/activities/pantry/task83-home.png)를 순서대로 캡처했습니다. 이 구간에는 순간이동 없이 실제 프레임마다 걸었고, [연속 프레임 좌표](task83-continuous-frames.csv)를 남겼어요. 화면에 Fixture와 Live NOT_TESTED를 표시합니다. 최초 GUI는 전체 지도 배율이어서 식사 소품이 작았으며, 최종 기록은 확대 배율로 다시 실행했습니다.

명령과 최종 결과는 [검증 로그](task83-validation.log)에 있습니다. 실제 중첩 Orca 자식의 명시적 Idle 입력으로 수행한 Live E2E는 **NOT_TESTED**입니다. Fixture의 부모 관계와 음식은 합성 입력이며 실제 Worker 행동의 증거가 아니에요.
