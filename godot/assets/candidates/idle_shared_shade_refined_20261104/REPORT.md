# 공동 그늘막 파생 보정 · 2026-11-05

**바닥 윤곽·갈색 기둥과 꽃·베이지 지붕의 대비를 높인 한 안을 제안합니다.** 기존 그늘막과 같은 한 요소의 파생 후보예요. 요청한 폴더명 `20261104`는 유지했고 실제 보정일은 2026-11-05입니다.

제공된 실제 GUI의 1·2·3단계와 두 주민 장면에서 이전 바닥·꽃·얇은 지붕의 가시성 부족을 확인했습니다. 기존 [원본 후보](../idle_shared_shade_20261104/REPORT.md)는 수정하지 않았어요. 원작 고증을 새로 승인한 결과가 아닌 게임 창작(`invented`, `distribution_allowed: false`)이며 릴리스 에셋이 아닙니다.

## 출처와 새 첨부 0회 기록

[기존 Gemini 본인 생성 대화](https://gemini.google.com/app/63e73abda45ab521)를 다시 열어 텍스트 후속 지시만 두 번 보냈습니다. 이 보정 작업에서는 `setInputFiles`나 파일 업로드를 호출하지 않았어요. 이전 작업의 첨부가 있는 대화를 재사용했으므로 전체 대화 이력을 첨부 0회로 주장하지 않습니다.

현재 비공개 GUI 4장과 기존 로컬 레이어·스프라이트는 로컬 열람·해시 확인·검수 합성에만 사용했습니다. 이번 Gemini 보정 출력 `02_detail_refinement.png`만 내장 이미지 편집 도구에 입력하여 독립 투명 레이어를 만들었어요. 스킬은 참고 이미지 첨부를 필수로 요구하지 않으며, 새 외부 Gemini 첨부 없이 진행했습니다.

## 제작 단계와 좌표

① `01_low_density_refinement.png`에서 크림 바닥의 갈색 윤곽, 갈색 기둥, 분홍·노랑 꽃과 짙은 잎, 베이지 지붕의 짙은 아랫단을 확인했습니다.

② `02_detail_refinement.png`는 위 색·형태를 유지한 상세 비교용입니다. 수채 질감을 정리하도록 요청했으나 두 결과의 구도 차이는 작았어요.

③ 새 상세 출력을 투명 3열 시트 `03_refined_layer_source.png`로 분리 제작했습니다. Gemini 생성은 2회 모두 성공했고 할당량 오류는 없었습니다. 내장 도구의 투명 시트 제작은 1회예요.

④ 새 시트를 추출·리샘플링하여 공통 250×140px 셀에 정렬했습니다. 기둥과 꽃은 각각 목표 두께와 크기로 맞춘 뒤 같은 레이어에 합쳤으며 원본은 별도로 보존했어요.

| 부분 | 원본 추출 경계 | 공통 셀의 표시 영역 |
| --- | --- | --- |
| 바닥 | `(21,306)–(692,450)` | `(7,78)–(243,133)`, 236×55px |
| 왼 기둥 | `(819,127)–(855,500)` | `(21,35)–(29,125)`, 8×90px |
| 오른 기둥 | `(1313,126)–(1351,500)` | `(221,35)–(229,125)`, 8×90px |
| 왼 꽃과 잎 | `(759,480)–(909,607)` | `(13,113)–(37,137)`, 24×24px |
| 오른 꽃과 잎 | `(1255,480)–(1405,608)` | `(213,113)–(237,137)`, 24×24px |
| 지붕 | `(1455,283)–(2157,438)` | `(2,0)–(248,40)`, 246×40px |

## 1× 판정과 인계

| 항목 | 결과 |
| --- | --- |
| 독립 레이어 | `layer_01_floor.png`, `layer_02_posts_flowers.png`, `layer_03_roof.png`; 모두 250×140px RGBA, 알파 0–255 |
| 시설 원점 유지 | 기존 `(675,190)`을 공통 셀 앵커 `(10,15)`로 유지 |
| 실제 표시 좌상단 | `(665,175)`; 원점 기준 오프셋 `(-10,-15)` |
| 표시 크기 | 새 250×140px 사용; 기존 230×120px에 축소 표시하지 않음 |
| 바닥 | 세계 x672–908/y253–308, 크림색 면과 약2–3px 갈색 윤곽·국소 그림자 |
| 기둥과 꽃 | 갈색 기둥 두께 8px, 양끝 꽃 24×24px, 분홍·노랑 꽃과 짙은 잎 |
| 지붕 | 세계 x667–913/y175–215, 베이지 천 윗면·짙은 갈색 아랫단 |
| 두 발 슬롯 | `(745,300)`, `(835,300)` 유지 |
| 얼굴·손 | 77px 주민 불투명 머리 y223, 지붕 아래와 8px 간격; 기둥·지붕과 배우 알파 겹침 0픽셀 |
| 본길·남쪽 접근 | 중심 `(790,320)` 유지; x780–800/y313–340 기둥·지붕 알파 0 |
| 변화 판정 | 빈 자리→갈색 테두리 바닥→갈색 기둥·유색 꽃→베이지 지붕이 각각 구분됨 |

`stage_sheet_750x140.png`는 왼쪽부터 바닥 / 바닥+기둥·꽃 / 완성의 누적 시트입니다. `layer_sheet_750x140.png`는 같은 순서의 독립 레이어 시트예요. 최종 PNG에는 문자·숫자·캐릭터·풀 바탕·후광·생성 표식이 없습니다.

`review_stage_0_1440x810.png`부터 `review_stage_3_1440x810.png`까지는 실제 GUI를 바탕으로 만든 로컬 검수 합성입니다. 그늘막·대화·이름이 있던 부분만 기존 지면으로 복원하고 새 단계와 77px 기존 캐릭터 둘을 배치했어요. 단계 숫자·복원 상태 문구·재료 숫자는 검수본에서 제거했고, 나머지 시설과 UI는 원래 화면을 유지했습니다. 4개 파일은 모두 1440×810 원본 배율이며, `06_stages_no_numbers_1x.png`는 같은 화면의 그늘막 부분을 크기 변경 없이 나열한 비교본입니다.

비교에 사용한 지면·캐릭터 원본과 해시는 [기존 그늘막 기록](../idle_shared_shade_20261104/REPORT.md)과 [하치와레 집 기록](../idle_hachiware_home_20261104/REPORT.md)을 따릅니다. 새 후보를 Godot에 적용한 실제 실행 캡처는 아니며, 적용·행동 검수는 통합 담당자 범위예요. 기존 이미지·코드·JSON·테스트·공유 문서는 수정하지 않았습니다.

이후 통합 담당자가 레이어를 로컬 새 마을에 연결했고, 1배속 Godot 렌더의 1·2·3단계와 2인 재방문에서 단계 구분·지붕 위 이름/문구 가독성을 수용했습니다. 현재 레이어 경로는 [`village.json`](../../../data/idle_game/village.json)의 `restoration.stage_layers`가 원본입니다. 2인의 별도 착석 몸짓과 배포 승인은 이 검수에 포함되지 않습니다.

## 원본·파생 SHA-256

기존 원본은 이번 작업 전후 같은 SHA-256으로 보존했습니다.

| 기존 원본 | SHA-256 |
| --- | --- |
| `../idle_shared_shade_20261104/01_low_density_concept.png` | `36581195193f9fc18b25247f7202a696b974bd09dd66a01e5ea1d8e695bbf535` |
| `../idle_shared_shade_20261104/02_detail_concept.png` | `87ad9b47ea3efcbafb1c795c76452e7842bc26d2d48d90cb816e0d6a481599ef` |
| `../idle_shared_shade_20261104/layer_01_floor.png` | `63cf82eb62e9632913221efb9ff3515e241ef03f5fd756cd4c8beafcce263423` |
| `../idle_shared_shade_20261104/layer_02_posts_flowers.png` | `23a12176ec4202559c681f09c71cd012ea8f7c867b5f4977e868a7f6a41bc048` |
| `../idle_shared_shade_20261104/layer_03_roof.png` | `18801f260ffe670510858a632c767e6e44357e87cb80ced315960e4f4c8a0238` |
| `../idle_shared_shade_20261104/stage_sheet_690x120.png` | `37549584066ffe326165ee1ebfe8a2e2b44f3329ec43de953a979b8be4cc202a` |

| 새 원본·파생·검수 보존본 | SHA-256 |
| --- | --- |
| `01_low_density_refinement.png` | `47992b1eac1a58e5a72b77773c59df38e4890f36ca2b04cd43936b1f1e40fcba` |
| `02_detail_refinement.png` | `8fb534f741483e4fa5c30c95e093fa9b3aec4346ae66449e4fdfa01071701b53` |
| `03_refined_layer_source.png` | `54abcfdf37e747a046e6e30ead1c38c6ba339007a9cc30b7d4b9c98a118c04d6` |
| `06_stages_no_numbers_1x.png` | `f45ac1cc526729538afe45a9ff97cec810c93083e65145dca95eadcb1dd852c3` |
| `layer_01_floor.png` | `566ab7bc16dc9b26cfe18293c55388c2c0443757bf8c623229e1563fa2b0a1ff` |
| `layer_02_posts_flowers.png` | `69bc14a09109eea4a02e2add8143dbc30994c5875f56f79c325d0be98bf9771d` |
| `layer_03_roof.png` | `b4958f1391408c410d3875fcb342ef5cba0fa8bf74ecf26a2bc9881d0347983d` |
| `layer_sheet_750x140.png` | `2b260cc42ea3e166707eb65fbbca8dd60ec76b82b032a78d61709eb89ac8f7ba` |
| `reference_gui_1.png` | `a62e44e7575e8a4ece148f1ae22a6b9cbce1e46aed3c1615e033fd611837ad58` |
| `reference_gui_2.png` | `17a868747166ed407bb33486131c0fbf1867395eeb3347362814b578abb7d2d2` |
| `reference_gui_3.png` | `4e0aefd1e16fb2732e060196a6a09772ca88218cfbfc12c16bd23b67ad16a1da` |
| `reference_gui_pair.png` | `489b11757617fe5b2b9975a6f40a4910939409d8b1194a076ab1181be7ffe1c2` |
| `review_stage_0_1440x810.png` | `3a944d5aa59a234e2141a76d49f4f1f017bcca97fde98a29a63a662f7c17ee25` |
| `review_stage_1_1440x810.png` | `1c2bd30c4f743c9b5f0189cffc3fcb13a680aef24c2ca8242611464d00f7ddee` |
| `review_stage_2_1440x810.png` | `8a5dd9c10e09c05e44576a6206d3329eb8a3a23426f2635f87cf9da0f724e617` |
| `review_stage_3_1440x810.png` | `37b5ae97498eaef9322eeeb1812867ccd7f56d61eadb8d705e9e3bf15da6d80f` |
| `stage_sheet_750x140.png` | `a3b6ca69c86ea763642d69f60d38e4b1a5d4a05cecaf00a6e1564b226e35ee34` |
