# 치이카와 집 외관 후보 · 2026-11-04

**`chiikawa_home_174x138.png` 한 안을 로컬 PoC 후보로 제안합니다.** 크림·연베이지 수채 외벽과 넓은 아치형 입구를 가진 독립 투명 소품이에요. 기존 흰 돔의 선명한 파란 윤곽은 제거했고, 배경 지면은 포함하지 않았습니다.

## 근거와 입력

[세가 페이브 공식 제품 페이지](https://www.segatoys.co.jp/brand/chiikawahouse/chiikawaouchi/)와 [집 본체 사진](https://www.segatoys.co.jp/brand/chiikawahouse/chiikawaouchi/images/set/house_pc.png)을 확인했습니다. 반구형 실루엣·아치형 출입구를 참고하되, 완구 형태를 원작 배경 원화와 동일하게 취급하지 않습니다. 크림색 재질, 작은 창 생략, 큰 문 비율은 새 지면과 캐릭터 배율에 맞춘 게임 재구성이에요. 상태는 `inspired`, `distribution_allowed: false`이며 Inspector 승인 에셋이 아닙니다.

| 입력 | 역할 | SHA-256 |
| --- | --- | --- |
| `reference_gui_start.png` | 기존 파란 집 FAIL 화면의 보존본; 생성 입력에는 미사용 | `b9c5e70d784895d6d51b1ab8ba48cd85591eca2ec54139d860a8ba15d9b4c15e` |
| `../idle_village_ground_20261104/ground_symbol_free_1440x810.png` | Gemini 입력 1; 수채 질감·색 비교 | `ce26432352586c0a429173c11f1d6606493fc6fa371da221d49cfa460749da32` |
| `../village_chiikawa_home_v1/chiikawa_home.png` | Gemini 입력 2; 실루엣·아치만 참고, 파란 선은 제외 | `12cca6f210f790b5de3d84876c8b856e52171889366fa690ff6db71424191a40` |
| `../chiikawa_user_sheet_v2/idle_S.png` | 배율 비교용 기존 캐릭터; 생성 입력에는 미사용 | `4cbdb352a0db1892ccfb4470069332acc842d3c6b914d597290506c5ad8986c6` |

참고 원본과 기존 후보는 수정하지 않았습니다. 제작·검수·런타임 경계는 [에셋 구조](../../../../docs/ASSET_ARCHITECTURE.md)를 따릅니다.

## 단계별 판정

① Gemini 웹 Pro의 [작업 대화](https://gemini.google.com/app/90dc4bcc1473cda6)에서 저밀도 `01_low_density_concept.png`를 만들었습니다. 색·질감은 지면과 맞지만 목표 크기에서 문 높이가 약67px라 보완 대상으로 남겼어요.

② 상세 `02_detail_concept.png`에서는 문을 넓혔습니다. 크림색 외벽과 회갈색 경계는 유지됐고, 77px 캐릭터를 수용할 아치 비율을 확보했습니다.

③ 상세 시안을 내장 이미지 편집 도구에 넣어 같은 집만 투명 추출했습니다. `03_home_transparent_source.png`에는 풀 패치·별 표식·사람·외부 그림자가 없어요. Gemini 이미지 생성은 2회 모두 성공했고 할당량 오류는 없었습니다. 투명 추출은 1회입니다.

④ 원본의 알파 16 초과 경계 `(76,142)–(1308,936)`를 추출해 최종 174×138px 셀의 `(2,2)–(172,136)`에 맞췄습니다. 요청한 셀과 문 높이를 맞추기 위해 가로·세로를 각각 리샘플링했으며 원본은 별도로 보존했어요.

⑤ `05_exact_77px_scale_comparison.png`는 1440×810 지면에 최종 집을 1:1로 배치한 검수 합성입니다. 같은 집 한 종을 입구 앞·옆에 각각 표시해 배율을 비교했어요. 캐릭터의 기존 128px 셀은 불투명 높이 96px이므로 103px로 표시하여 몸통 높이 77.25px을 맞췄어요. `04_scale_comparison.png`는 그 전 72px 몸통 비교본입니다.

## 최종 검수와 적용 정보

| 항목 | 결과 |
| --- | --- |
| 파일 | `chiikawa_home_174x138.png`, PNG RGBA |
| 크기·알파 | 174×138px, 알파 0–254, 외곽 투명 |
| 집 경계 | 알파 128 초과 기준 `(2,2)–(172,136)` |
| 접지점 | 셀 기준 `(87,136)`; 문 중심과 같은 x |
| 입구 | 중앙 하단, 대략 폭73px·높이82px, 높은 문턱 없음 |
| 실배율 | 77.25px 캐릭터가 문 안에 들어가며 양옆 외벽이 유지됨 |
| 스타일 | 크림·연베이지 수채, 따뜻한 회갈색 경계; 파란 선·흰 플라스틱 광택 없음 |
| 요소 분리 | 풀·지면·전경·문자·가구·생성 표식 없음 |
| 제한 | 게임 재구성 후보; 실제 이동·입장 가림은 통합 담당자 확인 범위 |

월드 문 접지점이 `(220,620)`이라면 이미지를 `(133,484)`에 원본 크기로 표시하면 됩니다. 이번 작업에서는 Godot 코드·씬·`generated/`를 변경하지 않았어요.

## 출력 SHA-256

| 파일 | SHA-256 |
| --- | --- |
| `01_low_density_concept.png` | `c5d5e2b1329504eae827b0af16df4f11ab8a5ca4fe8527a47d8ca9f604395eef` |
| `02_detail_concept.png` | `505206f4632872510ae9905fff6beac4a42a4de9bd0dce813fe019c3b0e276c0` |
| `03_home_transparent_source.png` | `80021ac5f334ff2ee87e9b410caa1e1a73dea6a0eca3c0de3eab41ce1bc4e31c` |
| `04_scale_comparison.png` | `669715ab4d99678b9fc2fda34c03bf5560c0ebd1d7fc256f3540916f8aff0886` |
| `05_exact_77px_scale_comparison.png` | `7c44409f2a23d89ac8fc4c65b02cbf76998ffbea1bb0110a0356208a62ba34a9` |
| `chiikawa_home_174x138.png` | `50b00255330cf4a7f8abe3a6368c527593665e775f33d1a519e7c60684d95467` |
