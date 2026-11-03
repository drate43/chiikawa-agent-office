# kurimanju 스티커 작업(sticker_work, reviewing) — Gemini 웹 후보 (2026-11-03)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 옮긴 것이 아닌 게임 재구성입니다.

이전 클립은 책을 든 공부 그림(`kurimanju_action_clips/kurimanju_v1_lesson/sheet.png`)을 재사용해서 스티커 자리와 맞지 않았습니다([점검](../../../../docs/PROP_DUPLICATION_AUDIT_2026-11-02.md)). 월드가 책상을 따로 그리므로 이 그림에는 **가구를 넣지 않았고** `furniture_in_art`도 켜지 않았습니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(버튼 표기 "Pro"), ego-browser 작업공간 `exam sticker 2 1103`. 생성 이미지는 화면 `img`를 canvas로 복사한 PNG(1024×1024)입니다.
- 입력: 공식 정면 `references/local/kurimanju/front_with_cup.png`와 쉬는 프레임(kurimanju_action_clips/kurimanju_v1_look_around/sheet.png frame 0)을 흰 배경에 나란히 합성한 `raw/kurimanju_ref.png`(`b1751c586aa6ca4c…`). 원본은 수정하지 않았습니다.
- 프롬프트: [PROMPT.txt](PROMPT.txt). 밝은 몸을 배경과 구분하려고 연두 배경(#C8F0C8)을 요청했고, 키포즈의 세로·가로 비율을 게임 그림과 같게 하라고 적었습니다.
- 판정: **80 (18 · 26 · 18 · 11 · 7) — 80점 기준 통과**. 치명 결함: 없음.

## 시도

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `raw/sticker_kurimanju_gemini_try1.png` | https://gemini.google.com/app/02a92937a9be32ab | 채택 | `a8a987453fb1ba7e…` |

## 구성과 후처리

- 프레임: ① 쉬는 프레임 그대로(픽셀 무변경) ② 스티커 시트에서 스티커 떼기 ③ 뗀 스티커를 얼굴 옆에 들어 보기 ④ ①과 같음. fps 2.0, loop. 쉬는 프레임: `kurimanju_action_clips/kurimanju_v1_look_around/sheet.png frame 0`.
- 키포즈: 가장자리에서 이어진 연두 배경(채널 차이 26 이하)과 배경에 닿은 연두빛 테두리 픽셀(2회)만 지웠고, 칠한 픽셀은 없습니다. 반쪽마다 가장 큰 알파 덩어리와 그 옆의 작은 조각(털 획 등)만 남겨 Gemini 별 표시를 뺐습니다. 하치와레 때 머리 폭 기준 배율로 몸이 세로로 커 보인 문제를 피하려고, **키포즈 전체 높이를 쉬는 프레임 높이(87px)에 맞춘 균일 배율**(0.2052, 0.2067)을 썼습니다. 발 바닥은 쉬는 프레임과 같은 y, 머리 꼭대기 15% 구간의 중심을 쉬는 프레임과 같은 x에 놓았습니다.
- `sheet.png`: 160px 4칸(640×160) `f996de122b65e98fcd6e0d4bdc8f6ebe37ffd718de133f6ae9d328fa52cc4dea`. `sheet_128.png`: 각 칸을 x,y 16..144로 자른 128px 4칸(512×128, 재표본 없음) `f633527a6e177703c70b98c5f3b78e3c9afeaa317936a06d7b7d7b13b7940419`.
- 런타임 연결: `../kurimanju_action_clips/sticker_work/sheet.png`를 `sheet_128.png`로 바꾸고 매니페스트를 새로 썼습니다. 이전 action.json은 `raw/previous_action.json`, 이전 시트 사본은 `../kurimanju_action_clips/sticker_work/sheet_prev_lesson.png`입니다(원래 시트 파일은 그대로 둠).

| 프레임 | bbox (160) | bbox (128) | 크롭으로 잘린 알파 픽셀 | 머리 ROI 폭(128, y35..70) |
| --- | --- | --- | --- | --- |
| 0 | 40,44,119,131 | 24,28,103,115 | 0 | 77 |
| 1 | 41,44,117,131 | 25,28,101,115 | 0 | 76 |
| 2 | 43,44,118,131 | 27,28,102,115 | 0 | 75 |
| 3 | 40,44,119,131 | 24,28,103,115 | 0 | 77 |

`display_scale` = 67.61 / 70.5 = 0.959007 입니다. 모몽가·쿠리만쥬는 `tests/test_momonga_kurimanju_scale_consistency.gd`와 같은 측정(머리 색 연속 구간, 160px 프레임 y48..104)으로 맞췄습니다(프레임별 [67, 70, 71, 71], 목표는 그 테스트의 67.61). 이전 클립은 0.93255172였습니다.

## 책상 위 미리보기

`desk_preview_1x.png`(게임 1배, 3배 확대본 `desk_preview_3x.png`): 실제 책상 그림을 `world_builder.gd`의 배치(서는 점 + (0,34), StickerDesk Rect(-36,-19,72,34))와 `mock_agent.gd`의 스프라이트 배율·발 기준(+2px)으로 합성했습니다. 맨 오른쪽은 이전 클립 1프레임입니다. 책상은 발보다 15px 아래(앞)에 따로 놓여 몸을 가리지 않고, 스티커 시트는 손에 들고 있어 책상과 떨어져 있어도 떠 보이지 않습니다. 네 프레임의 크기가 같아 쉬는 프레임과 동작 프레임 사이에 몸이 커지거나 줄지 않습니다.
`contact.png`: 어두운 배경 2배, 새 4프레임 + 이전 클립 1프레임.

## 평가 메모

- 좋은 점: 정체성 특징이 온전하고 ② 시트에서 스티커를 떼는 손이 보입니다.
- 감점: ③에서 시트가 흰 뒷면으로 바뀌어 빈 카드처럼 보이고, 든 스티커가 작습니다(동작 감점).

## 확인하지 못한 것

GUI에서의 실제 재생은 보지 않았습니다(헤드리스 테스트와 오프라인 합성만).

