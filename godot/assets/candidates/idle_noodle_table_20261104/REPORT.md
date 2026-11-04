# 그릇 없는 낮은 식사 상 후보 · 2026-11-04

**`noodle_table_empty_144x65.png` 한 안을 로컬 PoC 후보로 제안합니다.** 둥근 낮은 상판과 짧은 다리, 옅은 접지 그림자만 있는 독립 투명 소품이에요. 원작 특정 식사 장소를 재현한 공식 에셋이 아닌 게임 창작(`invented`, `distribution_allowed: false`)입니다.

## 입력과 제작 경계

기존 세 후보는 로컬에서 크기·색·그릇 중복 문제를 확인하는 용도로만 열었습니다. Gemini에는 기존 후보·스크린샷·스프라이트를 첨부하지 않았어요. 이미지 콘셉트 스킬은 참고 이미지 첨부를 필수로 요구하지 않아 텍스트만으로 진행했습니다. [에셋 경계](../../../../docs/ASSET_ARCHITECTURE.md)를 따르며 기존 원본은 수정하지 않았습니다.

| 기존 FAIL 확인 파일 | SHA-256 |
| --- | --- |
| `../ramen_booth_canon_20261029/scene.png` | `bc869a17caa1a285f3fb14f8ecb8d68ae3d7a8b143daccf243c21475d1be1354` |
| `../ramen_booth_20261029/scene.png` | `b662d62696ac093193b87febf729dad2ef337681547a5be789bac62d5d8a2f59` |
| `../village_life_generated_v1/noodle_counter.png` | `7fbe21ac125824ce87e49d5122f1e54fd511a5d955b1c05d3fb0267e12d39093` |

## 단계 게이트

① [Gemini 웹 Pro 작업 대화](https://gemini.google.com/app/27850a5b6e237c13)에서 저밀도 `01_low_density_concept.png`를 생성했습니다. 빈 상판·짧은 다리·옅은 나무색의 방향을 확인했어요.

② 텍스트 후속 지시로 `02_detail_concept.png`를 만들었습니다. 나뭇결과 선 대비를 낮추고 그림자를 좁히도록 요청했으며, 실제 결과는 첫 시안과 구성이 거의 같아 색·형태를 유지하는 방향으로 판단했습니다.

③ 새 Gemini 생성물 `02_detail_concept.png`만 내장 이미지 편집 도구에 넣어 투명 소품으로 추출했습니다. `03_table_transparent_source.png`에는 빈 상판과 다리, 다리 바로 아래의 작은 반투명 접지 그림자만 남아 있어요. Gemini 생성은 2회 모두 성공했고 할당량 오류는 없었습니다. 투명 추출은 1회예요.

④ 원본 알파 16 초과 경계 `(136,164)–(1721,664)`를 추출해 144×65px 셀의 `(2,2)–(142,63)`에 맞췄습니다. 목표 표시 크기에 맞춰 가로·세로를 각각 리샘플링했으며 원본은 별도로 보존했어요.

## 1× 검수와 인계

| 항목 | 결과 |
| --- | --- |
| 최종 파일 | `noodle_table_empty_144x65.png`, PNG RGBA |
| 크기·알파 | 144×65px, 알파 0–255, 외곽과 다리 사이 투명 |
| 표시 원점 | `(783,440)`; 셀 rect x783–927/y440–505 |
| 주민 발 | eating goal `(855,510)`; 상 셀 하단보다 5px 남쪽 |
| 배치 순서 | 지면 → 식사 상 → 식사 주민·이름 |
| 상판 | 완전히 비어 있음; 그릇·김·주전자·젓가락·식기·음식 없음 |
| 외형 | 옅은 나무색 수채, 부드러운 갈색 선, 짧은 다리, 국소 접지 그림자 |
| 제외 요소 | 천막·노점 벽·풀 바탕·후광·큰 그림자·문자·생성 표식 없음 |
| 검수 한계 | 이미지 합성 검수; 실제 행동·이동·GUI 가림은 통합 담당자 범위 |

`04_exact_scale_comparison.png`는 새 지면·두 집·식사 상·식사 주민을 합친 1440×810 검수 이미지입니다. `05_empty_and_eating_1x.png`에서는 빈 상과 식사 중 모습을 같은 배율로 비교했어요. 식사 주민이 가진 라멘 그릇 하나만 보이고 상판은 주민 뒤에서 양옆으로 읽힙니다.

로컬 비교에 사용한 식사 프레임은 `../chiikawa_actions_gpt_v1/everyday/eating_S_0.png`이며 SHA-256은 `292883538f29991ddcd7070c18aed1f629bbaa2c0dc09945ef3ce2224a7163c1`입니다. 불투명 경계 `(13,4)–(114,114)`를 71×77px로 맞춰 주민 발을 y510에 놓았습니다. 지면과 두 집의 출처·해시는 각각 [지면 기록](../idle_village_ground_20261104/REPORT.md), [치이카와 집 기록](../idle_chiikawa_home_20261104/REPORT.md), [하치와레 집 기록](../idle_hachiware_home_20261104/REPORT.md)을 따릅니다.

비교 이미지의 지면·집·캐릭터는 최종 상 PNG에 포함하지 않았어요. 이번 작업에서는 Godot 코드·씬·기존 원본·`generated/`를 변경하지 않았습니다.

## 후보 SHA-256

| 파일 | SHA-256 |
| --- | --- |
| `01_low_density_concept.png` | `241febf6e3eccc70c7767fde68d81cb88156d7e13aa1ef73b12a3875dd5e1d81` |
| `02_detail_concept.png` | `3bcf81f217e7a80fc2cefb462092cd5bdd78928286bdd9c69c336496f255f285` |
| `03_table_transparent_source.png` | `af315b672a79aa6b2958733004c1510b97ee89446ab9b17a7dc4c77cd5f53f26` |
| `noodle_table_empty_144x65.png` | `453a757541dbddd36e0a69573ad101c834ef45b31ffedd3db770ded2d55b7db5` |
| `04_exact_scale_comparison.png` | `d5862a88fb902e5d6ac95d8c965290641826a0e71050b46cb7b93e7a5e3e8446` |
| `05_empty_and_eating_1x.png` | `dd0101db6af79b30fd7d344a4d8e455148ed053c48cd7a72c597e47e66ee6efb` |
