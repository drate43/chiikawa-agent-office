# D7 에이전트별 표시·숨기기와 디버그 패널

설계는 [D7_DESIGN.md](D7_DESIGN.md)를 따릅니다. 모듈 위치는 [MODULES.md](MODULES.md)에 있습니다.

## 단축키

기존 입력(`F1`·`H`·`T`·`G`·`0`·`[`·`]`·`WASD`·방향키·`Esc`)과 겹치지 않아 설계안 그대로 확정했습니다. 바뀐 기존 단축키는 없습니다.

| 키 | 동작 |
| --- | --- |
| `V` | 선택한 에이전트 숨김/표시 |
| `F2` | 디버그 패널 열기/닫기 |

둘 다 `T`·`G`와 같은 규칙입니다. 검색창 등 다른 UI 컨트롤에 포커스가 있거나 F1 안내가 열려 있으면 실행되지 않고, Live 목록(`ItemList`)에 포커스가 있을 때는 실행됩니다. F1 안내 문구에 두 키를 추가했습니다(`village_world.gd`의 `Guide`).

## 숨기기 (`actor_visibility.gd`)

- 상태는 키별 `hidden` 사전이며 실행 중에만 유지합니다. 레지스트리에서 사라진 키(슬롯 재배정)는 자동으로 정리합니다.
- 숨기면 액터 노드의 `visible`을 끕니다. 몸·이름표·말풍선·소셜 효과는 자식이라 같이 사라지고, 이동 먼지는 `drawn_puffs()`가 숨긴 액터의 먼지를 거릅니다. 물리·행동 판정·레지스트리·슬롯·현황·조치 필요 알림은 건드리지 않습니다.
- 임시 주민은 오두막 실내 보기가 `hide()`·`show()`를 부르므로 `_process`가 매 프레임 `visible`을 다시 맞춥니다(실내 점유 중이면 계속 숨김).
- Live 목록 행의 눈 아이콘(코드로 그린 16px)은 숨기면 줄 그어진 눈입니다. 아이콘 영역(왼쪽 28px) 클릭이 토글이며, 같은 클릭으로 행 선택도 일어납니다. 숨긴 행을 선택하면 상세만 열고 카메라와 Follow는 움직이지 않습니다(`camera_director.quick_focus`).
- 미니맵은 숨긴 점을 30% 투명도로 그리고, `T`(`tour_worker_keys`)와 `G`(`group_camera_indices`, 동료 방향 표시 포함)는 건너뜁니다. 마을에서 숨긴 캐릭터는 클릭 선택도 되지 않습니다.

## 디버그 패널 (`debug_overlay.gd`)

선택한 에이전트 한 명의 키·Provider, 활동과 `confidence`(Bridge `activitySource`; Mock은 해당 없음), 행동 상태·구역·지점, 재생 중인 클립 ID와 출처, `canon_status`를 보여 줍니다.

- 클립 출처: 스프라이트 애니메이션 이름이 `clip_`으로 시작하면 계약 클립(`action_clips.gd`), 아니면 플레이스홀더 모션입니다(`mock_agent.clip_status()`).
- `canon_status`: `contracts/`를 실행 중 읽을 수 없어 `action_clips.gd`의 `BEHAVIOR_CANON` 사본을 쓰며 `test_action_clips.gd`가 카탈로그와 같은지 검사합니다. 현재 행동은 `current_action_type`(`exam`은 `qualification_exam`)으로 찾습니다.
- 타임라인(최대 20건, 시간순): 초록 "실제"는 레지스트리의 기존 이벤트 기록(Bridge·Orca), 주황 "연출"은 게임이 만든 것입니다. Mock 기록은 실제 이벤트가 아니므로 "연출 (Mock)"로 표시합니다.
- 연출 로그는 `debug_overlay.log_staged(key, text)` 하나로 모읍니다. 호출하는 곳: 소셜 장면(`social_director.advance_social`), 게스트 인사·화답(`guest_visitors`), 물가·공동 쉼터 방문(`riverside_life.start`), 임시 주민 인사(`resident_manager`), 담당 NPC 손짓(`staff_npcs.on_arrival`), 실패 반응·응원(`behavior_controller.staged_event` 신호). 새 연출 모듈은 이 함수를 부르면 타임라인에 나옵니다.
- 프롬프트·명령·경로는 표시하지 않습니다. 고정 필드와 이벤트 이름만 쓰고 `[`는 BBCode 주입을 막으려 이스케이프합니다.
- 임시 주민은 행동 판정·계약 클립이 없어 활동과 타임라인만 나옵니다.

## 검증

`godot/tests/test_actor_visibility.gd`(그림·레지스트리·슬롯·T/G·알림·미니맵·먼지·눈 아이콘·포커스 규칙)와 `godot/tests/test_debug_overlay.gd`(F2, 클립 출처, confidence, 실제/연출 구분, 20건 상한, 민감 정보 비노출, 포커스 규칙)를 headless로 실행합니다. GUI 화면은 확인하지 않았습니다.
