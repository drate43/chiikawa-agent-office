# 세 주인공의 고유 행동

원본 계약은 [`contracts/action_catalog.json`](../contracts/action_catalog.json)의 `*_unique_0*` 항목입니다. 세 행동 모두 캐릭터별 `character_unique_01`~`03` 슬롯에 대응하며, 원작의 특정 장면을 확인한 애니메이션이 아니므로 `invented`입니다. 의미가 가까운 v1 이미지 6개는 임시 후보 클립으로 연결했고, 나머지는 기존 캐릭터 이미지에 짧은 Godot 이동·기울기·크기 변화를 적용합니다([출처와 매핑](../godot/assets/candidates/v1_temp_clips_SOURCE.md)). 승인된 개별 시트가 생기면 후보를 교체합니다.

| 캐릭터 | 행동 ID | 모습 | 발동 조건 |
| --- | --- | --- | --- |
| 치이카와 | `chiikawa_unique_01` | 작게 움츠린 잡초 당김 | 예약한 잡초 작업의 홀수 번째 방문 접촉 마커 |
| 치이카와 | `chiikawa_unique_02` | 뒤로 물러나는 긴장 동작 | 예약한 토벌 작업의 실제 상호작용 주기 |
| 치이카와 | `chiikawa_unique_03` | 작은 환호 | 순서가 확인된 시험 통과 이벤트 |
| 하치와레 | `hachiware_unique_01` | 크게 흔들며 잡초 당김 | 예약한 잡초 작업의 홀수 번째 방문 접촉 마커 |
| 하치와레 | `hachiware_unique_02` | 동료를 향한 응원 동작 | 같은 상호작용 지점의 가까운 동료가 있을 때 기존 응원 조건 충족 |
| 하치와레 | `hachiware_unique_03` | 큰 환호 | 순서가 확인된 시험 통과 이벤트 |
| 우사기 | `usagi_unique_01` | 불규칙한 도약 | 예약한 잡초 작업의 홀수 번째 방문 접촉 마커 |
| 우사기 | `usagi_unique_02` | 빠른 토벌 돌진 | 예약한 토벌 작업의 실제 상호작용 주기 |
| 우사기 | `usagi_unique_03` | 높은 도약 | 순서가 확인된 시험 통과 이벤트 |

행동 선택은 [`behavior_controller.gd`](../godot/scripts/behavior_controller.gd), 짧은 임시 모션과 개별 클립 우선 재생은 [`mock_agent.gd`](../godot/scripts/mock_agent.gd)에 있습니다. 시험 책상 자체의 반복 동작만으로 성공을 추정하지 않습니다.

별도로 `reviewing` 활동은 `review` 구역의 `StickerDesk`에서 `sticker_work`를 재생합니다. 치이카와는 로컬 Codex 미니펫의 리뷰 행을 임시 그림으로 사용하지만 스티커를 붙이는 그림은 아닙니다([출처](../godot/assets/candidates/codex_minipet_chiikawa/SOURCE.md)). 하치와레와 우사기는 기존 이미지의 짧은 좌우 움직임을 사용합니다.

`sleeping`은 관찰 활동이 `idle`이고 음식 없는 휴식 지점에 10초 이상 연속 머문 경우에만 켜집니다. 잠든 상태에서 다른 관찰 활동이 들어오면 `waking_up`을 잠시 보여준 뒤 해당 활동으로 이동합니다. `grass_pull_hard`는 잡초 작업의 두 번째 방문 접촉 마커마다 일반 당김과 번갈아 나타나는 게임용 강한 당김입니다. 이는 실제 에이전트 작업 난도를 뜻하지 않습니다. 세 동작 모두 원작 특정 자세를 확인하지 못한 `invented`이며, 승인 클립이 없을 때 Godot 변형 모션을 사용합니다.

클립이 제공되면 매니페스트의 `animation_id`와 캐릭터 프로필의 `behavior_variants`로 변형을 선택합니다. `required_props`는 현재 작업 지점의 오브젝트 종류를 확인하고, `interrupt_priority`는 더 높은 우선순위 클립이 작업 체류 시간을 앞당길 수 있는지 판정합니다. 캐릭터 지원은 캐릭터별 클립 인덱스와 매니페스트 `character_id`를 대조합니다. 구역은 지도 레이아웃, 소품의 실제 종류는 상호작용 오브젝트가 원본이므로 행동 카탈로그에 복사하지 않습니다. 별도의 `animation_variants` 목록도 두지 않고 캐릭터 프로필의 기존 변형 맵을 사용합니다.
