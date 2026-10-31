# 치이카와 waking_up(잠에서 깨기) 정면 4프레임 — Gemini 웹 후보 (2026-10-31)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 그대로 옮긴 것이 아닌 게임 재구성입니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(화면 표기 "Pro", 메뉴 체크 확인), 사용자 로그인 계정, ego-browser 헤드리스 조작. 생성 이미지는 화면 `img`(blob)를 canvas로 복사한 PNG입니다(알파 255, 흰 불투명 배경).
- 프롬프트: [PROMPT.txt](PROMPT.txt)
- 판정 기준: [시각 점수](../../../../docs/SPRITE_VISUAL_SCORING.md) 항목. 연결 기준은 사용자 지시로 85점 → 80점(정식 통과) → 75~79점 조건부 통과(핵심 특징 일치 + 치명 결함 없음)로 낮췄습니다.
- 판정: **84 (18 · 27 · 20 · 12 · 7) — 80점 기준 통과**

## 입력 (원본은 수정하지 않음, 업로드용으로 흰 배경에 합성한 복사본을 올림)

| 원본 | 원본 SHA-256 | 업로드 복사본 SHA-256 |
| --- | --- | --- |
| `art/characters/chiikawa/ambient_sing_20261029/raw/sing_2x2_source.png` | `a5a4824499a6e564…` | `052d4e711a5c176f…` |
| `references/local/chiikawa/front_official.png` | `cf4f830525e8efe6…` | `154a08b15269582c…` |

## 시도

| 원본 PNG(`raw/`) | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `waking_up_chiikawa_gemini_try1.png` | https://gemini.google.com/app/b5bb5da201c31ba5 | 채택 | `e56fb771cff91aef…` |

## 후처리

`sheet.png`(160×4, 한 줄 4프레임), `frame_00~03.png`, `contact.png`(왼쪽은 기준 정면, 아래 줄은 60px), `loop.gif`, `frame_metrics.json`. 셀 테두리에서 흰색(RGB 최소값 212 이상)만 채워 투명하게 만들고, 가장 큰 알파 덩어리만 남겨 워터마크와 부스러기를 지웠습니다. 칠한 픽셀은 없습니다. 클립 하나에 균일 배율 하나만 쓰며, 1프레임의 머리 폭(그림 위 45% 구간의 최대 폭)을 기준 시트 `../ambient_chiikawa_sing_20261029/sheet.png`에 맞췄습니다. 발 기준선 y=130, 머리 중심 x=80입니다. 측정값: 배율 0.2188, 프레임 간 머리 폭 편차 0.3%, 셀 가장자리 닿음 없음, 떼어낸 픽셀 0.

## 평가 메모

감은 눈 → 한쪽 눈 비비기 → 반쯤 뜬 눈 → 완전히 뜬 눈. 눈 비비는 팔이 볼 앞에서 잘 읽힘. **런타임 연결 안 함**: `waking_up` 동작은 캐릭터별 `<캐릭터>_action_clips/index.json`과 `action.json`을 추가·수정해야 붙는데, 이번 작업 범위에서 기존 에셋 인덱스 수정이 금지라 후보로만 둡니다.

## 확인하지 못한 것

런타임에 연결하지 않았으므로 게임 안 재생·배율은 확인하지 않았습니다. GUI도 보지 않았습니다.
