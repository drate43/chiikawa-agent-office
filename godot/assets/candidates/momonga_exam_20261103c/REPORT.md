# momonga 시험(qualification_exam, testing) — Gemini 웹 후보 (2026-11-03)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 옮긴 것이 아닌 게임 재구성입니다.

이전 클립은 소품 없는 둘러보기 그림(`momonga_action_clips/momonga_v1_look_around/sheet.png`)을 재사용해서 시험 자리와 맞지 않았습니다([점검](../../../../docs/PROP_DUPLICATION_AUDIT_2026-11-02.md)). 월드가 책상을 따로 그리므로 이 그림에는 **가구를 넣지 않았고** `furniture_in_art`도 켜지 않았습니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(버튼 표기 "Pro"), ego-browser 작업공간 `exam sticker 3 1103`. 생성 이미지는 화면 `img`를 canvas로 복사한 PNG(1024×1024)입니다.
- 입력: 공식 정면 `references/local/momonga/marudai_chara_img04.png`와 쉬는 프레임(momonga_action_clips/momonga_v1_tail/sheet.png frame 3)을 흰 배경에 나란히 합성한 `raw/momonga_ref.png`(`652f63075a9c3c84…`). 원본은 수정하지 않았습니다.
- 프롬프트: [PROMPT.txt](PROMPT.txt). 흰 몸을 배경과 구분하려고 연두 배경(#C8F0C8)을 요청했고, 키포즈의 세로·가로 비율을 게임 그림과 같게 하라고 적었습니다.
- 판정: **80 (17 · 26 · 19 · 11 · 7) — 80점 기준 통과(경계값)**. 치명 결함: 없음.

## 시도

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `../momonga_exam_20261103/raw/exam_momonga_gemini_try1.png`(지난 기록) | https://gemini.google.com/app/7ff396462c09f50f | 폐기 78 | `ea2c44f51dfb78db…` |
| `raw/exam_momonga_gemini_try3.png`(지난 기록의 try2 프롬프트) | https://gemini.google.com/app/21f893e7a2b10767 | 채택 80 | `0a7219823c30d3c3…` |
| `raw/exam_momonga_gemini_try4.png`(종이 앞면 강조) | https://gemini.google.com/app/ca097dfbb84ef9eb | 폐기 74 (17 · 24 · 21 · 6 · 6): 시험지는 보이지만 도트(픽셀) 화풍으로 그려져 선·색과 60px 가독성 감점 | `c58bff1d48bd1a4c…` |

## 구성과 후처리

- 프레임: ① 쉬는 프레임 그대로(픽셀 무변경) ② 클립보드에 끼운 시험지에 연필로 쓰기 ③ 연필 끝을 볼에 대고 생각하기 ④ ①과 같음. fps 2.0, loop. 쉬는 프레임: `momonga_action_clips/momonga_v1_tail/sheet.png frame 3`. 모몽가 idle 0번은 크기 테스트 측정에서 얼굴 폭이 유독 좁게 잡혀(59, 나머지 65~69) 클립 전체가 idle보다 커지므로 3번을 썼습니다.
- 키포즈: 가장자리에서 이어진 연두 배경(채널 차이 26 이하)과 배경에 닿은 연두빛 테두리 픽셀(2회)만 지웠고, 칠한 픽셀은 없습니다. 반쪽마다 가장 큰 알파 덩어리와 그 옆의 작은 조각(털 획 등)만 남겨 Gemini 별 표시를 뺐습니다. 하치와레 때 머리 폭 기준 배율로 몸이 세로로 커 보인 문제를 피하려고, **키포즈 전체 높이를 쉬는 프레임 높이(88px)에 맞춘 균일 배율**(0.1909, 0.1905)을 썼습니다. 발 바닥은 쉬는 프레임과 같은 y, 머리 꼭대기 15% 구간의 중심을 쉬는 프레임과 같은 x에 놓았습니다.
- `sheet.png`: 160px 4칸(640×160) `fce05eb69eda1d7eb8dd7cc15d273d9affe9d9157ebd4900792c445eaf065163`. `sheet_128.png`: 각 칸을 x,y 16..144로 자른 128px 4칸(512×128, 재표본 없음) `62fd34e651a99ec7817ef71f0ee438e905194ac398f197884c706632fd8bd74f`.
- 런타임 연결: `../momonga_action_clips/qualification_exam/sheet.png`를 `sheet_128.png`로 바꾸고 매니페스트를 새로 썼습니다. 이전 action.json은 `raw/previous_action.json`, 이전 시트 사본은 `../momonga_action_clips/qualification_exam/sheet_prev_look_around.png`입니다(원래 시트 파일은 그대로 둠). 모몽가의 testing은 그동안 `context_studying/exam.json`(공부 그림)을 골랐으므로 `momonga_action_clips/index.json`에서 그 항목만 뺐고(파일은 그대로 둠), `tests/test_momonga_kurimanju_scale_consistency.gd`의 클립 수를 92에서 90으로 바꿨습니다.

| 프레임 | bbox (160) | bbox (128) | 크롭으로 잘린 알파 픽셀 | 머리 ROI 폭(128, y35..70) |
| --- | --- | --- | --- | --- |
| 0 | 35,43,125,131 | 19,27,109,115 | 0 | 85 |
| 1 | 43,43,129,131 | 27,27,113,115 | 0 | 84 |
| 2 | 42,43,124,131 | 26,27,108,115 | 0 | 77 |
| 3 | 35,43,125,131 | 19,27,109,115 | 0 | 85 |

`display_scale` = 59.675 / 61.0 = 0.978279 입니다. 모몽가·쿠리만쥬는 `tests/test_momonga_kurimanju_scale_consistency.gd`와 같은 측정(머리 색 연속 구간, 160px 프레임 y48..104)으로 맞췄습니다(프레임별 [55, 56, 66, 66], 목표는 그 테스트의 59.675). 이전 클립은 1.10509259였습니다.

## 책상 위 미리보기

`desk_preview_1x.png`(게임 1배, 3배 확대본 `desk_preview_3x.png`): 실제 책상 그림을 `world_builder.gd`의 배치(서는 점 + (0,34), ExamDesk Rect(-23,-12,46,21))와 `mock_agent.gd`의 스프라이트 배율·발 기준(+2px)으로 합성했습니다. 맨 오른쪽은 이전 클립 1프레임입니다. 책상은 발보다 22px 아래(앞)에 따로 놓여 몸을 가리지 않고, 시험지는 손에 들고 있어 책상과 떨어져 있어도 떠 보이지 않습니다. 네 프레임의 크기가 같아 쉬는 프레임과 동작 프레임 사이에 몸이 커지거나 줄지 않습니다.
`contact.png`: 어두운 배경 2배, 새 4프레임 + 이전 클립 1프레임.

## 평가 메모

- 좋은 점: 지난 시도(78점)의 폐기 원인이던 꼬리 색이 idle과 같은 연하늘로 맞춰졌고, 큰 귀·하늘색 귓속·코·볼 홍조가 유지됩니다. ② 클립보드를 들고 연필로 쓰려는 자세 ③ 연필을 볼에 대고 걱정하는 얼굴이 시험으로 읽힙니다.
- 감점: 클립보드가 갈색 뒷면만 보여 시험지가 안 보이고, ②에서 연필 끝이 종이에 닿지 않아 "쓰기"가 약합니다(동작 감점). 쉬는 프레임(idle 3번)은 꼬리를 안고 눈을 감은 그림이라 동작 프레임과 표정 차이가 큽니다.

## 확인하지 못한 것

GUI에서의 실제 재생은 보지 않았습니다(헤드리스 테스트와 오프라인 합성만).

