# 공식 극장판 장면 기반 E 측면 정지 컷 시험

2026-10-27. [공식 극장판 오프닝 약 0:14](https://www.youtube.com/watch?v=Tz7hdJ5wsyY&t=14s)에서 오른쪽을 향한 치이카와의 한쪽 눈·두 발·꼬리를 직접 확인했습니다. 전체 캡처와 부분 크롭의 경로·해시는 [참고 자료 목록](../../../../references/chiikawa_reference_catalog.md)에 기록했습니다. 크롭은 생성 참고용 파생 이미지이며 원본 영상의 승인된 게임 에셋이 아닙니다.

입력은 `references/local/chiikawa/film_op_2026_14s_chiikawa_E_crop.png`(SHA-256 `7cd2bdff594e8eca2c1125b59b2c99bcfb32d47f0d9d8aeacf7e69d616efee05`)와 기존 88점 정면 후보 `art/characters/chiikawa/front_movie_2026/front_v2_candidate.png`(SHA-256 `37801eaeef509819c6ed98885aace352865150b1f5835ff3e6f4b1f1c502e998`)입니다. 전자는 방향·발·꼬리 형태, 후자는 캐릭터 동일성과 선·색 참고로 구분했습니다. 전체 생성 지시는 [PROMPT.txt](PROMPT.txt)에 있습니다.

| 출력 | SHA-256 | 판정 |
| --- | --- | --- |
| `e_idle_v1_rejected.png` | `2c91478dd4b755f4b521488fcf393c02aff973e91298214a6ed1ea3ecfeaa3d6` | **75점, 반려**: 동일성 15/20, 신체 연결 20/30, 방향·포즈 23/25, 선·색 9/15, 60px 가독성 8/10. 한쪽 눈과 방향은 읽히지만 뒤쪽 꼬리 위에 열린 C형 끝선이 생기고, 정면 기준보다 몸통이 길어졌으며, 두 귀가 지나치게 벌어졌습니다. |

`e_idle_60px_comparison.png`는 공식 장면 크롭·기존 정면·새 E 후보를 불투명 영역 높이 60px로 맞춘 검수용 파생 이미지입니다. 공식 장면에서 실제로 보인 것은 이동 중 한 프레임이므로 이를 90도 정지 자세 전체나 보행 루프로 승인하지 않습니다. 생성 후보는 런타임·`generated/`에 등록하지 않았습니다. 같은 입력으로 금지 문구만 바꾼 전체 재생성은 진행하지 않습니다.
