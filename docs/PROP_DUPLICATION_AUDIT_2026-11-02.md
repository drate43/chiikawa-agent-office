# 캐릭터 그림 속 소품과 월드 소품 겹침 점검 (2026-11-02)

읽기 전용 점검입니다. 코드·데이터·에셋은 고치지 않았습니다. 사용자 질문은 "공부할 때나 책 읽을 때 오브젝트 움직임이랑 이미지가 같이 있어서 어색한데 조정 가능한가"였습니다.

## 결론과 권장안

**조정 가능합니다.** 장치는 이미 있습니다. 클립 매니페스트의 `furniture_in_art: true`가 켜진 클립이 재생되는 동안 `interaction_object.gd:257` `has_embedded_furniture()`가 책·시험 책상·스티커 작업대 그림과 그 위의 움직임(페이지 선·연필·스티커 점)을 숨깁니다. 그런데 이 플래그가 켜진 클립은 **48개 조합 중 우사기 `context_studying` 1개뿐**이라, 나머지는 그림 속 소품과 월드 소품이 함께 그려집니다.

**권장안(비용 소, 데이터만): 책을 들고 있는 공부 클립 6개와 우사기의 시험·스티커 클립 2개, 모두 8개 매니페스트에 `"furniture_in_art": true`를 추가합니다.**

- 대상: `chiikawa_action_clips/studying/action.json`, `hachiware_action_clips/studying/action.json`, `kani_action_clips/kani_v1_book/action.json`, `kurimanju_action_clips/kurimanju_v1_lesson/action.json`, `momonga_action_clips/context_studying/action.json`, `shisa_action_clips/context_studying/action.json`, `usagi_action_clips/context_studying/exam.json`, `usagi_action_clips/context_studying/sticker.json`
- 효과: 스크린샷의 두 장면(시사의 공부, 우사기의 스티커 작업)을 포함해 이중 표시 20건 중 8건이 사라집니다. 코드는 그대로 두고 `D6B_ACTION_CLIPS.md:23`의 기존 계약("작업 지점의 책·책상 그림을 생략")을 그대로 씁니다.
- 위험: 낮습니다. 클립이 재생 중일 때만 숨기고, 걷기·해제 시 복원됩니다. 작업 기록 종이 더미(`interaction_object.gd:338`)와 예약 원(`:348`)은 계속 보이므로 자리 표시는 남습니다. 우사기 `exam.json`·`sticker.json`은 `context_studying/action.json`과 같은 "작은 책상에서 쓰기" 그림이라 `action.json`과 똑같이 처리하는 것이 맞습니다.

나머지(시험·스티커 자리에서 책을 들고 있는 동작 불일치 11건, 잡초·덤불 이중 12건)는 아래 후보 중에서 결정이 필요합니다.

## 클립이 고르는 방식

- 활동 → 행동: `behavior_controller.gd:19-20` (planning→studying, testing→exam, reviewing→sticker_work, coding→grass_pull, researching→gathering, debugging→hunting). 행동 → 오브젝트: `village_world.gd:42`, `interaction_object.gd:7-15`.
- 클립 선택: `mock_agent.gd:197` → `action_clips.gd:92` `animation_for()` → `_pick()`. 이 6개 행동에는 캐릭터 프로필의 `behavior_variants`가 없고(`grass_pull`만 있으며 해당 id의 클립도 없음), `required_props`를 쓰는 클립도 없습니다. 따라서 **각 캐릭터 `index.json`에서 그 행동의 첫 번째 클립**이 항상 선택됩니다. `context_` 접두어에는 별도 규칙이 없으며, 인덱스 앞쪽에 있어서 선택될 뿐입니다.
- 숨김 범위: `has_embedded_furniture()`는 StudyBook·ExamDesk·StickerDesk의 바탕 그림과 그 위 움직임만 숨깁니다. Weed·GatheringBush는 대상이 아닙니다. 토벌 무기는 별도 플래그 `weapon_in_art`(`mock_agent.gd:668`)로 이미 처리됩니다.
- 월드 오브젝트가 작업 중에 그리는 것(`interaction_object.gd:261-349`)
  - StudyBook: 펼친 책 + 오르내리는 페이지 선(page_turn)
  - ExamDesk: 책상 + 흔들리는 연필 선
  - StickerDesk: 작업대 + 옮겨 가는 스티커 점
  - Weed: 잡초 그림이 흔들리며 위로 13px 들림
  - GatheringBush: 덤불, 그리고 캐릭터 쪽 `mock_agent.gd:719`에서 따는 열매 점이 손→바구니 위치로 이동
  - 공통: 작업 주기가 1회 이상이면 종이 더미 아이콘(최대 3장), 예약 중이면 원

## 조합표 (8명 × 6활동 = 48)

시트는 직접 열어 확인했습니다. 분류: **OK** / **이중**(같은 소품이 그림과 월드에 둘 다) / **불일치**(그림 속 소품·동작이 월드 소품과 맞지 않음).

| 캐릭터 | planning · StudyBook | testing · ExamDesk | reviewing · StickerDesk | coding · Weed | researching · GatheringBush | debugging · TrainingMonster |
|---|---|---|---|---|---|---|
| chiikawa | `studying` 분홍 책 → **이중** | `qualification_exam` 초록 책+연필 → **불일치** | `sticker_work` 소품 없음 → OK | `grass_pull` 풀 → **이중** | `gathering` 풀+바구니 → **불일치**(열매 아님) | `hunting` 무기 없음, 코드 무기 → OK |
| hachiware | `studying` 파란 책 → **이중** | `qualification_exam` 책 → **불일치** | `sticker_work`(studying 시트 재사용) 책 → **불일치** | `grass_pull` 풀 → **이중** | `gathering` 덤불 그림 → **이중** ※ | `hunting` → OK |
| usagi | `context_studying` 작은 책상, 플래그 있음 → OK | `context_qualification_exam` 같은 책상, 플래그 없음 → **이중** | `context_sticker_work` 같은 책상, 플래그 없음 → **이중** | `grass_pull` 풀 → **이중** | `gathering` 풀+바구니 → **불일치** | `hunting` 무기 그림, `weapon_in_art` → OK |
| momonga | `context_studying` 책+연필 → **이중** | `context_exam`(같은 그림) → **불일치** | `context_sticker`(같은 그림) → **불일치** | `momonga_v1_field_work` 풀 → **이중** | `gathering` 열매 바구니 → OK | `context_hunting` `weapon_in_art` → OK |
| kurimanju | `kurimanju_v1_lesson` 파란 책 → **이중** | `qualification_exam`(lesson 재사용) → **불일치** | `sticker_work`(lesson 재사용) → **불일치** | `kurimanju_v1_field_work` 풀 → **이중** | `gathering` 덤불 그림 → **이중** | `context_hunting` → OK |
| rakko | `rakko_v1_mentor` 손짓, 소품 없음 → OK | `qualification_exam`(mentor 재사용) → OK | `sticker_work`(mentor 재사용) → OK | `rakko_v1_field_work` 풀 → **이중** | `gathering` 덤불 그림 → **이중** | `context_hunting` → OK |
| shisa | `context_studying` 파란 책 → **이중** | `context_qualification_exam`(같은 그림) → **불일치** | `context_sticker_work`(같은 그림) → **불일치** | `shisa_v1_field_work` 풀 → **이중** | `gathering` 열매 바구니 → OK | `context_hunting` → OK |
| kani | `kani_v1_book` 초록 책 → **이중** | `qualification_exam`(book 재사용) → **불일치** | `sticker_work`(book 재사용) → **불일치** | `kani_v1_field_work` 풀 → **이중** | `gathering` 덤불 그림 → **이중** | `context_hunting` → OK |

※ `hachiware_action_clips/gathering/`은 지금 작업 트리에서 수정 중인 파일입니다(git status `M`). 판정은 현재 작업 트리 시트 기준입니다.

**집계: 이중 20건, 불일치 13건, OK 15건입니다.**

| 활동 | 이중 | 불일치 | OK |
|---|---|---|---|
| planning | 6 | 0 | 2 |
| testing | 1 | 6 | 1 |
| reviewing | 1 | 5 | 2 |
| coding | 8 | 0 | 0 |
| researching | 4 | 2 | 2 |
| debugging | 0 | 0 | 8 |

## 스크린샷 장면

- **공부 공간의 주황 갈기 캐릭터 = 시사 × planning**입니다(라벨 "시사 · ticketbay-admin-front"). 경로는 `planning` → `studying` → `shisa_action_clips/index.json` 첫 studying 항목 `context_studying` → 파란 책을 든 1프레임 그림입니다. 이 매니페스트에는 `furniture_in_art`가 없어서 발밑에 StudyBook 책 그림과 페이지 선 움직임이 함께 그려집니다. → **이중**
- 책 옆의 **작은 아이콘은 작업 기록 종이 더미**(`interaction_object.gd:338-347`)입니다. 작업 주기를 1회 이상 마친 책마다 남기 때문에 빈 책 자리에도 보입니다. 숨김 범위 밖이며, 권장안을 적용해도 남습니다.
- 옆의 **흰 털 캐릭터는 랏코**로 보입니다(별 흉터·흰 망토). `rakko_v1_mentor` 손짓 그림이라 책을 들고 있지 않아 OK입니다. 다만 발밑 책 그림은 그대로 보입니다.
- **스티커 작업의 우사기 = usagi × reviewing**입니다. `context_sticker_work`(`context_studying/sticker.json`)는 책상에서 쓰는 그림인데 플래그가 없어서, 바로 아래 StickerDesk 작업대와 스티커 점이 함께 그려집니다. 같은 그림을 쓰는 `action.json`에만 플래그가 있는 것이 원인입니다. → **이중**

## 원인

① `furniture_in_art`를 우사기 공부 클립 1개에만 넣었고, 같은 시트를 재사용한 `exam.json`·`sticker.json`에는 옮겨 적지 않았습니다.
② 책을 든 공부 그림(v1 study/book/lesson, context_studying)에는 "책도 작업 가구"라는 판단이 반영되지 않았습니다. `D6B_ACTION_CLIPS.md:23`은 "책·책상 그림"을 숨기는 플래그라고 설명하므로 계약상으로는 쓸 수 있습니다.
③ 시험·스티커 클립 대부분이 "Same-character temporary picture reused from …book/lesson/studying"인 임시 재사용입니다. 그래서 책상 앞에서 책을 들고 있습니다(불일치 11건).
④ Weed·GatheringBush는 숨김 대상 종류(`interaction_object.gd:258`의 3종)에 없습니다. 풀 뽑기 시트 8개는 모두 풀을 그려 두었고, 채집 GPT 시트 4개는 덤불까지 그려 두었습니다.

## 수정안 후보

| 안 | 내용 | 해결 | 비용 | 위험 |
|---|---|---|---|---|
| **A (권장)** | 위 8개 매니페스트에 `furniture_in_art: true` 추가 | 이중 8건(스크린샷 2건 포함) | 소, 데이터만 | 낮음. 책·책상 자리가 비어 보일 수 있으나 종이 더미와 예약 원이 남음 |
| B | 시험·스티커 재사용 클립 11개를 인덱스에서 빼거나, 맞지 않는 `required_props`를 주어 선택에서 제외 → 기존 Godot 연출(대기 그림 + 모션/플레이스홀더)로 대체 | 불일치 11건 | 소~중, 데이터 | 대표 그림이 사라지고 정적인 대기 그림이 보임. 테스트가 클립 존재를 확인하는지 점검 필요 |
| C | 숨김 종류에 `GatheringBush` 추가(`interaction_object.gd:258` 한 줄 + `_draw` 분기) + 덤불 그림 4개 시트에 플래그 | 채집 이중 4건 | 소~중, 코드+데이터 | 덤불이 사라지면 재생(regrow) 상태가 안 보임. 하치와레 채집은 다른 작업과 충돌하지 않게 순서를 맞춰야 함 |
| D | Weed는 숨기지 않고, 풀을 그린 클립 재생 중에는 들림·흔들림 모션만 멈춤(새 플래그 또는 기존 플래그 확장) | 풀 뽑기 "움직임 따로 놂" 완화 8건 | 중, 코드+계약 문서 | 잡초는 당기는 대상이라 완전히 숨기면 무엇을 뽑는지 안 보임. 계약 필드 추가 시 `contracts/schemas/action.schema.json`·D6B 갱신 필요 |
| E | 새 그림: 시험·스티커 전용 포즈 | 불일치 근본 해결 | 대 | 이미지 제작·검수 트랙 |

권장 순서는 A를 먼저 적용하고, 화면에서 확인한 뒤 B(또는 E)를 결정하는 것입니다. C·D는 사용자가 어색하다고 느끼는 정도를 보고 정하면 됩니다.

## 그림 교체·새 그림이 필요한 조합 (13건)

플래그나 선택 규칙으로 숨기면 "소품 없는 자세"가 남을 뿐이라, 제대로 맞추려면 그림이 필요한 조합입니다.

- testing(책상에서 쓰기 포즈 필요) 6건: chiikawa, hachiware, momonga, kurimanju, shisa, kani
- reviewing(작업대에서 스티커 붙이기 포즈 필요) 5건: hachiware, momonga, kurimanju, shisa, kani
- researching(열매가 아닌 풀을 담는 그림) 2건: chiikawa, usagi

### 후속 (2026-11-03): 주인공 3명 시험·스티커 새 그림

치이카와·하치와레·우사기의 `qualification_exam`·`sticker_work` 6개를 Gemini 웹 새 그림(가구 없음, idle → 동작 2장 → idle, 128px 4프레임)으로 교체했습니다. 시험은 클립보드 시험지에 연필로 쓰기·연필을 볼에 대고 생각하기, 스티커는 시트에서 떼기·뗀 스티커 들어 보기입니다. 월드 책상은 계속 보이며(`furniture_in_art` 없음), 우사기는 `index.json`에서 `context_studying/exam.json`·`sticker.json`을 빼서 새 클립이 뽑히게 했습니다. 점수·해시·미리보기는 `godot/assets/candidates/<캐릭터>_exam_20261103/`·`<캐릭터>_sticker_20261103/`의 REPORT.md가 원본입니다. 남은 조합: testing 4건(momonga, kurimanju, shisa, kani), reviewing 4건(momonga, kurimanju, shisa, kani).

이어서 같은 방식으로 4건을 더 교체했습니다: kurimanju testing·reviewing, kani testing, momonga reviewing(`momonga_action_clips/index.json`에서 `context_studying/sticker.json`만 뺌). 쉬는 프레임은 카니만 주먹밥 없는 `waking_up` 마지막 프레임, 모몽가는 idle 3번을 썼습니다(이유는 각 REPORT.md). momonga testing(꼬리 색이 idle과 달라 78점)과 shisa testing(도트 화풍·찡그린 얼굴, 68점)은 폐기했고, shisa reviewing·kani reviewing은 Gemini 이미지 생성 한도에 걸려 만들지 못했습니다. 남은 조합 4건은 2026-11-03 오후에 모두 새 그림으로 교체했습니다(`*_20261103c/` 후보 폴더, HANDOFF 참고).

## 코드와 문서 대조

- `D6B_ACTION_CLIPS.md:23`의 `furniture_in_art` 설명과 `interaction_object.gd:257-309`의 동작은 일치합니다. 다만 문서가 "우사기 쓰기 후보의 작은 책상 중복을 막는 데 사용합니다"라고 적은 것과 달리, 실제로는 우사기 쓰기 그림 3개 중 1개에만 적용되어 있습니다(데이터 누락이며 문서 오류는 아닙니다).
- `ASSET_ARCHITECTURE.md:60`의 "공부·시험 동작은 AnimationPlayer 모션 임시 연출"이라는 서술은 지금 클립 우선 경로(`mock_agent.gd:436-449`)보다 오래된 설명으로 보입니다. 이번 점검 범위가 아니라서 보고만 합니다.

## 확인하지 못한 것

- GUI를 실행하지 않았습니다. 그림 속 소품과 월드 소품의 실제 화면 위치 겹침은 스크린샷 한 장과 코드 좌표로만 판단했습니다.
- `grass_pull_hard`·`*_unique_01` 같은 잡초 접촉 시 끼어드는 클립과 일반 대기 클립(`resting`·`eating`)은 표에 넣지 않았습니다.
