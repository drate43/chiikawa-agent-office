# 간식 바구니 후보

2026-11-05 / **첫 1× 미술 PASS, 디렉터 검토용 미승인 후보**입니다.
공식 장면이나 원화를 재현한 소품이 아닌 게임 창작 요소예요.
Godot·JSON·공유 문서·테스트는 변경하지 않았습니다.

## 전달 규격

| 항목 | 값 |
| --- | --- |
| 후보 | `snack_basket_56x42.png` |
| 형식·크기 | RGBA PNG, 56×42px |
| 바닥 피벗 | (28,40) |
| 세계 발 기준 | (850,690) |
| 표시 원점·배율 | (822,650), 1.0 |
| alpha>128 가시 경계 | (1,1)~(55,40), 54×39px |
| 투명 여백 | 좌우 약 1px, 위 1px, 아래 2px; 네 모서리 alpha=0 |
| 내용물 | 작은 빵 2개·딸기 1개 |

## 제작과 검수

텍스트 전용 내장 imagegen으로 저밀도 1회와 상세 1회를 생성했습니다.
비공개 원본·지면·캐릭터·스크린샷을 포함해 **외부 파일 첨부는 0회**예요.
자동 승인 거절이나 할당량 오류는 없었습니다.

| 단계 | 파일 | 판정·근거 |
| --- | --- | --- |
| 저밀도 | `01_low_density_concept.png` | PASS: 낮은 몸체·열린 손잡이·내용물 3개 구분 |
| 상세 | `02_detailed_transparent_source.png` | PASS: 베이지 짜임과 종이 수채 질감, 실제 알파 0~255 |
| 첫 1× | `03_world_1440x810_1x.png` | PASS: 1440×810 화면에서 손잡이와 빵 2개·붉은 과일 식별 |
| 로컬 비교 | `04_old_new_native_1x.png` | 빈 정리 바구니 44×44px와 간식 바구니 56×42px을 확대 없이 비교 |
| 알파 확대 | `05_alpha_edge_8x_inspection.png` | 최근접 8배 기술 검수 전용, 1× 판정 근거와 구분 |

첫 1×에서 화풍·크기를 FAIL로 판단할 문제는 없었습니다.
연녹색 지면과 함께 보았을 때 사각 배경이나 바구니 외부의 짙은 후광은 보이지 않아요.
77px 주민 발을 (782,700)/(918,700)에 놓아 중심 좌우 68px 간격으로 비교했습니다.
이 배치의 주민 가시 직사각형은 각각 x750~814/y623~700, x883~953/y623~700이며 바구니 가시 범위 x823~877/y651~690과 겹치지 않습니다.
중심 좌우 48px처럼 더 좁은 슬롯이나 실제 손 접촉 포즈는 이번 비교 범위에 포함하지 않았어요.
시안 작성 뒤 로컬 새 마을에 연결했고, 두 주민 사이에서 음식이 읽히는 1배속 Godot 렌더를 디렉터가 수용했습니다. 현재 배치·크기·피벗의 원본은 [`village.json`](../../../data/idle_game/village.json)의 `props`와 `activities.snack_basket`입니다. 배포 승인 에셋은 아닙니다.
배포 승인은 이번 검수에 포함하지 않았습니다.

## 생성 입력과 보존

저밀도 프롬프트는 흰 종이 위 낮고 넓은 베이지 짜임 바구니, 짧은 열린 아치 손잡이, 빵 2개·딸기 1개, 목표 56×42px의 큰 색면과 단순한 실루엣을 지정했습니다.
상세 프롬프트에는 muted cream/beige straw, fine warm soft brown outlines, watercolor paper grain within object only, genuine transparent alpha, short low arch handle behind snacks, exactly two bread rolls and one strawberry를 명시했어요.
문자·공식 표식·로고·워터마크·잔디 바탕·천·접시·인물은 금지했습니다.
최종 PNG는 상세 원화를 자르고 56×42px로 축소한 결과이며, 그림을 코드로 다시 그리거나 원본을 수정하지 않았습니다.

내장 도구의 생성 원본도 보존했어요.

- 저밀도 원본: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-1ede4a60-ac31-49e5-858b-d6b3665f7f18.png`
- 상세 원본: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-5a08d2da-af0a-4f80-96f8-3104d8ad8cd9.png`

## 입력 SHA-256

| 역할·경로 | SHA-256 |
| --- | --- |
| 지면 / 로컬 1× 합성만: `godot/assets/candidates/idle_village_loop_ground_right_wide_20261105/right_wide_ground_1440x810.png` | `66a4594ea2345cc7a6ee71ab109e45f068cea5ffa75ef92541bd3099627c89bf` |
| 빈 바구니 / 로컬 비교만: `godot/assets/candidates/village_pantry_basket_20261030/basket.png` | `6476ca8f9f9980e9b9dc7a0d914a4a9b5452efce27bbfd50cfa64b8251289643` |
| 치이카와 / 로컬 77px 비교만: `godot/assets/candidates/chiikawa_user_sheet_v2/idle_S.png` | `4cbdb352a0db1892ccfb4470069332acc842d3c6b914d597290506c5ad8986c6` |
| 하치와레 / 로컬 77px 비교만: `godot/assets/candidates/hachiware_actions_v2/frame_S.png` | `a50cd87a64eacc5cffd4f1507f1ee6dcafe68ff2c47a59d622e2343e0e3b91bc` |

## 산출 PNG SHA-256

| 파일 | 크기 | SHA-256 |
| --- | --- | --- |
| `01_low_density_concept.png` | 1448×1086 | `aab319e47c159f8a22ea8fb23ac97f0397a3b4dd3e2e7ceb5420e94e75105641` |
| `02_detailed_transparent_source.png` | 1448×1086 | `15f254bb6b53393635f6f4e49c1fa86e30746d5712445815c7d31fd7d1f54bae` |
| `03_world_1440x810_1x.png` | 1440×810 | `bd11e7963c52a7f8df139e7ffa48377769faf6d280fea475ccf94ad2128e5163` |
| `04_old_new_native_1x.png` | 720×360 | `0d43f31eb5821cba2958ebbaa66a7af874cfe5ace99a45be2001ff78eb15f4d9` |
| `05_alpha_edge_8x_inspection.png` | 448×336 | `e4f7dda7fdd6eeb419921bf6970dc11e5e39ee0c899c7448980987435ab08284` |
| `snack_basket_56x42.png` | 56×42 | `bd0a16ac5deaf5c6ff9a66b773a6dd77dd6ae22c8e577c49574c26973265be80` |
