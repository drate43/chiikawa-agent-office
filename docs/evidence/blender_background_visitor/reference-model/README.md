# 라벤더색 잠옷 주민 Blender 모델

**정면 외곽 일치율은 0.820에서 0.958로 올랐습니다.** 후드에서 몸통까지 한 덩어리로 이어지도록 외곽을 만들고, 낮고 둥근 귀, 짧은 발, 아래가 평평한 청회색 얼굴 경계, 볼의 사선과 단추 두 개를 반영했습니다. [참고·기존·신규 비교 스크린샷](reference-previous-new.png)은 같은 실루엣 높이 210px과 55px에서 보여 줍니다.

[편집 가능한 Blender 원본](../../../../art/source/background-visitor-reference.blend)에는 후드와 몸통 메시, 얼굴 패널, 귀, 소매, 발, 단추, 볼의 사선, 소매 경계, 피벗과 카메라가 있습니다. 세 방향 모두 투명 RGBA 256×256 PNG이며, 발 사이 월드 원점의 화면 피벗은 `(128, 226)`입니다. 투명도 50% 경계에서 가장 낮은 픽셀은 모든 방향에서 y=227입니다.

| 방향 | PNG | 매니페스트 |
| --- | --- | --- |
| 정면 | [PNG](front/background_visitor_0001.png) | [JSON](front/sprites.json) |
| 우측면 | [PNG](right/background_visitor_0001.png) | [JSON](right/sprites.json) |
| 후면 | [PNG](rear/background_visitor_0001.png) | [JSON](rear/sprites.json) |

| 정면 측정값 | 사용자 편집본 | 기존 모델 | 신규 모델 |
| --- | ---: | ---: | ---: |
| 키 대비 전체 너비 | 0.838 | 0.709 | 0.844 |
| 키 대비 얼굴 영역 최대 너비 | 0.692 | 0.542 | 0.693 |
| 귀 끝에서 얼굴 영역 하단까지의 거리 / 키 | 0.645 | 0.557 | 0.638 |
| 좌·우 귀 중심의 수평 위치 / 키 | −0.197 / +0.217 | −0.213 / +0.203 | −0.204 / +0.213 |
| 옷에서 가장 많이 나온 sRGB | `#DFD8FB` | `#9F91BE` | `#DFD8FB` |
| 얼굴 영역에서 가장 많이 나온 sRGB | `#69797E` | `#738696` | `#69797E` |
| 정면 외곽 교집합 / 합집합 | 1.000 | 0.820 | 0.958 |

외곽은 알파 128 이상인 픽셀로 잡고, 높이 300px로 맞춘 후 좌우 중심을 정렬해 겹침을 구했습니다. 귀 중심은 외곽 상단 4%에서 좌·우 픽셀의 가중 중심으로 읽었습니다. 옷과 얼굴 영역은 sRGB 범위로 분리한 근삿값입니다. [실측 원본](measurements.json) · [비교 및 측정 스크립트](compare.py)

정면의 얼굴 경계, 색, 전체 키 대비 폭은 [사용자 제공 이미지의 로컬 편집본](../../../../art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png) 한 장에 근거합니다. 사용자 첨부의 원본 장면과 공식 사이트의 원본 스틸은 확보하지 못했습니다. 장면 속 인물 사이의 실제 키 비율과 옷감의 반사도는 확인할 수 없습니다. [기존 출처 및 확인 범위](../../../V2_BLENDER_BACKGROUND_REFERENCE.md)

## 127화 후면 관찰

127화 노점 장면의 배포사 이미지 재게시본을 열어 [장면·확대·신규 후면 비교판](episode-127-rear-comparison.png)을 만들었습니다. 화면 왼쪽 아래 청보라색 주민에게 작은 둥근 귀 두 개, 넓은 후드, 좁은 몸통이 보입니다. 이 장면에서는 신규 모델보다 후드와 몸통 사이 폭 차이가 뚜렷하고 오른쪽 팔 돌기가 보입니다. 하단이 프레임 밖으로 잘렸고 정확한 관찰 각도도 알 수 없어 발과 전체 키는 평가할 수 없습니다. 두 자료가 같은 개체를 보여 주는지도 확인되지 않아, 스틸은 후면의 큰 형태를 대조하는 데 사용했습니다. 신규 모델의 완전한 후면과 깊이는 정면에서 추정한 결과입니다. [ABEMA 127화](https://abema.tv/video/episode/19-181_s1_p127) · [열어 본 Anna Movies 재게시 WebP](https://anna-movies.com/chiikawa/assets/images/anime-episode-127-abema-1.webp)

비교판 중앙은 960×540px WebP에서 왼쪽 위 기준 `(262, 398, 398, 540)` 영역을 확대한 화면입니다. 원본 WebP의 SHA-256은 `2a3048aef61d198e0b789657d3a54bbae8bbd66fc126494a29bdc08e0bf0980a`입니다. 중앙의 확대 화면과 신규 후면의 표시 폭은 각각 220px과 210px입니다. 장면이 잘려 전체 높이를 맞출 수 없어 외곽 겹침은 측정하지 않았습니다.

## 재현

저장소 루트에서 Blender 5.3.0과 Pillow를 사용합니다. `blender`를 PATH에 등록하거나 macOS 앱 실행 파일 `/Applications/Blender.app/Contents/MacOS/Blender`로 바꾸어 실행합니다.

```sh
evidence=docs/evidence/blender_background_visitor/reference-model
PYTHONDONTWRITEBYTECODE=1 blender --background art/source/background-visitor-reference.blend \
  --python-exit-code 1 --python tools/asset_pipeline/blender_background_visitor_reference.py -- \
  --out "$evidence"
python3 "$evidence/compare.py"
```

메시부터 새로 만들려면 Blender 파일을 열지 않고 같은 스크립트의 `--` 뒤에 `--seed <새 .blend 경로>`와 `--out <출력 경로>`를 전달합니다. 저장된 `.blend`를 다시 열어 별도 경로에 렌더한 결과, 세 방향 모두 RGBA 픽셀과 피벗이 일치했습니다. PNG에 Blender가 기록하는 렌더 시각 및 소요 시간에 따라 파일 해시는 달라지며, 각 매니페스트의 소스와 PNG 해시는 해당 출력 파일과 일치합니다.

127화 후면 비교판도 만들려면 로컬 WebP를 전달합니다.

```sh
python3 "$evidence/compare.py" --episode-127-still /path/to/anime-episode-127-abema-1.webp
```
