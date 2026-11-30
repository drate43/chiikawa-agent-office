# 후드 외곽 보정과 마을 적용

사용자 정면 참고 편집본과 양소매 보완판, 새 렌더를 각각 높이 199px로 맞췄습니다. 렌더는 메타데이터의 발 피벗으로 정렬하고, 참고는 두 발 사이에서 같은 피벗을 추정했습니다. 후드 상단은 세로 오차, 볼과 하단 접점은 좌우 외곽의 가로 오차를 계산했습니다. 몸통과 얼굴 개구부를 별도로 비교했습니다. [외곽 오버레이](front-outline-overlay.png) · [정면 비교판](front-comparison.png)

| 구간 | 평균 편차 전 → 후 |
| --- | --- |
| 귀 사이 후드 상단 | 4.32 → 0.42px |
| 왼쪽 / 오른쪽 볼 | 2.60 → 0.73px / 2.63 → 0.42px |
| 왼쪽 / 오른쪽 하단 접점 | 1.70 → 0.50px / 1.80 → 1.00px |
| 몸통 왼쪽 / 오른쪽 | 1.67px / 1.15px 유지 |
| 얼굴 왼쪽 / 오른쪽 | 1.60px / 1.83px 유지 |

Blender에서 정면 후드 상단을 올리고, 윗볼이 넓고 하단으로 갈수록 좁아지는 참고의 폭 분포를 반영했습니다. 후드 형상 키는 정면 카메라에서 작동합니다. 가림을 막기 위해 얼굴판을 깊이 방향으로만 앞당겼습니다. 기존 양쪽 소매가 보이며 우측면과 후면 RGBA는 직전 모델과 일치합니다. 기준 카메라 사이 중간 각도와 원작의 측후면은 이번 판정 범위 밖입니다. [독립 검수와 남은 차이](INDEPENDENT.md) · [측정값](contour-measurements.json)

일반 마을에 정면 PNG와 피벗을 적용했습니다. 화면을 띄우지 않는 투명 무포커스 렌더 호스트의 SubViewport에서 실제 V2 씬을 캡처했습니다. 일반 씬의 소스 파일 경로와 SHA-256 및 피벗을 확인했습니다. 표시 크기는 45.36×54.27 월드 px, 발 기준점은 (974, 201), 접지 오차는 0.54px, 가장 가까운 경로까지는 82.20px입니다. [실제 마을 캡처](village-after.png)

## 재현

편집 원본은 `art/source/background-visitor-hood.blend`입니다. V2 루트에서 다음 명령으로 별도 출력 경로에 렌더합니다.

```sh
out=$(mktemp -d /tmp/v2-hood-render.XXXXXX)
blender --background art/source/background-visitor-hood.blend \
  --python-exit-code 1 --python tools/asset_pipeline/blender_background_visitor_hood.py -- --out "$out"
python3 docs/evidence/blender_background_visitor/hood-profile/compare.py
```

캡처는 [이전 검수의 격리·투명 호스트 설정](../sleeves-model/PLACEMENT.md#캡처-재현)을 따르며, `evidence`를 이 문서의 디렉터리로 지정한 뒤 `check_and_capture.gd`를 실행합니다.
