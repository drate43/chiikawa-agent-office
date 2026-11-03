# 로드맵

최종 목표는 [기획서](PROJECT_BRIEF.md)의 원작 캐릭터 전체 등장입니다. 먼저 주인공 3명으로 **정식 1.0**을 완성하고, 이후 캐릭터를 한 명씩 추가합니다. 결정 근거와 현황 점검은 [BRIEF_GAP_REVIEW.md](BRIEF_GAP_REVIEW.md)에 있습니다(2026-10-25 합의).

## 정식 1.0 완료 기준

- 치이카와·하치와레·우사기의 8방향 걷기와 핵심 행동 애니메이션이 Canon Inspector 검수를 통과해 `godot/assets/generated/`에 들어갑니다.
- 활동 매핑 보완과 회귀 수정을 마치고 headless 테스트가 전부 통과합니다.
- 실제 Claude·Codex 세션과 서브에이전트로 Live 검증을 통과합니다.

## 트랙

개발 트랙과 에셋 트랙을 병렬로 진행합니다. 두 트랙은 **에셋 계약**(`contracts/schemas/`)으로만 만납니다. 개발은 계약을 읽는 기능과 플레이스홀더로 먼저 완성하고, 에셋은 계약에 맞춰 나중에 들어갑니다. 계약 값(크기·Pivot·방향)은 결과물을 보고 바꿀 수 있으며, 바꿀 때는 계약과 에셋만 고칩니다.

| 단계 | 트랙 | 작업 | 상태 |
| --- | --- | --- | --- |
| M0 | 공통 | 에셋 계약: [action.schema.json](../contracts/schemas/action.schema.json), 1.0 행동 목록 [action_catalog.json](../contracts/action_catalog.json). 걷기는 5방향을 그리고 W·NW·SW는 반전, 행동은 키포즈 2~4장 + Godot 모션 | 완료 |
| C1 | 고증 | 1.0 행동 13종의 원작 근거([action_catalog.json](../contracts/action_catalog.json)의 `canon_status`·`original_reference_url`) | 행동 단위 1차 확인: verified 6·inspired 7. 공식 배급 회차에서 검정 시험과 하치와레 낮잠을 추가 확인했습니다. 캐릭터별 자세·소품·방향은 별도 화면 검증 전까지 재구성 후보로 취급합니다. |
| D1 | 개발 | 테스트가 저장된 개발 지도 선택을 읽지 않도록 격리 | 완료: headless 68개 중 60 통과, 실패 8개는 D2 대상과 일치 |
| D2 | 개발 | 회귀 8건 원인 조사와 수정 | 완료: 8건 모두 낡은 테스트 기대값, 테스트만 수정. headless 68/68 통과([기록](D2_REGRESSION_FIXES.md)) |
| D3 | 개발 | `village_world.gd` 모듈 분리(카메라·슬롯·주민·소셜·손님·Mock 데모), 한 Task에 모듈 하나, 동작 불변 | 완료: 카메라·방문객·Mock 시연·소셜·주민·에이전트 슬롯·컨트롤 패널을 모듈로 분리, `village_world.gd` 2,919→1,043줄(R3 이후 355줄). 이후 분리 후보는 [MODULES.md](MODULES.md)의 다음 분리 후보 |
| D4 | 개발 | 활동 매핑 보완: 의뢰 게시판의 승인 대기, 작업 실패 리액션, 의뢰 게시판·보수 수령의 노동 갑옷 NPC | 완료([기록](D4_ACTIVITY_MAPPING.md)). Orca의 질문·승인·입력 대기도 게시판으로 보냄 |
| D5 | 개발 | 정규화 이벤트 필드 보완(`confidence`, 전 이벤트 `eventId`) | 완료: `confidence`(explicit·heuristic) 추가. `eventId`는 Provider ID만 유지(합성 ID는 Bridge 중복 제거가 정상 반복 이벤트를 버리게 되어 제외, `bridge/registry.ts`) |
| D6 | 개발 | 에셋 반입: 계약을 읽는 행동 슬롯(에셋이 없으면 플레이스홀더), `agy` 결과 후처리(배경 제거·128px·Pivot) | D6a 완료([기록](D6A_WALK_INGEST.md)): 계약 기반 8방향 걷기 빌드(반전), 계약 Pivot, 치이카와 새 걷기 연결(NE는 이전 후보로 대체). D6b 완료([기록](D6B_ACTION_CLIPS.md)): 캐릭터별 클립 인덱스로 행동 클립 재생(없으면 기존 모션), Godot 후처리 도구(기존 Python 결과와 IoU 0.99) |
| D7 | 개발 | 에이전트별 표시·숨기기, 이벤트·애니메이션 디버그 패널 | 완료([기록](D7_VISIBILITY_DEBUG.md)): `V` 표시·숨기기(목록 눈 아이콘), `F2` 디버그 패널(실제 이벤트·연출 구분, 클립 출처, confidence, 고증 상태) |
| D8 | 개발 | Live 검증: 서브에이전트(Orca 깊이 2 필요), 승인 요청, 장시간 실행 | 일부: D3 후 실제 Bridge 읽기 전용 확인에서 메인 Claude 세션→0번 슬롯, Claude 서브에이전트→임시 주민 배정 확인(2026-10-25). 장시간: 실제 Bridge 읽기 전용 16분 실행에서 메모리 290.6→290.7MB, 노드 495개 고정, 슬롯·주민 유지, 스크립트 오류 없음(2026-10-25). Orca Run `run_85ca1b4b362c`의 자식 Worker 시작은 현재 최대 깊이 1 설정에 `nested_worker_depth_exceeded`로 거부되어 재시도하지 않음(2026-10-26). 남은 것: 공식 설정에서 깊이 2 허용 뒤 자식 Worker Live 검증, 실제 승인 요청 |
| D9 | 개발 | Agent 1 Live 배정 시 수동 조작 불가 안내 | 완료: 조작 패널에 해당 슬롯의 Live/Orca 배정 동안만 안내를 표시하고, Mock·Agent 2 배정·해제에서는 숨김. 900×600 포함 [전용 테스트](../godot/tests/test_live_manual_control_notice.gd) 통과. F1 안내 패널의 기존 화면 넘침도 수정해 `test_controls_help.gd` 통과 |
| D10 | 개발 | 독립 실행 macOS 앱 패키징 | 패키징 명령·후보 제외 및 승인 해시 게이트·외부 토큰 경로와 Bridge 실행기 구현([안내](../tools/STANDALONE_APP.md)). 격리 fixture 3개와 Godot 토큰 인증 테스트 통과. 정식 앱 생성은 승인 에셋·런타임 후보 참조 교체·Godot 4.7.2 export template가 필요하여 차단됨 |
| D11 | 개발 | 기획서 §3 활동 경로를 지도 데이터로 관리하고 스티커 작업 공간 연결 | 완료: `village_layout.tres`가 활동→구역의 원본입니다. `reviewing`은 시험장 옆 스티커 작업 구역으로 이동해 책상 상호작용을 합니다. [활동 매핑](D4_ACTIVITY_MAPPING.md)과 [검사](../godot/tests/test_sticker_work_area.gd) |
| D12 | 개발 | 기획서 §5 주인공 3명의 고유 행동 각 3개 | 완료: 작업 주기·동료 응원·확인된 시험 통과에 반응하는 행동 9개와 클립 대체 모션을 연결했습니다. 원작 장면이 확인되지 않은 동작은 `invented`입니다([행동 기록](CHARACTER_UNIQUE_ACTIONS.md)). |
| D13 | 개발 | 확인된 테스트 실패 직후 수정의 `debugging` 판정 | 완료: Codex 숫자 종료 코드로 확인된 실패와 같은 턴의 후속 편집에만 추론을 적용합니다. 성공·턴 변경·종료 시 근거를 지웁니다. Claude 훅은 종료 코드 근거가 없어 추론하지 않습니다([Bridge 기록](REAL_AGENT_INTEGRATION.md)). |
| D14 | 개발 | 기획서 §6의 수면·기상·강한 잡초 당김 | 완료: 음식 없는 휴식 지점에서 10초 연속 유휴일 때 잠들고, 새로 관찰된 활동에 반응해 깨어납니다. 잡초 접촉 주기마다 강한 당김을 구분합니다. 승인 클립이 없을 때 Godot 모션으로 표시합니다([검사](../godot/tests/test_rest_sleep_hard_pull.gd)). |
| D15 | 개발 | 행동 클립 메타데이터의 런타임 적용 | 완료: `animation_id`와 캐릭터 프로필 변형, 실제 상호작용 소품, 최소 지속시간과 인터럽트 우선순위, 매니페스트 캐릭터 ID를 클립 선택·전환에 사용합니다. 위치는 지도 레이아웃이 원본입니다([계약](D6B_ACTION_CLIPS.md), [검사](../godot/tests/test_action_metadata.gd)). |
| D16 | 개발 | 지도 선택 설정 | 완료: 일반 GUI에서 기본·확장 마을을 선택하고 기존 프로젝트별 로컬 설정에서 재시작 후 복원합니다. 축소할 때 주민이 기본 지도 경계 안으로 돌아오는 안전 전환은 유지합니다([기록](TASK72_LIVE_MAP_SELECTION.md)). 구역 위치를 직접 편집하는 기능은 아직 범위가 정해지지 않았습니다. |
| R1 | 개발 | 성격(cautious·cheerful·energetic) 수치 데이터화: 4개 파일 약 30곳의 인라인 분기를 성격별 데이터 표로 모음 | 완료: 28곳의 성격 분기를 `godot/data/behavior_styles.json`(성격 3종 × 27항목)과 `behavior_styles.gd`로, 새 성격은 JSON 항목 추가만으로 가능. agy(Gemini 4 Argon)가 편집, 메인이 수치 대조·전체 테스트 |
| R2 | 개발 | 순수 함수 추출: Orca 상태 판정·주민 목적지·모니터 필터·카메라 계산을 `rules/`의 상태 없는 함수로, 씬 없는 단위 테스트 | 완료: `rules/` 4개 모듈과 `test_rules_unit`(Orca 상태 전 분기) |
| R3 | 개발 | `village_world.gd` 남은 분리(현황판·알림, 캐릭터 생성·행동 배정, 월드 구성, 입력, 지도 비교) | 완료: `overview_panel`·`world_builder`·`map_comparison`·`input_router`·`cast_director`, 1,048→355줄. 액터별 배열은 결정에 따라 월드에 두고 함수만 이동 |
| R4 | 개발 | `agent_monitor_panel.gd`(827줄) 분리: 목록·필터·상세·History | 완료: 827→117줄, 부품 4개(`monitor_filters`·`monitor_live_list`·`monitor_detail`·`monitor_history`), 판정 14개를 `rules/monitor_rules.gd`로 |
| A1 | 에셋 | 치이카와: 생성 → 후처리 → 검수 → `generated/` | 파일럿 완료(S방향 걷기, 1회 생성, [기록](../godot/assets/candidates/chiikawa_walk_v2_pilot/PILOT_REPORT.md)). 걷기 8방향 후보 완료(그린 5방향 + 반전 3방향, 런타임 연결됨). 행동 키포즈 12종은 프롬프트 준비 완료(`chiikawa_actions_v1/PROMPTS.md`). Gemini 이미지 할당량 소진 중 별도 이미지 모델로 공부 S 포즈를 [2회 시험](../godot/assets/candidates/chiikawa_studying_codex_image_v1/REPORT.md)했으나 모두 기존 비율과 달라 자동 생성을 중단하고 런타임에 등록하지 않았음. 다른 행동은 기존 플레이스홀더 유지. 2025년 TV 장면과 기존 공식 정면을 새 시안의 형태 기준으로 재확인했습니다. GPT 정면 후보는 [85점 시각 기준](SPRITE_VISUAL_SCORING.md)에 미달했고, 공식 픽셀을 보존한 정면 기본 포즈는 94점, 새 S방향 걷기 네 프레임은 처음에 88~94점·루프 90점으로 평가했으나, 실제 보행이 아닌 픽셀 변형이라는 사용자 피드백으로 판정을 철회했습니다([기록](../art/characters/chiikawa/front_base_2025/REPORT.md)). 이후 정면 기준의 짧고 둥근 발·팔을 유지한 v5 S방향 2D 키포즈는 프레임·루프가 85점 이상으로 통과해 로컬 마을 PoC에 연결했습니다([기록](../art/characters/chiikawa/front_base_2025/REPORT.md)). 나머지 7방향은 기존 후보를 사용합니다. 2026-10-27 사용자 실기 확인에서 v5의 손 움직임과 선 연결 문제가 발견되어 85점 통과 판정을 재검토해야 합니다. 수치를 명시한 GPT 8방향 재생성도 [시험 기록](../art/characters/chiikawa/gpt_walk_8dir_20261027/REPORT.md)의 연결·방향·루프 기준에 미달해 적용하지 않았습니다. 최신 8방향 생성·승인은 미완료입니다. 사용자 제공 극장판 이미지로 다시 생성한 [정면 기준 후보](../art/characters/chiikawa/front_movie_2026/REPORT.md)는 88점으로 통과했으나 걷기 첫 프레임 네 GPT 후보는 85점 미만입니다. 사용자 지시로 Gemini 웹에서 두 장을 더 생성했으나 열린 팔 선·분리된 발·불투명 배경 때문에 모두 반려했습니다([기록](../art/characters/chiikawa/front_movie_2026/REPORT.md)). 2024년 정면·2026년 이동 장면까지 공식 TV 참고 범위를 넓혀 GPT 한 장을 더 시험했지만, 열린 팔 선과 약한 발 교대로 72점 반려했습니다([근거](../art/characters/chiikawa/front_movie_2026/REPORT.md)). 닫힌 외곽으로 재생성한 정면 좌·우 접지 프레임은 각각 86점·85점으로 개별 통과했지만, 60px 연속 루프는 70점이라 반입을 보류했습니다([근거](../art/characters/chiikawa/front_movie_2026/REPORT.md)). 새 8방향 걷기와 게임 적용은 미완료입니다. 정면 기준으로 새로 생성한 v6~v8에 이어 정면 보행·측면 후보를 추가한 v9·v10도 외형과 걷기 일관성에 미달했습니다. [원인 조사](IMAGE_GEN_SPRITE_RESEARCH_2026-10-27.md) 뒤 사용자 요청으로 방향별 외형 생성을 재시험했습니다. SE 정지 외형은 87점 후보, E 측면은 78점 반려입니다. 공식 생성 가이드 재확인 후 SE 걷기 한 프레임을 두 번 시험했지만 팔 동작 부족(82점)과 열린 팔 선 재발(76점)로 반려해 걷기·게임 적용은 미완료입니다([시트 기록](../art/characters/chiikawa/walk_8dir_sheet_20261027/REPORT.md)). 공식 정면 재생성은 84점, 원작자 측면 상반신을 참고한 W 정지 컷은 공식 협업 그림에서 의도된 열린 팔 안쪽 선을 확인해 83점으로 재평가했습니다([W 후보 기록](../art/characters/chiikawa/side_w_20261027/REPORT.md)). 공식 극장판 오프닝을 참고한 E 정지 후보는 75점 반려했지만([첫 E 후보](../art/characters/chiikawa/side_e_film_20261027/REPORT.md)), 웹 이미지 검색으로 찾은 공식 협업 측면 전신을 기준으로 다시 만든 E 정지 후보는 86점으로 다음 포즈 제작 기준을 통과했습니다. E 걷기 첫 프레임은 귀·팔·발이 달라져 65점, 공식 두 장만 입력한 재시도는 귀와 채색이 깨져 47점으로 반려했습니다. 원본 보존 국소 편집을 한 번 시험해 상체를 복원했지만, 60px에서 발 교대가 약하고 합성 경계가 꺾여 76점으로 반려했습니다. 아스트라가 정지 컷 하단을 결정적으로 변형한 한 컷도 발 배치는 개선됐지만 배 윤곽과 반대팔 동작이 부족해 77점으로 반려했습니다([아스트라 시험](../art/characters/chiikawa/side_e_righton_20261027/ASTRA_F1_REPORT.md)). 걷기 후보는 게임에 적용하지 않았습니다([최신 E 후보](../art/characters/chiikawa/side_e_righton_20261027/REPORT.md)). |
| A2 | 에셋 | 하치와레 | A1 후 |
| T1 | 에셋 | 임시: v1(`agent-office-next`) 그림으로 세 캐릭터 행동 13종과 의미가 맞는 고유 행동 6개 클립, 노동 갑옷 텍스처를 채움([출처·매핑](../godot/assets/candidates/v1_temp_clips_SOURCE.md)). 팬아트 파생 비상업 전용이라 배포 금지, 새 그림이 나오면 파일 교체 | 완료 |
| T2 | 에셋 | 임시: v1의 모몽가·쿠리만쥬·랏코·시사·카니 이미지 후보 | 완료: 행동 시트 47개, 정면·측면·후면 4방향 걷기 시트 5개, 정지 이미지 10개를 후보로 변환했습니다([출처·제약](../godot/assets/candidates/v1_extra_cast_clips_SOURCE.md)). 8방향 런타임 시트는 대각선을 인접 방향으로 임시 대체해 D17에서 연결했습니다. |
| D17 | 개발 | 추가 5명 캐스트와 실제 세션 연결 | 완료: 8명을 마을 캐스트에 등록하고 행동·걷기 후보를 연결했습니다. 기본 Live 모드에는 실제 연결된 세션마다 캐릭터를 배정하고, 활동 미관측·응답 대기 세션은 길을 따라 주거지·산책길·강변·휴식 구역을 순환하며, 세션이 끝나면 퇴장합니다. Mock 시뮬레이션 모드에서만 전체 캐스트가 나타납니다. 표시 몸통은 정지 77px, 걷기 최대 78px, 대표 작업 클립 최대 83px로 검증했습니다([검사](../godot/tests/test_full_cast_v1.gd)). 로컬 실행기는 Claude Code 기록과 Codex 기록의 안전한 활동 메타데이터 관찰을 기본으로 켭니다([통합 방식](REAL_AGENT_INTEGRATION.md)). |
| T3 | 에셋 | 임시: `shisa-agent`의 캐릭터 PNG 참고 | 완료: 이미지가 포함된 마지막 v0.3.3 태그에서 여덟 캐릭터 PNG 52개를 원본 그대로 후보로 보관하고 파일별 해시를 기록했습니다([출처](../godot/assets/candidates/shisa_agent_v033/SOURCE.md)). 투명 캐릭터 컷 27개는 별도 128×128 후보로 정규화했고 배경 장면 25개는 제외했습니다([변환 기준](../godot/assets/candidates/shisa_agent_v033/normalized/README.md)). 현행 v0.4.0에는 캐릭터 이미지가 없으며, 이 참고 후보는 런타임에 연결하지 않았습니다. |
| T4 | 에셋 | 임시: 로컬 Codex 미니펫 치이카와 시트 | 완료: 원본 73프레임을 보존·변환하고 리뷰 행만 치이카와의 `sticker_work` 대체 이미지로 연결했습니다([출처·제약](../godot/assets/candidates/codex_minipet_chiikawa/SOURCE.md)). 실제 스티커 그림은 없으며 배포 금지입니다. |
| A3 | 에셋 | 우사기 | 걷기 런타임 연결(`usagi_walk_runtime`: 4방향 후보 S·E·N + 반전, NE·SE는 기존 플레이스홀더 대체, 정지 자세도 같은 그림). 남은 것: NE·SE 생성, 걷기 동작 보강, 행동 키포즈 |
| A4 | 에셋 | 노동 갑옷: 정면 키포즈 4종 | 로컬 후보 연결 완료: 대기·서류·손짓·보수 4종을 `labor_armor_actions_gpt_v1`에 보존하고 NPC 도착·주기 동작에 연결했습니다. `test_staff_pose_actions.gd` 통과 |
| G1 | 개발 | 방치형 재미 보강([디렉터 점검](IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md), 56→76/100, 재미 17/20 + 5차 후속 반영) | 진행 중: 반응 말풍선·희귀 장면(실제 날짜 기준)·마을 그림일기(`session_update` 즉시 관찰 포함)와 복귀 요약·완료 시 동료 맞이(화자별 대사)·턴 완료 한 박자 기쁨(`show_turn_done`)·캐릭터 더블클릭 반응(`tap_actor_at`)·쉼터 복원 7단계·사건 연출 스텝 37건(전 사건, 2026-11-03 B·V05·V17·F 승격, 8차로 V30 토벌 숲 가장자리의 들짐승 추가)과 결말 변주 10건(30종 결말)·리드별 대사(`text_by_actor`)([계획](EVENT_PERFORMANCE_PLAN_2026-11-01.md))·훅 없는 Claude 완료 추정([전달 계획](DELIVERY_PLAN_2026-11-01.md))·8명 전원 `waking_up` 128px 파생 등록·로컬 공유용 앱 번들 경량화(`1.1GB → 241MB`, zip `129MB`). 남은 것: 스텝 없는 사건(F·G·B·V05·V06·V08·V09·V11~V14·V17·V23·V29), 화면 확인 |

1.0 이후에는 캐릭터 한 명마다 에셋 트랙과 작은 개발(캐릭터 등록·고유 행동 3개)을 반복합니다. 기획서 밖 기능은 [추가개발요건](BRIEF_GAP_REVIEW.md#추가개발요건)에서 골라 진행합니다.

## 개발 원칙

- 캐릭터·장소·NPC·행동은 계속 늘어납니다. 새 기능은 기존 파일에 덧붙이지 않고 책임별 모듈로 나누며, 추가할 때 데이터(계약·카탈로그·레이아웃)만 늘리면 되는 구조를 우선합니다.
- 한 파일이 여러 책임을 맡기 시작하면 그 기능 작업 안에서 모듈을 분리합니다. 분리는 동작을 바꾸지 않고, 테스트 전체 통과로 확인합니다.

## 오케스트레이션 원칙

최신 마을 작업의 확정 범위: 기존 지도·그림·배치 유지가 제약이 아니며 전체 재설계·재제작할 수 있습니다. [사용자 확정 방향](PAINTED_DISTRICTS_2026-10-29.md#사용자-확정-방향)을 따릅니다. 시니어 맵디자인·게임 기획 평가를 반영한 구역별 85개 작업 위치와 토벌 전용 진입, 생활 순환길을 연결했습니다. GUI 전체 지도 확인에서 구역별 배경의 시각 구분이 약한 점을 발견해 앞선 총괄 수용 판정을 철회하고, [후속 총괄 검토](GAME_DIRECTOR_REVIEW_2026-10-29.md#후속-gui-검토--2026-10-29)에 보완·재판정 상태를 기록했습니다. 원작 상황을 참고한 생활 사건 8종(2026-10-31 [확장 기획](WORLD_EVENT_EXPANSION_PLAN_2026-10-31.md) 1단계로 기존 그림만 재사용한 21종, 2단계로 새 미승인 후보 그림(Gemini 웹)을 붙인 7종을 더해 36종. V27은 고증 보류), 회색 모브 주민(기본 2명·확장 4명), 임시 주민의 의뢰 게시판 승인 대기와 확인된 성공 후 보수 수령을 연결했습니다. 임시 원화·프레임·실행 검수와 자연 발생 관찰의 한계는 [구현 기록](WORLD_LIFE_IMPLEMENTATION_2026-10-29.md)을 따릅니다. 사건 연출은 실제 세션 상태·레지스트리·진행률을 변경하지 않습니다.

2026-10-29 전체 8명의 동작 간 크기 정렬과 초기·Live 기준 통일을 마쳤습니다. 측정·행동별 배율·256개 방향 검사·480개 GUI 포즈 셀 검수는 [전체 캐릭터 크기 기록](CAST_SCALE_CONSISTENCY_2026-10-29.md)을 봅니다.

2026-10-30에는 회색 모브의 여러 구역 순찰과 실제 배치된 소품 앞의 짧은 반응, 소품 자체의 흔들림을 연결했습니다. 기본 2명·확장 4명의 실제 GUI 보행과 작업 자리 예약 불변을 확인했습니다. 공부·시험·검토·토벌·휴식의 넓은 지면 윤곽도 보완했습니다. [생활 구현 기록](WORLD_LIFE_IMPLEMENTATION_2026-10-29.md#2026-10-30-모브-순찰과-소품-반응-보완)과 [배경 기록](PAINTED_DISTRICTS_2026-10-29.md)을 봅니다. 소품 방문의 자연 발생 GUI 관찰과 전경 소품의 화풍 통일은 계속 보완 대상입니다.

같은 날 모브끼리 마주치면 번호가 높은 주민이 길가로 비켜 기존 경로로 복귀하도록 하고, 모브 간 몸체 충돌과 겹치지 않는 출현 위치를 추가했습니다. 기본·목도리·가방·모자 네 외형을 기존 8방향 임시 프레임의 몸통 색과 게임용 장식으로 구분합니다. 정면 교차의 간격·진행은 [`test_ambient_mob_crossing.gd`](../godot/tests/test_ambient_mob_crossing.gd), 기본·확장 출현과 외형은 [`test_ambient_villagers.gd`](../godot/tests/test_ambient_villagers.gd)에서 검사했고, GUI 캡처에서도 네 색이 구분됐습니다. 장식과 프레임은 승인 에셋이 아닙니다.

축소 후 눈에 띄지 않던 구역 표지판은 판·글씨를 다시 키우고 지도 전환 후 사라지는 구역 정보 전달 오류를 고쳤습니다. 기본 11개·확장 12개와 전환 복귀의 배치는 [`test_district_signs.gd`](../godot/tests/test_district_signs.gd)에서 검사합니다. 실제 GUI 가독성은 추가 확인 대상이며 위치·그림 경과는 [배경 기록](PAINTED_DISTRICTS_2026-10-29.md)에 있습니다.

휴식 자유 산책의 실제 GUI 검토에서 내용 없는 캐릭터 말풍선 판이 간판을 가리는 문제를 발견했습니다. `overview_panel.gd`가 문구가 비어 있을 때 판을 투명하게 하고 문구가 들어오면 복원하도록 수정했으며, [`test_actor_label_layout.gd`](../godot/tests/test_actor_label_layout.gd)와 GUI 캡처에서 빈 판이 사라지는 것을 확인했습니다.

작업 후 이동의 뜻을 보이기 위해 잡초 묶음을 실제 풀 수거대로 운반·내려놓고 다음 작업점으로 가는 경로를 연결했습니다. 채집물은 조사·추가 작업 중 보이지 않으며, 명시적 휴식·공동 쉼터 귀환 때 작은 보자기로 들고 가 식사나 보관함에 내려놓습니다. 보수 수령 전 이동에서는 보상 소품을 표시하지 않습니다. 이동 중 책·도구는 작업 상태만으로 그리지 않고 실제로 수령한 소지물만 표시합니다. 공부·시험·검토 작업대에는 작업 주기의 흔적을 남깁니다. 주기는 게임 연출이며 실제 도구 성공으로 판정하지 않습니다. 이동·전달 검사는 [`test_work_delivery_route.gd`](../godot/tests/test_work_delivery_route.gd)가 원본이며, 실제 GUI의 [잡초 운반](images/captures/world/work_delivery_20261030/weed_carry.png)·[수거대 전달](images/captures/world/work_delivery_20261030/weed_delivery.png)·[조사 중 빈손](images/captures/world/work_delivery_20261030/berry_work_no_basket.png)·[귀환 중 채집물](images/captures/world/work_delivery_20261030/berry_carry.png)을 캡처했습니다. 배경의 실제 GUI 전후와 남은 화풍 차이는 [배경 기록](PAINTED_DISTRICTS_2026-10-29.md)을 봅니다.

확인된 작업 완료는 보수 수령 동작이 끝난 뒤에만 [바구니를 들고 주거지로 귀환](images/captures/world/reward_return_20261030/pickup_to_home.png)합니다. 도착 전에는 완료 세션 슬롯을 유지하고, 도착하면 바구니를 내려놓고 슬롯을 해제합니다. 자연 이동은 [`test_reward_return_navigation.gd`](../godot/tests/test_reward_return_navigation.gd), 완료·중복·실패 분기는 [`test_reward_loop.gd`](../godot/tests/test_reward_loop.gd)에서 확인합니다. 대형 임시 소품을 실제 작업점과 맞춰 교체한 전 구역 목록은 [소품 전수 점검](PLACE_PROPS_2026-10-30.md)을 봅니다.

치이카와의 풀 뽑기 배율 덮어쓰기 문제는 수정하고 실제 프레임 측정으로 확인했습니다. 2026-10-30 사용자 승인으로 GPT로 전환한 뒤, 동일한 `field_work` 원본을 공유하던 다섯 캐릭터의 열매 채집 키포즈를 각자 생성해 연결했습니다. [크기 기록](CAST_SCALE_CONSISTENCY_2026-10-29.md#2026-10-30-치이카와-풀-뽑기-배율-수정)과 [포즈 기록](CHARACTER_PHASE_POSES.md#2026-10-30-풀-뽑기채집-구분-점검)을 봅니다.

후속 점검에서 채집은 우사기와 추가 다섯 캐릭터가 4칸 중 고유 원화 2장만 사용하는 것을 확인했습니다. 신규 GPT 시트 6건은 형태·소품 연속성이 부족해 반려하고, 기존 원화에 열매 접촉·집기·확인·내려놓기와 작은 몸 움직임을 더한 임시 연출을 연결했습니다. 다른 활성 2장 클립도 감사해 토벌·시험·보수·대기·반응의 의미에 맞춘 움직임을 보완했습니다. 휴식 중에는 호흡 움직임을 더하고 자유 산책자의 쉼터 대기를 줄였습니다. 휴식 중앙 나무와 보이지 않는 벤치 충돌을 정리하고 생활점·간판을 조정한 뒤, 기본·확장 23개 구역의 접근·겹침 검사를 통과했습니다. 모브 두 명은 새 [삼각 귀](../godot/assets/candidates/anonymous_pointed_ears_20261030/REPORT.md)·[처진 귀](../godot/assets/candidates/anonymous_drooped_ears_20261030/REPORT.md) 8방향 후보로 교체했으며 공식 외형으로 승인된 것은 아닙니다. 세부 근거는 [포즈 기록](CHARACTER_PHASE_POSES.md)과 [배경 기록](PAINTED_DISTRICTS_2026-10-29.md)을 따릅니다.

채집 구역에는 새 열매 수풀 그림과 열매 없는 그림을 적용해 채집·소모·재생이 소품 자체에 보이도록 했습니다. [후보 기록](../godot/assets/candidates/village_berry_bush_20261030/REPORT.md)과 [생활 구현 기록](WORLD_LIFE_IMPLEMENTATION_2026-10-29.md#2026-10-30-채집-수풀-그림반응-보완)을 봅니다. 개인 Gemini 이미지 생성 할당량이 소진됐지만, 사용자가 GPT 전환을 지시해 위의 다섯 채집 포즈 후보를 제작했습니다.

배경 재구성·동선 변경과 원작 참고 범위는 [마을 재구성 기록](VILLAGE_REBUILD_2026-10-28.md)을 봅니다. 모몽가 지상 걷기와 우사기·모몽가·시사 쓰기 후보를 추가했습니다.

2026-10-29 구역별 그림과 매니저 장소를 새로 연결하고 길 입구·충돌·주민 왕복을 검사했습니다. 밝은 통합 지면을 적용하고 구역별 그림판을 숨긴 상태에서 `cover` 플래그가 `active_zones`까지 채워 전용 공부·시험·검토 배경을 꺼버리던 연결 버그를 수정했습니다. 공부 책장·책, 시험 안내대·난간, 검토 시트, 토벌 지면 등 구역별 런타임 그림을 표시하고 무작위 반복 장식 커버와 충돌 영역은 유지합니다. 넓었던 길 폭을 줄여 크림색 흙 재질로 변경했습니다. 말풍선 세션 모드는 `AI` 접두사와 세션 레코드 작업명 fallback을 추가해 전환을 분명하게 했습니다. 사용자 고증 지시에 따라 근거 없는 공부·검토 시설을 덜어냈고, 매니저 천막은 원작 장면을 참고한 창구·점포 입구·돗자리로 교체했습니다. 그림의 자가 점수는 고증 승인을 뜻하지 않습니다. 적용 범위와 최신 화면은 [구역 배경 기록](PAINTED_DISTRICTS_2026-10-29.md)을 봅니다.

2026-10-30에는 휴식 공간을 포함한 기본 11구역과 확장 주거지에 새 구역 지면 후보를 각각 연결했습니다. 길과 작업 소품 위에 그리지 않도록 GUI에서 12구역을 합성해 보았고, 산책길 간판의 캐릭터 가림을 수정했습니다. 총괄 게임디렉터 피드백에 따라 휴식 돗자리와 공부 독서 자리를 실제 작업 슬롯에 맞춰 추가하고 공부 책장·시험 안내판을 복구했습니다. 이미지별 해시·화면·남은 배치 개선과 검증 범위는 [구역 지면 재적용](PAINTED_DISTRICTS_2026-10-29.md#2026-10-30-구역-지면-재적용)에 기록했습니다. 이 후보는 배포 승인 에셋이 아니며 원작의 확정 지도도 아닙니다.

2026-10-30 방치형 관람 경험은 [시니어 총괄·5개 전문 관점 검토](IDLE_GAME_DIRECTOR_REVIEW_2026-10-30.md)를 거쳤습니다. 즉시 지시한 2인 사건 중단 후 동반자 산책 복귀와 무세션 사건의 F2 공용 연출 기록은 구현·검사했습니다. 이후 자연 관측을 근거로 휴식 생활점과 실패 후 재평가를 보완해 G 사건의 자연 시작·정상 종료·산책 복귀를 headless에서 확인했어요. 공부·휴식 표시 배치는 격리 GUI에서 정적으로 수용했고 고증 표시도 보완했습니다. 랏코 두 포즈 후보는 정적 수용·실제 로더 검사를 마쳤으며 스티커 접촉 후보는 신체 표현 문제로 반려했습니다. 캐릭터 접촉 미리보기와 남은 재생 검증은 [P2 실행 기록](IDLE_GAME_P2_EXECUTION_2026-10-30.md)을 따릅니다. 가상 사건을 실제 Provider 이력이나 생산성으로 표시하지 않습니다.

2026-10-28에는 8명 전체의 V1·Codex 미니펫 작업/반응과 전용 수면 후보를 연결했습니다. 현재 연결은 [상황별 포즈 기록](CHARACTER_PHASE_POSES.md), 회귀 결과는 [검증 기록](REGRESSION_2026-10-28.md)을 봅니다. 임시 품질 기준은 최소 75점·목표 80점입니다.

모델 선택·병렬 위임·파일 소유·통합은 [프로젝트 오케스트레이션 스킬](../skills/chiikawa-orchestrator/SKILL.md)을 따릅니다.

## 크기 기준

귀·꼬리·무기를 포함한 외곽 크기로 몸통을 작게 만들지 않고, 정지·걷기·작업 사이의 체감 크기를 맞춥니다. 현재 걷기의 캐릭터별 측정과 정지 프레임 연결은 [`cast_director.gd`](../godot/scripts/cast_director.gd)의 `WALK_SCALE_PROFILES`·`_match_idle_to_walk`, 행동 클립의 표시 우선순위는 [`mock_agent.gd`](../godot/scripts/mock_agent.gd)의 `_base_sprite_scale`이 원본입니다. 측정과 검증 결과는 [크기 기록](CAST_SCALE_CONSISTENCY_2026-10-29.md)을 봅니다.
