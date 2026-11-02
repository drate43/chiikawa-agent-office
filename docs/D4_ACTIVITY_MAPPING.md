# D4 활동 매핑: 의뢰 게시판 · 실패 반응 · 노동 갑옷

기획서 §3·§7과 추가개발요건(장소별 갑옷)을 반영한 변경 기록입니다.

## 바뀐 것

- **의뢰 게시판**: `waiting_approval`이 휴식 공간 대신 `central`(생활 광장)로 갑니다. 게시판은 `godot/world/village_layout.tres`의 `zone_info.central.requestBoard`(`position`, `waitSlots`)가 원본이며 `village_art.gd`가 기존 도형으로 그립니다. 대기자는 `waitSlots`의 기존 `RestSpot` 슬롯을 먼저 쓰고 차면 광장의 다른 슬롯을 씁니다(새 구역·새 슬롯 없음). 대기 자세는 `approval_wait` 말풍선(파란 점 세 개)으로, 휴식(음식·작은 움직임)과 구분합니다.
- **임시 주민 보완(2026-10-29)**: 임시 주민도 확인된 사용자 조치 대기에는 게시판으로 이동합니다. 일반 대기·미관측 상태는 기존 주거지 정책을 유지합니다. 판정은 `rules/resident_rules.gd`, 자리 예약·해제와 이동은 `resident_manager.gd`가 담당합니다. Orca의 명시적 성공 완료만 보수 수령 후 퇴장하며, 일반 세션 종료를 성공으로 추정하지 않습니다. [실제 이동 검사](../godot/tests/test_resident_attention_reward.gd)를 통과했습니다. 물가·공동 쉼터·소셜·모몽가 만남은 `waiting_approval`을 계속 제외하고, 승인 대기에는 음식이 나오지 않습니다. 레이아웃의 `rest.supportedActivities`에서 `waiting_approval`을 뺐고 `central`에 더했습니다.
- **Orca 대기**(2026-10-25 결정): Worker가 확인된 질문·승인·입력 대기(`requiresAction`과 해당 범주)이면 `waiting_approval`로 의뢰 게시판에 갑니다. 단순히 막힌 `blocked`는 사용자 조치가 확인되지 않으므로 `idle`로 휴식 공간에 갑니다. 기준은 조치 필요 알림과 같으며 원본은 `godot/scripts/agent_slots.gd`의 `needs_user`입니다.
- **실패 반응**: 확인된 `lifecycle=failed` 전이가 관찰되면 `behavior_controller.play_alert()`가 제자리에서 1.8초 `startled` 반응을 재생하고 그동안 다음 이동은 보류됩니다. Live(`agent_slots.on_live_session`)는 직전 기록이 `failed`가 아니었다가 `failed`가 될 때, Orca(`on_orca_snapshot`)는 이전 lifecycle이 `failed`가 아닐 때 한 번만 재생합니다. 처음 본 세션, 반복 스냅샷, `tool_failed`(lifecycle은 running), `interrupted`, 연결 끊김, `unknown`은 재생하지 않습니다.
- **노동 갑옷**: `staff_npcs.gd`가 레이아웃 `staff` 목록(`id`, `zone`, `position`, `look`, `reacts_to`, 선택 `texture`)을 읽어 NPC를 만듭니다. 대기 동작은 Tween 상하 흔들림(포즈 그림이 없는 포셰트·라멘 갑옷은 좌우 기울기·옆걸음·두리번을 더함), 도착 때는 팔을 드는 손짓입니다. 에이전트 레지스트리·슬롯·모니터에는 등록하지 않습니다.
- **새 작업표 경유**: 새로 배정된 확인 가능한 `coding`·`researching`·`planning`·`reviewing`·`testing`·`debugging`은 캐릭터가 노동 갑옷 앞을 한 번 지나 손짓을 본 뒤 기존 작업 장소로 갑니다. 화면·로그에는 게임 연출로만 기록하고 실제 AgentActivity와 대시보드는 바꾸지 않습니다. Mock 마을 작업 시연과 새 Live/Orca 캐스트 배정에 적용하며 `unknown`·승인 대기·완료에는 적용하지 않습니다. 반복 입력은 경유를 재생하지 않고, 활동 변경·실패·중단·연결 종료·이동 실패는 경유를 취소합니다. 이동 실패 뒤 같은 관찰 활동이 다시 오면 기존 작업 지점으로 직접 재시도합니다. 판단 원본은 `cast_director.gd`의 manager visit 상태와 `behavior_controller.gd`의 경유 이동입니다. [GUI 경유](images/captures/world/staff/labor_armor-assignment-handoff-1280x720.png)·[작업](images/captures/world/staff/labor_armor-assignment-work-1280x720.png)은 실제 Godot 화면이며, 실제 Live Worker의 연속 GUI는 아직 검증하지 않았습니다.

## 계약

- 활동별 기본 목적지는 [`village_layout.tres`](../godot/world/village_layout.tres)의 `activity_zones`가 원본입니다. `village_world.gd`의 `STATE_ZONES`는 이를 읽은 런타임 사본이며, `zone_info.<zone>.supportedActivities`와 목적지가 맞는지는 [`test_activity_zone_data.gd`](../godot/tests/test_activity_zone_data.gd)가 검사합니다.
- 갑옷 추가는 `staff` 항목 한 줄과 `staff_npcs.gd`의 `LOOKS` 항목입니다. 승인된 스프라이트가 생기면 항목에 `texture`(res:// 경로)를 넣으면 `Figure._draw()`의 도형 대신 그 텍스처를 그립니다(발 기준 하단 중앙).
- 도착 이벤트는 `behavior_controller.activity_started(activity, zone)`입니다. 새 반응 종류(`approval_wait`, `startled`)는 `mock_agent.gd`의 기존 말풍선에 색과 표식만 더했고 이미지 에셋은 없습니다.
- 갑옷 위치는 게시판 뒤(위)이며 보수 수령대와는 떨어져 있어, 보수 수령 도착 때는 제자리에서 손짓만 합니다.

## 테스트

- 신규 `godot/tests/test_activity_mapping.gd`: 게시판 슬롯 배정과 해결 시 복귀, 대기 자세 구분, 갑옷 대기·도착 손짓(승인 대기·보수 수령만), 실패 반응 1회·제자리·종료 후 기존 흐름, 도구 실패·중단·끊김·미확인·반복 스냅샷 제외, Orca 실패 단독 반응, 레지스트리·슬롯 불변.
- 옛 `waiting_approval -> rest` 규칙을 담았던 기대값만 고쳤습니다(아래 갱신 목록은 작업 보고 참조).
