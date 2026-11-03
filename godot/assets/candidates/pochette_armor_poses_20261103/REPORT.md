# 포셰트 갑옷 직원 포즈 3종 (2026-11-03)

미승인 로컬 후보(Gemini 웹). `distribution_allowed: false`, 동작은 `game_reconstruction`(원작 장면 근거 없음)입니다. 공식 정면 참고 이미지와 v1 임시 정지 그림이 기준이며, 둘 다 수정하지 않았습니다.

## 생성

- 도구: gemini.google.com 웹, 모드 `3.1 Pro`, ego-browser 작업공간 `armor poses 1103`
- 대화: https://gemini.google.com/app/9c6587ba61c516d9
- 입력 기준: 공식 정면 `references/local/armor/pochette_armor_official_front.png`(`b255f0ce…`)와 v1 정지 그림 `godot/assets/candidates/village_armor_staff_v1/pochette_armor.png`(`77f82dbb…`)를 나란히 합성한 `raw/upload_reference.png`(`86952680…`)
- 생성 원본: `raw/pochette_poses_gemini_try1.png`(`2a5cd8b5…`). 세 포즈를 한 장에 같이 그리게 해서 선·색·크기가 맞습니다. 1회 생성으로 채택했습니다.

## 채점 (docs/SPRITE_VISUAL_SCORING.md)

| 항목 | 점수 |
| --- | --- |
| 동일성 | 18/20 |
| 신체 연결 | 27/30 |
| 방향·포즈 | 21/25 |
| 선·색 | 12/15 |
| 게임 크기 가독성 | 8/10 |
| **합계** | **86** (통과, 치명 결함 없음) |

감점: work에서 분홍 곰 가방이 셔츠에 거의 가려집니다. work는 옷을 "들고 있음"으로는 읽히지만 "개는 중"으로는 약합니다.

## 포즈와 런타임 연결

| 포즈 | 내용 | 파일 | 코드 키 |
| --- | --- | --- | --- |
| idle | 기본 서 있는 자세 | `idle.png` (`b612e1eb…`) | `texture` |
| work | 하늘색 파자마 상의를 두 손으로 갬 | `work.png` (`2fd6ff25…`) | `poses.paper` (8초 주기 중 2초 대체 포즈) |
| welcome | 손 흔들기 | `welcome.png` (`6233bdf2…`) | `poses.point` (`gesture()` 기본 포즈, 장소 방문 손님 맞이) |

전체 해시는 `manifest.json`에 있습니다. 적용은 `godot/world/village_layout.tres`의 `pochette_armor` staff 항목(texture·poses)이며 위치·`display_size`·`reacts_to`·충돌체는 그대로입니다. 포즈 그림이 있는 직원에는 `staff_npcs.gd`의 코드 모션(기울기·옆걸음·반전)이 적용되지 않습니다.

## 후처리

`raw/postprocess.py`(Pillow만 사용). 연두 배경을 `G − max(R,B) ≥ 18` 기준으로 지웠습니다(회색 갑옷은 배경과 채널 거리가 33뿐이라 거리 기준으로는 몸이 뚫렸습니다). 테두리를 두 번 깎고 가장 큰 덩어리 세 개만 남겨 Gemini 워터마크를 뺐습니다. 칠한 픽셀은 없습니다. 캔버스 344×520은 `display_size` 86×130의 4배라 늘어나지 않으며, idle 키 480px·발끝 y=506으로 의뢰 게시판 직원(노동 갑옷)과 같은 비율입니다. import는 최대 128px에 mipmap을 켰습니다.

## 확인하지 못한 것

GUI에서의 실제 재생과 부스 그림 앞에서의 색 어울림은 보지 않았습니다. 미리보기 `raw/preview_game_size_x2.png`는 게임 표시 크기를 2배로 키워 의뢰 게시판 직원 idle 옆에 놓은 것입니다.
