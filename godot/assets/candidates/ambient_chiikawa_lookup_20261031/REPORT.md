# V29 밤에 공부하다 고개를 드는 치이카와 — Gemini 웹 후보 (2026-10-31)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 그대로 옮긴 것이 아닌 게임 재구성입니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(화면 표기 "Pro", 메뉴 체크 확인), 사용자 로그인 계정, ego-browser 헤드리스 조작. 생성 이미지는 화면 `img`(blob)를 canvas로 복사한 PNG입니다(알파 255, 흰 불투명 배경).
- 프롬프트: [PROMPT.txt](PROMPT.txt) (이전 시도: [PROMPT_try1_2.txt](PROMPT_try1_2.txt))
- 판정 기준: [시각 점수](../../../../docs/SPRITE_VISUAL_SCORING.md) 항목. 연결 기준은 사용자 지시로 85점 → 80점(정식 통과) → 75~79점 조건부 통과(핵심 특징 일치 + 치명 결함 없음)로 낮췄습니다.
- 판정: **83 (18 · 27 · 19 · 12 · 7) — 80점 기준 통과**

## 입력 (원본은 수정하지 않음, 업로드용으로 흰 배경에 합성한 복사본을 올림)

| 원본 | 원본 SHA-256 | 업로드 복사본 SHA-256 |
| --- | --- | --- |
| `art/characters/chiikawa/ambient_sing_20261029/raw/sing_2x2_source.png` | `a5a4824499a6e564…` | `052d4e711a5c176f…` |
| `references/local/chiikawa/front_official.png` | `cf4f830525e8efe6…` | `154a08b15269582c…` |

## 시도

| 원본 PNG(`raw/`) | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `v29_chiikawa_gemini_try1_offprompt.png` | https://gemini.google.com/app/2f324eb7aed18def | 프롬프트 붙여넣기 실패로 지시 없이 생성된 무관한 스티커 시트(4×3). 사용 불가 | `7b0c5d1e6f684a49…` |
| `v29_chiikawa_gemini_try2_rejected.png` | https://gemini.google.com/app/59973c2f0896012b | 미채택 79점: 고개를 드는 변화가 거의 안 읽힘 | `1e61695238d5b622…` |
| `v29_chiikawa_gemini_try3.png` | https://gemini.google.com/app/f6527f4c2bc8a975 | 채택 | `d91a83c85b1e8c7a…` |

## 후처리

`sheet.png`(160×4, 한 줄 4프레임), `frame_00~03.png`, `contact.png`(왼쪽은 기준 정면, 아래 줄은 60px), `loop.gif`, `frame_metrics.json`. 셀 테두리에서 흰색(RGB 최소값 212 이상)만 채워 투명하게 만들고, 가장 큰 알파 덩어리만 남겨 워터마크와 부스러기를 지웠습니다. 칠한 픽셀은 없습니다. 클립 하나에 균일 배율 하나만 쓰며, 1프레임의 머리 폭(그림 위 45% 구간의 최대 폭)을 기준 시트 `../ambient_chiikawa_sing_20261029/sheet.png`에 맞췄습니다. 발 기준선 y=130, 머리 중심 x=80입니다. 측정값: 배율 0.2188, 프레임 간 머리 폭 편차 0.6%, 셀 가장자리 닿음 없음, 떼어낸 픽셀 0.

## 평가 메모

책을 내려다보는 눈(1·4) → 위·옆을 보는 눈과 '오' 입(3)으로 듣는 순간을 표현. 머리 자체가 기울지는 않아 60px에서는 눈 변화로만 읽힘. 책 그림이라 공부(planning) 그림과 혼동될 수 있어 공부 구역 밖 hamlet·무세션일 때만 씀.

## 확인하지 못한 것

GUI 화면에서 연출이 읽히는지는 보지 않았습니다. 헤드리스 테스트(`test_world_event_expansion.gd`)로 시트 로드·4프레임 재생·복원만 확인했습니다.
