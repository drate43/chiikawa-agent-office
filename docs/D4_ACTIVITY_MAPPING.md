# D4 활동 매핑: 의뢰 게시판 · 실패 반응 · 노동 갑옷

기획서 §3·§7과 추가개발요건(장소별 갑옷)을 반영한 변경 기록입니다.

## 바뀐 것

- **의뢰 게시판**: `waiting_approval`이 휴식 공간 대신 `central`(생활 광장)로 갑니다. 게시판은 `godot/world/village_layout.tres`의 `zone_info.central.requestBoard`(`position`, `waitSlots`)가 원본이며 `village_art.gd`가 기존 도형으로 그립니다. 대기자는 `waitSlots`의 기존 `RestSpot` 슬롯을 먼저 쓰고 차면 광장의 다른 슬롯을 씁니다(새 구역·새 슬롯 없음). 대기 자세는 `approval_wait` 말풍선(파란 점 세 개)으로, 휴식(음식·작은 움직임)과 구분합니다.
- **유지한 정책**: 임시 주민은 승인 대기 중 `hamlet`에 머뭅니다(`resident_manager.gd`). 물가·공동 쉼터·소셜·모몽가 만남은 `waiting_approval`을 계속 제외하고, 승인 대기에는 음식이 나오지 않습니다. 레이아웃의 `rest.supportedActivities`에서 `waiting_approval`을 뺐고 `central`에 더했습니다.
- **Orca 대기**(2026-10-25 결정): Worker가 확인된 질문·승인·입력 대기(`requiresAction`과 해당 범주)이면 `waiting_approval`로 의뢰 게시판에 갑니다. 단순히 막힌 `blocked`는 사용자 조치가 확인되지 않으므로 `idle`로 휴식 공간에 갑니다. 기준은 조치 필요 알림과 같으며 원본은 `godot/scripts/agent_slots.gd`의 `needs_user`입니다.
- **실패 반응**: 확인된 `lifecycle=failed` 전이가 관찰되면 `behavior_controller.play_alert()`가 제자리에서 1.8초 `startled` 반응을 재생하고 그동안 다음 이동은 보류됩니다. Live(`agent_slots.on_live_session`)는 직전 기록이 `failed`가 아니었다가 `failed`가 될 때, Orca(`on_orca_snapshot`)는 이전 lifecycle이 `failed`가 아닐 때 한 번만 재생합니다. 처음 본 세션, 반복 스냅샷, `tool_failed`(lifecycle은 running), `interrupted`, 연결 끊김, `unknown`은 재생하지 않습니다.
- **노동 갑옷**: `staff_npcs.gd`가 레이아웃 `staff` 목록(`id`, `zone`, `position`, `look`, `reacts_to`, 선택 `texture`)을 읽어 NPC를 만듭니다. 대기 동작은 Tween 상하 흔들림, 도착 때는 팔을 드는 손짓입니다. 에이전트 레지스트리·슬롯·모니터에는 등록하지 않습니다.

## 계약

- 갑옷 추가는 `staff` 항목 한 줄과 `staff_npcs.gd`의 `LOOKS` 항목입니다. 승인된 스프라이트가 생기면 항목에 `texture`(res:// 경로)를 넣으면 `Figure._draw()`의 도형 대신 그 텍스처를 그립니다(발 기준 하단 중앙).
- 도착 이벤트는 `behavior_controller.activity_started(activity, zone)`입니다. 새 반응 종류(`approval_wait`, `startled`)는 `mock_agent.gd`의 기존 말풍선에 색과 표식만 더했고 이미지 에셋은 없습니다.
- 갑옷 위치는 게시판 뒤(위)이며 보수 수령대와는 떨어져 있어, 보수 수령 도착 때는 제자리에서 손짓만 합니다.

## 테스트

- 신규 `godot/tests/test_activity_mapping.gd`: 게시판 슬롯 배정과 해결 시 복귀, 대기 자세 구분, 갑옷 대기·도착 손짓(승인 대기·보수 수령만), 실패 반응 1회·제자리·종료 후 기존 흐름, 도구 실패·중단·끊김·미확인·반복 스냅샷 제외, Orca 실패 단독 반응, 레지스트리·슬롯 불변.
- 옛 `waiting_approval -> rest` 규칙을 담았던 기대값만 고쳤습니다(아래 갱신 목록은 작업 보고 참조).
