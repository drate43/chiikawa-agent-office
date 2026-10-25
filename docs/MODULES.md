# village_world 모듈 경계

`godot/scripts/village_world.gd`는 조립 지점(composition root)입니다. 책임 하나를 모듈 하나로 옮기고, 월드는 모듈을 만들고 입력·이벤트를 넘기는 일만 합니다. 분리는 동작 변경 없이 코드만 옮기는 작업입니다. 기준 구현은 [`camera_director.gd`](../godot/scripts/camera_director.gd)입니다.

## 경계 규칙

- **월드 참조**: 모듈은 `var world` 하나로 월드를 읽고 씁니다. 월드가 `_ready()`에서 `MODULE.new()` → `module.world = self` → `name` 지정 → `add_child()` 순서로 붙이고, `var <module>`에 보관합니다. 생성자 인자·인터페이스·기반 클래스는 쓰지 않습니다.
- **프레임 순서**: 월드 `_process` 안의 실행 순서가 동작 계약이라 모듈은 스스로 돌지 않습니다. `set_process(false)` 후 월드가 원래 자리에서 `module._process(delta)`를 호출합니다(`riverside_life.gd`와 같음). 순서와 무관한 모듈(`village_day_night.gd`, `village_minimap.gd`)만 자체 `_process`를 씁니다.
- **입력**: 월드 `_unhandled_input`이 모듈의 `handle_unhandled_input(event) -> bool`을 먼저 부르고, `true`면 바로 `return`합니다. `set_input_as_handled()`는 원래 코드가 부르던 자리 그대로 모듈 안에서 부릅니다. `_input`(F1 등 포커스 무시 키)은 월드에 둡니다.
- **이벤트**: UI 시그널은 월드가 연결하고 모듈 메서드로 넘깁니다. 인자가 같으면 메서드를 바로 연결합니다(`monitor_panel.follow_changed.connect(camera_director.set_follow)`). 월드 상태도 같이 바꾸는 시그널은 월드 람다에서 모듈 메서드를 먼저 부르고 나머지를 처리합니다.
- **상태 위치**: 그 책임만 쓰는 변수·상수는 모듈로 옮깁니다. 여러 책임이 공유하는 상태(`agents`, `orca_slots`, `registry`, `social_effects`, `monitor_panel`, `camera` 노드 등)는 다음 분리 전까지 월드에 남기고 모듈이 `world.x`로 읽습니다. 액터별 배열(`agents`·`controllers`·`actor_keys`·`agent_labels`·`agent_badges`)은 결정에 따라 월드에 두고 `cast_director.gd`는 함수만 옮겨 갑니다.
- **이름**: 옮긴 함수는 이름을 유지하고 앞의 `_`만 뗍니다(`_update_group_camera` → `update_group_camera`). 다른 객체가 부르는 함수이기 때문입니다.
- **테스트**: 테스트는 모듈을 직접 가리킵니다(`world.camera_director.group_camera_run_id`). 월드에 전달용 프로퍼티는 만들지 않습니다. 호출 지점이 아주 많아 전달용 프로퍼티를 꼭 둬야 하면 이유를 주석으로 남깁니다.
- **문서**: README·`docs/`에서 옮긴 계약의 원본으로 `village_world.gd`를 가리키는 문장은 새 모듈로 바꿉니다.

## 현재 모듈

| 파일 | 책임 | 연결 방식 |
| --- | --- | --- |
| `camera_director.gd` | 휠 줌·드래그·`0` 배율 초기화, Follow, Quick Focus, `G` 그룹 카메라, `T` 자동 투어, 소셜 장면 강조, 화면 밖 동료 표시 | 자식 Node, 월드가 `_process`·입력·시그널 전달 |
| `guest_visitors.gd` | 쿠리만쥬 휴식 게스트, 시사·모몽가 방문 데모, 치이카와 만남(`tick_momonga_encounter`)과 이름표·대사 겹침 처리 | 자식 Node, 월드가 `_process`·`update_momonga_speech_labels()` 호출 |
| `mock_demo.gd` | 컨트롤 패널의 Mock 소셜 데모·마을 작업 시연(`mock_demo_*`, Esc 중단), 자동 Mock 시나리오 순환(`scenario_remaining`) | 자식 Node, 월드가 `_process`·`tick_scenario`·Esc 입력 전달 |
| `behavior_styles.gd` + `godot/data/behavior_styles.json` | 성격(cautious·cheerful·energetic)별 동작 수치·켜고 끄는 기능. 새 성격은 JSON에 같은 키를 모두 넣어 추가(`test_behavior_styles.gd`가 키 누락 검사) | 정적 조회 `BehaviorStyles.value(style, key)` |
| `social_director.gd` | 소셜 장면(`start_social`·`tick_social`·`advance_social`·`end_social`·`social_available`)과 `social_scene`·`social_cooldown`·`social_seen_runs`·`social_success_pending`·`social_tweens`. 이름표 `social_effects`는 방문객·주민 인사와 공유해 월드에 둠 | 자식 Node, 월드가 `_process`에서 `tick_social` 호출 |
| `resident_manager.gd` | 임시 주민 생성·갱신·제거(`update_orca_resident`·`remove_resident`), 입퇴장 경로(`resident_passage`), 주거지 배치(`configure_resident_home`·`relocate_resident_homes`), 부모 인사(`tick_resident_greeting` 등), 연결 끊김 정지(`disconnect_live_resident`)와 `orca_residents`·`resident_greeting`·`resident_greeting_seen`. 누가 주민인지는 `agent_slots.gd`가 정함 | 자식 Node, 월드가 `_process`에서 `tick_resident_greeting`·`relocate_resident_homes` 호출 |
| `agent_slots.gd` | 실제 에이전트와 캐릭터 슬롯 배정: Live 세션(`on_live_session`·`on_live_snapshot`·`release_live_session`), Orca 스냅샷·History(`on_orca_snapshot`·`on_orca_history`·`release_orca_slot`, Worker lifecycle 판정, 완료 후 해제 `tick_orca_completion`), Bridge 연결 변화(`on_bridge_connection`), 주민 판별(parentDispatchId·parentAgentId → `resident_manager`), 스냅샷의 소셜 시작·성공 신호(→ `social_director`), Live 목록(`refresh_live_list`)과 `live_records`·`orca_workers`·`orca_completion_elapsed`. `live_sessions`·`orca_slots`·`orca_runs`·`orca_connection`·`live_mode`는 카메라·소셜·주민·Mock 시연·장소 모듈이 읽어 월드에 둠 | 자식 Node, 월드가 Bridge 시그널을 모듈 메서드에 연결하고 `_process`에서 `tick_orca_completion` 호출 |
| `staff_npcs.gd` | 에이전트가 아닌 장소 담당 NPC(노동 갑옷 등). 레이아웃 `staff` 데이터 항목마다 도형 Figure를 만들고 Tween 대기 동작을 돌리며, 캐릭터가 `reacts_to` 활동으로 해당 zone에 도착하면(`behavior_controller.activity_started`) 손짓. 레지스트리·슬롯·모니터는 건드리지 않음 | 자식 Node2D, 월드가 컨트롤러 시그널을 `on_arrival`로 연결 |
| `control_panel.gd` | 컨트롤·모니터·현황·조치 알림 패널 생성(`setup_controls`·`setup_monitor`)과 `F1` 조작 안내(`setup_controls_help`·`toggle_controls_help`), 화면 크기별 배치(`resize_ui`), `H` 관람·Mock 시연 중 패널 숨김·복원(`update_village_panels`)과 `controls_host`·`controls_panel`·`controls_help`·`focus_before_help`·`panels_before_hide`. `monitor_panel`·`overview_panel`·`attention_panel`·`agent_select` 등 다른 모듈이 함께 쓰는 위젯 참조는 월드에 둠 | 자식 Node, 월드 `_ready`가 `setup_*` 호출, `size_changed`를 `resize_ui`에 연결, `_input`의 F1을 `toggle_controls_help`로 전달 |
| `overview_panel.gd` | 왼쪽 현황판 행(`refresh_overview`)과 조치 알림 버튼(`refresh_attention_notice`·`open_attention`), 활동 아이콘·상태 말풍선 문구(`activity_icon`·`worker_state_label`), 모니터 갱신 진입점 `refresh_monitor`(슬롯·소셜·컨트롤 모듈과 테스트가 호출), 선택 에이전트 행동 상세 `refresh_behavior_detail`과 `overview_signature`·`attention_signature`. 패널 위젯(`overview_panel`·`attention_panel` 등)은 `control_panel.gd`가 만들어 월드에 둠 | 자식 Node(월드 변수 `overview`), 월드가 `_process`에서 `refresh_behavior_detail`·`refresh_monitor` 호출 |
| `world_builder.gd` | 월드 구성: 지형 타일(`setup_ground`), 경로·AStar(`setup_paths`), 소품(`setup_props`), 내비게이션 메시(`setup_navigation`), 지형 그림(`setup_art`), 구역 이름표(`setup_zone_labels`), 상호작용 오브젝트(`setup_interactions`), 낮·밤 환경 목록(`setup_day_night`). 결과(`paths`·`path_graph`·`zone_ids`·`interactions`·`blocking_props`·`day_night`)는 다른 모듈이 읽어 월드에 둠. 개발 지도 비교 전환이 `setup_ground`·`setup_paths`·`setup_navigation`을 다시 부름 | 자식 Node(월드 변수 `world_builder`), 월드 `_ready`가 순서대로 호출 |
| `map_comparison.gd` | 개발 지도 비교(디버그 빌드): `set_map_comparison`(기본↔확장 후보 전환 요청, 선택 저장), `apply_map_comparison`(경계·내비·카메라 한계 재구성, `world_builder`를 다시 호출), 기존 경계로 줄일 때의 대기(`actors_inside_existing`·`return_outside_actors`·`tick_pending_shrink`). `expanded_map`·`pending_existing_map`·`world_size`·`map_settings_path`와 `map_comparison` 드롭다운은 여러 모듈과 테스트가 읽어 월드에 둠 | 자식 Node(월드 변수 `map_switcher`), 월드가 `_process`에서 `tick_pending_shrink` 호출 |
| `input_router.gd` | 이동 입력 액션 등록(`setup_input`), 월드 `_unhandled_input` 본문(`handle_unhandled_input`: 카메라·표시·디버그 모듈 다음 순서로 `[`/`]` 선택, `H` 관람 모드, Esc 게스트 정리, Mock 시연, 오두막 입장 클릭, 액터 클릭), 클릭 선택(`select_actor_at`)과 에이전트 선택(`select_agent`). `_input`(F1·실내 Esc)과 `_unhandled_input` 진입 함수는 엔진 가상 함수라 월드에 남고 `_unhandled_input`은 모듈로 넘기기만 함 | 자식 Node(월드 변수 `input_router`), 월드 `_ready` 첫 줄에서 생성해 `setup_input` 호출 |
| `cast_director.gd` | 캐릭터 생성(`setup_agents`·`spawn_agent`: 캐스트·이름표·배지·행동 컨트롤러), 행동 배정(`assign_agent_state`·`route_agent_state`: 상태 → 구역 → 예약한 행동 지점 → 경로), 행동 지점 선택(`find_action_point`), 상호작용 순환·자원 재생 반응(`on_interaction_cycle`·`on_resource_available`). `agents`·`controllers`·`actor_keys`·`agent_labels`·`agent_badges`·`social_effects`와 `CHARACTER_CAST`는 여러 모듈과 테스트가 읽어 월드에 둠 | 자식 Node(월드 변수 `cast`), 월드 `_ready`가 `setup_agents` 호출, 상호작용 오브젝트 시그널은 `world_builder`가 연결 |
| `riverside_life.gd` | 물가·공동 쉼터 방문(인스턴스 2개) | 자식 Node2D, 월드가 `_process` 호출 |
| `village_house_interior.gd` | 오두막 실내 보기 | 자식 Node2D, 월드 `_input`이 Esc 전달 |
| `community_restoration.gd` | 공동 쉼터 복원 진척 저장 | RefCounted, `configure()` |
| `village_minimap.gd` | 미니맵 그리기와 지도 클릭·드래그 입력을 카메라 이동으로 전달. 관람 모드에서도 표시하고 Mock 시연·조작 안내 중에는 숨김 | CanvasLayer 자식, 자체 `_process`·`_input` |
| `village_day_night.gd` | 게임 시간 낮·밤 색 | 자식 Node, `configure()` |
| `village_movement_dust.gd`, `village_art.gd` | 이동 먼지, 지형 그림 | 자식 노드 |
| `actor_visibility.gd` | 에이전트별 표시·숨기기(`hidden`, `toggle`, `is_hidden`, `is_actor_hidden`)와 `V` 입력. 숨긴 액터의 `visible`만 바꾸고 카메라(`T`·`G`·Quick Focus)·미니맵·먼지·Live 목록 눈 아이콘이 이 모듈에 묻습니다 | 자식 Node, 월드 `_unhandled_input`이 `handle_unhandled_input` 호출, 자체 `_process` |
| `debug_overlay.gd` | `F2` 디버그 패널과 연출 로그 공통 함수 `log_staged(key, text)`(소셜·게스트·물가·주민 인사·NPC 손짓·반응이 호출), 실제/연출 타임라인 | 자식 Node, 월드 `_unhandled_input`이 `handle_unhandled_input` 호출 |
| `action_clips.gd` | 계약 행동 클립 조회(캐릭터별 인덱스 → SpriteFrames, 행동·반응 → 클립 이름, `BEHAVIOR_CANON` 런타임 사본). 월드 모듈이 아니라 `mock_agent.gd`가 쓰는 RefCounted이며 사용법은 [D6B_ACTION_CLIPS.md](D6B_ACTION_CLIPS.md) | `mock_agent.gd._ready()`가 `ActionClips.new(character_id)` 생성 |
| `rules/` (`orca_rules.gd`, `resident_rules.gd`, `monitor_rules.gd`, `camera_math.gd`) | 입력→출력만 있는 순수 판정: Orca Worker 수명·이벤트명·사용자 조치 여부(`agent_slots.gd`), 주민 목표 zone·상태 문구·실내 복귀(`resident_manager.gd`), Live 목록 검색·필터·행 라벨·강조 판정·복사 문구·History 문구·조치 라벨(`monitor_*.gd`), 그룹 카메라 구도(`camera_director.gd`). 규칙: 상태 없는 판단 로직은 `rules/`의 `static func`으로 두고 씬 없이 도는 `tests/test_rules_unit.gd`로 검증한다. 노드·레지스트리·월드를 읽는 코드는 여기 두지 않는다 | `class_name` 없는 RefCounted, 쓰는 모듈이 `preload`로 가져와 `Rules.func()` 호출 |
| `agent_monitor_panel.gd` + `monitor_filters.gd`, `monitor_live_list.gd`, `monitor_detail.gd`, `monitor_history.gd` | 모니터 패널. 패널은 Live/History 전환·`selected_key`·`social_reaction`·Follow·시그널(`agent_selected`, `follow_changed`, `closed`, `visibility_toggled`)과 `refresh()` 순서만 맡고 `agent_list`는 목록 위젯을 가리킴. `monitor_filters`는 Run·Provider·상태 필터, 빠른 필터, ID 검색, 초기화, `orca_runs`. `monitor_live_list`는 필터를 적용한 행 구성·눈 아이콘·상태 전환 강조(`HIGHLIGHT_*`)·`[`/`]` 선택(`select_adjacent_live_agent`)과 `list_keys`. `monitor_detail`은 선택 에이전트 상세·계획 진행률·타임라인·Orca Run 요약·정보 복사. `monitor_history`는 Orca History 목록·필터·이전/다음·상세 | 패널의 `_ready`가 부품 4개를 `Part.new()` → `part.panel = self` → `build(부모)`로 붙임(RefCounted, Node 아님). 외부는 `monitor_panel.filters`·`live_list`·`detail_view`·`history`로 접근 |
| `agent_registry.gd`, `behavior_controller.gd`, `temporary_resident.gd`, `live_agent_bridge.gd` | 기록 저장, 캐릭터 행동, 임시 주민 액터, Bridge 연결 | 기존 단위 |

## 다음 분리 후보

처음 계획한 분리는 끝났습니다. `village_world.gd`는 355줄이며 더 나눌 후보는 없습니다. 월드에는 `_ready`·`_process`, 절전 모드(`_notification` 등), 공유 판정 `_confirmed_live_npc_idle`, 상수·공유 상태 선언이 남습니다. 새 책임이 생기면 같은 규칙으로 모듈을 추가합니다.
