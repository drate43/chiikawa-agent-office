# 공동 수풀 가꾸기 5상태 후보

2026-11-05 / 판정: **로컬 1× 미술 PASS, 디렉터 검토용 후보**입니다.
공식 원화나 원작에 확정된 시설을 재현하지 않은 게임 창작 소품이에요.
이 시안을 제작할 때는 Godot에 적용하지 않았습니다. 이후 로컬 새 마을 PoC에 연결했으며, 현재 배치와 상태 경로의 원본은 [`village.json`](../../../data/idle_game/village.json)의 `garden`입니다. 배포 승인 에셋은 아닙니다.

## 전달 규격

| 항목 | 값 |
| --- | --- |
| 공통 셀 | 130×80px, RGBA PNG |
| 시트 | `states_650x80.png`, 5열 1행 |
| 순서 | 빈 흙 → 새싹 → 잎 수풀 → 꽃 선택 / 열매 선택 |
| 접지점 | 셀 (65,79). 현재 세계 좌표는 `village.json`의 `garden.point` |
| 표시 원점 | 현재 [`idle_garden_view.gd`](../../../scripts/idle_game/idle_garden_view.gd)에서 계산, 배율 1.0 |
| 성숙 상태 가시 경계 | alpha>128 기준 (1,1)~(129,79), 128×78px |
| 빈 흙 / 새싹 가시 경계 | (1,50)~(129,79) / (1,39)~(129,79) |

꽃과 열매는 잎 수풀에서 선택하는 대안 상태이며, 연속 성장 단계로 강제하지 않았습니다.
같은 낮은 3봉우리 수관과 잎 배치를 유지했으며 꽃 5개 또는 열매 5개로 결과를 구분했습니다.
생성 원화의 흙 질감과 외곽에는 상태별 미세한 차이가 있어 픽셀 단위로 동일한 교체 레이어는 아니에요.

## 순차 검수

| 단계 | 파일 | 판정·근거 |
| --- | --- | --- |
| 저밀도 | `01_low_density_five_states.png` | PASS: 흙·새싹·성숙 수풀과 두 결실의 관계 구분 |
| 상세 | `02_detailed_transparent_source.png` | PASS: 종이 수채 질감, 낮은 수관, 실제 알파 0~255 |
| 1× 전체 화면 | `03_1x_state_00_soil.png`~`03_1x_state_04_berries.png` | PASS: 동일 접지점에서 각 상태 교체, 1440×810 지면과 77px 주민 비교 |
| 5상태 나란히 | `04_all_states_1x_comparison.png` | PASS: 130×80px 크기를 확대하지 않고 새싹·꽃·열매 식별 |
| 기존 수풀 비교 | `05_old_new_local_only_1x.png` | 새 후보의 단순한 잎 덩어리와 큰 결실이 1×에서 더 명확 |

첫 1× 비교에서는 화풍이나 크기를 FAIL로 판단할 문제가 없었습니다.
최종 정렬 뒤 성숙 수풀은 128×78px이며, 주민의 77px 높이와 비슷한 낮은 덩어리로 보입니다.
연녹색 잔디 위에서 흙자리 외부의 사각 배경·짙은 후광·생성 표식은 보이지 않아요.
세계 x836~964/y367~445에 놓여 주변 순환길과 섬 동쪽 진입부를 가리지 않았습니다.
주민 발 (798,445)/(1002,445)의 비교에서는 얼굴과 손을 가리지 않았고, 실제 작업 접근·접촉 모션은 별도 런타임 검수 대상으로 남깁니다.

## 출처와 제작 경계

Gemini를 먼저 텍스트 전용으로 1회 요청했으나 이미지 없이 기능 제한 응답을 받았습니다.
응답은 “저는 언어 모델일 뿐이라 그것을 이해하고 대응할 능력이 없기 때문에 도와드릴 수가 없습니다.”였어요.
할당량 오류나 자동 승인 거절은 없었으며 추가 Gemini 재시도는 하지 않았습니다.
이후 내장 imagegen으로 텍스트 전용 저밀도 1회와 상세 투명 시트 1회를 생성했어요.
**Gemini 및 imagegen 파일 첨부는 모두 0회**이며, 비공개 지면·캐릭터·기존 수풀은 외부 전송하지 않았습니다.

상세 프롬프트의 핵심은 동일한 흙 타원과 3봉우리 수풀을 5열로 배치하고, 빈 흙·두 잎 새싹·잎 수풀·연분홍 꽃 5개·붉은 열매 5개를 수채 질감과 실제 투명 알파로 구분하는 내용이었습니다.
최종 목표는 130×80px, 연한 세이지/녹색 잎, 따뜻한 황갈색 흙, 사각 배경·소품·문자·표식 금지로 지정했어요.
분리는 생성 원화를 열별로 자르고 공통 크기로 축소·정렬한 작업이며, 식물 형태나 색을 코드로 다시 그리지 않았습니다.
상세 원본은 2172×724px이고 원본을 보존한 채 후보를 만들었습니다.

내장 생성 원본 보존 경로:

- 저밀도: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-7cb7a1cb-b33c-45d6-a978-d1c661665cb1.png`
- 상세: `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-70522d44-1aab-4d5e-92aa-fea13fc25670.png`

## 입력 해시

| 역할 | 경로 | SHA-256 |
| --- | --- | --- |
| 새 지면 / 로컬 합성 전용 | `godot/assets/candidates/idle_village_loop_ground_right_wide_20261105/right_wide_ground_1440x810.png` | `66a4594ea2345cc7a6ee71ab109e45f068cea5ffa75ef92541bd3099627c89bf` |
| 기존 수풀 / 로컬 비교 전용 | `godot/assets/candidates/village_berry_bush_20261030/bush.png` | `b52b42c35a17497b202f58477e6c74e610982968ce1e61f16148311b1e6441e3` |
| 치이카와 / 로컬 77px 비교 | `godot/assets/candidates/chiikawa_user_sheet_v2/idle_S.png` | `4cbdb352a0db1892ccfb4470069332acc842d3c6b914d597290506c5ad8986c6` |
| 하치와레 / 로컬 77px 비교 | `godot/assets/candidates/hachiware_actions_v2/frame_S.png` | `a50cd87a64eacc5cffd4f1507f1ee6dcafe68ff2c47a59d622e2343e0e3b91bc` |

## 산출 PNG 해시

| 파일 | 크기 | SHA-256 |
| --- | --- | --- |
| `01_low_density_five_states.png` | 1774×887 | `b90c04e43cb77a773a0a13a90e62c8538e85ebeeb59abe6debc7c961217f862f` |
| `02_detail_green_review.png` | 2172×724 | `43feee22d1299850b43f9243c6736567e9d925670d99c381889b28f12d07a54e` |
| `02_detailed_transparent_source.png` | 2172×724 | `3b2cef03e3cc5a74b089aa06b9405759308adb26dcd72645c3219740cdaba108` |
| `03_1x_state_00_soil.png` | 1440×810 | `d615e19425c05c2cac1a2090cb2a020d62a56cc881750a2af84e2da0fdb7370f` |
| `03_1x_state_01_sprout.png` | 1440×810 | `be8f8c7d4747f8ddc79579485cf21a47d3e68b6301e5651a34131b873720523b` |
| `03_1x_state_02_leaves.png` | 1440×810 | `e2638456d6d7f74bebd8f090ffe603742a3291546789d38b0f92f9bb503764a5` |
| `03_1x_state_03_flowers.png` | 1440×810 | `bda350101c804ea9a3f16f38ea52b22416088261b8f0144324b668e928248e36` |
| `03_1x_state_04_berries.png` | 1440×810 | `469b1ea2161b612f558cb80b56875d6a83ea62b21a5a54a99da6415a80e0e812` |
| `04_all_states_1x_comparison.png` | 1440×810 | `ac94d86c7840efa4a660332e33ba42c695e12a3907377746a45eaea7b295b7d3` |
| `05_old_new_local_only_1x.png` | 1440×810 | `7d9b4c73a507d99e958855da0aff882a56092e3eb2dcb19411e9411e9cb315b9` |
| `state_00_soil.png` | 130×80 | `5d8beed064286855f18dd5ec7300c580a8dc8abea4a0d89ef9cf1379263869bc` |
| `state_01_sprout.png` | 130×80 | `bd47dff39eedc0b5af5874403289eff2728d268190a5d0a4355b29da46a70c7c` |
| `state_02_leaves.png` | 130×80 | `7c361fa548274f731bf510b56c6d2147c11eea5bdd7a45cc08be6da41b71af2e` |
| `state_03_flowers.png` | 130×80 | `cd6fb575bd5a91c0b69398f046b9c4ba95fb51a1eb714084594b432645768bd9` |
| `state_04_berries.png` | 130×80 | `cbd17886af61e0d161eb57cb9dc566ca2c2b67be0ba55c988371773c87a053cd` |
| `states_650x80.png` | 650×80 | `10a68c97db8c84621245a007442115e230d152417b9956c408ff121a9bceba7c` |
