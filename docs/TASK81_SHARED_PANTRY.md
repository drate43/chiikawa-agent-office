# Task81 공동 쉼터 나눔 바구니 v1

Task80으로 개방된 확장 지도 공동 쉼터에서 메인 세 캐릭터가 게임 전용 채집물을 나눌 수 있습니다. 기존 한 칸 소지품과 공동 쉼터 방문을 연결했으며 새 인벤토리·경제 체계는 만들지 않았어요. 실제 업무 생산성이나 협업 성과를 나타내는 기능은 아닙니다.

## 동작과 범위

입출고 조건·용량·입고자 판정·방문 취소의 원본은 [`riverside_life.gd`](../godot/scripts/riverside_life.gd)의 `_pantry_allowed`, `_transfer_item`, `cancel`입니다. Idle 전환 시 방문 연결은 [`cast_director.gd`](../godot/scripts/cast_director.gd)의 `route_agent_state`, 기존 음식 연출과 소지품 소비는 [`behavior_controller.gd`](../godot/scripts/behavior_controller.gd)의 `start_idle_rest`를 확인해 주세요.

- 빈 바구니에는 명시적 Idle인 메인 캐릭터가 기존 채집물 한 개를 입고합니다. 다른 명시적 Idle 메인 캐릭터가 빈 소지 칸으로 방문하면 꺼내고 기존 식사로 소비해요.
- 바구니에는 한 개만 들어갑니다. 같은 입고자는 자기 물건을 꺼내지 않으며, 소지 칸이 찬 캐릭터는 바구니 물건을 교체하지 않습니다.
- 임시 주민의 직접 식사는 [Task83 주민 바구니 방문](TASK83_RESIDENT_SHARED_PANTRY.md)으로 확장했습니다. 주민 소지품 없이 소비하며, 기존 휴식도 유지해요.
- 수리 중인 쉼터, 기본 지도, 지도 복귀 중에는 나눌 수 없습니다. 실제 활동·승인 필요·단절·실패 조건은 기존 방문 자격과 취소 경로를 따릅니다.
- 입출고는 예약한 방문의 도착 시 한 번만 처리합니다. 출고 뒤 식사 전 취소하면 캐릭터가 물건을 유지하고, 이미 소비한 식사는 취소해도 환불하지 않아요.
- 입출고에 짧은 바구니 Tween을 사용합니다. 음식 소품과 한 번의 식사 Tween은 기존 `RestSpot`을 재사용합니다.

바구니와 소지품은 실행 중 게임 상태이며 저장하지 않습니다. 지도 전환 중 바구니 내용은 같은 월드 안에서 유지되지만 재실행하면 사라져요. Fixture 테스트는 새 월드와 전용 복원·지도 경로를 사용하므로 Live 저장 자료에 접근하지 않습니다.

## 검증과 증거

Godot `4.7.2.stable.official.ed1daf0bf`에서 실행했습니다. 집중 검사는 [`test_shared_pantry.gd`](../godot/tests/test_shared_pantry.gd)이며 명령과 출력은 [검증 로그](task81-validation.log)에 남겼어요.

```sh
CHIIKAWA_BRIDGE_PORT=19782 godot --headless --path godot --fixed-fps 60 --script res://tests/test_shared_pantry.gd
CHIIKAWA_BRIDGE_PORT=19782 godot --path godot --disable-vsync --resolution 900x600 --fixed-fps 60 --script res://tests/test_shared_pantry.gd
```

집중 headless 42개, 실제 GUI 52개 검사와 회귀 9종이 모두 종료 코드 0으로 통과했습니다.

집중 headless는 채집으로 생긴 한 개의 소유권 이동과 식사 소비, 입고자 재방문, 가득 찬 소지 칸과 바구니, 중복 Idle·입출고·예약·취소, 이동 실패, 승인 대기·승인 필요·실패·단절·미확인, 지도 전환과 닫힌 쉼터를 확인합니다. 후반의 취소 분기 검사는 합성 소지품과 위치 배치를 사용해요.

별도 실제 900×600 GUI의 한 인스턴스에서 아래 다섯 장면을 순서대로 캡처합니다. 모두 `FIXTURE · Live NOT_TESTED`가 화면에 표시됩니다.

| 연속 장면 | 캡처 |
| --- | --- |
| 빈 바구니 | [empty](images/captures/activities/pantry/task81-empty.png) |
| 치이카와 입고 | [deposit](images/captures/activities/pantry/task81-deposit.png) |
| 하치와레 출고, 식사 전 소지 상태 | [pickup](images/captures/activities/pantry/task81-pickup.png) |
| 기존 식사 | [meal](images/captures/activities/pantry/task81-meal.png) |
| 식사 종료, 빈 바구니 | [empty-again](images/captures/activities/pantry/task81-empty-again.png) |

초기 Fixture 배치 이후 이 다섯 장면 사이에는 캐릭터를 순간이동시키지 않습니다. 실제 채집 완료로 물건을 얻고, 치이카와가 입고 후 기존 복귀 동선을 걸어 나간 다음 하치와레가 접근해요. 첫 GUI 시도는 입고 직후 강제 취소로 치이카와가 방문 지점에 남아 후속 동선이 막혀 중단했으며, 최종 시퀀스는 기존 복귀를 사용합니다.

회귀 검사는 `foraging_inventory`, `living_foraging`, `idle_rest`, `reward_loop`, `behavior_interactions`, `community_restoration`, `navigation_crossing`, `orca_world`, `live_map_selection`입니다. 실제 Live의 확인된 researching → 명시적 Idle 입력으로 전체 나눔을 검증하지 않았으므로 **Live는 NOT_TESTED**입니다. Fixture 결과를 Live 성공으로 간주하지 않아요.

변경한 런타임은 `godot/scripts/riverside_life.gd`, `godot/scripts/behavior_controller.gd`, `godot/scripts/village_world.gd`입니다. 새 테스트는 `godot/tests/test_shared_pantry.gd`이며, 문서는 `docs/TASK81_SHARED_PANTRY.md`, `docs/TASK80_COMMUNITY_RESTORATION.md`, `docs/REAL_AGENT_INTEGRATION.md`에 반영했어요. `docs/task81-validation.log`와 위 GUI 캡처 다섯 개도 함께 제공합니다. 기존 사용자 GUI·8765·Bridge·Orca Adapter·이미지 에셋은 변경하지 않았습니다.
