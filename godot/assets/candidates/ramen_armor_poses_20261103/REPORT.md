# 라멘 갑옷 직원 포즈 3종 (2026-11-03)

미승인 로컬 후보(Gemini 웹). `distribution_allowed: false`, 동작은 `game_reconstruction`(원작 장면 근거 없음)입니다. 공식 정면 참고 이미지와 흰 두건 후보 정지 그림이 기준이며, 둘 다 수정하지 않았습니다.

## 생성

- 도구: gemini.google.com 웹, 모드 `3.1 Pro`, ego-browser 작업공간 `armor poses 1103`
- 대화: https://gemini.google.com/app/b570565de1f22693
- 입력 기준: 공식 정면 `references/local/armor/ramen_armor_official_front.png`(`6990ac22…`)와 흰 두건 후보 `godot/assets/candidates/ramen_armor_headwrap_20261102/ramen_armor.png`(`a019a901…`)를 나란히 합성한 `raw/upload_reference.png`(`6019278f…`)
- 생성 원본: `raw/ramen_poses_gemini_try1.png`(`6b6dee7f…`). 세 포즈를 한 장에 같이 그리게 해서 선·색·크기가 맞습니다. 1회 생성으로 채택했습니다.

기준 그림을 흰 두건 후보로 고른 이유: 지금 게임이 쓰는 그림은 `village_armor_staff_v1/ramen_armor.png`(레몬색, 두건 없음)라서 "노란 갑옷+흰 두건" 두 조건이 동시에 맞지 않았습니다. 흰 두건 후보가 보류된 이유(종횡비 0.405를 86×130에 넣으면 1.54배 늘어남, `docs/HANDOFF.md`)는 이번 캔버스를 0.662(344×520)로 맞춰서 해소됐습니다.

## 채점 (docs/SPRITE_VISUAL_SCORING.md)

| 항목 | 점수 |
| --- | --- |
| 동일성 | 16/20 |
| 신체 연결 | 27/30 |
| 방향·포즈 | 22/25 |
| 선·색 | 12/15 |
| 게임 크기 가독성 | 8/10 |
| **합계** | **85** (통과, 치명 결함 없음) |

감점: 갑옷이 공식 올리브 노랑보다 초록 쪽입니다(흰 두건 후보와 같은 경향). 그릇을 쥔 손이 뭉개집니다.

## 포즈와 런타임 연결

| 포즈 | 내용 | 파일 | 코드 키 |
| --- | --- | --- | --- |
| idle | 기본 서 있는 자세 | `idle.png` (`fe399d02…`) | `texture` |
| work | 흰 그릇을 가슴 앞에 내밂 | `work.png` (`4318ff24…`) | `poses.paper` (8초 주기 중 2초 대체 포즈) |
| welcome | 손 흔들기 | `welcome.png` (`fecffc45…`) | `poses.point` (`gesture()` 기본 포즈, `venue_visits.gd`가 손님 입장 때 호출) |

전체 해시는 `manifest.json`에 있습니다. 적용은 `godot/world/village_layout.tres`의 `ramen_armor` staff 항목(texture·poses)이며 위치·`display_size`·`reacts_to`·충돌체는 그대로입니다. 포즈 그림이 있는 직원에는 `staff_npcs.gd`의 코드 모션이 적용되지 않습니다.

## 후처리

포셰트 세트와 같은 `../pochette_armor_poses_20261103/raw/postprocess.py`를 사용했습니다(연두 배경 제거, 테두리 두 번 깎기, 큰 덩어리 세 개만 남겨 워터마크 제거, 칠한 픽셀 없음, 캔버스 344×520, idle 키 480px, 발끝 y=506).

## 확인하지 못한 것

GUI에서의 실제 재생과 라멘 가게 그림 앞에서의 색 어울림은 보지 않았습니다. 미리보기는 `../pochette_armor_poses_20261103/raw/preview_game_size_x2.png`에 두 세트가 함께 있습니다.
