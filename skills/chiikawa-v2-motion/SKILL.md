---
name: chiikawa-v2-motion
description: Edit the supplied resident rigs, side silhouettes and individual motions in Chiikawa Agent Office V2. Use for Blender poses, eight-way walking, game sprites, the resident gesture album, clips that jump or overlap, and verification in the actual Godot village. Does not require a comparison board.
---

# V2 주민 동작을 만들고 확인하는 방법

[V2 전용 실행기](../../tools/run_idle_mvp.command)와 [마을 씬](../../godot/scenes/idle_village.tscn)이 함께 있는 폴더를 기준으로 작업합니다. 실제 저장을 복제한 검사에서는 복제본 경로로 `save_path`와 `settings_path`를 설정하고 씬을 붙이기 전에 `live_bridge_enabled`를 끕니다. 실행 중인 사용자의 세션과 저장은 그대로 둡니다.

## 무엇을 바꿀지 정합니다

- [적용 기록](../../docs/VILLAGE_CANON_RESEARCH.md)에서 해당 주민을 찾습니다. 웹으로 확인할 때는 공식 스틸과 방송사 영상에서 원하는 각도와 행동이 실제로 보이는지 확인합니다. 대사나 소개 글은 맥락을 판단할 때만 사용합니다. URL과 회차 또는 시점, 가려진 부분, 게임용 해석을 나눠 기록합니다.
- 게임에는 사용자가 제공한 원본을 편집해 씁니다. 웹 이미지는 참고용으로만 둡니다. 편집 전 [주민 설정](../../godot/data/idle_game/village.json)과 [추가 주민](../../godot/data/idle_game/roster_additions.json)의 `walk`와 `action_index`를 따라 실제 표시 경로를 확인합니다.
- 걷기는 [한 보행 주기](../../art/characters/turns/gait.py)를 기준으로 같은 시점의 정면, 대각선, 옆면, 뒷면을 렌더합니다. [옆얼굴](../../art/characters/turns/portrait.py)에서 먼 눈과 먼 귀의 가림을 확인합니다. 꼬리나 장식까지 포함한 프레임 폭으로 머리 크기를 정하지 않습니다. 측면의 발과 눈높이를 먼저 맞추고 귀, 갈기, 집게 장식, 꼬리의 외곽 여백을 봅니다.
- 손에 물건을 쥐면 [손과 팔](../../art/characters/turns/paws.py)의 접점을 손잡이나 그릇에 맞춥니다. 준비, 접촉, 반응, 놓는 순간을 구분하고 음식이나 도구가 손보다 먼저 튀지 않는지 재생합니다. 제각기 다른 동작은 [개인 동작 생성기](../../art/characters/turns/render_personal.py)의 주민별 함수에서 편집합니다.

## 동작을 게임에 연결합니다

V2 루트에서 다음처럼 별도 폴더로 렌더합니다. 마지막의 주민 ID를 생략하면 전체를 처리합니다. 일반 행동을 다시 만들 때는 [주역](../../art/characters/turns/toon.py)과 [추가 주민](../../art/characters/turns/additional.py)의 입력을 구분합니다.

```sh
stage="$(mktemp -d)"
blender -b --factory-startup -t 4 --python-exit-code 1 \
  -P art/characters/turns/render_personal.py -- "$stage/frames" usagi
godot --headless --path godot --script "$PWD/art/characters/turns/pack_toon.gd" \
  -- personal "$stage/frames" "$stage/sheets"
```

- 위 명령은 개인 동작의 중간 결과만 만듭니다. 설치할 때 `personal.blend`는 해당 주민의 `solo_3d_v2` 폴더에, 시트는 [개인 동작 폴더](../../godot/assets/candidates/v2_personal_motion/SOURCE.json)에 둡니다. 변경한 파일의 SHA-256을 출처 기록과 맞추고 원본 `motions.blend`와 구분합니다. 일반 행동을 묶는 `pack_toon.gd` 기본 모드는 후보 폴더에 직접 쓰므로 출력 대상을 확인합니다.
- 타이밍, 한글 이름과 발생 조건은 [주민별 프로필](../../godot/scripts/idle_game/resident_habits/)에서 정의하고 [몸짓 목록](../../godot/scripts/idle_game/idle_resident_habit_catalog.gd)에 등록합니다. [선택 규칙](../../godot/scripts/rules/idle_resident_habit_rules.gd)과 [마을 재생](../../godot/scripts/idle_game/idle_resident_habits.gd), [앨범](../../godot/scripts/idle_game/idle_resident_habit_album.gd)이 같은 동작을 사용해야 합니다. 새 행동으로 보상이나 발견 기록을 중복 지급하지 않습니다.

## 작업 범위에 맞춰 확인합니다

```sh
godot --headless --editor --path godot --import
python3 skills/chiikawa-v2-motion/scripts/check_motion.py
godot --headless --path godot --script "$PWD/skills/chiikawa-v2-motion/scripts/check_frames.gd"
godot --headless --path godot --script res://tests/test_idle_village_diagonal_walk.gd
godot --headless --path godot --script res://tests/test_idle_route_progress.gd
godot --headless --path godot --script res://tests/test_idle_resident_habits_world.gd
godot --path godot --script res://tests/test_idle_resident_habits_album.gd -- --require-motion-sheets
```

- 각져 보이는 부분은 먼저 옆면과 뒷면에서 실제 윤곽과 관절 위치를 확인합니다. [곡면 보정](../../art/characters/turns/paws.py)으로 귀·갈기·발처럼 거친 곡면만 세분화합니다. 밀도는 같은 자세와 가시성에서 렌더에 보이는 메시와 곡선을 삼각형으로 변환해 비교합니다. 블렌더 원본을 바꾸면 마을·확대·개인 동작을 함께 렌더합니다.
- [프레임 검사](scripts/check_frames.gd)는 주민 명단과 시트 기록에서 전체 프레임을 읽고 빈 그림, 외곽 잘림, 보행·대기 발끝 높이를 검사합니다. 실제로 움직일 때 몸과 소품의 접점도 확인합니다.
- [설치 검사](scripts/check_motion.py)는 인자로 지정한 주민의 모델, 보행, 클립, 개인 시트 경로와 해시를 읽습니다. 아무도 지정하지 않으면 전체를 검사합니다. 게임 화면은 실제로 실행해 **앨범 보기 → 주민 몸짓**과 자율 생활을 모두 확인합니다. 가게 동작은 해당 방을 열고 봅니다.
- 걷기 문제는 그래프 좌표와 `CharacterEngine.foot_position`을 함께 추적합니다. 멈춘 뒤 보폭, 이름표, 바닥 접점이 튀지 않는지 살핍니다. 여러 명이 교행할 때는 [바구니 길](../../godot/tests/test_idle_basket_merge.gd)과 [서쪽 쉼터](../../godot/tests/test_idle_west_shoulder.gd)를 확인합니다.
- 비교판은 사용자가 요청할 때만 만듭니다. 어떤 장면에서 무엇을 확인했고 어떤 각도나 장면은 추정했는지 짧게 알립니다.
