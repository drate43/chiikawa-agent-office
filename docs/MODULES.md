# village_world 모듈 경계

`godot/scripts/village_world.gd`는 조립 지점(composition root)입니다. 책임 하나를 모듈 하나로 옮기고, 월드는 모듈을 만들고 입력·이벤트를 넘기는 일만 합니다. 분리는 동작 변경 없이 코드만 옮기는 작업입니다. 기준 구현은 [`camera_director.gd`](../godot/scripts/camera_director.gd)입니다.

## 경계 규칙

- **월드 참조**: 모듈은 `var world` 하나로 월드를 읽고 씁니다. 월드가 `_ready()`에서 `MODULE.new()` → `module.world = self` → `name` 지정 → `add_child()` 순서로 붙이고, `var <module>`에 보관합니다. 생성자 인자·인터페이스·기반 클래스는 쓰지 않습니다.
- **프레임 순서**: 월드 `_process` 안의 실행 순서가 동작 계약이라 모듈은 스스로 돌지 않습니다. `set_process(false)` 후 월드가 원래 자리에서 `module._process(delta)`를 호출합니다(`riverside_life.gd`와 같음). 순서와 무관한 모듈(`village_day_night.gd`, `village_minimap.gd`)만 자체 `_process`를 씁니다.
- **입력**: 월드 `_unhandled_input`이 모듈의 `handle_unhandled_input(event) -> bool`을 먼저 부르고, `true`면 바로 `return`합니다. `set_input_as_handled()`는 원래 코드가 부르던 자리 그대로 모듈 안에서 부릅니다. `_input`(F1 등 포커스 무시 키)은 월드에 둡니다.
- **이벤트**: UI 시그널은 월드가 연결하고 모듈 메서드로 넘깁니다. 인자가 같으면 메서드를 바로 연결합니다(`monitor_panel.follow_changed.connect(camera_director.set_follow)`). 월드 상태도 같이 바꾸는 시그널은 월드 람다에서 모듈 메서드를 먼저 부르고 나머지를 처리합니다.
- **상태 위치**: 그 책임만 쓰는 변수·상수는 모듈로 옮깁니다. 여러 책임이 공유하는 상태(`agents`, `orca_slots`, `registry`, `social_effects`, `monitor_panel`, `camera` 노드 등)는 다음 분리 전까지 월드에 남기고 모듈이 `world.x`로 읽습니다.
- **이름**: 옮긴 함수는 이름을 유지하고 앞의 `_`만 뗍니다(`_update_group_camera` → `update_group_camera`). 다른 객체가 부르는 함수이기 때문입니다.
- **테스트**: 테스트는 모듈을 직접 가리킵니다(`world.camera_director.group_camera_run_id`). 월드에 전달용 프로퍼티는 만들지 않습니다. 호출 지점이 아주 많아 전달용 프로퍼티를 꼭 둬야 하면 이유를 주석으로 남깁니다.
- **문서**: README·`docs/`에서 옮긴 계약의 원본으로 `village_world.gd`를 가리키는 문장은 새 모듈로 바꿉니다.

## 현재 모듈

| 파일 | 책임 | 연결 방식 |
| --- | --- | --- |
| `camera_director.gd` | 휠 줌·드래그·`0` 배율 초기화, Follow, Quick Focus, `G` 그룹 카메라, `T` 자동 투어, 소셜 장면 강조, 화면 밖 동료 표시 | 자식 Node, 월드가 `_process`·입력·시그널 전달 |
| `guest_visitors.gd` | 쿠리만쥬 휴식 게스트, 시사·모몽가 방문 데모, 치이카와 만남(`tick_momonga_encounter`)과 이름표·대사 겹침 처리 | 자식 Node, 월드가 `_process`·`update_momonga_speech_labels()` 호출 |
| `mock_demo.gd` | 컨트롤 패널의 Mock 소셜 데모·마을 작업 시연(`mock_demo_*`, Esc 중단), 자동 Mock 시나리오 순환(`scenario_remaining`) | 자식 Node, 월드가 `_process`·`tick_scenario`·Esc 입력 전달 |
| `social_director.gd` | 소셜 장면(`start_social`·`tick_social`·`advance_social`·`end_social`·`social_available`)과 `social_scene`·`social_cooldown`·`social_seen_runs`·`social_success_pending`·`social_tweens`. 이름표 `social_effects`는 방문객·주민 인사와 공유해 월드에 둠 | 자식 Node, 월드가 `_process`에서 `tick_social` 호출 |
| `resident_manager.gd` | 임시 주민 생성·갱신·제거(`update_orca_resident`·`remove_resident`), 입퇴장 경로(`resident_passage`), 주거지 배치(`configure_resident_home`·`relocate_resident_homes`), 부모 인사(`tick_resident_greeting` 등), 연결 끊김 정지(`disconnect_live_resident`)와 `orca_residents`·`resident_greeting`·`resident_greeting_seen`. 누가 주민인지 정하는 스냅샷 해석(`_on_orca_snapshot`의 `worldRole`·부모 매칭, `_on_live_session`)은 에이전트 슬롯 분리 전까지 월드에 둠 | 자식 Node, 월드가 `_process`에서 `tick_resident_greeting`·`relocate_resident_homes` 호출 |
| `riverside_life.gd` | 물가·공동 쉼터 방문(인스턴스 2개) | 자식 Node2D, 월드가 `_process` 호출 |
| `village_house_interior.gd` | 오두막 실내 보기 | 자식 Node2D, 월드 `_input`이 Esc 전달 |
| `community_restoration.gd` | 공동 쉼터 복원 진척 저장 | RefCounted, `configure()` |
| `village_minimap.gd` | 미니맵 그리기 | CanvasLayer 자식, 자체 `_process` |
| `village_day_night.gd` | 게임 시간 낮·밤 색 | 자식 Node, `configure()` |
| `village_movement_dust.gd`, `village_art.gd` | 이동 먼지, 지형 그림 | 자식 노드 |
| `agent_registry.gd`, `behavior_controller.gd`, `temporary_resident.gd`, `agent_monitor_panel.gd`, `live_agent_bridge.gd` | 기록 저장, 캐릭터 행동, 임시 주민 액터, 모니터 UI, Bridge 연결 | 기존 단위 |

## 남은 분리 계획

한 작업에 한 모듈씩, 위 규칙을 그대로 따릅니다.

| 예정 모듈 | 옮길 대상(현재 `village_world.gd`) |
| --- | --- |
| 에이전트 슬롯 | `_on_live_session`, `_on_orca_snapshot`의 슬롯 배정, `_release_orca_slot`, `_release_live_session`, `orca_slots`·`live_sessions`·`orca_completion_elapsed` |
