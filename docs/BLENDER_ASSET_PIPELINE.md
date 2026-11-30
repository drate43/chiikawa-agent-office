# Blender에서 Godot으로 스프라이트 가져오기

Blender에서 입체 모델이나 평면 그림을 편집하고, 직교 카메라로 찍은 투명 PNG를 Godot의 2D 스프라이트로 사용합니다. 민트 주민은 로컬 파이프라인 시안으로 보관하며, 씨앗 바구니는 V2 마을에서 사용합니다.

## 첫 실행

```sh
brew install --cask blender
blender --background --python-exit-code 1 \
  --python tools/asset_pipeline/blender_sprites.py -- \
  --seed art/source/blender-sprite-demo.blend \
  --out godot/assets/candidates/blender_pipeline_demo \
  --asset mint_visitor seed_basket
```

`--seed`는 새 편집 원본을 만듭니다. 이미 만든 원본을 수정하고 다시 내보낼 때는 아래처럼 `.blend`를 입력합니다. Blender CLI는 [공식 명령줄 안내](https://docs.blender.org/manual/en/latest/advanced/command_line/arguments.html)를 참고하세요.

```sh
for direction in front front_diagonal side back_diagonal back; do
  blender --background art/source/blender-sprite-demo.blend \
    --python-exit-code 1 --python tools/asset_pipeline/blender_sprites.py -- \
    --out "godot/assets/candidates/blender_pipeline_demo/directional/$direction" \
    --asset mint_visitor --frames 1 2 3 4 --direction "$direction" || exit 1
done
```

민트 주민은 평면 레이어로 구성되어 있어 측면·대각선·뒷면에서는 방향별로 레이어를 배치합니다. 측면과 두 대각선은 오른쪽을 향하는 원본을 내보냅니다. 왼쪽 시안이 필요하면 좌우 반전할 수 있습니다. 다섯 방향 모두 같은 발 기준점을 사용합니다.

외부 GLB나 OBJ는 이용 범위를 확인한 뒤 Blender의 File → Import로 가져옵니다. 프로젝트 안에 편집용 .blend로 저장하고, 활성 직교 카메라와 에셋마다 최상위 컬렉션 하나를 둡니다. 컬렉션 안에서 발이나 소품 밑면의 기준점에 Empty를 놓고, 사용자 속성 `sprite_pivot`을 활성화합니다. 카메라는 방향별로 배치하거나 타임라인으로 조정합니다. 프레임별 PNG와 `sprites.json`에는 이미지 크기, 상단 왼쪽 기준 피벗, SHA-256이 기록됩니다. 기본 결과는 256×256이고 `--size`로 128 또는 512도 선택할 수 있습니다. Godot의 `Sprite2D`는 `centered = false`와 음수 피벗 오프셋을 사용하면 발 위치를 고정할 수 있습니다.

```sh
for manifest in sprites.json directional/{front,front_diagonal,side,back_diagonal,back}/sprites.json; do
  godot --headless --path godot --log-file /tmp/blender-sprite-check.log \
    --script "$PWD/tools/asset_pipeline/check_blender_sprites.gd" -- \
    "$PWD/godot/assets/candidates/blender_pipeline_demo/$manifest" || exit 1
done
```

편집 원본은 `art/source/`에 보관합니다. V2 마을은 씨앗 바구니 PNG 한 장을 [남서 일터 소품](../godot/scripts/idle_game/idle_open_ground.gd)으로 사용합니다. 이 PNG는 로컬 후보입니다. 월드에 적용할 때는 표시 크기, 발 접지, 동선 가림을 검수한 뒤 [에셋 구조](ASSET_ARCHITECTURE.md)의 승인 경계를 따릅니다.

라벤더 후드 주민의 정면·측면·후면 렌더와 Blender 원본 수정 내역은 [배경 주민 검수](evidence/blender_background_visitor/SOURCE.md)에 기록했습니다. 일반 마을은 정면 정지 PNG와 양옆 보행 PNG를 발 피벗에 맞춰 사용합니다. [네 자세 보행 렌더](evidence/blender_background_visitor/walk-cycle/art/REPORT.md)
