# 소매 보완판 마을 적용

[개정 평가표](../scored-model/REVIEW.md#소매-보완판-평가표)로 직전 모델은 오른쪽 소매 결손 때문에 반려했습니다. 보완판은 필수 항목 9개를 통과하고 96점을 받았습니다. 오른쪽 소매 안쪽 선의 연결에서 4점을 감점했습니다. [독립 채점](../scored-model/SLEEVES_REVIEWER.md)

[정면 전후](front-comparison.png) · [왼쪽 확대](front-sleeve-left.png) · [오른쪽 확대](front-sleeve-right.png) · [게임 크기](front-55px.png) · [후면 비교](rear-comparison.png)

수정본의 정면 PNG와 피벗을 일반 마을 씬에 적용했습니다. 격리 사본의 일반 씬에서 읽은 경로와 소스 SHA-256, 피벗을 확인했습니다. 노점 왼쪽 발 앵커는 (974, 201), 알파 경계는 45.90×54.27 월드 px, 최하단 픽셀과 피벗의 차이는 0.54px, 가장 가까운 경로까지는 82.20px입니다. 두 화면은 같은 장면을 투명하고 포커스를 받지 않는 렌더 호스트의 SubViewport에서 캡처했습니다. [수정 전 마을](village-before.png) · [수정 후 마을](village-after.png)

## 캡처 재현

V2 루트에서 실행합니다.

```sh
qa=$(mktemp -d /tmp/v2-sleeves-check.XXXXXX)
evidence="$PWD/docs/evidence/blender_background_visitor/sleeves-model"
mkdir -p "$qa/user"
rsync -a --exclude=.godot godot/ "$qa/godot/"
cp "$evidence/capture-override.cfg" "$qa/godot/override.cfg"
export HOME="$qa/user" XDG_DATA_HOME="$qa/user" TMPDIR="$qa"
godot --headless --path "$qa/godot" --log-file "$qa/import.log" --import
godot --path "$qa/godot" --resolution 16x16 --audio-driver Dummy \
  --quit-after 90 --log-file "$qa/capture.log" --script "$evidence/check_and_capture.gd" -- \
  "$qa" village-after.png
```

## Blender 원본과 재렌더

편집 원본은 `art/source/background-visitor-sleeves.blend`입니다. 화면 오른쪽 소매와 솔기의 위치는 정면 카메라에서만 보정하며, 우측과 후면은 직전 렌더와 픽셀이 일치합니다. 기준이 된 정면·측면·후면 카메라 밖의 중간 각도는 이번 검사 범위에 포함하지 않았습니다. [렌더 실측](measurements.json)

```sh
out=$(mktemp -d /tmp/v2-sleeves-render.XXXXXX)
blender --background art/source/background-visitor-sleeves.blend \
  --python-exit-code 1 --python tools/asset_pipeline/blender_background_visitor_sleeves.py -- --out "$out"
python3 tools/asset_pipeline/blender_background_visitor_sleeves.py --compare \
  --out docs/evidence/blender_background_visitor/sleeves-model --rerender "$out"
```

격리 사본에서 시설 및 씨앗 바구니 지형 회귀도 통과했습니다.
