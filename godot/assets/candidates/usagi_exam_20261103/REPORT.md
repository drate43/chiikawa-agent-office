# usagi 시험(qualification_exam, testing) — Gemini 웹 후보 (2026-11-03)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 옮긴 것이 아닌 게임 재구성입니다.

이전 클립은 책을 든 공부 그림(또는 소품 없는 임시 그림)을 재사용해서, 시험·스티커 자리에서 책을 읽는 것처럼 보였습니다([점검](../../../../docs/PROP_DUPLICATION_AUDIT_2026-11-02.md)). 월드가 책상을 따로 그리므로 이 그림에는 **가구를 넣지 않았고** `furniture_in_art`도 켜지 않았습니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(버튼 표기 "Pro"), ego-browser 작업공간 `exam sticker 1103`. 생성 이미지는 화면 `img`를 canvas로 복사한 PNG(1024×1024)입니다.
- 입력: 공식 정면 `references/local/usagi/front_official.png`와 기존 idle 1프레임을 흰 배경에 나란히 합성한 `raw/usagi_ref.png`(`b472908113f9bcaa…`). 원본은 수정하지 않았습니다.
- 프롬프트: [PROMPT.txt](PROMPT.txt). 흰 몸을 배경과 구분하려고 연두 배경(#C8F0C8)을 요청했습니다.
- 판정: **82 (16 · 26 · 22 · 11 · 7) — 80점 기준 통과**. 치명 결함: 없음.

## 시도

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `raw/exam_usagi_gemini_try1.png` | https://gemini.google.com/app/68135ac6d51974de | 채택 | `e3a788274c498384…` |

## 구성과 후처리

- 프레임: ① 기존 idle 그대로(픽셀 무변경) ② 클립보드에 끼운 시험지에 연필로 답 쓰기(시선 아래) ③ 연필 끝을 볼에 대고 생각하기 ④ 기존 idle 그대로. fps 2.0, loop.
- 키포즈: 가장자리에서 이어진 연두 배경(채널 차이 26 이하)과 배경에 닿은 연두빛 테두리 픽셀(2회)만 지웠고, 칠한 픽셀은 없습니다. 반쪽마다 가장 큰 알파 덩어리(와 그 안의 작은 조각)만 남겨 Gemini 별 표시를 뺐습니다. 머리 폭을 idle 머리 폭 60px(128 기준)에 맞춘 균일 배율(0.1449, 0.1456)이고, 발 바닥을 idle과 같은 y=130(160 셀)에, 머리 중심을 idle 몸 중심 x에 놓았습니다.
- `sheet.png`: 160px 4칸(640×160) `4f947ffc9f35ba7cd58efaa0bd1bd1e5096e2f2afde10c6a1fb3de503cfd69f1`. `sheet_128.png`: 각 칸을 x,y 16..144로 자른 128px 4칸(512×128, 재표본 없음) `55a84716e6c43efb58548db8f4c0189de67b713e5ddbc419dd3ff11517151206`.
- 런타임 연결: `../usagi_action_clips/qualification_exam/sheet.png`를 `sheet_128.png`로 교체했고, 이전 action.json은 `raw/previous_action.json`입니다(이전 시트가 그 폴더에 있었으면 `sheet_prev_*.png`로 남김).

| 프레임 | bbox (160) | bbox (128) | 크롭으로 잘린 알파 픽셀 | 머리 ROI 폭(128, y35..70) |
| --- | --- | --- | --- | --- |
| 0 | 48,45,114,133 | 32,29,98,117 | 0 | 58 |
| 1 | 51,43,111,130 | 35,27,95,114 | 0 | 60 |
| 2 | 51,42,111,130 | 35,26,95,114 | 0 | 60 |
| 3 | 48,45,114,133 | 32,29,98,117 | 0 | 58 |

`display_scale` = 65.676 / 59.0(중앙값) = 1.113153 입니다(같은 캐릭터 idle의 런타임 머리 폭에 맞춤).

## 책상 위 미리보기

`desk_preview_1x.png`(게임 1배, 3배 확대본 `desk_preview_3x.png`): 실제 책상 그림을 `world_builder.gd`의 배치(서는 점 + (0,34), ExamDesk Rect(-23,-12,46,21))와 `mock_agent.gd`의 스프라이트 배율·발 기준(+2px)으로 합성했습니다. 맨 오른쪽은 이전 클립 1프레임입니다. 책상은 발보다 22px 아래(앞)에 따로 놓여 캐릭터 몸을 가리지 않고, 소품(종이/스티커)은 캐릭터가 손에 들고 있어 책상과 떨어져 있어도 떠 보이지 않습니다.
`contact.png`: 어두운 배경 2배, 새 4프레임 + 이전 클립 1프레임.

## 평가 메모

- 좋은 점: 긴 귀와 분홍 귓속, 눈썹 선, 볼 홍조가 유지됩니다. 클립보드와 연필, ②의 집중한 표정 ③의 걱정하는 표정이 시험으로 읽힙니다.
- 감점: 시험지에 줄이 없는 빈 종이입니다. 키포즈 몸이 idle보다 조금 좁고 색이 옅습니다.

## 확인하지 못한 것

GUI에서의 실제 재생은 보지 않았습니다(헤드리스 테스트와 오프라인 합성만).

## 우사기 선택 순서 정리

`action_clips.gd`의 `_pick()`은 같은 behavior의 클립을 `index.json` 순서대로 고릅니다. `context_studying/exam.json`·`sticker.json`(작은 책상에서 쓰는 그림, `furniture_in_art: true`)이 `qualification_exam/`·`sticker_work/`보다 앞에 있어 새 클립이 뽑히지 않았으므로, `usagi_action_clips/index.json`에서 두 항목만 뺐습니다(매니페스트·시트 파일은 그대로 둠). 이제 testing → `clip_qualification_exam_S`, reviewing → `clip_sticker_work_S`이고 둘 다 가구 숨김이 꺼져 월드 책상이 보입니다. 공부(`context_studying/action.json`)는 그대로입니다. `tests/test_usagi_study_context.gd`가 이 선택과 가구 플래그를 확인합니다.
