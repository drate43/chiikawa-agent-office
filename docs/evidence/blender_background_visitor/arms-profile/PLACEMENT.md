# 양팔 윤곽 수정

사용자 정면 참고의 로컬 편집본과 후드 보정판, 양팔 보완판을 높이 199px로 맞췄습니다. 두 렌더는 매니페스트 피벗을 사용했고, 참고의 기준점은 두 발 사이에서 추정했습니다. 팔 외곽이 나타나는 행 113–137에서 양쪽을 독립 측정했습니다. [왼팔 확대](left-arm-before-after.png) · [오른팔 확대](right-arm-before-after.png) · [정면 비교](front-comparison.png)

| 정면 측정 | 사용자 참고 | 수정 전 | 수정 후 |
| --- | ---: | ---: | ---: |
| 왼쪽/오른쪽 팔 끝의 중심 기준 가로 거리 | 80 / 79px | 75 / 80px | 80 / 79px |
| 왼쪽/오른쪽 팔 끝 중심 행 | 122.0 / 121.5 | 124.5 / 122.0 | 122.0 / 120.5 |
| 왼쪽/오른쪽 외곽 평균 오차 | — | 4.36 / 1.76px | 1.68 / 0.44px |

Blender에서 왼팔을 더 바깥·위로 옮겨 둥근 끝과 몸통으로 이어지는 곡선을 보완했습니다. 오른팔은 조금 안쪽·위로 이동하고, 두 소매 솔기의 위치와 굵기는 각각 따로 조정했습니다. 정면 카메라에서 작동하는 보정입니다. 정면 후드·얼굴·발 외곽의 알파는 유지됐고, 우측면과 후면은 수정 전후 RGBA가 일치합니다. 중간 각도는 검수하지 않았습니다. [측정값](measurements.json)

127화 스틸에서 보이는 오른쪽 팔 돌출과 후드 아래의 좁은 몸통만 대조했습니다. 화면에 가려진 반대쪽 팔의 외형과 정확한 방향은 추정입니다. [127화 후면 비교](../scored-model/episode-127-rear-before-after.png)

## 재렌더

```sh
out=$(mktemp -d /tmp/v2-arms-render.XXXXXX)
blender --background art/source/background-visitor-arms.blend --python-exit-code 1 \
  --python tools/asset_pipeline/blender_background_visitor_arms.py -- --out "$out"
python3 docs/evidence/blender_background_visitor/arms-profile/compare.py
```

## 일반 마을 적용

독립 검수 통과본의 정면 PNG와 피벗을 사용합니다. 왼팔 하단 접점은 참고보다 각지고, 오른팔 상단선에 짧은 간격이 남습니다. [독립 검수](INDEPENDENT.md)

격리된 일반 씬에서 읽은 소스 경로와 SHA-256, 피벗을 확인했습니다. 표시 크기 45.36×54.27px, 발 기준점 (974, 201), 최하단 픽셀과의 오차 0.54px, 가장 가까운 경로와의 거리 82.20px입니다. 캡처는 투명하고 포커스를 받지 않는 호스트의 SubViewport에서 저장했습니다. [실제 마을](village-after.png)

캡처 재현은 [격리·투명 호스트 명령](../sleeves-model/PLACEMENT.md#캡처-재현)의 `evidence`를 이 디렉터리로 바꿔 실행합니다.
