# V26 모몽가의 심부름 명령 — Gemini 웹 후보 (2026-10-31)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 그대로 옮긴 것이 아닌 게임 재구성입니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(화면 표기 "Pro", 메뉴 체크 확인), 사용자 로그인 계정, ego-browser 헤드리스 조작. 생성 이미지는 화면 `img`(blob)를 canvas로 복사한 PNG입니다(알파 255, 흰 불투명 배경).
- 프롬프트: [PROMPT.txt](PROMPT.txt) (이전 시도: [PROMPT_try1.txt](PROMPT_try1.txt))
- 판정 기준: [시각 점수](../../../../docs/SPRITE_VISUAL_SCORING.md) 항목. 연결 기준은 사용자 지시로 85점 → 80점(정식 통과) → 75~79점 조건부 통과(핵심 특징 일치 + 치명 결함 없음)로 낮췄습니다.
- 판정: **85 (18 · 26 · 21 · 12 · 8) — 80점 기준 통과**

## 입력 (원본은 수정하지 않음, 업로드용으로 흰 배경에 합성한 복사본을 올림)

| 원본 | 원본 SHA-256 | 업로드 복사본 SHA-256 |
| --- | --- | --- |
| `art/runtime_references/20261029/momonga-idle-S.png` (4배 확대) | `db6764ce08f383ee…` | `0a374b7aaf8e9828…` |
| `references/local/momonga/front_anime_atlas.png` | `c04dc33ef3bd0569…` | `90d9441f68182067…` |

## 시도

| 원본 PNG(`raw/`) | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `v26_momonga_gemini_try1_rejected.png` | https://gemini.google.com/app/2c67973656c7d310 | 미채택 78점: 꼬리가 프레임마다 좌우로 바뀌어 재생 시 튐 | `37cfb62ce67d1c0a…` |
| `v26_momonga_gemini_try2.png` | https://gemini.google.com/app/cf21a2fca192a5dc | 채택 | `3ed532c0ad813008…` |

## 후처리

`sheet.png`(160×4, 한 줄 4프레임), `frame_00~03.png`, `contact.png`(왼쪽은 기준 정면, 아래 줄은 60px), `loop.gif`, `frame_metrics.json`. 셀 테두리에서 흰색(RGB 최소값 212 이상)만 채워 투명하게 만들고, 가장 큰 알파 덩어리만 남겨 워터마크와 부스러기를 지웠습니다. 칠한 픽셀은 없습니다. 열린 털 선 때문에 `GAP=12 METRIC=nonblue`로 처리했습니다. 클립 하나에 균일 배율 하나만 쓰며, 1프레임의 머리 폭(그림 위 45% 구간의 최대 폭)을 기준 시트 `../../../../art/runtime_references/20261029/momonga-idle-S.png`에 맞췄습니다. 발 기준선 y=130, 머리 중심 x=80입니다. 측정값: 배율 0.1868, 프레임 간 머리 폭 편차 4.5%, 셀 가장자리 닿음 없음, 떼어낸 픽셀 0.

## 평가 메모

모몽가 원래 디자인의 볼 털 선 때문에 외곽이 열려 있어 일반 배경 지우기는 몸 안까지 지워짐. 12px 이하 틈을 막고 배경을 채운 뒤 막은 폭만큼 흰 테두리를 벗기는 방식(GAP=12)으로 처리했고, 털 선 사이에 작은 흰 쐐기가 남음. 꼬리는 런타임 정면(화면 왼쪽)과 반대인 화면 오른쪽에 있음. 머리 폭은 파란 꼬리를 뺀 폭(METRIC=nonblue).

## 확인하지 못한 것

GUI 화면에서 연출이 읽히는지는 보지 않았습니다. 헤드리스 테스트(`test_world_event_expansion.gd`)로 시트 로드·4프레임 재생·복원만 확인했습니다.
