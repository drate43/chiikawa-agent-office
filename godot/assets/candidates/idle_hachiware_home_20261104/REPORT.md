# 하치와레 동굴집 후보 · 2026-11-04

**`hachiware_home_180x138.png` 한 안을 로컬 PoC 후보로 제안합니다.** 따뜻한 연갈색 바위와 넓은 남향 입구를 가진 독립 투명 소품이에요. 과한 후광·풀 바탕·외부 그림자·생성 표식은 포함하지 않았습니다.

## 공개 근거와 입력 경계

[세가 페이브 공식 제품 페이지](https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/)는 하치와레의 동굴집을 재현한 제품으로 소개합니다. [공개 집 본체 사진](https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/images/set/house_pc.png)과 [세가 공식 출시 소개](https://www.sega.jp/topics/detail/241024_4/)를 함께 확인했습니다. 동굴 거주라는 사실만 근거로 삼고, 따뜻한 연갈색·큰 입구·게임 내 위치는 화면 가독성을 위한 재구성으로 구분했어요. 완구를 원작 배경 원화와 동일하게 취급하지 않습니다.

Gemini에는 파일을 한 번도 첨부하지 않았습니다. 기존 비공개 후보·스프라이트·스크린샷과 새 크림 집·지면 파일은 모두 로컬 검수에만 사용했어요. 생성기에는 공개된 동굴 거주 사실과 색·형태·입구 비율의 텍스트 설명만 전달했습니다. 이미지 콘셉트 스킬은 참고 이미지 첨부를 필수로 요구하지 않으므로 텍스트 경로를 사용했어요.

새 Gemini 생성물 `02_detail_concept.png`만 내장 이미지 편집 도구의 투명화·입구 보완 입력으로 사용했습니다. 로컬 비공개 참고 파일을 외부 생성 입력으로 전송하지 않았습니다. 후보의 상태는 `inspired`, `distribution_allowed: false`이며 Inspector·릴리스 승인 결과는 아니에요.

## 제작 단계

① Gemini 웹 Pro의 [작업 대화](https://gemini.google.com/app/d6404eb931483f7d)에서 저밀도 `01_low_density_concept.png`를 생성했습니다. 연한 수채 바위와 낮은 대비는 적합하지만, 축소 시 입구 폭·높이가 기준보다 작아 보완 대상으로 남겼어요.

② 텍스트 후속 지시로 상세 `02_detail_concept.png`를 만들었습니다. 바위 질감과 색을 유지했으나 입구 폭은 여전히 부족해 최종 보완이 필요했어요. Gemini 이미지 생성은 2회 모두 성공했고 할당량 오류는 없었습니다.

③ 새 생성물의 바위 재질을 유지하면서 입구를 넓히고 배경을 제거하도록 내장 이미지 편집 도구를 1회 호출했습니다. 결과 `03_cave_transparent_source.png`에는 넓은 아치와 내부 바닥만 남았습니다.

④ 원본 알파 16 초과 경계 `(60,87)–(1389,1003)`를 추출해 180×138px 셀의 `(2,2)–(178,134)`에 맞췄습니다. 요청한 셀과 접지선에 맞춰 가로·세로를 각각 리샘플링했고, 원본은 별도로 보존했어요.

⑤ `04_exact_scale_comparison.png`는 로컬 지면에 두 집과 기존 캐릭터를 합친 1440×810 검수 이미지입니다. 캐릭터 불투명 경계를 추출한 뒤 높이 77px로 맞췄으며, 실제 Godot 적용 캡처는 아닙니다.

## 실배율 검수와 인계

| 항목 | 결과 |
| --- | --- |
| 최종 파일 | `hachiware_home_180x138.png`, PNG RGBA, 알파 0–255 |
| 표시 크기 | 180×138px, 실제 바위 외곽 약176×132px |
| 접지점 | 셀 `(90,134)` |
| 월드 원점 | `(370,486)`; 문 중심 x460, 발 접지 y620 |
| 입구 최소 여유 | 보수적 내부 직사각형 `(49,50)–(131,134)` = 82×84px |
| 실배율 | 77px 하치와레의 머리·팔·발과 입구 경계 분리 확인 |
| 두 집 통로 | 치이카와 셀 x133–307, 동굴 셀 x370–550; 셀 간63px, 불투명 외곽 간약67px |
| 남향 접근 | 중앙 입구 하단에 문턱·커튼·소품 없음 |
| 형식·스타일 | 투명 외곽, 연갈색 바위, 따뜻한 중간 갈색 내부; 검은 후광·풀 패치·외부 그림자·문자·표식 없음 |
| 검수 한계 | 이미지 배율·공간 검수; 실제 입장·이동·가림은 통합 담당자 확인 범위 |

`05_clear_opening_review_4x.png`의 붉은 사각형은 위 82×84px 내부 여유 영역입니다. 붉은 선과 지면은 검수 이미지에만 있으며 최종 소품에는 포함하지 않았어요. 이번 작업에서 Godot 코드·씬·기존 원본·`generated/`는 변경하지 않았습니다.

## 로컬 검수 입력 SHA-256

| 파일 | 역할 | SHA-256 |
| --- | --- | --- |
| `../village_life_generated_v2/hachiware_cave_exterior.png` | 후광·좁은 문 FAIL 확인만 수행 | `2e09e42cf1fb9b0ac33c1d7aefc70c6ed9c9b2267ee82b6bd48ae9782c058c53` |
| `../idle_village_ground_20261104/ground_symbol_free_1440x810.png` | 로컬 색·실배율 비교 | `ce26432352586c0a429173c11f1d6606493fc6fa371da221d49cfa460749da32` |
| `../idle_chiikawa_home_20261104/chiikawa_home_174x138.png` | 두 집 크기·통로 비교 | `50b00255330cf4a7f8abe3a6368c527593665e775f33d1a519e7c60684d95467` |
| `../hachiware_actions_v2/frame_S.png` | 로컬 77px 하치와레 비교 | `a50cd87a64eacc5cffd4f1507f1ee6dcafe68ff2c47a59d622e2343e0e3b91bc` |
| `../chiikawa_user_sheet_v2/idle_S.png` | 로컬 77px 치이카와 비교 | `4cbdb352a0db1892ccfb4470069332acc842d3c6b914d597290506c5ad8986c6` |

## 후보 SHA-256

| 파일 | SHA-256 |
| --- | --- |
| `01_low_density_concept.png` | `a46490ee5353e1e722d4fcb6dfcf77b983ff449f954c5c7bef0c49abf098db1e` |
| `02_detail_concept.png` | `05de36874602e73614e98bdd6490b29345c9bf5434fec0e45baba67c8eef5372` |
| `03_cave_transparent_source.png` | `6ae55a30dcfa7d6e682be553418d7e5a3a262249efb9e153db0a44f4c50d44a7` |
| `hachiware_home_180x138.png` | `f22fc593286648de718267c314145206b405faa30165aa5aec58692cc140c4d5` |
| `04_exact_scale_comparison.png` | `89cd9d8746c1a73db6a2eb015fa84cc9c22a66d0f1aa6dccde8ce932f104f310` |
| `05_clear_opening_review_4x.png` | `1dcd40454a6a57ee1d0fb6139e8de6cfac689e25d525142ed122abf00abd13c9` |
