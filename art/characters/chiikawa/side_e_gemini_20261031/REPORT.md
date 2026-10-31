# Gemini 웹 E 걷기 첫 프레임 시험 (2026-10-31)

`agy` CLI가 응답하지 않아 ego-browser로 Gemini 웹(`3.1 Pro`, 로그인 계정 Pro)을 썼습니다. 입력은 86점 E 정지 후보 `../side_e_righton_20261027/e_idle_v1_candidate.png`와 공식 극장판 측면 크롭 `references/local/chiikawa/film_op_2026_14s_chiikawa_E_crop.png`, 지시문은 [PROMPT_WALK_F1.txt](PROMPT_WALK_F1.txt)(이전 시도와 동일)입니다.

| 출력 | SHA-256 | 판정 |
| --- | --- | --- |
| `e_walk_f1_gemini_v1.png` (765×1024, 화면 렌더 복사본) | `646aa81b20abb645f473c83269afcf8e5b25c77d3800e41509873c55ac3f46ab` | **미채점, 반입 보류**. 육안: 오른쪽 방향·귀 2개·눈 1개·두 발의 앞뒤 간격은 보입니다. 하지만 ① 알파가 모두 255인 흰 불투명 배경, ② 오른쪽 하단에 Gemini 워터마크 흔적, ③ 몸이 정지 후보보다 둥글고 얼굴 쪽 팔이 하나 더 보이는 점, ④ 60px 가독성 미확인입니다. |

[85점 기준](../../../../docs/SPRITE_VISUAL_SCORING.md)의 채점과 60px 비교는 하지 않았고, 런타임에 등록하지 않았습니다. 이전 GPT 후보와 달리 귀가 세 개로 늘지 않았고 몸 중앙 얼룩도 없다는 점이 다음 시험의 근거입니다.
