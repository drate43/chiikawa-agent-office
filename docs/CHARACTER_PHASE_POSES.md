# 캐릭터별 단계 포즈 연결 기록

로컬 PoC의 8명(치이카와, 하치와레, 우사기, 모몽가, 쿠리만쥬, 랏코, 시사, 카니)은 각각 자기 캐릭터 후보만 사용합니다. 원본 PNG는 수정하지 않았고 모든 그림은 미승인 후보입니다. 활동 자체의 원작 근거와 게임에서 구성한 구체 포즈는 별개입니다. Codex 미니펫의 포즈는 `invented`로 취급합니다.

| 단계 | 현재 연결 |
| --- | --- |
| 이동·도착 | 기존 캐릭터별 걷기와 정지 프레임. 도착 시 방향 전환 후 정지 |
| 작업 | 기존 캐릭터별 행동 클립: 잡초, 채집, 공부, 시험, 토벌, 스티커 작업. 정확한 그림이 없는 곳은 같은 캐릭터의 다른 후보를 재사용 |
| 승인 대기 | 기존 같은 캐릭터의 대기·주변 확인 클립 |
| 완료 | 기존 같은 캐릭터의 보수 수령 후보 |
| 실패·시험 실패 | 각 캐릭터의 `codex_minipet_pack/<캐릭터>/failed.png` 8프레임 |
| 활동 미관측(`unknown`) | 각 캐릭터의 `codex_minipet_pack/<캐릭터>/idle.png` 6프레임 |
| 휴식 | 기존 같은 캐릭터의 휴식 또는 식사 후보 |
| 수면·기상 | 8명 모두 전용 `context_sleeping` 후보를 사용합니다. 기상도 8명 모두 전용 `waking_up` 4프레임 후보(160px 후보를 128px로 무손실 크롭: 치이카와 84·하치와레 84·우사기 85·모몽가 83·쿠리만쥬 83·랏코 78(조건부)·시사 84·카니 85)를 사용합니다. |

개별 행동 후보의 실제 선택과 대체 관계는 각 `godot/assets/candidates/<캐릭터>_action_clips/index.json` 및 해당 `action.json`이 원본입니다. 각 Codex 후보 메타데이터에 경로와 SHA-256을 기록했습니다. 미니펫 원본 및 프레임 변환 근거는 [SOURCE.md](../godot/assets/candidates/codex_minipet_pack/SOURCE.md)에 있습니다.

전용 수면 후보는 8명 모두 연결했습니다. 일부 작업은 대표 대체 포즈이므로 실제 작업 동작이나 원작 재현으로 판단할 수 없습니다. 실제 에이전트 상태를 추가로 추정하지 않습니다. GUI에서 여덟 캐릭터의 나란한 재생 검수는 아직 수행하지 않았습니다.

## 캐릭터별 실제 선택

표는 정면(S) 기준으로 각 행동의 첫 선택을 `animation_id ← 원본 후보`로 적습니다. 실제 애니메이션 이름은 `clip_<animation_id>_<방향>`입니다. `exam`은 계약의 `qualification_exam`으로 조회합니다. 원본 후보 이름은 각 행의 같은 캐릭터에 속하며, 원본 경로와 해시는 각 클립의 `action.json`에 있습니다. 서로 다른 행동의 원본 후보 이름이 같으면 같은 캐릭터 그림을 임시 대체한 것입니다. `hunting`에 S가 없으면 E/W를 표기하며 다른 방향에서는 클립이 아닌 기존 임시 모션으로 돌아갑니다.

### 작업

| 캐릭터 | grass_pull | gathering | studying | qualification_exam | hunting | sticker_work |
| --- | --- | --- | --- | --- | --- | --- |
| chiikawa | `grass_pull` ← chiikawa/pull-grass | `gathering` ← chiikawa/field-work | `studying` ← chiikawa/study | `qualification_exam` ← chiikawa/study-writing | `hunting` ← chiikawa/look-around (E/W) | `sticker_work` ← Codex review |
| hachiware | `grass_pull` ← hachi/field-work | `gathering` ← hachi/look-around | `studying` ← hachi/study | `qualification_exam` ← hachi/study | `hunting` ← hachi/look-around (E/W) | `sticker_work` ← hachi/study |
| usagi | `grass_pull` ← usagi/field-work | `gathering` ← usagi/field-work | `studying` ← usagi/look-around | `qualification_exam` ← usagi/look-around | `hunting` ← usagi/pole (E/W) | `sticker_work` ← usagi/look-around |
| momonga | `momonga_v1_field_work` ← momonga/field-work | `gathering` ← GPT 열매 바구니 후보 | `studying` ← momonga/look-around | `qualification_exam` ← momonga/look-around | `hunting` ← momonga/field-work | `sticker_work` ← momonga/look-around |
| kurimanju | `kurimanju_v1_field_work` ← kuri/field-work | `gathering` ← GPT 열매·바구니 후보 | `kurimanju_v1_lesson` ← kuri/lesson | `qualification_exam` ← kuri/lesson | `hunting` ← kuri/field-work | `sticker_work` ← kuri/lesson |
| rakko | `rakko_v1_field_work` ← rakko/field-work | `gathering` ← GPT 열매 수풀 후보 | `rakko_v1_read` ← rakko/read | `qualification_exam` ← rakko/mentor | `hunting` ← rakko/field-work | `sticker_work` ← rakko/mentor + 임시 접촉 몸 모션 |
| shisa | `shisa_v1_field_work` ← shisa/field-work | `gathering` ← GPT 열매 바구니 후보 | `shisa_v1_study` ← shisa/study | `qualification_exam` ← shisa/study | `hunting` ← shisa/field-work | `sticker_work` ← shisa/study |
| kani | `kani_v1_field_work` ← kani/field-work | `gathering` ← GPT 열매 수풀 후보 | `kani_v1_book` ← kani/book | `qualification_exam` ← kani/book | `hunting` ← kani/field-work | `sticker_work` ← kani/book |

### 대기·완료·휴식·반응

| 캐릭터 | waiting | receive_reward | resting | eating | celebrating |
| --- | --- | --- | --- | --- | --- |
| chiikawa | `waiting` ← chiikawa/look-around | `receive_reward` ← chiikawa/grass-inspection | `resting` ← chiikawa/rice-ball | `eating` ← chiikawa/ramen | `celebrating` ← chiikawa/signature-reaction |
| hachiware | `waiting` ← hachi/look-around | `receive_reward` ← hachi/grass-inspection | `resting` ← hachi/guitar | `eating` ← hachi/ramen | `celebrating` ← hachi/signature-reaction |
| usagi | `waiting` ← usagi/look-around | `receive_reward` ← usagi/grass-inspection | `resting` ← usagi/rice-ball | `eating` ← usagi/ramen | `celebrating` ← usagi/signature-reaction |
| momonga | `momonga_v1_look_around` ← momonga/look-around | `momonga_v1_grass_inspection` ← momonga/grass-inspection | `momonga_v1_tail` ← momonga/tail | `momonga_v1_ramen` ← momonga/ramen | `momonga_v1_cute_pose` ← momonga/cute-pose |
| kurimanju | `kurimanju_v1_look_around` ← kuri/look-around | `kurimanju_v1_grass_inspection` ← kuri/grass-inspection | `resting` ← kuri/look-around | `kurimanju_v1_ramen` ← kuri/ramen | `kurimanju_v1_signature_reaction` ← kuri/signature-reaction |
| rakko | `rakko_v1_look_around` ← rakko/look-around | `rakko_v1_grass_inspection` ← rakko/grass-inspection | `rakko_rest_coffee` ← 기존 `ambient_rakko_coffee_20261029` 로컬 후보(런타임 전용, 계약 클립 아님) | `rakko_v1_ramen` ← rakko/ramen | `rakko_v1_signature_reaction` ← rakko/signature-reaction |
| shisa | `shisa_v1_look_around` ← shisa/look-around | `shisa_v1_serve` ← shisa/serve | `resting` ← shisa/look-around | `shisa_v1_ramen` ← shisa/ramen | `shisa_v1_signature_reaction` ← shisa/signature-reaction |
| kani | `kani_v1_look_around` ← kani/look-around | `kani_v1_gift` ← kani/gift | `kani_v1_rice_ball` ← kani/rice-ball | `kani_v1_ramen` ← kani/ramen | `kani_v1_signature_reaction` ← kani/signature-reaction |

### 공통 상태와 호출 조건

- 이동은 캐릭터별 `walk_<방향>`, 도착은 `idle_<방향>`을 사용합니다. 실제 이동이 시작되면 걷기가 우선합니다.
- `unknown`만 `codex_idle`을 직접 조회합니다. 일반 `idle`은 휴식 지점의 `resting` 또는 음식이 보일 때 `eating`을 쓰고, 지점이 없으면 기존 `idle_<방향>`을 씁니다. 즉 `codex_idle` 등록이 일반 idle 전체에 적용된다는 뜻은 아닙니다.
- 승인 대기는 `approval_wait` 반응을 통해 표의 `waiting` 클립을 조회합니다. 완료는 `receive_reward` 작업 클립을 사용합니다.
- 확인된 테스트 성공은 표의 `celebrating`을 조회합니다. 치이카와·하치와레·우사기는 캐릭터 고유 `unique_03` 재생이 우선할 수 있습니다. 확인된 테스트 실패는 `codex_disappointed`, 전체 작업 실패의 `startled`는 `codex_surprised`를 조회하며, 둘 다 해당 캐릭터의 Codex `failed.png`를 씁니다.
- 수면은 `clip_context_sleeping_S`, 기상은 8명 모두 `clip_waking_up_S`(치이카와·하치와레 1.6초, 나머지 6명 1.28초)를 사용합니다. 활동 요청 시 기상 연출이 적용되지만 이미 이동 중이면 이동이 우선할 수 있습니다.

## 임시 후보 기준과 수면 검증

치이카와·하치와레 토벌 시트는 무기를 포함하지 않으므로 V1에서 사용하던 분홍색·파란색 사스마타를 별도 연출로 표시합니다. 2026-10-29에는 무기를 캐릭터 앞에 그리고, U자 끝이 표적 쪽을 향해 찌른 뒤 회수되도록 보완했습니다. 우사기 토벌 시트에는 이미 봉이 있어 `weapon_in_art`로 중복 표시를 차단합니다. [실제 공격 장면](images/captures/activities/hunting/weapons_20261029/attack.png)을 확인했으며, 포즈 비교 화면의 단독 시트에는 이 별도 무기가 포함되지 않습니다.

2026-10-29에는 우사기 외의 7명도 전체 행동 클립과 정지·걷기 8방향을 정렬했습니다. 초기·Live 표시 기준과 수면 얼굴 비율을 포함한 현재 기록은 [전체 캐릭터 크기 정렬](CAST_SCALE_CONSISTENCY_2026-10-29.md)을 봅니다.

우사기의 동작별 크기는 `usagi_scale_consistency_v2` 표시용 복사본으로 보완했습니다. 긴 귀와 소품을 제외한 머리 폭을 기준으로 방향·클립마다 배율 하나를 사용합니다. 기존 작업 그림과 Live 걷기 그림이 서로 다른 기준으로 표시되던 문제를 줄였으며, 웅크린 수면 자세는 그대로 유지합니다. `test_usagi_scale_consistency.gd`에서 초기 등장·Live 전환 및 작업 포즈의 머리 폭 64~74px 범위와 균일 배율을 확인했습니다. [런타임 포즈 비교](images/captures/characters/usagi/usagi-scale-consistency-20261028.png)는 실제 엔진 재생 화면입니다.

우사기·모몽가·시사의 공부는 새 `context_studying` 후보를 먼저 사용합니다. 시험·스티커 작업에도 같은 쓰기 그림을 대표 대체로 연결했습니다. 아래 기존 후보 표보다 각 캐릭터 인덱스의 새 항목이 우선합니다. 자체 평가는 각각 81·82·84점이며 원본과 해시는 `art/characters/<캐릭터>/study_context_v1/`에 있습니다.

모몽가의 좌우·대각 6방향 걷기와 측면 정지는 `momonga_ground_walk_context_v1`의 지상 보행 4프레임으로 바꿨습니다. 초기 등장과 Live 연결 후 같은 후보를 사용하며 정면·후면은 기존 후보를 유지합니다. `test_momonga_ground_walk`, `test_character_cast`가 통과했습니다.

토벌은 모몽가·쿠리만쥬·랏코·시사·카니의 기존 채집 대체 그림을 `context_hunting` 전용 후보로 교체했습니다. 위 작업 표의 해당 5개 hunting 항목보다 새 인덱스 항목이 우선합니다. 몸 높이를 별도로 기록해 무기·귀·꼬리에 따른 축소를 방지하고, 그림에 포함된 무기는 중복 표시하지 않습니다. `test_hunt_context_art.gd`에서 5명 모두 몸 배율·발 위치·무기 표시 정책·걷기 복귀를 확인했습니다.

2026-10-28 사용자 기준은 최소 75점, 목표 80점입니다. 수면 후보 자체 시각 평가는 치이카와 88, 하치와레 83, 우사기 83, 모몽가 85, 쿠리만쥬 81, 랏코 88, 시사 84, 카니 82점입니다. 후보는 `godot/assets/candidates/<캐릭터>_sleep_context_v1/`, 원본과 검수 기록은 `art/characters/<캐릭터>/sleep_context_v1/`에 보존합니다. 점수는 사용자 만족도를 정량 측정한 값이 아닙니다.

`test_sleep_context_art.gd`에서 8명의 전용 수면 클립, 160px 런타임 캔버스, 균일 배율과 기상 복귀를 확인했습니다.

## 2026-10-30 풀 뽑기·채집 구분 점검

실제 활동 매핑은 `coding → grass_pull`, `researching → gathering`입니다. 2026-10-30에는 사용자의 GPT 이미지 생성 승인에 따라 모몽가·쿠리만쥬·랏코·시사·카니의 채집 전용 키포즈를 만들고 각자 `gathering/action.json`에 연결했습니다. 원본은 캐릭터별 `godot/assets/candidates/<캐릭터>_gathering_gpt_20261030/`에 보존했습니다. 한 키포즈와 기존 같은 캐릭터의 중립 복귀 프레임으로 4프레임 임시 루프를 구성했습니다. [초기 정지·풀 뽑기·열매 채집 비교 화면](images/captures/characters/cast/gpt_gathering_20261030/idle_pull_berry.png)에서 5명 모두 다른 수풀·열매 자세로 확인했고, [모몽가의 실제 채집 지점 화면](images/captures/characters/cast/gpt_gathering_20261030/momonga_world.png)에서도 수풀·바구니가 배경과 함께 표시됐습니다. `test_action_clips.gd`는 8명 전원이 서로 다른 이미지 프레임을 사용하는지 검사합니다. 이 포즈는 원작의 특정 채집 장면을 검증한 것이 아닌 로컬 PoC의 `invented` 후보이며, 다단계 독립 원화 애니메이션은 남아 있습니다. 2026-11-04 이후 `forest_marron`에서는 열매가 그려진 기존 클립을 재생하지 않고 중립 몸과 절차 마롱글라세 소품을 사용합니다. 실제 306화 영상 프레임의 손동작·외형은 아직 확인하지 못했습니다.

후속 실측에서는 풀 뽑기 8명 모두 고유 원화 4장을 사용하지만, 채집은 우사기와 모몽가·쿠리만쥬·랏코·시사·카니가 고유 원화 2장을 4칸에 배치한 상태였습니다. 새 GPT 채집 시트 6건은 신체 비율과 소품 연결이 맞지 않아 런타임에 넣지 않았습니다([반려 기록](../godot/assets/candidates/gathering_phases_gpt_20261030/REPORT.md)). 대신 기존 원화를 유지하고 `mock_agent.gd`의 열매 접촉→집기→확인→내려놓기 위치·몸 움직임을 연결했습니다. 모몽가의 접촉·확인 단계는 실제 GUI로 검수했지만 다른 캐릭터의 팔 원화와 단계별 접촉은 아직 확인하지 못했습니다. 휴식 지점의 작은 호흡도 같은 런타임 시각 변환으로 처리합니다.

8명·8방향의 활성 클립을 픽셀 해시로 전수 감사한 [원화 수 목록](../godot/assets/candidates/gathering_phases_gpt_20261030/REPORT.md#활성-클립-원화-수-감사)에는 채집 외의 고유 2장·1장 동작도 구분했습니다. 토벌·시험·보수와 대기·놀람·실패·성공의 2장 클립에는 기존 원화와 상호작용 시간에 맞춘 위치·회전 연출을 보완했습니다. `test_action_clips.gd`에서 단계 차이와 새 작업으로 전환할 때 원위치 복귀를 확인했습니다. 치이카와 `unique_02`, 하치와레 `unique_03`은 원본 행동 의미를 확인하지 못해 보류했고, 1장 전용 그림과 새 독립 원화는 여전히 제작 대상입니다.
