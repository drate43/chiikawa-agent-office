# 랏코 waking_up(잠에서 깨기) 정면 4프레임 — Gemini 웹 후보 (2026-11-02)

**에셋 상태: 미승인 로컬 후보(Gemini 웹 생성).** 공식 자료·릴리스 승인 에셋이 아니며 `distribution_allowed: false`입니다. 원작 장면을 그대로 옮긴 것이 아닌 게임 재구성입니다.

- 생성: gemini.google.com 웹, 모드 `3.1 Pro`(모드 메뉴에서 3.1 Pro 선택, 버튼 표기 "Pro"), 사용자 로그인 계정, ego-browser(작업공간 `gemini quota check 1102`) 조작. 생성 이미지는 화면 `img`를 canvas로 복사한 PNG입니다(1024×1024, 불투명).
- 프롬프트: [PROMPT.txt](PROMPT.txt) (치이카와·하치와레 waking_up 프롬프트와 같은 4단계, 캐릭터 특징만 바꿈)
- 판정 기준: [시각 점수](../../../../docs/SPRITE_VISUAL_SCORING.md). 사용자 기준 80점 통과, 75~79점은 특징이 온전하고 치명 결함이 없으면 조건부 통과.
- 판정: **78 (17 · 25 · 19 · 11 · 6) — 75~79 조건부 통과(특징 온전, 치명 결함 없음)**. 치명 결함: 없음.

## 입력 (원본은 수정하지 않음)

| 원본 | 원본 SHA-256 | 업로드 복사본 |
| --- | --- | --- |
| `godot/assets/candidates/rakko_action_clips/rakko_v1_look_around/sheet.png` 1프레임(128px, 기존 게임 그림) | `9f012badf658114c…` | `raw/upload_reference_rakko.png` (흰 배경에 확대 합성) `6ccb044db050d341…` |

## 시도

| 원본 PNG(`raw/`) | 대화 URL | 결과 | SHA-256 |
| --- | --- | --- | --- |
| `waking_up_rakko_gemini_try1.png` | https://gemini.google.com/app/adb423e91021e50a | 폐기: 흰 목띠가 흰 배경 제거와 함께 지워짐(원본 문제 아님, 후처리 판단으로 재생성) | `d4f09dccc87c8700…` |
| `waking_up_rakko_gemini_try2.png` | https://gemini.google.com/app/0d0be2d153aa620f | 채택: 목띠를 모든 프레임에서 같은 흰 띠로 명시 | `1e09d5d1897a4d9e…` |

## 후처리

`sheet.png`(160×4, 한 줄 4프레임, 640×160) SHA-256 `dee37258382d9246857357f4519539cc18d02f5a9e42683dcfd6035f32a5ab22`, `frame_00~03.png`, `contact.png`(왼쪽 기준 그림, 아래 줄 60px), `loop.gif`, `frame_metrics.json`. 흰 배경 제거 + 외곽 틈 막기(어두운 선을 8px 넓혀 벽으로 쓰고, 벽 때문에 남은 흰 테두리는 9px 깊이까지 지움). 흰 목띠 보존. 셀마다 가장 큰 알파 덩어리만 남겼고 칠한 픽셀은 없습니다. 클립 하나에 균일 배율 하나만 쓰며, 1프레임의 머리 폭(그림 위 45% 구간의 최대 폭)을 기존 게임 그림의 머리 폭 74px에 맞췄습니다. 발 기준선 y=130, 머리 중심 x=80(160 셀, 16px 크롭 시 128px·foot_pivot (64,114)). 측정값: 배율 0.2120, 프레임 간 머리 폭 편차 0.0%, 셀 가장자리 닿음 없음.

## 평가 메모

이마의 별 흉터·흰 목띠·검은 매듭·점선 털 외곽·꼬리 유지. 2프레임은 두 손으로 눈을 비빔, 4프레임은 한 팔을 옆으로 듬(요청은 몸 옆). 점선 외곽 바깥에 흰 점이 드물게 남음. **런타임 연결 안 함**: `*_action_clips/index.json` 등록과 파생은 메인이 합니다.

## 확인하지 못한 것

게임 안 재생·배율과 GUI 화면은 보지 않았습니다.
