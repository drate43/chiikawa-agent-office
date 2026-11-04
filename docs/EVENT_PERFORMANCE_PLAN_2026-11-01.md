# 돌발 사건을 몸으로 보이게 하는 연출 설계 (2026-11-01)

방치형 디렉터 점검([IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md](IDLE_GAME_DIRECTOR_REVIEW_2026-11-01.md))의 후속 1번입니다. 지금 사건은 "고개 돌림 + 말풍선"으로 끝나므로, 걷기·다가가기·감정 동작을 사건 데이터에 선언해 넣는 방법을 정리합니다. 이 문서는 조사와 설계만 담았고 코드·데이터는 바꾸지 않았습니다. `world_events.json`은 다른 작업(E)이 수정 중이므로 그 작업이 끝난 시점의 파일을 기준으로 다시 맞춰야 합니다.

## 구현 상태 (2026-11-01)

권장안대로 구현했습니다. 실행기는 `godot/scripts/event_performance.gd`이고 스키마 검증(`invalid`)·최악 길이(`planned_seconds`)도 같은 파일에 둡니다. 승격 10건에 `performance.steps`가 들어갔고 검사는 `godot/tests/test_event_performance.gd`입니다. 설계와 다른 점은 다섯입니다. ① `walk_to`는 경로 그래프 대신 목적지 한 점을 `assign_task("idle", [spot])`로 넘기고 내비 메시가 길을 찾습니다(옆 56px 이동이 그래프 노드를 돌아가지 않게). ② 걸음이 끝나면 대상 쪽을 자동으로 바라봅니다. ③ V18용으로 `fraction`(대상까지 비율) 필드를 추가했습니다. ④ V16은 꽃 앞 모브가 112px 안의 주민을 피해 비키므로(`ambient_villagers.gd`) 걷지 않고 바라보기·말풍선·콩 뛰기만 하며 4초를 유지합니다. ⑤ `require_stationary`는 데이터에서 지우지 않고, 사건 자신의 걸음일 때만 면제합니다. 걸음 시간 초과(`performance_walk_timeout`)는 중단으로 기록하지만 배회는 재개합니다. 내비 메시가 없는 세계(목 테스트)와 스키마가 틀린 사건은 기존 3단계로 동작합니다. 감정 클립 채점 대기분(codex_surprised·eating·hachiware_unique_02)은 쓰지 않았습니다.

2차 승격(2026-11-02)으로 손님 방문으로 등장하는 보조 캐스트 사건 7건(E·V10·V25·H·A·V26·V07)에 스텝을 더해 모두 17건입니다. 엔진은 바꾸지 않았고, 각 사건에 이미 연결된 시트와 클립만 다시 썼습니다. 스텝 내용과 길이는 `godot/data/world_events.json`이 원본입니다. 바뀐 길이(`duration_seconds`)는 E 8→10, V10 7→10, V25 10→12, H 6→8, A 6→8, V26 7→9, V07 8→10초입니다. A의 걸음은 넣지 않았습니다. 목격자 없이 모브만 붙는 경우에는 걸어갈 대상이 없어 `prepare`가 시작을 거절하기 때문입니다. 테스트는 보조 캐스트를 손님 방문으로 불러 세운 뒤 돌리고, 끝나면 배회 대신 방문으로 돌아가는지 확인합니다. V06·V08·V09·V11~V14는 아직 기존 3단계입니다.

3차(2026-11-02)는 방치형 디렉터 3차 재채점의 약점 ①·②를 데이터로만 반영했습니다. ① 기존 17건은 마지막 1~2스텝만 바꿔 끝맺음을 나눴습니다. 콩 뛰기가 있는 사건은 16건에서 6건으로, "♪"로 끝나는 사건은 13건에서 2건(V01·V24)으로 줄었고, 대신 걸어가 버리기(V02·V19), 하던 일로 돌아가기(E·V10), 말없이 한 박자(H·V04), 캐릭터별 한마디(A "흥!", V26 "빨리!", V28 "헤헤…" 등)로 끝납니다. ② 기본 캐스트 사건 D·C·V20·V21·V22를 승격해 모두 22건입니다. D는 지나가던 랏코가 다가와 "계속해." 하고 가 버리고 치이카와가 굳은 채 남습니다. F는 우사기가 남쪽으로 계속 걸어야만 유지되는 사건(`actor_motion_octants`)이라 스텝을 붙이면 멈추는 순간 취소되므로 넣지 않았습니다. 길이가 바뀐 사건은 D 7→10, C 8→11, V20 6→9, V21 8→11, V22 4→5초입니다. 새 대사는 모두 원작 확인 없이 말투에 맞춘 자리표시(inspired)이며 나중에 교체할 대상입니다. 테스트는 V22가 160px 밖에서 시작하도록 목격자를 두 배 거리에 두고, D의 목격자에게 지나가는 경로를 주며, 앞 장면 뒤 배회하다 무대에 들어온 주인공을 비켜 세웁니다.

4차(2026-11-02)는 방치형 디렉터 4차 재채점의 약점 ① 결말 변주입니다. `performance.variants`(선택)에 `{id, weight, from, steps}`를 두면 기본 스텝 `steps[0, from)` 뒤에 변주 스텝을 이어 붙이고(`from`이 0이면 전체 대체), 기본 스텝은 가중치 1의 후보 `base`가 됩니다. 시작할 때 `rules/event_variant_rules.gd`의 `pick`이 가중치로 하나를 고르되, 그 사건에서 직전에 쓴 변주는 건너뜁니다(`village_world_events.gd`의 `last_variant`, 난수는 `variant_roll`로 주입). 변주 목록이 하나라도 틀리면 기본 스텝만 쓰고, 스키마 검증(`invalid`)에 걸린 변주는 후보에서 빠집니다. F2 공용 연출 목록의 시작 기록 사유 칸에 `변주 <id>`가 남고(세션 귀속 사건은 연출 기록 끝에 붙습니다), 그림일기는 제목만 받으므로 문구가 바뀌지 않습니다. 변주를 넣은 사건은 D(박수 `clap`, 같이 흥얼거리기 `hum_along`), V03(`uraa`, 김빠짐 `fizzle`), V26(겁먹어 못 움직임 `too_scared`, 냉큼 달려감 `dash_off`)이고 길이 상한은 바꾸지 않았습니다. 변주 대사도 원작 확인 없는 자리표시입니다. 테스트는 변주마다 최악 길이·스키마·연결 시트를 검사하고, 모든 변주를 실제 지도에서 끝까지 돌려 복원을 확인합니다(`test_event_performance.gd`, 순수 함수는 `test_event_variant_rules.gd`).

5차(2026-11-02)는 방치형 디렉터 5차 재채점의 약점 ②·④를 반영했습니다. ① 고정 주인공만으로 자주 발생하는 기본 캐스트 사건 6건(`C`: `what_thinking`·`stroll_off`, `V01`: `shy_step_back`·`listen_quietly`, `V02`: `stay_full`·`uraa_hop`, `V19`: `admire_stay`·`hesitate_back`, `V21`: `breeze_stay`·`nod_together`, `V24`: `usagi_dash`·`dizzy_stop`)에 각 2개씩 결말 변주를 추가해 변주 사건이 총 9건(결말 27종)이 됐습니다. ② `event_performance.gd`의 `say` 스텝에 선택 필드 `text_by_actor`(`{character_id: text}`)를 지원해, 리드 후보가 여럿인 V18에서 하치와레는 `"힘내!"`, 우사기는 `"야하!"`, 치이카와는 `"후!"`를 말하도록 나눴습니다(`test_event_performance.gd` 919개 검사 통과).

6차(2026-11-02)는 연출이 없던 사건 10건(G·V06·V08·V09·V11·V12·V13·V14·V23·V29)을 데이터로만 승격해 모두 32건입니다. 엔진은 바꾸지 않았고, 각 사건에 이미 연결된 시트·클립만 다시 썼습니다. 스텝과 길이의 원본은 `godot/data/world_events.json`입니다. 바뀐 길이는 G 5→7, V09 6→7, V11 6→7, V12 8→10, V23 4→5, V29 6→7초입니다. V06은 목격자가 랏코에게 다가가는 걸음을 넣었으나 동쪽 길 실제 지도에서 도착하지 못해(`performance_walk_timeout`) 걸음 없이 제자리 반응으로 바꿨습니다. 남은 기존 3단계 사건은 B·V05(이미 잠든 참가자라 몸 연출이 맞지 않고, 실제 지도 테스트에 잠든 상태를 만드는 준비가 없습니다), V17(모브 둘만 나오는 사건이라 리드가 없어 테스트 준비가 따로 필요합니다), F(위 3차 단락의 이동 제약)입니다. 새 대사 중 "봐봐!"·"와아…"(「わァ…」)·"우레시사…!"(「うれシーサー」)·"하아…"는 `canon: verified`이고, 나머지("꼬르륵…", "…꿀꺽", "더 봐!", "후아…", "기분 탓인가…")는 원작 확인 없는 자리표시입니다.

7차(2026-11-03)는 남은 4건(B·V05·V17·F)을 승격해 36건 모두 연출 사건이 됐습니다. 그림은 새로 만들지 않았고 네 사건 모두 클립 스텝 없이 말풍선·바라보기만 씁니다. ① B·V05는 이미 잠든 몸을 움직이지 않고 그 위에 말풍선만 얹습니다(B: 하치와레 "z…"→"음냐…"→"z", V05: 치이카와 "z…"→하치와레 "음냐…"→치이카와 "…헤헤"→둘 "z"). B에는 `mob_observer: optional`을 더해, 근처 모브가 있으면 돌아보고 "…!"·"(살금)"으로 반응합니다. 모브가 없으면 모브 스텝만 빠집니다. 수면 판정과 예약은 건드리지 않으며, 한 명이라도 깨면 지금처럼 중단합니다. ② V17은 엔진에 `who: mob2`(모브 쌍의 두 번째 모브, `face`·`say`만 허용)를 추가해 두 모브가 번갈아 "후우…"·"…"를 말합니다. ③ F는 걷는 우사기에 손대지 않고, 멈춰 선 목격자만 우사기를 따라 돌아보며 "?"→"뭐가 들었을까…"→"…"를 말합니다(3.0초). 우사기가 남쪽으로 계속 걸어야 하는 제약(`actor_motion_octants`)은 그대로이고, 스텝이 3.0초 만에 끝나 예전 8초 전체를 버텨야 하던 때보다 중단될 여지가 줄었습니다. 실제 지도 시험에서 hamlet 출발은 y≈1138 부근에서 길이 옆으로 꺾여 모두 중단됐고, central 출발에서 완료됐습니다. 길이는 B만 6→7초로 늘었습니다. 새 대사는 모두 원작 확인 없는 자리표시라 `canon` 필드를 달지 않았습니다. 검사는 `tests/test_event_performance_held.gd`가 실제 RestSpot에서 재운 참가자(B·V05), rest 구역의 모브 쌍(V17), 남쪽으로 걷는 우사기(F)로 각 사건을 끝까지 돌리고, `test_event_performance.gd`는 네 사건의 스키마·길이만 확인합니다.

8차(2026-11-03)는 사용자 승인("오켕 진행 확장지도도 필요하면 더 하고")으로 새 사건 V30 「토벌 숲 가장자리의 들짐승」을 더해 37건이 됐습니다. 엔진에 세 가지를 더했습니다. ① `stage`의 구역 형식 `{"zone": 구역, "points": [[x, y], …]}`(절대 좌표, 구역 경계 밖 점은 버림, `Rules.zone_stage_spots`). 기존 `{venue, offsets}`는 그대로이며, 자리 판정(`_spot_free`·장면 밖 96px)은 같은 흐름을 씁니다. ② 사건 필드 `zone_quiet`: 그 구역 작업 자리 예약이 하나라도 있거나 누구든 그 구역 활동(`activity_zones`, battle이면 debugging)을 하는 중·예정(`pending_activity`)이면 시작하지 않고, 진행 중이면 `zone_work`로 중단합니다(`Rules.zone_busy`). 실제 작업이 항상 우선입니다. ③ 사건 소유 소품 `who: "creature"`(`appear`·`walk_to`·`shake`·`vanish`만, Tween 위치 이동, 내비·예약 없음, 구역 무대 경계 안). 다른 배우는 `face` `target: "creature"`로 바라보기만 합니다. 끝·중단·지도 변경 때 `stop()`이 노드를 트리에서 빼고 해제합니다. 결말 변주에 `lead`(그 캐릭터가 이끌 때만)를 더했습니다. 그림은 아직 없어 회색 모브 서쪽 걷기 시트를 0.8배로 임시로 쓰며, 교체 지점은 `creature.sheet.path` 한 곳입니다.

9차(2026-11-03 밤)는 사용자 지시("돌발이벤트까지 다 구현해", "가끔 다른 구역으로 나가 특별 업무")로 47건이 됐습니다. 새 사건: V27 카니 인사(`inspired`)·V31 곤약 받기·V32 특제 아이스·V34 영화 보기(2인+모브, 14초)·V37 떠내려오는 수박(모몽가+우사기, 계획서의 옛 V30)·V35 줄지어 걷기·V36 토벌하는 동료 응원(`worker_activity: debugging`, 실제 디버깅 작업자가 있을 때만, 작업자가 없을 때만 시작하는 V30과 겹치지 않음)·V33 우비 권유(비 날씨)·V38 특별 업무 숲 채집·V39 특별 업무 초원 풀뽑기. 엔진: ① 무대 없는 사건도 소품(`creature`)을 쓸 수 있고 소품 범위는 사건 `zones` 경계를 합친 사각형이며 소품이 게시판·보수 창구 96px 안에 오면 시작하지 않습니다, ② `creature.sheet.cell_size`가 `[w, h]`를 받습니다(한 장짜리 소품), ③ `who: "staff"`(`staff_anchor` 직원이 말만 하고 point 손짓, 이동 없음), ④ 사건 필드 `weather: "rain"`(비 올 때만 시작, 비 한 번에 한 번(`weather_used`), 그치면 `weather_ended` 중단, 검증 `Rules.weather_invalid`), ⑤ `_worker`의 `worker_activity` 필터. 구역 무대를 쓰는 사건은 V30·V37·V38·V39입니다. 특별 업무 두 건은 게시판·보수 창구·작업 자리를 쓰지 않고 `zone_quiet`로 실제 작업이 있으면 시작하지 않으며 보상·성과를 표시하지 않습니다. 2026-11-04 `researching`이 `forest_marron`으로 옮겨 V38의 `zone_quiet`도 그 숲길로 바꿨습니다. 사건 무대는 기존 숲 가장자리에 남습니다. 소품 그림은 모두 기존 그림을 임시로 썼고(곤약=돌, 아이스=물통, 스크린=의뢰 게시판 그림(헷갈릴 수 있어 교체 1순위), 수박=열매 덤불, 의뢰서=바구니·물통) 교체 지점은 사건의 `creature.sheet.path`입니다. 검사 `test_event_props.gd`(새 사건 7종, 기본·확장 지도), `test_weather_rules_unit.gd`. 같은 날 밤 추가: 소품·들짐승 그림을 Gemini로 새로 그려 교체(위 임시 그림 문장은 옛 상태), V40 특별 업무 토벌, V41 완성된 쉼터의 등불(`restoration_stage: "lanterns"` — 쉼터 복원이 그 단계에 이른 뒤에만, 단계 읽기 전용), V42 채집하는 동료 응원(`worker_activity: researching`)으로 50건. `test_world_event_rare_daily`의 시뮬레이션은 비·쉼터 완성·실제 작업자 조건이 필요한 사건(V33·V36·V41·V42)을 후보에서 제외합니다(실제 스케줄러도 그 조건이 없으면 건너뜀).

V30 흐름: 쉬는 우사기·치이카와·하치와레 중 둘(hamlet·east_trail, 목록 순서라 우사기가 쉬면 우사기가 이끎)과 근처 모브 1명(선택). 북쪽 띠(무대 점 (1430,712)·(1460,716))에 짐승이 나타나 떨면 "앗…!"→"같이 가자!"→둘이 무대로 걸어가 hop 2회. 결말은 짐승이 도망치고 둘이 hop·"♪"(base), 짐승이 다가와 둘이 물러났다가 짐승이 사라지고 "휴우…"(creature_near), 우사기가 이끌 때만 "야하!" 혼자 돌진 후 짐승 도망(usagi_rush). 훈련 표적·작업 자리 10곳·게시판·보수 창구와 `hunting`·`celebrating`·`surprised`·`disappointed` 클립은 쓰지 않고 승리·긴장은 hop·shake·말풍선만 씁니다. 가상 연출이라 실제 성공·실패·생산성·Provider 이벤트로 저장하거나 표시하지 않으며 일기에는 제목만 남습니다. 확장 지도에서도 토벌 숲 경계·북쪽 띠·hamlet→east_trail 길·작업 자리가 같아(headless 측정) 같은 무대 점을 씁니다. 지도 데이터는 바꾸지 않았습니다.

수치는 근거 없는 임시값입니다: `cooldown_seconds` 1800, `weight` 0.5, `once_per_day`, 상한 14초(걷기 6초, `speed_scale` 1.3), 동시 사건 1건은 기존 `max_active` 1. 공정 그룹은 V18과 같은 `lead: chiikawa|hachiware|usagi`, `phase: day`입니다. 고정 시드 모의(`test_world_event_rare_daily`)에서 사건을 하나 더하면 희귀 장면이 조금 줄어, 시드 40개 평균으로 V04 출현일 201→192, V05 251→247이었습니다(phase 없이 별도 그룹이면 201→170·181). 이 테스트의 고정 시드 20261101에서는 V04가 7일 중 4일로 기준(5일)에 못 미쳐 실패합니다. 새 대사("앗…!"·"같이 가자!"·"휴우…"·"…!"·"?"·"♪")는 원작 확인 없는 자리표시이고, "야하!"만 기존 사건과 같이 `canon: verified`입니다. 검사 `tests/test_event_creature.gd`(두 지도에서 세 결말 끝까지, 매 프레임 레지스트리·토벌 숲 예약 불변, 작업 우선·작업자 도착, 노드·tween 누수), `tests/test_event_stage.gd`(구역 무대 형식·두 지도 무대 점).

| 고증 | 내용 | 사건에 반영 |
| --- | --- | --- |
| 확인됨 | 치이카와가 풀 뽑기(草むしり)·토벌(討伐)로 생활함 ([animeanime.jp](https://animeanime.jp/article/2026/08/09/101886.html)) | 토벌 숲 가장자리에서 짐승을 만나는 장면의 근거 |
| 확인됨 | 랏코가 토벌 리더 ([공식 캐릭터 소개](https://chiikawaofficial.com/characters), 조회 2026-11-03) | 넣지 않음(참여자는 세 주인공) |
| 미확인 | 토벌 숲의 모양, 괴물 모양, 의뢰 흐름, 부상, 보수 | 넣지 않음 |

## 권장안

**사건에 선택 필드 `performance.steps`(순서대로 실행하는 연출 스텝 목록)를 추가하고, 새 모듈 `scripts/event_performance.gd`가 이 스텝을 실행합니다. 이 필드가 없는 사건은 지금의 3단계(anticipation → action → response) 그대로 둡니다.** 1차로 10건을 승격합니다(아래 「승격 상위 10건」).

이렇게 하는 근거는 셋입니다.

- 감정 동작을 `show_reaction`·`play_unique_action`으로 내면 사건이 그 자리에서 취소됩니다(조사 ④). 사건 전용 오버레이와 Tween만 쓰는 스텝 실행기를 두면 실제 상태 감시(`_state` 비교)를 약하게 만들지 않고도 우회할 수 있습니다.
- 이동은 `_reward_greeting_approach`와 같은 방식(경로 그래프 + `assign_task("idle", route)`)을 쓰면 `busy`가 바뀌지 않아 취소 가드에 걸리지 않습니다.
- 데이터만 늘려 사건을 승격할 수 있어 확장 전제 모듈 분리 원칙에 맞고, 기존 36건과 테스트는 그대로 유지됩니다.

비용은 **중**입니다. 실행기와 가드 정리는 중, 승격 데이터 10건은 소, 신규 그림은 선택 사항입니다.

## 조사 결과

### ① 사건 실행 구조와 데이터

- 사건은 36건이고 모두 `enabled`입니다. `duration_seconds` 합계는 243초이므로 **평균 6.75초가 맞습니다**(최소 3초 V18, 최대 10초 V02·V17·V25).
- 실행 단계는 `village_world_events.gd:484-505` 세 개입니다.
  - 0.7초가 지나면 action 단계로 넘어가 오버레이 클립을 띄우고 주인공이 대상 쪽으로 고개만 돌립니다(`:488` 주석 "A glance only: the actor turns toward its subject without walking or emoting"). 디렉터 점검 문서는 이 주석 위치를 `:463-467`로 적었는데, 지금 파일에서는 `:488`입니다.
  - `duration × 0.65`가 지나면 response 단계로 넘어가 목격자가 고개를 돌리고 `reaction_mark`를 1.5초 띄웁니다(`:493-500`).
  - `duration`이 끝나면 `_finish`합니다.
- 무대 구조: `zones`(시작 구역)와 `min_distance`·`max_distance`(주인공과 목격자 사이 거리, 대부분 96~160px, V22만 160~300px)가 있습니다. 목격자는 `witnesses`·`witness_any`로, 모브는 `mob_observer`(required·optional·fallback)로, 볼 대상은 `look_at`(staff·worker·mob_interacting)으로 정합니다. 그 밖에 `staff_anchor`·`staff_distance`, `require_stationary`, `witness_passing`, `actor_motion_octants`(F만 해당, 걷는 중 재생) 필드가 있습니다.
- 연출 필드는 `visuals[character]` 하나입니다. 세 가지 형태로 씁니다.
  - 등록 클립을 가리키는 `{behavior, variant}`: 15건
  - 시트 파일 경로를 직접 가리키는 `{sheet}`: 15건, 시트 18곳, 파일 13개
  - 그림 없음(`visuals` 비어 있음): 6건(B·V05·V16·V17·V18·V20)
- 주인공은 고정 주인공 3명(`cast_director.gd:17` `FIXED_PROTAGONIST_COUNT := 3`, 치이카와·하치와레·우사기)인 사건이 21건이고, 모브가 주인공인 사건은 V17 하나입니다.
- 걷기·다가가기를 하는 사건은 0건입니다. F만 이미 걷고 있는 우사기 위에 시트를 덮어씌웁니다.

### ② 재사용할 수 있는 클립 (캐릭터별 개수)

판정 기준은 세 단계로 나눴습니다.

- **승인**: `godot/assets/generated/<캐릭터>_action_clips/`에 있는 클립입니다. 런타임은 이 경로의 클립만 `승인 결과`로 표시합니다(`action_clips.gd:200`). 지금 `generated/`는 비어 있어서 **8명 모두 0개**입니다.
- **등록**: `assets/candidates/<캐릭터>_action_clips/index.json`에 올라 있고 시트가 실제로 로드되는 클립입니다. 런타임이 불러오는 것은 이것뿐입니다.
- **채점 통과**: 등록 클립 가운데 manifest의 `visual_score`가 `visual_score_minimum`(75) 이상인 클립입니다.

| 캐릭터 | 등록 | 채점 통과(≥75) | 채점 통과 목록 | 사건 연출에 쓸 만한 등록 클립(채점 기록 없음) |
| --- | ---: | ---: | --- | --- |
| 치이카와 | 22 | 1 | context_sleeping | codex_surprised(8f), surprised(2f), celebrating(5f), codex_disappointed, chiikawa_unique_01~03, eating, resting, waiting, receive_reward |
| 하치와레 | 22 | 1 | context_sleeping | codex_surprised, surprised, celebrating(3f), hachiware_unique_01~03(02는 `show_cheer` 응원), waiting, eating, resting |
| 우사기 | 25 | 4 | context_studying·qualification_exam·sticker_work·sleeping | codex_surprised, surprised, celebrating(7f), usagi_unique_01~03(01은 V03 도약), waiting, eating, resting |
| 모몽가 | 25 | 5 | context_studying·exam·sticker·hunting·sleeping | momonga_v1_cute_pose, momonga_v1_signature_reaction(놀람), codex_surprised |
| 시사 | 26 | 5 | context_studying·qualification_exam·sticker_work·hunting·sleeping | shisa_v1_signature_reaction, shisa_v1_serve, codex_surprised |
| 쿠리만쥬 | 23 | 2 | context_hunting·sleeping | kurimanju_v1_sip, kurimanju_v1_signature_reaction, codex_surprised |
| 랏코 | 23 | 2 | context_hunting·sleeping | rakko_v1_signature_reaction, codex_surprised |
| 카니 | 23 | 2 | context_hunting·sleeping | kani_v1_signature_reaction, codex_surprised |
| **합계** | **189** | **22** | | |

- 채점을 통과한 22개는 모두 **1프레임 정지 자세**(자기·공부·시험·스티커·사냥)입니다. 놀람·기쁨·응원 같은 감정 클립 가운데 채점을 통과한 것은 0개입니다.
- 방향은 등록 클립 대부분이 정면(S) 하나뿐입니다. 예외는 치이카와·하치와레·우사기의 hunting(E·W)입니다. 그래서 감정 클립은 마주 보는 장면에서도 정면으로 재생됩니다. 이 제약은 이미 `:495` 주석에 적혀 있습니다.
- **미등록(index에 없음)**: 사건이 시트 경로로 직접 읽는 파일이 13개 있습니다. ambient_chiikawa_sing·yawn·sunbask·lookup, ambient_hachiware_listen·sing, ambient_usagi_bundle·sunbask, ambient_rakko_coffee, ambient_shisa_coffee, ambient_momonga_point, codex_minipet_pack의 치이카와·하치와레 waving입니다. 이 파일들은 `index.json`에 없으므로 이 문서의 기준으로는 "미등록"입니다. 지금 사건 15건이 이미 이 파일을 쓰고 있으므로, 새 스텝도 **이미 연결된 시트에 한해서만** 재사용합니다.
- **결론**: "채점·승인된 것만" 쓴다는 기준을 엄격하게 적용하면 감정 동작에 쓸 그림이 없습니다. 그래서 권장안의 1차 감정 표현은 **그림이 필요 없는 코드 모션(콩 뛰기·흔들기·말풍선)과 기존 사건이 이미 쓰는 클립**으로 짭니다. 채점되지 않은 등록 클립(codex_surprised 등)은 별도 스텝으로 표기해 두고, 채점을 통과하면 켭니다. 사용 범위 결정은 아래 「결정 필요」 ①에 적었습니다.

### ③ 이미 구현된 이동·감정 연출 (재사용 후보)

| 함수 | 위치 | 하는 일 | 사건 스텝에서 재사용하는 방법 |
| --- | --- | --- | --- |
| `_reward_greeting_approach` | `cast_director.gd:688-697` | 경로 그래프 최근접점 → `get_point_path` → 끝점을 붙여 `assign_task("idle", route)`로 걸어감 | `walk_to` 스텝의 이동 본체입니다. 그대로 따라 쓰고, 도착은 `actor.route.is_empty()`로 판정합니다(`:717-720`) |
| `_reward_greeting_wave` | `cast_director.gd:730-749` | `face_toward` 뒤 `social_lift` Tween으로 콩 뛰고 말풍선 표시 | `hop`·`say` 스텝의 본보기입니다. 단 `show_reaction("social_greet")`와 `play_unique_action`은 사건 안에서 쓰면 안 됩니다(④) |
| `advance_social` gather·greet | `social_director.gd:100-111` | `social_destination`으로 105px 간격 나란히 서기, `social_lift` 콩 뛰기 | 나란히 서는 간격(105px)과 콩 뛰기 값(`BehaviorStyles` `social_lift`·`social_lift_seconds`)만 가져옵니다. `social_destination`은 `busy`를 바꾸므로 쓰지 않습니다 |
| `_roam_clearing_available` | `cast_director.gd:146-164` | 내비 메시 위인지(8px), 입구·상호작용·상점 앞·길·다른 캐릭터와 떨어졌는지 확인 | 설 자리 검사에 씁니다. 다만 "다른 캐릭터와 96px 이상" 조건이 "상대 옆에 서기"와 충돌하므로, 내비·입구·상호작용·상점 검사만 같은 방식으로 쓰고 상대 캐릭터는 제외해야 합니다 |
| `_show_visual` | `village_world_events.gd:393-429` | 사건 전용 `AnimatedSprite2D` 오버레이로 클립·시트를 재생하고 본 스프라이트를 숨김 | `clip` 스텝의 본체입니다. 인자를 `participant, visual`로 바꿔 스텝마다 다른 클립을 띄웁니다 |
| `_mark`·`_clear_marks` | `village_world_events.gd:376-390` | `world.social_effects` 라벨에 글자를 띄웠다가 지움 | `say` 스텝으로 씁니다 |
| `face_toward` | `mock_agent.gd:553` | 8방향 바라보기만 바꿈(상태 변화 없음) | `face` 스텝으로 씁니다 |
| `HOME_OVERFLOW`, `map_get_closest_point` | `cast_director.gd:21`, `mock_agent.gd:495` | 문 옆 고정 오프셋, 내비 최근접점 | 상대 옆 오프셋을 내비 위로 붙일 때 씁니다 |
| `resident_greeting` | `resident_manager.gd:50-97` | 거주자가 `greeting_route`로 다가감 | 거주자 전용 경로라 사건에는 재사용하지 않습니다 |

모브(`ambient_villager_actor.gd:138-142`)는 `observing` 상태에서 움직이지 않고 바라보기만 합니다. 모브를 걷게 하려면 `observing` 중 목적지 필드를 새로 만들어야 합니다(비용 중). 그래서 1차에서는 모브를 **제자리 관객**으로만 쓰고, 모브가 반응하는 장면은 바라보기와 말풍선까지만 넣습니다.

### ④ `show_reaction` 때문에 사건이 취소되는 원인과 우회 방법

원인은 다음 순서로 생깁니다.

1. `_state()`가 `busy`를 계산할 때 `not actor.reaction_kind.is_empty()`, `not actor.unique_action.is_empty()`, `actor.social_destination != Vector2.INF`를 포함합니다(`village_world_events.gd:62`).
2. 사건은 매 프레임 `_state(index) != participant.state`를 비교하고, 값이 달라지면 `cancel_all("observed_state_changed")`를 부릅니다(`:459-461`). `Rules.eligible`도 `busy`이면 false를 돌려줍니다(`world_event_rules.gd:5`).
3. 그래서 사건 안에서 `show_reaction`(`mock_agent.gd:561`, `reaction_kind` 설정), `play_unique_action`(`:585`, `unique_action` 설정), `social_destination` 이동을 쓰면 **바로 그 프레임에 사건이 스스로를 취소**합니다. `show_cheer`(`behavior_controller.gd:370`)도 내부에서 `show_reaction("cheer")`를 부르므로 같습니다.

우회 방법을 비교했습니다.

| 안 | 내용 | 판단 |
| --- | --- | --- |
| **A. 상태를 건드리지 않는 수단만 쓰기 (권장)** | 감정 표현은 사건 오버레이(`_show_visual`), 오버레이 위치 또는 `social_lift`에 거는 Tween, `social_effects` 라벨로 냅니다. 이동은 `assign_task("idle", route)`로 합니다. 경로(`route`)는 `_state`에 들어 있지 않고 `task_state`도 `idle`로 유지됩니다 | 가드를 그대로 둡니다. 실제 반응·소셜 장면이 끼어들면 지금처럼 사건이 물러납니다 |
| B. 사건이 스스로 켠 필드는 `busy` 계산에서 빼기 | 사건 소유 표식을 두고 비교에서 제외합니다 | 실제 반응과 사건 반응을 구분하는 장치가 하나 더 생기고, 실제 `show_reaction`이 같은 필드를 덮으면 감지하지 못합니다. 기각했습니다 |

A안을 쓸 때 지켜야 할 것:

- `require_stationary`가 켜진 사건은 걸으면 `participant_moved`로 취소됩니다(`:462`). 걷는 스텝이 있는 사건은 이 플래그를 끄거나 가드를 "걷기 스텝 중에는 면제"로 바꿉니다. **승격 대상 가운데 V01·V03·V22·V23·V29가 해당합니다.**
- `_finish`는 경로를 지우지 않으며, 경로가 비어 있을 때만 배회를 재개합니다(`:528`). 사건이 걷는 중에 끝나거나 취소되면 경로를 비우고 `social_lift`를 0으로 돌리고 Tween을 정리해야 합니다. 그러지 않으면 캐릭터가 사건 목적지까지 계속 걷고 배회도 재개되지 않습니다.
- 걷는 동안에는 오버레이를 내려야 합니다. 오버레이가 본 스프라이트를 숨기므로(`:428`), 내리지 않으면 정면 클립이 미끄러져 다니는 것처럼 보입니다.
- 도착 신호는 안전합니다. `actor.arrived`가 `BehaviorController._on_arrived`를 부르지만, 사건 시작 때 `clear_assignment`로 `action_point`가 비므로 바로 반환합니다(`behavior_controller.gd:223-225`).

## 설계: 연출 스텝 스키마

`world_events.json`의 사건에 선택 필드를 하나 추가합니다. 이 필드가 없으면 지금처럼 동작합니다.

```json
"performance": {
  "steps": [
    {"who": "witness", "do": "walk_to", "target": "lead", "offset": [56, 0], "timeout": 4.0},
    {"who": "witness", "do": "face", "target": "lead"},
    {"who": "lead", "do": "clip", "visual": {"sheet": {"...": "기존 visuals와 같은 형식"}}, "seconds": 3.0},
    {"who": "lead", "do": "face", "target": "witness", "with_previous": true},
    {"who": "lead", "do": "shake", "seconds": 0.5},
    {"who": "lead", "do": "say", "text": "…!", "seconds": 1.5, "with_previous": true},
    {"who": "witness", "do": "hop", "count": 2}
  ]
}
```

| 필드 | 값 | 규칙 |
| --- | --- | --- |
| `who` | `lead` · `witness` · `mob` · `both` · `staff`(9차, `say`만) | `participants[0]`, `participants[1]`, `observers[0]`, 앞의 둘 모두. 모브는 `face`·`say`만 허용합니다(이동 불가) |
| `do` | `walk_to` · `clip` · `hop` · `shake` · `face` · `say` · `wait` | 이 7개 외의 값은 데이터 검증 테스트에서 실패시킵니다 |
| `target` | `lead` · `witness` · `mob` · `staff` · `worker` · `away` | `walk_to`와 `face`의 대상입니다. `away`는 주인공이 바라보는 반대 방향으로 `distance`만큼 이동합니다(V03용) |
| `offset` | `[x, y]` px | 대상 기준으로 설 자리입니다. 대상의 왼쪽·오른쪽 가운데 걷는 쪽에 가까운 면으로 x 부호를 자동으로 고릅니다. 내비 최근접점으로 붙이고, 8px 넘게 어긋나면 사건을 **시작하지 않습니다** |
| `speed_scale` | 숫자, 기본 1.0 | `walk_to`에서 `move_speed`에 곱하고, 끝나거나 취소되면 원래 값으로 돌립니다(V03 달리기) |
| `timeout` | 초 | `walk_to`가 이 시간 안에 도착하지 못하면 `cancel_all("performance_walk_timeout")` |
| `visual` | 기존 `visuals[character]`와 같은 형식 | `clip` 스텝에 씁니다. `{behavior, variant}`는 등록 클립, `{sheet}`는 이미 연결된 시트만 허용합니다. `_assets_ready`가 스텝 안의 visual까지 확인합니다 |
| `count`·`seconds` | 숫자 | `hop` 횟수, 지속 시간 |
| `text` | 짧은 글자 | `social_effects` 라벨에 띄웁니다. "(게임 연출)" 꼬리표는 붙이지 않습니다(디렉터 점검 감점 항목) |
| `with_previous` | bool | 바로 앞 스텝과 동시에 시작합니다. 기본은 앞 스텝이 끝난 뒤 시작합니다 |
| `stage` (사건 필드)·`target: stage` | `{"venue": id, "offsets": [[dx, dy], …]}` 또는 `{"zone": id, "points": [[x, y], …]}`(8차) | 장소 입구(`venue_visits.venue(id).entrance()`, 읽기만) 기준 자리 후보를 앞에서부터 씁니다. 자리는 걷기 자리 규칙(내비·부스+20·작업칸·직원 96px)을 지나고 장면 밖 누구도 96px 안에 없어야 하며, 장소 손님이 입구로 걷는 중이면 미룹니다. 장소가 지도에 없으면 `stage` 걷기를 빼고 제자리에서 연기합니다. 검증 `stage_invalid`(`rules/world_event_rules.gd`), 검사 `tests/test_event_stage.gd`. 장소 형식은 V14·V06, 구역 형식은 V30이 씁니다(구역 형식은 장소 손님 조건 없이 구역 경계 안 점만 씁니다) |

- `duration_seconds`는 **상한**으로 의미를 바꿉니다. 스텝이 다 끝나면 그 자리에서 `_finish(true)`하고, 상한에 닿으면 남은 스텝을 버리고 끝냅니다. 승격 사건의 상한은 10~14초로 늘립니다.
- 기존 `reaction_mark`와 희귀 표식은 그대로 둡니다. performance 사건에서는 `say` 스텝이 그 역할을 맡습니다.
- 시작 조건(`zones`, 거리, 목격자, `phase`, 쿨다운)은 지금 필드를 그대로 씁니다. 스텝은 "시작한 뒤 무엇을 보여 주는가"만 정합니다.

### 실행기 `scripts/event_performance.gd`

- 책임: 스텝 큐 진행, 스텝별 실행·완료 판정, 정리(`stop`). 사건 선택·자격·취소 판정은 계속 `village_world_events.gd`가 맡습니다.
- 접점은 세 곳입니다. `try_start` 끝에서 `prepare(active)`로 설 자리를 미리 계산하고, 실패하면 시작하지 않습니다. `_process`의 3단계 분기에서는 performance가 있으면 `tick(delta) -> bool`이 대신 진행합니다. `_finish`에서는 `stop()`을 불러 경로·`move_speed`·`social_lift`·Tween·오버레이·라벨을 원래대로 돌립니다.
- 상태를 바꾸는 API(`show_reaction`·`play_unique_action`·`social_destination`)는 이 파일에서 부르지 않습니다. 테스트가 grep으로 확인합니다.

## 승격 상위 10건 (재미 기여도 순)

고정 주인공 3명과 모브만으로 성립하는 사건을 우선했습니다. "클립" 열에서 **확정**은 이미 사건에 연결된 시트나 등록 클립, **코드**는 그림이 필요 없는 모션, **채점 대기**는 등록됐지만 채점 기록이 없어 「결정 필요」 ①의 결정이 있어야 켜는 스텝입니다.

| 순위 | 사건 | 지금 | 승격 스텝안 | 클립 | 상한 |
| --- | --- | --- | --- | --- | --- |
| 1 | **V03 갑자기 뛰쳐나가는 우사기** | 제자리 도약 4초 | 모브 `face` lead → 우사기 `clip` usagi_unique_01(지금 쓰는 것) 0.8초 → `say` "야하!" → `walk_to` away 180px `speed_scale` 1.8 → 모브 `say` "?" | 확정 + 코드 | 7초 |
| 2 | **V01 노래에 귀 기울이는 하치와레** | 둘 다 제자리 시트 | 치이카와 `clip` 노래 시트 → 하치와레 `walk_to` lead offset [56,0] → 하치와레 `clip` listen 시트 → 치이카와 `face` witness + `shake` + `say` "…!"(들킴) → 하치와레 `hop` 2회 + `say` "♪" | 확정 + 코드 (들킴 표정은 채점 대기: codex_surprised) | 12초 |
| 3 | **V15 노래를 엿듣는 모브** | 노래 시트 + 모브 바라봄 | 치이카와 `clip` 노래 시트 3초 → 치이카와 `face` mob → `shake` + `say` "…!" → 치이카와 `walk_to` away 60px(쑥스러워 도망) → 모브 `say` "♪" | 확정 + 코드 | 9초 |
| 4 | **V24 햇볕에 들뜬 둘** | 둘 다 제자리 시트 | 치이카와 `clip` sunbask 시트 → 우사기 `walk_to` lead [-70,0] → `walk_to` lead [70,0](한 바퀴 뛰어다니기, `speed_scale` 1.5) → 우사기 `clip` sunbask 시트 + `hop` 2회 → 둘 다 `say` "♪" | 확정 + 코드 | 11초 |
| 5 | **V02 주먹밥 피크닉** | 둘 다 제자리 resting | 우사기 `walk_to` lead [56,0] → `both` `face` 서로 → `both` `clip` eating(등록) 4초 → 우사기 `hop` + `say` "야하!" | 코드 (eating은 채점 대기, 없으면 resting variant로 대체) | 12초 |
| 6 | **V04 노을을 나란히 보기**(희귀) | 둘 다 제자리 waiting | 하치와레 `walk_to` lead [56,0] → `both` `face` S(노을 쪽) → `both` `clip` waiting(지금 쓰는 것) 4초 → 하치와레 `say` "…", 치이카와 `hop` 1회 | 확정 + 코드 | 12초 |
| 7 | **V28 하치와레의 혼잣노래**(희귀) | 노래 시트 + 목격자 바라봄 | 하치와레 `clip` 노래 시트 → 목격자 `walk_to` lead [80,0] `speed_scale` 0.6(살금살금) → 하치와레 `face` witness + `shake` + `say` "…!" → 목격자 `hop` 2회 + `say` "♪" | 확정 + 코드 | 13초 |
| 8 | **V18 일하는 쪽을 돌아보기** | 3초 고개 돌림 | 주인공 `face` worker → `walk_to` worker 거리의 2/3 지점(offset으로 표현) → `hop` 2회 + `say` "힘내!" → 하치와레만 `clip` hachiware_unique_02(show_cheer 그림) | 코드 (unique_02는 채점 대기) | 7초 |
| 9 | **V19 포셰트 가게 앞 구경** | 제자리 waiting + "?" | 치이카와 `walk_to` staff offset [0,60](진열대 앞) → `face` staff → `clip` waiting 3초 → `say` "?" → `hop` 1회 + `say` "!" | 확정 + 코드 | 10초 |
| 10 | **V16 꽃 앞 모브를 보는 하치와레** | 4초 고개 돌림 | 하치와레 `face` mob → `walk_to` mob [56,0] → `say` "…" 2초 → `hop` 1회 | 코드 | 8초 |

뺀 후보와 이유:

- **D**: 목격자가 랏코여서 고정 3명 조건에서 벗어납니다. V15·V01이 같은 소재입니다.
- **V22**: note에 "다가가지 않음(소셜 인사와 구분)"이라는 의도가 적혀 있습니다.
- **V21·C**: V04와 구도가 같습니다. 2차에 같은 스텝 묶음으로 복사하면 됩니다.
- **V12·V26(모몽가), V25(시사)**: 추가 캐릭터가 필요합니다.

## 그림이 없거나 미등록일 때의 대체안

1차 10건은 **새 그림 없이 성립**하도록 짰습니다. 아래는 있으면 재미가 커지는 그림입니다. Gemini 생성과 채점(75점) 뒤 `index.json`에 등록하면 해당 스텝의 `visual`만 바꿔 켤 수 있습니다.

| 필요 그림 | 쓰는 사건 | 지금 대체 | 우선 |
| --- | --- | --- | --- |
| 치이카와 들킴(당황·얼굴 가리기) 정면 4프레임 | V01·V15 | `shake` + "…!" (채점 후 codex_surprised) | 높음 |
| 하치와레 들킴(당황) 정면 4프레임 | V28 | `shake` + "…!" | 높음 |
| 우사기 달리기 E·W 4프레임 | V03·V24 | 기존 걷기 + `speed_scale` | 중 |
| 치이카와·우사기·하치와레 콩 뛰기 기쁨 정면 | V02·V04·V24·V18 | `hop`(Tween) | 중 (등록된 celebrating이 채점을 통과하면 생성하지 않아도 됩니다) |
| 하치와레 응원(팔 흔들기) 정면 | V18 | `hop` + "힘내!" (채점 후 hachiware_unique_02) | 낮음 |
| 치이카와 진열대 엿보기(발끝 서기) N 방향 | V19 | `face` staff + waiting | 낮음 |

## 구현 파일 범위

| 파일 | 변경 |
| --- | --- |
| `godot/scripts/event_performance.gd` (신규) | 스텝 실행기 |
| `godot/scripts/village_world_events.gd` | `try_start`에서 `prepare`, `_process`에서 performance 분기, `_finish`에서 `stop`, `_show_visual(participant, visual)` 인자 분리, `_assets_ready`에서 스텝 visual 확인, `require_stationary` 걷기 면제 |
| `godot/data/world_events.json` | 10건에 `performance` 추가, 상한 조정, V01·V03 등의 `require_stationary` 정리 (E 작업이 끝난 뒤) |
| `godot/tests/test_world_event_performance.gd` (신규) | 아래 테스트 |
| `docs/ROADMAP.md`·`docs/HANDOFF.md` | 작업 단위가 끝날 때 갱신 |

`cast_director.gd`·`mock_agent.gd`·`social_director.gd`는 읽기만 하고 고치지 않습니다.

## 테스트 계획

새 파일 `test_world_event_performance.gd`(`extends SceneTree`, 기존 `test_world_events.gd`의 `_reset`·`_pair`·`_record` 재사용)에 넣습니다.

1. **데이터 검증**: 모든 `performance.steps`의 `who`·`do`·`target`이 허용값인지, `clip` visual이 로드되는지, 모브 스텝이 `face`·`say`뿐인지 확인합니다.
2. **걷기 완료**: V01을 강제로 시작하고 목격자가 설 자리에서 12px 안에 도착하는지, 스텝이 끝나면 `completed`로 종료되는지, 본 스프라이트가 복원되고 배회가 재개되는지 확인합니다.
3. **busy 불변**: 사건 내내 매 프레임 `reaction_kind`·`unique_action`이 비어 있고 `social_destination == INF`인지 확인합니다. `event_performance.gd`에 `show_reaction`·`play_unique_action`·`social_destination` 문자열이 없는지 grep합니다.
4. **걷는 중 취소**: 걷기 스텝 도중 활동을 `coding`으로 바꿉니다. `activity_changed`로 취소되고 경로가 비며 `move_speed`·`social_lift`가 원래 값으로 돌아오고, 오버레이·라벨이 남지 않는지 확인합니다.
5. **설 자리 없음**: 상대 옆이 내비 밖이면 `try_start`가 false를 돌려주고 쿨다운을 쓰지 않는지 확인합니다.
6. **상한**: `walk_to` timeout 또는 `duration_seconds`에 닿으면 끝나는지 확인합니다.
7. **호환**: performance가 없는 26건은 기존 `test_world_events.gd`·`test_world_event_expansion.gd`·`test_world_event_rare_daily.gd`·`test_world_event_shared_debug.gd`를 수정 없이 통과해야 합니다.

## 비용과 위험

| 항목 | 비용 | 위험과 대응 |
| --- | --- | --- |
| 실행기 + 사건 연결 | 중 | 걷는 중 취소 시 잔여 상태가 남을 수 있습니다 → `stop()` 하나로 모아 정리하고 테스트 4로 고정합니다 |
| 사건 길이 증가(평균 6.75초 → 승격 10건 약 10초) | 소 | 화면 점유와 겹침이 늘어납니다. `max_active` 1과 전역 쿨다운 45초는 그대로이고, 다른 장면은 시작 시점에만 막고 있습니다(`try_start:259`). 도중에 소셜 장면·보수 맞이·작업 배정이 오면 지금처럼 사건이 물러납니다(`has_actor`·`cancel_actor` 경로). 길어진 만큼 중단률은 올라갑니다. 중단 사유는 F2 로그에 남으므로 실행 중 중단률을 보고 상한을 조정합니다 |
| 이동 중 다른 캐릭터·모브와 비킴(yield) | 소 | 도착이 늦어질 수 있습니다 → `timeout`으로 끊습니다 |
| 모브 이동 | 1차 제외 | `observing` 모브는 움직이지 않습니다. 2차에서 필요하면 모브 쪽 목적지 필드를 추가합니다(비용 중) |
| 데이터 승격 10건 | 소 | E 작업과 같은 파일이라 충돌할 수 있습니다 → E가 끝난 뒤 시작합니다 |
| 호환 | 소 | 필드가 없으면 기존 경로를 그대로 탑니다. 기존 테스트 4개 파일이 그대로 통과해야 합니다 |

## 결정 필요

1. **채점되지 않은 등록 클립 사용 여부**: 채점을 통과한 감정 클립이 0개입니다.
   - 권장안: 1차는 코드 모션과 이미 사건에 연결된 시트·클립만 쓰고, 채점 대기 스텝(codex_surprised, eating, hachiware_unique_02)은 채점을 통과한 뒤에 켭니다.
   - 대안: 기존 사건 15건이 이미 채점 기록이 없는 등록 클립을 쓰고 있으므로, 같은 수준이라면 바로 켜도 됩니다.
2. **새 그림 생성 여부**: 위 표의 "높음" 2건(치이카와·하치와레 들킴)을 생성할지 정합니다. 1차 구현에는 필요하지 않습니다.
