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
| C1 | 고증 | 1.0 행동 13종의 원작 근거([action_catalog.json](../contracts/action_catalog.json)의 `canon_status`·`original_reference_url`) | 1차 완료: verified 5·inspired 8. 애니메이션에 흔한 장면(채집·대기·감정 리액션)은 inspired로 두고 구체 회차 URL은 찾는 대로 채움 |
| D1 | 개발 | 테스트가 저장된 개발 지도 선택을 읽지 않도록 격리 | 완료: headless 68개 중 60 통과, 실패 8개는 D2 대상과 일치 |
| D2 | 개발 | 회귀 8건 원인 조사와 수정 | 완료: 8건 모두 낡은 테스트 기대값, 테스트만 수정. headless 68/68 통과([기록](D2_REGRESSION_FIXES.md)) |
| D3 | 개발 | `village_world.gd` 모듈 분리(카메라·슬롯·주민·소셜·손님·Mock 데모), 한 Task에 모듈 하나, 동작 불변 | 완료: 카메라·방문객·Mock 시연·소셜·주민·에이전트 슬롯·컨트롤 패널을 모듈로 분리, `village_world.gd` 2,919→1,043줄(R3 이후 355줄). 이후 분리 후보는 [MODULES.md](MODULES.md)의 다음 분리 후보 |
| D4 | 개발 | 활동 매핑 보완: 의뢰 게시판의 승인 대기, 작업 실패 리액션, 의뢰 게시판·보수 수령의 노동 갑옷 NPC | 완료([기록](D4_ACTIVITY_MAPPING.md)). Orca의 질문·승인·입력 대기도 게시판으로 보냄 |
| D5 | 개발 | 정규화 이벤트 필드 보완(`confidence`, 전 이벤트 `eventId`) | 완료: `confidence`(explicit·heuristic) 추가. `eventId`는 Provider ID만 유지(합성 ID는 Bridge 중복 제거가 정상 반복 이벤트를 버리게 되어 제외, `bridge/registry.ts`) |
| D6 | 개발 | 에셋 반입: 계약을 읽는 행동 슬롯(에셋이 없으면 플레이스홀더), `agy` 결과 후처리(배경 제거·128px·Pivot) | D6a 완료([기록](D6A_WALK_INGEST.md)): 계약 기반 8방향 걷기 빌드(반전), 계약 Pivot, 치이카와 새 걷기 연결(NE는 이전 후보로 대체). D6b 완료([기록](D6B_ACTION_CLIPS.md)): 캐릭터별 클립 인덱스로 행동 클립 재생(없으면 기존 모션), Godot 후처리 도구(기존 Python 결과와 IoU 0.99) |
| D7 | 개발 | 에이전트별 표시·숨기기, 이벤트·애니메이션 디버그 패널 | 완료([기록](D7_VISIBILITY_DEBUG.md)): `V` 표시·숨기기(목록 눈 아이콘), `F2` 디버그 패널(실제 이벤트·연출 구분, 클립 출처, confidence, 고증 상태) |
| D8 | 개발 | Live 검증: 서브에이전트(Orca 깊이 2 필요), 승인 요청, 장시간 실행 | 일부: D3 후 실제 Bridge 읽기 전용 확인에서 메인 Claude 세션→0번 슬롯, Claude 서브에이전트→임시 주민 배정 확인(2026-10-25). 장시간: 실제 Bridge 읽기 전용 16분 실행에서 메모리 290.6→290.7MB, 노드 495개 고정, 슬롯·주민 유지, 스크립트 오류 없음(2026-10-25). Orca Run `run_85ca1b4b362c`의 자식 Worker 시작은 현재 최대 깊이 1 설정에 `nested_worker_depth_exceeded`로 거부되어 재시도하지 않음(2026-10-26). 남은 것: 공식 설정에서 깊이 2 허용 뒤 자식 Worker Live 검증, 실제 승인 요청 |
| R1 | 개발 | 성격(cautious·cheerful·energetic) 수치 데이터화: 4개 파일 약 30곳의 인라인 분기를 성격별 데이터 표로 모음 | 완료: 28곳의 성격 분기를 `godot/data/behavior_styles.json`(성격 3종 × 27항목)과 `behavior_styles.gd`로, 새 성격은 JSON 항목 추가만으로 가능. agy(Gemini 4 Argon)가 편집, 메인이 수치 대조·전체 테스트 |
| R2 | 개발 | 순수 함수 추출: Orca 상태 판정·주민 목적지·모니터 필터·카메라 계산을 `rules/`의 상태 없는 함수로, 씬 없는 단위 테스트 | 완료: `rules/` 4개 모듈과 `test_rules_unit`(Orca 상태 전 분기) |
| R3 | 개발 | `village_world.gd` 남은 분리(현황판·알림, 캐릭터 생성·행동 배정, 월드 구성, 입력, 지도 비교) | 완료: `overview_panel`·`world_builder`·`map_comparison`·`input_router`·`cast_director`, 1,048→355줄. 액터별 배열은 결정에 따라 월드에 두고 함수만 이동 |
| R4 | 개발 | `agent_monitor_panel.gd`(827줄) 분리: 목록·필터·상세·History | 완료: 827→117줄, 부품 4개(`monitor_filters`·`monitor_live_list`·`monitor_detail`·`monitor_history`), 판정 14개를 `rules/monitor_rules.gd`로 |
| A1 | 에셋 | 치이카와: 생성 → 후처리 → 검수 → `generated/` | 파일럿 완료(S방향 걷기, 1회 생성, [기록](../godot/assets/candidates/chiikawa_walk_v2_pilot/PILOT_REPORT.md)). 걷기 8방향 후보 완료(그린 5방향 + 반전 3방향, 런타임 연결됨). 행동 키포즈 12종은 프롬프트 준비 완료(`chiikawa_actions_v1/PROMPTS.md`). Gemini 이미지 할당량 소진 중 별도 이미지 모델로 공부 S 포즈를 [2회 시험](../godot/assets/candidates/chiikawa_studying_codex_image_v1/REPORT.md)했으나 모두 기존 비율과 달라 자동 생성을 중단하고 런타임에 등록하지 않았음. 다른 행동은 기존 플레이스홀더 유지 |
| A2 | 에셋 | 하치와레 | A1 후 |
| T1 | 에셋 | 임시: v1(`agent-office-next`) 그림으로 세 캐릭터 행동 13종 클립과 노동 갑옷 텍스처를 채움([출처·매핑](../godot/assets/candidates/v1_temp_clips_SOURCE.md)). 팬아트 파생 비상업 전용이라 배포 금지, 새 그림이 나오면 파일 교체 | 완료 |
| A3 | 에셋 | 우사기 | 걷기 런타임 연결(`usagi_walk_runtime`: 4방향 후보 S·E·N + 반전, NE·SE는 기존 플레이스홀더 대체, 정지 자세도 같은 그림). 남은 것: NE·SE 생성, 걷기 동작 보강, 행동 키포즈 |
| A4 | 에셋 | 노동 갑옷: 정면 키포즈 4종 | 준비 완료([지시서](../art/characters/labor_armor/A4_GENERATION_SPEC.md), 공식 정면 참고는 `references/local/armor/`). A1 후 생성 |

1.0 이후에는 캐릭터 한 명마다 에셋 트랙과 작은 개발(캐릭터 등록·고유 행동 3개)을 반복합니다. 기획서 밖 기능은 [추가개발요건](BRIEF_GAP_REVIEW.md#추가개발요건)에서 골라 진행합니다.

## 개발 원칙

- 캐릭터·장소·NPC·행동은 계속 늘어납니다. 새 기능은 기존 파일에 덧붙이지 않고 책임별 모듈로 나누며, 추가할 때 데이터(계약·카탈로그·레이아웃)만 늘리면 되는 구조를 우선합니다.
- 한 파일이 여러 책임을 맡기 시작하면 그 기능 작업 안에서 모듈을 분리합니다. 분리는 동작을 바꾸지 않고, 테스트 전체 통과로 확인합니다.

## 오케스트레이션 원칙

- 메인 세션은 계약·작업 분해·결과 검토·통합 판단만 맡고, 구현과 생성은 서브에이전트에게 맡깁니다.
- 모델 배분: 지시가 명확한 구현·테스트 수정은 Sonnet 또는 `agy`(Gemini), 원인 불명 회귀와 설계가 걸린 수정은 Opus, 로그 판독 같은 단순 작업은 Haiku.
- 이미지 생성은 `agy`의 `image-generator`를 씁니다. 초안·최종 모델은 A1에서 품질과 비용을 실측한 뒤 정합니다.
- 서브에이전트는 수정 전에 code-review-graph로 호출자·관련 테스트·영향 범위를 조회하고 필요한 파일만 읽습니다(통째로 읽지 않음).
- `village_world.gd`를 고치는 작업끼리는 순차로 진행합니다. 병렬은 에셋 트랙과 파일이 겹치지 않는 작업에 한정합니다(D3 이후 완화).
- 모든 Task는 정해진 검증 명령으로 끝내고, 결과를 이 표의 상태와 `docs/` 기록에 남깁니다.

## 크기 기준

모든 캐릭터는 귀를 뺀 같은 몸 높이로 표시합니다(2026-10-25 결정). 정면 정지 자세에서 불투명한 폭이 최대 폭의 절반을 처음 넘는 줄을 몸 꼭대기로 보고(귀처럼 가는 부분 제외), 그 몸 높이를 `FrameGeometry.TARGET_BODY_HEIGHT`(77px, 하치와레 기준)에 자동으로 맞춥니다. 그림을 새로 넣어도 숫자를 고칠 필요가 없습니다. 원본은 `godot/scripts/frame_geometry.gd`의 `body_height`·`fit_scale`이며, 필요하면 `CHARACTER_CAST`의 `display_scale`로 덮어쓸 수 있습니다. 발 위치는 배율에 맞춰 자동 보정됩니다.
