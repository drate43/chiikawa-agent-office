# V25 쿠리만쥬에게 커피를 가져다주는 시사 — Gemini 웹 후보 (2026-10-31)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 그대로 옮긴 것이 아닌 게임 재구성입니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(화면 표기 "Pro", 메뉴 체크 확인), 사용자 로그인 계정, ego-browser 헤드리스 조작. 생성 이미지는 화면 `img`(blob)를 canvas로 복사한 PNG입니다(알파 255, 흰 불투명 배경).
- 프롬프트: [PROMPT.txt](PROMPT.txt) (이전 시도: [PROMPT_try1.txt](PROMPT_try1.txt))
- 판정 기준: [시각 점수](../../../../docs/SPRITE_VISUAL_SCORING.md) 항목. 연결 기준은 사용자 지시로 85점 → 80점(정식 통과) → 75~79점 조건부 통과(핵심 특징 일치 + 치명 결함 없음)로 낮췄습니다.
- 판정: **79 (18 · 24 · 18 · 12 · 7) — 75~79점 조건부 통과**

## 입력 (원본은 수정하지 않음, 업로드용으로 흰 배경에 합성한 복사본을 올림)

| 원본 | 원본 SHA-256 | 업로드 복사본 SHA-256 |
| --- | --- | --- |
| `art/runtime_references/20261029/shisa-idle-S.png` (4배 확대) | `5bd72195b25fab43…` | `4ac2fd44c757cd4f…` |
| `godot/assets/candidates/shisa_front_poc/official_front_source_rgba.png` | `a29db923dcf76343…` | `b4e4ba5ad3e65645…` |

## 시도

| 원본 PNG(`raw/`) | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `v25_shisa_gemini_try1_rejected.png` | https://gemini.google.com/app/34589eab386005c5 | 미채택 79점: 2프레임 컵이 입 앞이라 마시는 것처럼 읽히고, 3프레임 한쪽 팔만 보임 | `9de8d6214d6dc5e2…` |
| `v25_shisa_gemini_try2.png` | https://gemini.google.com/app/18dccccd21b2813a | 채택 | `9d6597ab741f418a…` |

## 후처리

`sheet.png`(160×4, 한 줄 4프레임), `frame_00~03.png`, `contact.png`(왼쪽은 기준 정면, 아래 줄은 60px), `loop.gif`, `frame_metrics.json`. 셀 테두리에서 흰색(RGB 최소값 212 이상)만 채워 투명하게 만들고, 가장 큰 알파 덩어리만 남겨 워터마크와 부스러기를 지웠습니다. 칠한 픽셀은 없습니다. 클립 하나에 균일 배율 하나만 쓰며, 1프레임의 머리 폭(그림 위 45% 구간의 최대 폭)을 기준 시트 `../../../../art/runtime_references/20261029/shisa-idle-S.png`에 맞췄습니다. 발 기준선 y=130, 머리 중심 x=80입니다. 측정값: 배율 0.1995, 프레임 간 머리 폭 편차 4.2%, 셀 가장자리 닿음 없음, 떼어낸 픽셀 0.

## 평가 메모

감점 사유: 팔이 닫힌 팔 모양이 아니라 몸 위의 선으로 그려짐(신체), 내미는 동작이 작아 4프레임 차이가 약함(포즈), 60px에서 컵은 보이지만 '건네기'는 약함. 핵심 특징(주황 갈기·눈썹 무늬·귀 2개·크림색 몸)은 기준 정면과 일치하고 치명 결함은 없음. 컵은 머그이며 `shisa_v1_serve`(보수 그림)를 쓰지 않음.

## 확인하지 못한 것

GUI 화면에서 연출이 읽히는지는 보지 않았습니다. 헤드리스 테스트(`test_world_event_expansion.gd`)로 시트 로드·4프레임 재생·복원만 확인했습니다.
