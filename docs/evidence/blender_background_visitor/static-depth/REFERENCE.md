# 라벤더 후드 기본 모델

[같은 배율의 전후 비교판](comparison.png)은 하나의 편집 원본을 정면, 앞 45°, 양 측면, 후면에서 같은 직교 배율과 발 피벗 (128, 226)으로 렌더한 결과입니다. 하단의 출처 이미지는 식별 특징을 보기 위해 따로 크기를 맞췄습니다. 원본은 `art/source/background-visitor-static-depth.blend`입니다.

| 자료 | 이번 모델에 사용한 범위 |
| --- | --- |
| [후지TV 계열 메자마시 144화 공식 스틸](https://mezamashi.media/articles/gallery/8091) | 팀의 왼쪽 라벤더색 무라사키를 확인했습니다. 둥근 귀, 청회색 얼굴 경계, 드러난 팔 끝, 단추 두 개와 짧은 발을 대조했습니다. 화면 오른쪽 팔 일부가 다른 캐릭터 뒤에 가립니다. |
| [치이카와마켓 공식 무라사키 상품](https://chiikawamarket.jp/products/4589468444596) | 이름이 확인되는 같은 캐릭터의 봉제 상품입니다. 앞 사진은 팔·단추, 뒤 사진은 뒤통수와 발 사이 틈을 확인하는 보조 자료로 썼습니다. 상품 깊이 50mm는 봉제품의 치수입니다. |
| [127화 노점](https://abema.tv/video/episode/19-181_s1_p127) | [재게시 장면 이미지](https://anna-movies.com/chiikawa/assets/images/anime-episode-127-abema-1.webp)에서 본 청보라색 후면은 둥근 귀와 한쪽 팔 돌출이 비슷한 유형입니다. 얼굴과 하체가 가려져 144화 무라사키와 동일 개체인지 확인할 수 없습니다. |
| [사용자 참고의 로컬 정면 편집본](../../../../art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png) | 양팔이 보이는 위치, 후드 윤곽, 얼굴 경계, 귀, 단추, 발을 정면 확대에서 비교했습니다. |

정면 알파 외곽이 166×199px인 데 비해 좌우 측면은 105×199px였고, 몸통 하부 y=180의 폭은 73px였습니다. Blender에서 후드 뒤와 몸통 깊이를 높이별로 다르게 조정했고, 기존 팔·발 파츠의 앞뒤 위치를 옮겼습니다. 측면 외곽 폭은 122px, 몸통 하부는 84px가 됐고 정면 외곽 범위는 유지됐습니다. 단추가 새 몸통에 가렸다는 독립 검수 결과를 반영해 두 단추를 표면 앞으로 옮겼습니다. 45°에서 발이 하나로 겹치지 않도록 앞뒤 순서를 조정했고, 가까운 팔이 같은 색 몸통 위에서 보이도록 측면에 가는 외곽선을 추가했습니다. 측후면의 정확한 깊이와 팔·발 가림은 추정입니다. [독립 검수](INDEPENDENT.md) · [알파 외곽 실측](silhouette.json)

Blender 5.3에서 저장 원본을 다시 열어 같은 RGBA와 피벗을 재현할 수 있습니다.

```sh
out=$(mktemp -d /tmp/v2-static-depth-render.XXXXXX)
blender --background art/source/background-visitor-static-depth.blend --python-exit-code 1 \
  --python tools/asset_pipeline/blender_background_visitor_static_depth.py -- --out "$out"
```

최종 독립 재검수에서 단추 두 개, 45°의 발 분리, 측면의 가까운 팔을 확인했습니다. 45°와 우측면에서 닫힌 팔 윤곽이 별도 조각처럼 보이는 차이는 남습니다.
