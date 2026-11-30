# 라벤더 후드 주민 비교와 재검수

[참고 편집본·초기 후보·수정 후보 비교](reference-initial-revised.png)에서는 각 이미지를 실루엣 높이 190px로 정규화했습니다. 비교 기준은 사용자 제공 이미지로 만든 로컬 정면 편집본입니다. 귀와 부츠가 가려지지 않은 정면에서 외곽과 색을 비교했습니다. 공식 장면의 측·후면, 실제 천의 반사도, 발바닥 형태, 다른 인물과의 축척은 이 자료로 확인할 수 없습니다. [관찰 출처와 범위](../../V2_BLENDER_BACKGROUND_REFERENCE.md)

| 항목 | 정면 참고와 수정 결과 |
| --- | --- |
| 후드와 몸통 경계 | 참고에서는 목 경계가 거의 드러나지 않습니다. 초기 후보의 좌우 목 부분은 깊게 패였습니다. 몸통의 반너비를 0.49에서 0.54 Blender 단위로 늘려 이 부분을 채웠으며 후드와 몸통의 색 경계는 남아 있습니다. |
| 개구부 폭 | 참고의 청회색 영역은 후드 폭에 가깝습니다. 후보는 개구부를 넓혀 정면 PNG에서 청회색 픽셀의 근사 폭을 99px에서 110px로 늘렸습니다. 렌더 크기에 따라 하단 테두리에서 짧게 끊겨 보이는 선이 남습니다. |
| 하단 발 비율 | 참고 편집본의 발은 전체 높이의 약 9%만 돌출합니다. 후보의 부츠는 더 둥글고 옆으로 벌어져 있습니다. 수정본은 몸통 밑면을 0.02 Blender 단위 내려 부츠 위쪽을 덮고 부츠 깊이도 줄였습니다. |
| 광택과 명암 | 참고 편집본의 색은 비교적 균일합니다. 후보는 밝은 띠와 옷의 명암이 강했습니다. 면을 더 고르게 읽을 수 있도록 상부 광원을 160W에서 40W로 낮추고 재질의 발광량을 올렸습니다. |

비대칭 돌기, 눈·입, 밝은 개구부 테두리, 황동 여밈, 후면 천 탭은 후보의 디자인입니다. 우측면의 개구부 깊이와 후면 등판 전체도 새로 만들었습니다. 보행과 대각선은 이번 정지 후보 검수 범위 밖입니다.

## 산출물과 재현

- Blender 5.3.0 편집 원본은 `art/source/background-visitor.blend`에 있습니다. 초기 원본도 `art/source/background-visitor-initial.blend`에 보존했습니다. 초기 매니페스트의 원본 파일명은 첫 렌더 당시 이름입니다.
- 수정 후보는 [정면](../../../godot/assets/candidates/blender_background_visitor/front/background_visitor_0001.png), [우측면](../../../godot/assets/candidates/blender_background_visitor/right/background_visitor_0001.png), [후면](../../../godot/assets/candidates/blender_background_visitor/rear/background_visitor_0001.png)에 있습니다. Godot 에셋 폴더에는 세 방향 PNG와 SHA-256·피벗을 담은 매니페스트가 있습니다.
- 두 발 사이 바닥 피벗은 Blender `(0, 0, 0)`, 256×256 PNG의 상단 왼쪽 기준 `(128, 225)`입니다. 수정 전후 알파 50% 경계가 각 방향에서 일치했고, 가장 낮은 불투명 픽셀은 피벗에서 0~1 화면 px 아래에 보였습니다. 수정본 세 방향 모두 기존 Godot 검증 스크립트를 통과했습니다.

```sh
blender --background art/source/background-visitor.blend --python-exit-code 1 \
  --python tools/asset_pipeline/blender_background_visitor.py -- \
  --out godot/assets/candidates/blender_background_visitor
```

## 격리 V2 마을 결과

Godot 4.7.2에서 실제 `idle_village.tscn`의 `folded_book` 초기 위치 `(636, 232)`에 0.27배로 대입했습니다. 기존 접지 보정 2px를 적용한 표시 높이는 약 54~55px입니다. 초기·수정 캡처의 기존 주민 화면은 픽셀이 일치합니다. 카메라를 고정했으며, 대입 시 바뀐 픽셀은 주민 자리 주변 52×69px 안에 있었습니다.

| 캡처 | 기존 주민 | 정면 | 우측면 | 후면 |
| --- | --- | --- | --- | --- |
| 초기 | [기존](initial/village-folded-book.png) | [정면](initial/village-front.png) | [우측면](initial/village-right.png) | [후면](initial/village-rear.png) |
| 수정 | [기존](revised/village-folded-book.png) | [정면](revised/village-front.png) | [우측면](revised/village-right.png) | [후면](revised/village-rear.png) |

```sh
qa=/tmp/chiikawa-background-visitor-qa
godot --path "$qa/godot" --resolution 960x540 \
  --log-file "$qa/capture-revised.log" --script "$qa/capture.gd" -- \
  "$PWD/docs/evidence/blender_background_visitor/revised" "$qa/data" \
  "$PWD/godot/assets/candidates/blender_background_visitor"
```

## 일반 마을 적용

수정본의 정면 PNG와 발 피벗 메타데이터를 [실제 마을 초기화](../../../godot/scripts/idle_game/idle_village.gd)에서 사용합니다. 포셰트 노점 왼쪽의 정지 배경 주민으로 배치했고 책을 든 순찰 주민은 기존 아틀라스를 사용합니다. 검수 화면에서 후보의 알파 경계는 39.42×55.62 월드 px, 발 기준점은 (974, 201), 최하단 표시 픽셀과 기준점의 세로 차이는 0.81 월드 px입니다. 가장 가까운 기존 경로 선분까지 82.20 월드 px입니다. 사용자 제공 이미지의 정면 편집본과 비교해 후보의 후드는 좁고 짙은 라벤더색이며, 얼굴과 여밈은 자체 디자인입니다. [일반 마을 캡처](placement.png)

격리 경로에서 `godot --headless --path "$qa/godot" --import` 후 `godot --headless --path "$qa/godot" --script "$qa/stall-capture.gd" -- "$qa"`로 배치 수치를 확인했습니다. 네이티브 캡처는 같은 스크립트를 `--headless` 없이 실행했습니다. 이 검사에서 `qa`는 `/tmp/v2-folded-book-qa.Vw394W`입니다.

## 기본 모델 우선 검수

[정면 비교 스크린샷](reference-model/reference-previous-new.png)에서 기존 후보와 새 기본 모델을 사용자 제공 이미지의 로컬 정면 편집본과 대조했습니다. 기존 후보보다 후드 폭과 얼굴 경계를 편집본에 가깝게 맞췄으며, 정면 시안은 기존 마을 자리의 크기와 접지를 확인할 수 있는 수준으로 판단했습니다. 노점 장면에서는 둥근 귀와 뒤쪽 실루엣 일부만 보입니다. 청보라색으로 보이는 장면과 라벤더색 정면 편집본이 같은 주민인지는 확인하지 못했습니다. [노점 스틸 관찰 범위](../../V2_BLENDER_BACKGROUND_REFERENCE.md)

기존 정지 배치를 사용하는 격리 마을에서 새 정면 PNG를 검사 중에만 같은 자리에 대입했습니다. 알파 경계는 45.90×54.27 월드 px, 발 기준점은 (974, 201), 최하단 표시 픽셀과 기준점의 차이는 0.54px입니다. 기존 그래프의 가장 가까운 이동 선분까지 82.20px입니다. 이 수치는 창을 열지 않는 Godot 검사에서 얻었습니다. 일반 마을에서는 기존 정지 스프라이트를 계속 사용합니다.

```sh
qa=/tmp/v2-folded-book-qa.Vw394W
HOME="$qa/user" XDG_DATA_HOME="$qa/user" TMPDIR="$qa" \
  godot --headless --path "$qa/godot" \
  --script "$qa/reference-model-placement.gd" -- "$qa" \
  "$PWD/docs/evidence/blender_background_visitor/reference-model/front/sprites.json"
```

후속 작업에서 후드와 몸통, 오른쪽 소매를 수정한 모델이 고정 채점을 통과해 정면 스프라이트를 일반 마을에 적용했습니다. [후속 모델과 검사](scored-model/REVIEW.md)
