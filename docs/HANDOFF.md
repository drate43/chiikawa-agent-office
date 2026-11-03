# 이어받기 안내

다른 AI 세션(Claude Code·Codex·Antigravity)이 이 작업을 이어받을 때 먼저 읽는 문서입니다. 진행 상태는 여기 적지 않고 아래 원본 문서를 봅니다. 마지막 갱신 2026-11-03.

## 먼저 읽을 문서

| 문서 | 내용 |
| --- | --- |
| [ROADMAP.md](ROADMAP.md) | 작업 순서와 상태의 원본입니다. "진행 중" 행부터 이어갑니다. |
| [WORKING_KNOWHOW_LOG.md](WORKING_KNOWHOW_LOG.md) | 대화에서 확인한 제작·검수·적용 노하우를 날짜별로 남깁니다. 나중에 주제별로 정리할 입력입니다. |
| [SESSION_HANDOFF_2026-10-26.md](SESSION_HANDOFF_2026-10-26.md) | 이번 Codex 세션의 변경·검증·미완료 사항과 재시작 지점입니다. |
| [BRIEF_GAP_REVIEW.md](BRIEF_GAP_REVIEW.md) | 기획 이후 확정된 결정표, 추가개발요건, 결정 대기 항목입니다. |
| [MODULES.md](MODULES.md) | `village_world.gd` 모듈 분리 방식과 남은 분리 계획입니다. 분리 작업은 이 패턴을 그대로 따릅니다. |
| [게임 스튜디오 역할](../skills/chiikawa-game-studio/SKILL.md) | 시니어 총괄 디렉터와 전문 페르소나의 위임·종합 검토 방식입니다. 세계관·맵·아트·애니메이션 작업에 적용합니다. |
| [PROJECT_BRIEF.md](PROJECT_BRIEF.md) | 최종 목표 기획서 원문입니다. 수정하지 않습니다. |
| [../contracts/](../contracts/) | 에셋 계약(스키마, 1.0 행동 카탈로그)입니다. |

## 작업 방식

- 한 작업이 끝날 때마다 검증 → 로컬 커밋 → ROADMAP 상태 갱신 순서로 마무리합니다. 커밋은 확인 없이 해도 됩니다. 푸시는 하지 않습니다(원격 없음).
- 기능은 책임별 모듈로 나누고, 캐릭터·장소·행동은 데이터(계약·카탈로그·레이아웃)를 늘려 확장합니다.
- 리팩토링은 동작을 바꾸지 않으며 headless 테스트 전체 통과로 확인합니다.

## 검증 명령

macOS에는 `timeout`이 없어 `perl alarm`을 씁니다. 실행마다 포트를 다르게 줍니다(사용자 Bridge가 8765를 씁니다).

```sh
CHIIKAWA_BRIDGE_PORT=19xxx perl -e 'alarm 300; exec @ARGV' godot --headless --path godot --fixed-fps 60 --script res://tests/<name>.gd
npm test --prefix bridge && npm run check --prefix bridge
godot --headless --path godot --import   # 새 스크립트의 .uid 생성
```

headless 기준 세트는 `godot/tests/test_*.gd`에서 이름에 `_gui`·`_live`·`live_gui`·`real_multi`·`canon_gui`·`preview`가 들어간 것과 `test_real_agent_flow`·`test_real_completion`·`test_large_snapshot_reconnect`를 뺀 나머지(2026-10-25 기준 75개)이며, 전부 통과해야 합니다. 빠진 테스트 중 바꾼 코드를 쓰는 것은 따로 실행하고, GUI 전용은 `--check-only`로 문법만 확인합니다. 화면을 캡처하는 GUI 테스트(`test_social_gui` 등)는 headless에서 `save_png` null 오류로 멈추므로 headless로 돌리지 않습니다. GUI 창을 사용자 화면에 띄우는 테스트는 실행하지 않습니다.

## 환경 사실

- 성능(2026-11-03 측정): 마을 창의 스크립트 비용은 대부분 `village_art.gd`가 바닥 전체를 매 프레임 다시 그리던 것이었습니다(headless 1800프레임 11.5초→3.1초, 다시 그리기를 초당 8회로 제한). 11-01~11-03 커밋 사이에는 headless 기준 차이가 없었습니다. 포그라운드 창은 입력이 없으면 30 FPS, 입력이 있으면 60 FPS로 돌고, 상수는 [`rules/frame_rate_rules.gd`](../godot/scripts/rules/frame_rate_rules.gd)에 있습니다. 렌더링·창 합성 비용은 headless로 잴 수 없어 GUI에서 따로 확인해야 합니다.

- code-review-graph MCP(있는 경우)로 GDScript·TypeScript 호출 관계를 조회할 수 있습니다. 모듈 간 동적 호출(`world.<module>.x()`)까지 함수 단위로 잡히므로, 수정 전에 `callers_of`·`tests_for`·영향 범위를 먼저 보고 필요한 파일만 읽습니다. 커밋 뒤에는 `build_or_update_graph_tool`로 증분 갱신합니다. 데이터는 `.code-review-graph/`에 있고 자체 `.gitignore`로 커밋되지 않습니다. 도구가 없는 AI는 grep으로 대신합니다.

- Bridge는 `bridge/`에서 `node server.ts`로 분리 실행 중입니다. 기본 인증 토큰(`godot/.agent_bridge_token`)은 재시작해도 유지되며 Godot은 재연결 때 다시 읽습니다. 독립 실행 앱에서는 Bridge와 Godot에 같은 `CHIIKAWA_BRIDGE_TOKEN_PATH` 절대 경로를 전달합니다(`godot/scripts/live_agent_bridge.gd`).
- 이미지 생성은 `agy -p "<프롬프트>" --add-dir <폴더> --mode accept-edits`의 `image-generator`를 씁니다. print 모드는 생성이 끝나기 전에 종료되고, 결과는 요청 경로가 아니라 `~/.gemini/antigravity-cli/brain/<대화ID>/`에 1024px JPG(흰 배경)로 저장됩니다. `agy`는 `/private/tmp` 경로를 읽지 못하므로 참고 이미지는 `references/local/`에 둡니다. 할당량(HTTP 429)이 있습니다. 이미지는 대화 모델(`--model`)과 상관없이 `gemini-3.1-flash-image` 하나로 생성되므로, 할당량이 막히면 모델을 바꿔도 소용없습니다. 2026-10-25에 소진되어 2026-10-30 13:32 KST 복구 예정입니다. 코딩(대화 모델)도 같은 개인 할당량을 써서 2026-10-25 저녁에 함께 소진됐습니다. 또 `agy -p`는 작업을 하위 에이전트로 넘기면 편집 전에 종료될 수 있으니, 지시에 "하위 에이전트에 넘기지 말고 이번 응답 안에서 직접 편집"을 넣고 결과 diff를 꼭 확인합니다. 준비된 프롬프트는 `godot/assets/candidates/chiikawa_actions_v1/PROMPTS.md`와 `art/characters/labor_armor/A4_GENERATION_SPEC.md`입니다.
- 공식 참고 이미지를 생성 요청에 보내는 것은 사용자가 승인했습니다. 참고 원본은 `references/local/`(git 제외)에 있고 수정하지 않습니다.
- 사용자에게 보여 줄 마을 화면은 작업 트리가 아니라 검증된 커밋을 워크트리로 꺼내 `tools/launch_local.command`로 실행합니다. 작업 중인 파일을 실행하면 깨질 수 있습니다.
- 원 기획 대화는 ChatGPT 공유 대화이며, 결정 사항은 BRIEF_GAP_REVIEW.md 결정표에 메시지 순번과 함께 옮겨 두었습니다.
- 2026-11-02 기준 headless 144개(아래 133개 기준 세트 + 이번 세션 추가분)가 전부 통과합니다. 이전 기록: 2026-10-31 기준 headless 133개(위 기준 세트에서 `test_bridge_token_path`·`test_sprite_studio_export`를 뺀 것)가 전부 통과합니다. 이 둘은 인자·환경변수(`CHIIKAWA_BRIDGE_TOKEN_PATH`, `-- res://assets/candidates/sprite_studio_export_smoke/sprite_frames.tres`)가 있어야 하며 그 조건에서 통과를 확인했습니다. 병렬로 돌릴 때는 `test_momonga_encounter` 등이 부하로 간헐 실패하니 단독 재실행으로 가립니다.
- 같은 날 `agy -p`가 간단한 프롬프트에도 응답하지 않았습니다. 이미지 생성은 ego-browser로 Gemini 웹(`3.1 Pro`, 모드가 Flash면 이미지가 안 나옵니다)을 쓰며 첫 시험은 [E 걷기 기록](../art/characters/chiikawa/side_e_gemini_20261031/REPORT.md)입니다.
- 독립 앱(`tools/build_standalone_app.mjs --check`)은 후보 에셋 참조와 export template 부재로 막혀 있고, 실행·로컬 공유용은 `node tools/build_local_app.mjs`가 만드는 `dist/Chiikawa Agent Office Dev.app`(`241MB`, arm64 단일 아키텍처 슬림화·런타임 사용 에셋만 선별·raw/ctex 중복 제거·시스템 Node 자동 탐색) 및 `dist/Chiikawa Agent Office Dev.zip`(`129MB`)입니다.
- 2026-11-02 상태: 방치형 디렉터 점검과 후속 구현은 [ROADMAP G1](ROADMAP.md)과 [점검 문서](IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md)의 재채점·5차 후속 섹션이 원본입니다. 사건 연출은 `godot/scripts/event_performance.gd`(`text_by_actor` 지원 포함)와 `world_events.json`의 `performance.steps`·`performance.variants`(22건 연출, 9건×3결말=27종 변주), 일기는 `village_diary.gd`(`session_update` 즉시 관찰 포함), 쉼터 복원은 `restoration_stages.json`, 턴 완료 한 박자 기쁨(`show_turn_done`)과 캐릭터 더블클릭 반응(`tap_actor_at` / `tap_agent`)은 `cast_director.gd`·`agent_slots.gd`·`input_router.gd`입니다. 모두 헤드리스로만 검증했고 화면에서 본 사람은 없습니다.
- 카메라 조작(2026-11-02): 터치패드 핀치는 휠과 같은 줌, 두 손가락 밀기는 드래그와 같은 이동(Follow·T·G 해제, 월드 경계 안)이고, 미니맵 오른쪽 세로 +·−·전체 버튼이 휠·`F`와 같습니다. 패널 위 제스처는 카메라로 넘기지 않습니다. GUI 첫 창은 주 화면 사용 영역의 약 88%(옛 1440×810 상한보다 작아지지 않음)로 열고 가운데 둡니다. 합성 이벤트(`tests/test_camera_gestures.gd`)로만 검증했고 실제 터치패드 방향·감도(`camera_director.gd`의 `PAN_GESTURE_SPEED`)는 화면 확인이 필요합니다.
- 훅 없는 Claude 완료 추정(`bridge/claude_logs.ts`)과 Claude 턴 경계 `startedAt`은 커밋됐지만 실행 중인 Bridge(8765)는 옛 코드일 수 있습니다. 적용하려면 `lsof -t -iTCP:8765`로 PID를 찾아 재시작합니다(토큰은 유지됩니다). 전달 방식과 권리 문제(후보 에셋 manifest 273개가 `distribution_allowed: false`)는 [전달 계획](DELIVERY_PLAN_2026-11-01.md)을 봅니다.
- 8명 모두의 `waking_up`이 정식 등록됐습니다(128px 파생, 4프레임). 치이카와·모몽가·시사는 기상 그림 높이가 행동 idle보다 약 8~13% 크며 화면 확인이 필요합니다. 라멘 갑옷 직원 흰 두건 후보(`ramen_armor_headwrap_20261102`)는 고증 형태(흰 두건·올리브색)가 공식에 더 가깝지만, 텍스처 종횡비(0.405 vs 기존 0.693)가 고정 `display_size(86, 130)`에서 가로로 1.54배 늘어나고 외곽선이 기존보다 가늘어 교체하지 않고 후보로 보존했습니다. 처리됨(2026-11-02): 맞이 대사 "(게임 연출)" 꼬리표는 말풍선에서 빼고 F2 연출 기록·F1 안내로 옮김, 캐릭터 더블클릭 반응(`tap_actor_at`)과 Live 턴 완료 한 박자 기쁨(`show_turn_done`) 추가, 고빈도 기본 캐스트 사건 6종(`C`·`V01`·`V02`·`V19`·`V21`·`V24`) 결말 변주 확장.
- 2026-11-02 추가: 임시 주민은 배경 모브 몸(8방향)을 쓰고(`temporary_resident.gd`가 `ambient_villager_actor.gd` 상속), 잠옷 후보 텍스처와 `CHIIKAWA_GRAY_MOB_PREVIEW` 미리보기는 없앴습니다. 메인 세션은 열린 자식이 있으면 위임 중으로 산책·낮잠을 하지 않습니다([배정 규칙](CHARACTER_ASSIGNMENT.md) 위임 중 항목). `cast_director.gd:158`의 `world.ambient_villagers != null` 가드로 `in_booth` Nil 오류도 해소됐음을 관련 테스트 4건 무오류 통과로 확인했습니다.
- 2026-11-02 후속: 사건 연출 6차로 G·V06·V08·V09·V11·V12·V13·V14·V23·V29를 데이터로 승격했고, 2026-11-03 7차로 남은 B·V05(잠든 몸 위 말풍선·모브 반응), V17(모브 둘, 엔진 `who: mob2` 추가), F(걷는 우사기는 그대로 두고 목격자만 반응)까지 승격해 36건 모두 연출 사건입니다([연출 계획](EVENT_PERFORMANCE_PLAN_2026-11-01.md) 7차 단락, 검사 `test_event_performance_held.gd`). 게스트(시사·모몽가)·임시 주민 인사 말풍선에서 '(게임 연출)' 꼬리표를 뺐고 구분은 F2 연출 기록에 남습니다(선택 캐릭터 로그의 소셜 반응 표시는 작업 정보와 같은 라벨이라 유지). 그림일기는 Orca `orcaRequiresAction`을 확인 대기로 기록하고, 앱을 다시 켰을 때 마지막 기록에서 3분 이상 지났으면 시작 8초 뒤 '자리 비운 동안' 요약을 보여 줍니다(공백 시간은 마지막 일기 기록 기준이라 실제 꺼진 시간보다 길게 나올 수 있음).
- 2026-11-03 8차: 새 사건 V30 「토벌 숲 가장자리의 들짐승」으로 37건입니다. 엔진에 구역 무대(`stage.zone`·`points`), 구역 비움 조건(`zone_quiet`, 실제 디버깅 작업이 오면 `zone_work`로 중단), 사건 소유 소품(`who: creature`, 회색 모브 시트 임시, 교체 지점 `creature.sheet.path`)을 더했습니다([연출 계획](EVENT_PERFORMANCE_PLAN_2026-11-01.md) 8차 단락, 검사 `test_event_creature.gd`). 고정 시드 모의 `test_world_event_rare_daily`가 V04 4/7일로 실패하며 처리 방향은 미정입니다. 헤드리스로만 확인했습니다.
- 2026-11-02 라멘 가게: 라멘 부스를 클릭하면 v1 라멘 실내 그림(`assets/candidates/ramen_interior_v1_20261102/`, 팬아트 파생·배포 금지)이 열리고, 산책 중인 캐스트가 가끔 들어가 스툴에서 각자 먹는 클립을 재생합니다(`venue_visits.gd`, [모듈 표](MODULES.md)). 헤드리스와 오프라인 합성 그림으로만 확인했고 실제 창에서 본 사람은 없습니다.
- 2026-11-02 장소 방문 일반화: 라멘 손님 모듈을 `venue_visits.gd`·`rules/venue_visit_rules.gd`·`data/venues.json`(장소 배열, 라멘이 첫 항목)으로 옮겼습니다. 동작·수치는 그대로입니다. 새 장소는 `venues.json`에 항목 하나를 더하는 일이며, `trigger: long_rest`는 아래 집 낮잠 줄에서 구현했습니다(`mode: browse`는 아래 포셰트 줄에서 구현). 월드 변수 `ramen_visits`는 `venue_visits`의 별칭으로 남아 있으며(`test_event_performance.gd`·`test_guest_drop_in.gd`가 사용) 다음 단계에서 지웁니다.
- 2026-11-02 포셰트 구경: `venues.json`에 `pochette`(mode `browse`)를 더했습니다. 산책 중 멈춘 캐스트가 가끔(5초마다 25%, 동시 1명) 포셰트 부스 북쪽 진열대 앞 (1300,908)까지 걸어가 숨지 않고 부스를 바라보며 8~15초 서 있다가 산책을 재개합니다. 도착 때 작은 콩 뛰기(social_lift) 1회와 직원 손짓이 있고 말풍선은 없습니다. 포즈 그림이 없는 포셰트·라멘 갑옷은 코드 모션(좌우 기울기·옆걸음·두리번)을 하고, 노동 갑옷은 그대로입니다(`staff_npcs.gd` 상수). 검사 `test_venue_browse.gd`. 헤드리스로만 확인했고 실제 창에서 본 사람은 없습니다.
- 2026-11-02 집 낮잠: 15분 넘게 쉬는 열린 세션이 자기 집 지점에서 잠들면 숨고 문 옆에 낮잠 표식과 이름만 남습니다(`venues.json`의 `home_sleep`, `trigger: long_rest`, [모듈 표](MODULES.md)). 실제 상태·맞이가 오면 문 앞에 다시 나타납니다. 2026-11-03 4차 수정으로 부스 안이던 다섯째 집 문을 치이카와 집 왼쪽 (796, 976)으로 옮겨 8명 모두 집 안에서 자고, 주거지 안의 귀가는 문까지 바로 걷습니다([4차 수정](AMBIENT_MOTION_AUDIT_2026-10-31.md)). 집 실내 보기는 아래 2026-11-03 집 실내 줄을 봅니다. 헤드리스로만 확인했고 실제 창에서 표식 위치를 본 사람은 없습니다.
- 2026-11-02 테스트 정정: 이전 기록의 'headless N개 통과'는 판정 스크립트가 `.gd` 확장자 없이 로드 실패를 통과로 세던 값이었습니다. 통과 판정은 종료코드 0, 로그에 FAIL·SCRIPT ERROR·Can't load script·Resource file not found·Parse Error 없음, 목록·결과 개수 대조입니다. 같은 기준으로 149개가 통과합니다(`test_bridge_token_path`·`test_sprite_studio_export`·`_gui`·`_live` 등 제외). 변경 전부터 실패하던 `test_live_map_selection`·`test_live_manual_control_notice`는 낡은 기대를 고쳐 통과, `test_resident_foraging_gui`·`test_resident_slots_gui`는 배정만 고쳤고 화면 캡처가 필요해 헤드리스 불가, `test_live_idle_npc_encounter`는 변경 전에도 실패하며 원인 미조사입니다.
- 2026-11-03 시험·스티커 그림: 치이카와·하치와레·우사기의 `qualification_exam`·`sticker_work`를 책 없는 Gemini 새 그림(가구 없음)으로 교체했고, 이전 시트는 각 폴더 `sheet_prev_*.png`로 남겼습니다. 나머지 5명은 그대로이며 목록은 [점검 문서](PROP_DUPLICATION_AUDIT_2026-11-02.md) 후속 단락에 있습니다. 헤드리스와 오프라인 합성으로만 확인했습니다.
- 2026-11-03 시험·스티커 그림 2차: 쿠리만쥬 시험·스티커, 카니 시험, 모몽가 스티커 4건을 같은 방식으로 교체했습니다(`<캐릭터>_exam|sticker_20261103/REPORT.md`). 남은 4건(카니·시사 스티커, 모몽가·시사 시험)도 3차로 교체해 8명 시험·스티커가 모두 새 그림입니다(`<캐릭터>_exam|sticker_20261103c/REPORT.md`, 점수 84·82·80·81, 모몽가 시험은 경계값 80). 모몽가 시험과 시사 시험·스티커는 `context_studying/exam.json`·`sticker.json`을 각 `index.json`에서 빼서 새 클립을 고르게 했습니다. 1차 폐기 기록은 `momonga_exam_20261103/`·`shisa_exam_20261103/`에 남아 있습니다.
- 2026-11-03 집 실내: 치이카와 침실·하치와레 동굴·공용 오두막 실내 그림(Gemini 웹, `assets/candidates/village_interiors_20261103/`, 미승인 후보)을 더했습니다. 집 그림이나 낮잠 표식을 누르면 실내가 열리고 자는 주인이 바닥 자는 자리에 보입니다(`data/house_interiors.json`, [모듈 표](MODULES.md)). 헤드리스와 오프라인 합성 미리보기(`contact.png`)로만 확인했고 실제 창은 보지 않았습니다. 같은 날 침대를 빼고 바닥에서 자도록 다시 그렸습니다(`village_interiors_20261103b/`, 치이카와 방은 러그, 하치와레 동굴은 원작의 낡은 돗자리 서술에 맞춘 돗자리, 오두막은 러그). 데이터 키는 `bed`에서 `sleep_spot`으로 바꿨습니다.
- 2026-11-03 테스트 실행: `tools/run_headless_tests.sh [all|fast|slow|changed] [-j N] [-r N] [이름…]`을 씁니다. 판정은 종료코드 0이고 로그에 오류 문구가 없을 때만 통과이며, 끝에 목록·결과·통과 개수를 대조해 찍습니다. 느린 묶음은 `godot/tests/SLOW_TESTS.txt`(단독 40초 이상: `test_shisa_encounter` 약 178초, `test_event_performance` 약 97초 등)이고, 평소 커밋은 `fast`와 `changed`, 큰 묶음 직전에 `all`을 돌립니다. 병렬은 기본 6이며 부하에 민감한 `test_ambient_startup_movement`·`test_momonga_encounter`는 병렬을 올리면 가짜 실패가 날 수 있습니다. `changed`는 테스트가 파일 이름을 언급하는 경우만 고르므로 에셋·데이터 변경은 `fast`를 같이 돌립니다. 2026-11-03 기준 headless 159개가 전부 통과하며 `all -j 6`이 약 6분입니다(느린 묶음 상위: `test_resident_greeting` 173초, `test_shisa_encounter` 153초, `test_momonga_encounter` 119초).
- 2026-11-03 변경 요약: 갑옷 직원(포셰트·라멘) 3포즈 그림 적용(코드 모션은 포즈가 없는 직원에게만), 주인공 3명의 시험·스티커 클립 6개 교체(서서 소품을 든 포즈, 나머지 4건(카니·시사 스티커, 모몽가·시사 시험)도 같은 날 교체해 시험·스티커 12건이 모두 새 그림), 8명 모두 집 안 낮잠(다섯째 집 지점 (796,1000), 맞이 후 귀가는 주거지 안에서 문까지 직행), 집 실내 3장(치이카와 침실·하치와레 동굴·공용 오두막)과 내부 보기(캐릭터 id로 집 매핑). 다음 작업: `cast_director.gd`(950줄)·`mock_agent.gd`(926줄) 분리(로직은 `rules/`로, 단위 테스트 동반), 모브를 포셰트·라멘 손님으로 쓰기.
- 2026-11-03 오래 쉼마다 집 안 낮잠: 예전에는 집으로 걷는 연출이 세션당 한 번이라 두 번째 오래 쉼부터 서 있던 자리에서 잤습니다. 이제 오래 쉼마다 집으로 걷고(이미 집 지점이면 바로), 떨어진 채 경로가 끝나면 한 번 더 걷고, 그래도 못 가면 그 자리에서 자며 F2 `home_sleep` `폴백`을 남깁니다([배정 규칙](CHARACTER_ASSIGNMENT.md) 오래 쉼 항목, 검사 `test_session_long_rest.gd`). 헤드리스로만 확인했습니다.
- 2026-11-03 리팩토링: `cast_director.gd`를 950줄에서 576줄로 나눴습니다. 걷기 그림은 `cast_art.gd`, 보수 맞이는 `cast_reward_greeting.gd`(월드 `cast_greeting`), 집 지점 선택은 `rules/home_spot_rules.gd`로 옮겼고, 맞이 판정 두 개(`candidate_kind`·`should_wave`)는 `rules/reward_greeting_rules.gd`에 더했습니다. 외부·테스트가 쓰는 `world.cast.<이름>`은 위임으로 남겼습니다(동작 불변, 기존 테스트 무수정). 단위 테스트는 `tests/test_cast_rules_unit.gd`(1초 미만)입니다. 다음 단계는 `mock_agent.gd` 분리입니다.
- 2026-11-03 리팩토링 2: `mock_agent.gd`를 926줄에서 723줄로 나눴습니다. 조향 판정(도착 반경·정면 비켜 걷기·막힘·비켜 걷기 경로의 부스 침범)은 `rules/steering_rules.gd`, 자세 계산은 `rules/actor_pose_rules.gd`, 소품·말풍선 그리기와 대체 모션 트랙은 `agent_art.gd`로 옮겼고 외부·테스트가 쓰는 이름은 위임으로 남겼습니다(동작 불변, 기존 테스트 무수정, [모듈 표](MODULES.md)). 단위 테스트 `tests/test_mock_agent_rules_unit.gd`(1초 미만). 이어서 `agent_slots.gd`를 747줄에서 695줄로 정리했습니다. Orca Worker→기록 변환과 Live 세션 판정은 `rules/slot_session_rules.gd`로 옮겼고, 슬롯 차지·반환과 연결 끊긴 주민 정지는 파일 안 보조 함수로 합쳤습니다(동작 불변, 기존 테스트 무수정, 단위 테스트 `tests/test_slot_session_rules_unit.gd`).
- 2026-11-03 UX 1단계(간판·말풍선): 구역 간판은 기본으로 이름만 적힌 작은 판(176×34, 18pt, 불투명도 0.85)이고, 마우스를 올리거나 카메라 배율 1.0 이상에서 기존 3줄 판이 됩니다. 붐빌 때 `대기 중`(lifecycle waiting) 말풍선도 이름만 남습니다. 헤드리스 값 검사만 했고 GUI 모양은 보지 않았습니다. [점검 문서](UX_PANEL_AUDIT_2026-11-03.md) 구현 상태 단락 참조.
- 2026-11-03 UX 1단계(HUD 자동 숨김): 입력 없이 8초가 지나면 미니맵·조작·현황·모니터 패널과 그 제목 표시줄이 완전히 투명해지고 클릭을 통과시키며, 입력이 오면 0.15초 만에 돌아옵니다. 조치 알림·F1·F2·복귀 요약 띠는 숨기지 않습니다. 안내 줄은 한 줄 + 반투명 배경이고, 문구가 바뀐 뒤 8초 + 입력 없음일 때만 흐려집니다. 첫 실행 때 조작 패널은 접혀 있습니다. headless에서는 꺼져 있고(`control_panel.hud_autohide`) `test_hud_autohide.gd`가 켜서 검사합니다. GUI 페이드는 보지 않았습니다.
- 2026-11-03 UX 2단계(도킹·배치 저장·미니맵): 조작·모니터·현황 패널을 접으면 제목 표시줄이 오른쪽 위에 세로로 쌓이고(`control_panel.tick_dock`), 오른쪽 패널은 그 아래에서 열리며 펼치면 접기 전 자리로 돌아갑니다. 접힘과 끌어 옮긴 위치(조작·모니터·현황·미니맵)는 말풍선 설정과 같은 체크아웃 설정 파일의 `[panels]`에 저장되고 다음 실행에 복원됩니다(저장이 없으면 첫 실행 기본값). 미니맵은 280폭, 버튼은 지도 오른쪽 32×32 세로, 범례는 지도 위 호버 띠이며, GUI 실행에서는 제목 표시줄·버튼만 보이다가 그 위에 마우스를 올리면 펼쳐집니다. 판정은 `rules/hud_dock_rules.gd`. headless에서는 저장·접힘이 꺼져 있고 GUI 모양은 보지 않았습니다.
- 2026-11-03 라멘 앞 사건 무대: V14(시사의 면 한 그릇)·V06(서서 먹는 랏코)은 시작 뒤 라멘 가게 입구 옆 카운터 앞 (1920,708)(V14는 막히면 (1680,708))으로 걸어가 먹습니다(사건 필드 `stage`, [연출 계획](EVENT_PERFORMANCE_PLAN_2026-11-01.md) `stage` 줄, `tests/test_event_stage.gd`). 먹는 클립이 남쪽 그림뿐이라 가게 쪽(북)을 보지는 않습니다. 헤드리스로만 확인했고 실제 창에서 본 사람은 없습니다.
- 2026-11-03 모브 손님: 세션이 모두 일하거나 자도 가게가 비어 보이지 않게, 배경 모브도 라멘(가게 앞 (1700,640)까지 걸어가 안으로 들어가 의자에 앉아 그릇을 들고 먹는 4프레임 `eat_S`를 안쪽 화면에서 재생, 마을에서는 숨음. 2026-11-03 수정: 처음엔 문 앞에 서서 먹게 했다가 안쪽 화면이 비어 보여 바꿨습니다. 그림은 `assets/candidates/mob_ramen_eating_20261103/`, Gemini 1회, 미승인 후보)·포셰트(구경, 부스 북서쪽 모서리 (1184,951))의 손님이 됩니다. 장소별 동시 1명, 주인공 우선입니다(`venues.json`의 `guest_kinds`·`mob_*`, [모듈 표](MODULES.md), [5차](AMBIENT_MOTION_AUDIT_2026-10-31.md)). 검사 `test_venue_mobs.gd`. 헤드리스로만 확인했고 실제 창에서 본 사람은 없습니다.
- 2026-11-03 경로 다양화 1~3단계: 경로 계산을 `route_planner.gd` 한 곳으로 모았고(최단은 교체 전과 같음), 숲·풀밭·토벌장 안에서는 다음 슬롯으로 직행하며, 산책·귀가·모브·게스트 걷기는 최단의 1.3배 이하 대안 중 결정적으로 고릅니다(작업 배정 이동은 최단 유지, [모듈 표](MODULES.md)). 지도 데이터는 그대로라 기본 지도에서 대안이 있는 구역 쌍은 110개 중 20개입니다. 헤드리스로만 확인했습니다.
- 2026-11-03 자는 숨쉬기: 1프레임 수면 클립은 `mock_agent.gd` `_play_sleep_pose`에서 위치만 4초 주기·약 1.2px로 위아래 흔듭니다(스케일은 `test_sleep_context_art`가 늘어남을 막으므로 고정). 수면 관련 테스트 10개 통과, 창에서는 보지 않았습니다.
- 2026-11-03 밤 일괄 작업: 맵디자이너 보고서 4·5단계(광장 고리 길·갈림점 `layout.junctions`, 걸음 개성)와 돌발 이벤트 47건 확장·비 날씨·특별 업무 사건을 구현했습니다. 상세와 후속(눈 확인, 임시 소품 교체 목록, 들짐승 시트 Gemini 1회)은 [NEXT_TASKS.md](NEXT_TASKS.md), 사건 흐름은 [연출 계획](EVENT_PERFORMANCE_PLAN_2026-11-01.md) 9차, 모듈은 [MODULES.md](MODULES.md)가 원본입니다. 헤드리스로만 확인했고 실제 창에서 본 사람은 없습니다.
