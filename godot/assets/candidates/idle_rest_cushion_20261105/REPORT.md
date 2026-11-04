# 수채 짜임 방석 후보

2026-11-05 / **첫 1× 미술 PASS, 미승인 로컬 후보**입니다.
공식 원화나 장소를 재현하지 않은 게임 창작 소품이에요.
Godot·JSON·테스트·공유 문서·기존 파일은 수정하지 않았습니다.

## 전달 규격과 배치

| 항목 | 값 |
| --- | --- |
| 후보 | `rest_cushion_110x70.png`, RGBA PNG |
| 표시 크기 | 110×70px, 배율 1.0 |
| 가시 경계 | alpha>128 기준 (1,1)~(109,69), 108×68px |
| 중심 피벗 | (55,35), 세계 (600,550) |
| 표시 원점 | (545,515) |
| 아래 접지 참조 | 셀 (55,68), 세계 (600,583) |
| 낮잠 몸 중심 | (600,544), 방석 중심보다 6px 위 |
| 투명 여백 | 사방 약 1px, 네 모서리 alpha=0 |

세계 좌표는 읽기 전용 `godot/data/idle_game/village.json.activities.cushion.goal`의 `[600,550]`을 확인했습니다.
이 후보는 목표 좌표를 방석의 중심으로 해석했어요.
기존 런타임 정렬이나 발 피벗을 바꾸지는 않았으며, 적용 담당자가 이 중심과 잠든 몸의 위치를 맞춰야 합니다.

## 단계와 1× 검수

| 단계 | 파일 | 판정·근거 |
| --- | --- | --- |
| 저밀도 | `01_low_density_concept.png` | PASS: 낮은 타원형과 넓은 짜임 면 확인, 상세에서는 앞뒤 깊이 확대 |
| 상세 | `02_detailed_transparent_source.png` | PASS: 베이지 수채 질감, 비어 있는 윗면, 실제 알파 0~255 |
| 지면 | `03_empty_ground_1x.png` | PASS: 1440×810 지면에서 110×70px 배치, 사각 바탕·짙은 후광·표식 없음 |
| 치이카와 낮잠 | `04_chiikawa_nap_1x.png` | PASS: 가시 몸 77×52px, 방석 밖 몸 픽셀 0개 |
| 하치와레 낮잠 | `04_hachiware_nap_1x.png` | PASS: 가시 몸 77×50px, 방석 밖 몸 픽셀 0개 |
| 기존 비교 | `05_old_new_nap_native_1x.png` | 기존 48×30 확대본과 새 후보·낮잠을 같은 110×70px 크기로 비교 |

잠든 몸의 가로 길이를 77px로 맞췄으며, 똑바로 선 주민의 높이를 77px로 만드는 검수와는 구분했습니다.
몸과 방석은 모두 alpha>128인 픽셀을 사용해 지지 영역 밖으로 나가는 몸 픽셀을 셌어요.
첫 1×에서는 방석 가장자리의 크림색 선과 짜임이 보이며, 기존 작은 이미지 확대본의 흐림이 줄었습니다.
아래 가장자리에는 가는 밝은 테두리가 남아 있어 제작 당시에는 런타임 잔디 위 검수가 필요했습니다. 이후 새 마을에 적용해 치이카와·하치와레의 `context_sleeping` 몸이 방석 위에 놓이는 1배속 Godot 렌더를 디렉터가 수용했습니다. 현재 표시 크기·피벗·자리의 원본은 [`village.json`](../../../data/idle_game/village.json)의 `props`와 `activities.cushion`입니다. 배포 승인 에셋은 아닙니다.

## 출처·생성 경계

요청에 따라 내장 imagegen을 텍스트 전용으로 저밀도 1회·상세 1회 사용했습니다.
**외부 첨부는 0회**이며, 기존 비공개 source·지면·앱 캡처·캐릭터는 로컬에서만 비교했어요.
자동 승인 거절이나 할당량 오류는 없었고 추가 재생성도 하지 않았습니다.

저밀도 프롬프트는 낮고 넓은 베이지 타원형 짜임 방석, 동심원 짜임, 넓은 빈 윗면, 수채 종이 질감을 지정했습니다.
상세에서는 목표 110×70px 비율, 77px 잠든 몸을 받칠 윗면, 5px 이내의 낮은 측면, 부드러운 갈색 선과 실제 투명 배경을 명시했어요.
짙은 후광·잔디 바탕·사각 종이·문자·인물·잡소품·생성 표식은 금지했습니다.
최종 후보는 상세 원화를 자르고 축소한 결과이며 그림을 코드로 다시 그리지 않았습니다.

생성 원본도 별도로 보존했어요.

- 저밀도 원본: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-6cdc79a5-25c3-4c24-9cca-4f0a5a64a7d2.png`
- 상세 원본: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-4594536c-fd9c-4946-b789-2062fe480e0c.png`

## 로컬 입력 SHA-256

| 역할·경로 | SHA-256 |
| --- | --- |
| 기존 원본: `godot/assets/candidates/village_rest_cushion_v1/source.png` | `3c4dd7818c575ec94f331183b3ed03ea2e28049121880b7da2321969cd4c1c12` |
| 기존 작은 후보: `godot/assets/candidates/village_rest_cushion_v1/cushion.png` | `06e7ae1ac8db5836e8f28ae2dbb135f2622c3242f681cd085298a978029944b1` |
| 새 지면: `godot/assets/candidates/idle_village_loop_ground_right_wide_20261105/right_wide_ground_1440x810.png` | `66a4594ea2345cc7a6ee71ab109e45f068cea5ffa75ef92541bd3099627c89bf` |
| 앱 캡처: `/private/tmp/idle-garden-berry-pair-1x.png` | `4f63895ce0d8c74296be2257774bb44e18b5cfac516cc7d7c99296b2acb80f36` |
| 치이카와 낮잠: `godot/assets/candidates/chiikawa_sleep_context_v1/sleep_S_0.png` | `d9923ec4dd89fbc54a54fc7ef1cc27c0a59f6352aed8907139dbcd9ec8b7d0a2` |
| 하치와레 낮잠: `godot/assets/candidates/hachiware_sleep_context_v1/sleeping.png` | `7e687c000b3311d6a0a1175617345cf4f6f4424655083e888186a616f607c3ce` |

## 산출 PNG SHA-256

| 파일 | 크기 | SHA-256 |
| --- | --- | --- |
| `01_low_density_concept.png` | 1572×1001 | `814f5e67d187ffbab16111ebd9b39eb73bc47c169ed82d049c53788e50a3f428` |
| `02_detailed_transparent_source.png` | 1572×1001 | `055b841c9e9c45a6a4ab5cfc2aab71e96b7d2bde60d736902d8e58f0464992f3` |
| `03_empty_ground_1x.png` | 1440×810 | `f06451ae7b328923f09f21316a17ec40724b13315ee8747cf1f8973e90b19332` |
| `04_chiikawa_nap_1x.png` | 1440×810 | `3e7fbc91f09c6a487f5e418db19ebfa2647aa668e8505e0787d699fab8ab7b53` |
| `04_hachiware_nap_1x.png` | 1440×810 | `5cd26703ee6c378c6f615a28f91d0d53f181fb5e9e5c6af44449b6341b107add` |
| `05_old_new_nap_native_1x.png` | 720×400 | `538a34bb6cf479bbdce7847bd4a0a9431f6baddd0b6691c0c244df9f2e78195c` |
| `rest_cushion_110x70.png` | 110×70 | `8b9928776a0b7069cafebd7fdcd49569ce38b3b3bb1233cc1928486c23c0d9d5` |
