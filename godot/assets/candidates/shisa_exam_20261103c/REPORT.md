# shisa 시험(qualification_exam, testing) — Gemini 웹 후보 (2026-11-03)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 옮긴 것이 아닌 게임 재구성입니다.

이전 클립은 책을 든 공부 그림(`shisa_action_clips/shisa_v1_study/sheet.png`)을 재사용해서 시험 자리와 맞지 않았습니다([점검](../../../../docs/PROP_DUPLICATION_AUDIT_2026-11-02.md)). 월드가 책상을 따로 그리므로 이 그림에는 **가구를 넣지 않았고** `furniture_in_art`도 켜지 않았습니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(버튼 표기 "Pro"), ego-browser 작업공간 `exam sticker 3 1103`. 생성 이미지는 화면 `img`를 canvas로 복사한 PNG(1024×1024)입니다.
- 입력: 공식 정면 참고 이미지가 `references/local/`에 없어 쉬는 프레임(shisa_action_clips/shisa_v1_look_around/sheet.png frame 3)만 흰 배경에 확대한 (지난 시험 시도의 도트 화풍을 피하려고 최근접 대신 부드러운 확대(LANCZOS) 사용) `raw/shisa_ref.png`(`8a1f981ff348afbb…`). 원본은 수정하지 않았습니다.
- 프롬프트: [PROMPT.txt](PROMPT.txt). 밝은 몸을 배경과 구분하려고 연두 배경(#C8F0C8)을 요청했고, 키포즈의 세로·가로 비율을 게임 그림과 같게 하라고 적었습니다.
- 판정: **81 (18 · 26 · 18 · 12 · 7) — 80점 기준 통과**. 치명 결함: 없음.

## 시도

| 원본 | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `../shisa_exam_20261103/raw/exam_shisa_gemini_try1.png`(지난 기록) | https://gemini.google.com/app/b7b5873d0b41a8a7 | 폐기 68 | `2ed2bcdce236fb72…` |
| `raw/exam_shisa_gemini_try3.png`(지난 기록의 try2 프롬프트 + 시험지 앞면 한 줄, 정면 참고 그림) | https://gemini.google.com/app/c1c44e2cbb7158f0 | 채택 81 | `0a4c7a0c51661d12…` |

## 구성과 후처리

- 프레임: ① 쉬는 프레임 그대로(픽셀 무변경) ② 클립보드에 끼운 시험지에 연필로 쓰기 ③ 연필 끝을 볼에 대고 생각하기 ④ ①과 같음. fps 2.0, loop. 쉬는 프레임: `shisa_action_clips/shisa_v1_look_around/sheet.png frame 3`.
- 키포즈: 가장자리에서 이어진 연두 배경(채널 차이 26 이하)과 배경에 닿은 연두빛 테두리 픽셀(2회)만 지웠고, 칠한 픽셀은 없습니다. 반쪽마다 가장 큰 알파 덩어리와 그 옆의 작은 조각(털 획 등)만 남겨 Gemini 별 표시를 뺐습니다. 하치와레 때 머리 폭 기준 배율로 몸이 세로로 커 보인 문제를 피하려고, **키포즈 전체 높이를 쉬는 프레임 높이(83px)에 맞춘 균일 배율**(0.2044, 0.2049)을 썼습니다. 발 바닥은 쉬는 프레임과 같은 y, 머리 꼭대기 15% 구간의 중심을 쉬는 프레임과 같은 x에 놓았습니다.
- `sheet.png`: 160px 4칸(640×160) `a6ebda646f7b3d5a2fe7b4b9f24a5c17e7b18eb1ddba2feed3aaa7c096b4bb78`. `sheet_128.png`: 각 칸을 x,y 16..144로 자른 128px 4칸(512×128, 재표본 없음) `fadd79e559bded08c9a152192ad1632f4658b1fde3d32a91bdd4a7386aad89d4`.
- 런타임 연결: `../shisa_action_clips/qualification_exam/sheet.png`를 `sheet_128.png`로 바꾸고 매니페스트를 새로 썼습니다. 이전 action.json은 `raw/previous_action.json`, 이전 시트 사본은 `../shisa_action_clips/qualification_exam/sheet_prev_study.png`입니다(원래 시트 파일은 그대로 둠). 시사의 testing은 그동안 `context_studying/exam.json`(쓰기 포즈 1프레임)을 골랐으므로 `shisa_action_clips/index.json`에서 그 항목만 뺐고(파일은 그대로 둠), `tests/test_shisa_study_context.gd`는 qualification_exam이 새 `clip_qualification_exam_S`를 고르는지 보도록 바꿨습니다.

| 프레임 | bbox (160) | bbox (128) | 크롭으로 잘린 알파 픽셀 | 머리 ROI 폭(128, y35..70) |
| --- | --- | --- | --- | --- |
| 0 | 30,47,129,130 | 14,31,113,114 | 0 | 97 |
| 1 | 33,47,126,130 | 17,31,110,114 | 0 | 93 |
| 2 | 32,47,126,130 | 16,31,110,114 | 0 | 94 |
| 3 | 30,47,129,130 | 14,31,113,114 | 0 | 97 |

`display_scale` = 89.59 / 95.5(중앙값) = 0.938115 입니다(같은 캐릭터 idle의 런타임 머리 폭 94.0px × 0.953088에 맞춤). 이전 클립은 0.946178였습니다.

## 책상 위 미리보기

`desk_preview_1x.png`(게임 1배, 3배 확대본 `desk_preview_3x.png`): 실제 책상 그림을 `world_builder.gd`의 배치(서는 점 + (0,34), ExamDesk Rect(-23,-12,46,21))와 `mock_agent.gd`의 스프라이트 배율·발 기준(+2px)으로 합성했습니다. 맨 오른쪽은 이전 클립 1프레임입니다. 책상은 발보다 22px 아래(앞)에 따로 놓여 몸을 가리지 않고, 시험지는 손에 들고 있어 책상과 떨어져 있어도 떠 보이지 않습니다. 네 프레임의 크기가 같아 쉬는 프레임과 동작 프레임 사이에 몸이 커지거나 줄지 않습니다.
`contact.png`: 어두운 배경 2배, 새 4프레임 + 이전 클립 1프레임.

## 평가 메모

- 좋은 점: 지난 시도(68점)의 도트 화풍과 찡그린 하트 눈썹이 사라지고 쉬는 프레임과 같은 매끈한 선·부드러운 하트 눈썹으로 그려졌습니다. ② 줄과 체크칸이 있는 시험지에 연필로 쓰기 ③ 연필을 볼에 대고 위를 보며 걱정하기가 분명합니다.
- 감점: ②에서 시험지가 클립보드에 끼워지지 않고 클립보드(회색 뒷면) 옆에 낱장으로 따로 있습니다(프롬프트 위반, 동작 감점). ③의 클립보드도 뒷면만 보입니다.

## 확인하지 못한 것

GUI에서의 실제 재생은 보지 않았습니다(헤드리스 테스트와 오프라인 합성만).

