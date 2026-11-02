# 하치와레 열매 채집(gathering) — Gemini 웹 후보 (2026-11-02)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 열매 채집은 원작 장면을 확인한 행동이 아닌 게임 재구성(`invented / game_reconstruction`)입니다.

기존 `hachiware_action_clips/gathering`은 v1 `hachi/look-around`(두리번거리기) 임시 그림이라 채집으로 읽히지 않았습니다. 다른 5명의 GPT 채집 후보와 같은 형식(같은 캐릭터 idle → 키포즈 → 키포즈 → idle 복귀, 128px 4프레임, fps 2.5, loop)으로 바꿨습니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`, ego-browser(작업공간 `hachiware gathering 1102`). 생성 이미지는 화면 `img`를 canvas로 복사한 PNG(1024×1024)입니다.
- 입력: 공식 정면 `references/local/hachiware/front_official.png`(SHA-256 `33f1d048e98dc653…`)와 기존 정지 그림 `hachiware_action_clips/idle/sheet.png`(`ce6c035e1c7c8113…`)를 흰 배경에 나란히 합성한 `raw/hachiware_ref.png`(`9bf284dfacfb6214…`)를 올렸습니다. 원본은 수정하지 않았습니다.
- 프롬프트: [PROMPT.txt](PROMPT.txt) (try1은 `raw/PROMPT_try1.txt`). 흰 몸을 배경과 구분하려고 연두 배경을 요청했습니다.
- 판정: **81 (16 · 25 · 21 · 12 · 7) — 80점 기준 통과**. 치명 결함 없음.

## 시도

| 원본 | 대화 URL | 결과 |
| --- | --- | --- |
| `raw/gathering_hachiware_gemini_try1.png` | https://gemini.google.com/app/1976c1e09ad8959e | 폐기: 수풀이 커서 캐릭터 머리 폭을 맞추면 수풀 포함 폭이 143px로 128px 칸을 넘음 |
| `raw/gathering_hachiware_gemini_try2.png` | https://gemini.google.com/app/774e1b92ae233547 | 채택: 수풀을 몸 절반 폭으로 붙여 달라고 명시 |

## 구성과 후처리

- 프레임: ① 기존 idle 그대로(픽셀 무변경) ② 수풀의 열매를 한 손으로 따기 ③ 딴 열매를 두 손으로 가슴 앞에 들기 ④ 기존 idle 그대로.
- 키포즈: 연두 배경만 가장자리에서 지웠습니다(배경색과 채널 차이 26 이하). 칠한 픽셀은 없습니다. 머리 폭(그림 위 40% 구간 최대 폭)을 idle 머리 폭 81px에 맞춘 균일 배율(0.2832, 0.2803)이고, 발 바닥(수풀 제외)을 idle과 같은 y=130(160 셀)에 놓았습니다. 수풀 포함 전체가 칸 안에 들어가도록 가로 위치만 옮겼습니다.
- `sheet.png`: 160px 4칸(640×160). `sheet_128.png`: 각 칸을 x,y 16..144로 자른 128px 4칸(512×128, 재표본 없음). 잘려 나간 부분의 알파는 모든 프레임에서 0입니다.
- 런타임 연결: `../hachiware_action_clips/gathering/sheet.png`를 `sheet_128.png`로 교체했고, 이전 그림은 같은 폴더에 `sheet_v1_lookaround.png`로 남겼습니다. 이전 action.json은 `raw/previous_action_v1_lookaround.json`입니다.

| 프레임 | bbox (160) | bbox (128) | 크롭으로 잘린 알파 픽셀 | 머리 ROI 폭(128, y35..70) |
| --- | --- | --- | --- | --- |
| 0 idle | 40,45–122,131 | 24,29–106,115 | 0 | 82 |
| 1 따기 | 20,33–136,137 | 4,17–120,121 | 0 | 81 |
| 2 들기 | 20,34–130,137 | 4,18–114,121 | 0 | 81 |
| 3 idle | 40,45–122,131 | 24,29–106,115 | 0 | 82 |

`display_scale` = 77 / 81.5(중앙값) = 0.944785 입니다. 이전 look-around는 1.0, idle은 0.950617, waking_up은 0.9625입니다.

## 평가 메모

- 좋은 점: 파란 머리와 뾰족한 귀 2개, 볼 홍조, 파란 꼬리가 유지됩니다. 손 두 개·발 두 개이고, 열매를 따는 손과 든 열매가 60px에서도 읽힙니다. 풀 뽑기(`grass_pull`)와 확실히 구분됩니다.
- 감점:
  - 키포즈 몸이 idle보다 세로로 약 13% 깁니다(128 기준 정수리~발 97px 대 86px). 루프에서 몸이 커졌다 돌아오는 것처럼 보일 수 있습니다.
  - 이마 가운데의 흰 ∧ 갈라짐이 공식보다 약합니다.
  - 선이 idle보다 조금 가늘고 갈색입니다.
- 비교 그림: `contact_128.png`(어두운 배경, 2배 확대). 윗줄은 새 4프레임 + 이전 look-around 2프레임째, 아랫줄은 idle·grass_pull·waking_up 1프레임입니다.

## 확인하지 못한 것

GUI에서의 실제 재생, 마을 채집 지점에서 수풀 소품과의 겹침은 보지 않았습니다.
