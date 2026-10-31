# 주민 외형 후보와 제공 이미지 기반 교체

2026-10-26 수정: 앞서 만든 회색 점눈·흰 배 후보는 사용자가 제공한 의상 주민과 실루엣이 달랐습니다. 현재 로컬 화면에는 제공 이미지의 네 주민을 각각 분리한 후보를 배치 번호에 따라 표시합니다. 기존 후보는 비교 기록으로만 보존합니다. 제공 이미지의 색깔 옷 주민은 아래 공식 자료에서 **파자마 파티즈**로 구분되므로, 이것을 모든 익명 모브 주민의 공식 외형이라고 단정하지 않습니다. 게임에서는 자식 Worker의 임시 주민 의상 후보로 사용하며, 릴리스 승인 에셋은 아닙니다.

교체 전에는 회색 **모브 주민**을 참고해 오리지널 후보를 만들었습니다. 사용자가 가리킨 대상은 쥐 종 캐릭터가 아니며, 앞선 후보는 의상 주민의 생김새를 반영하지 못했습니다.

## 애니메이션 장면 조사

| 장면 | 확인한 모습 | 근거의 한계 |
| --- | --- | --- |
| [60화 시험 장면](https://anigala-rew.jp/chiikawa-review20230429/) | 여러 회색 주민의 둥근 뒤통수와 작은 귀, 나란한 시험 자리 | 방송사 원본 게시가 아닌 애니메이션 스틸 재게시입니다. 정면 얼굴은 확인할 수 없습니다. |
| [64화 잡초 수납 장면](https://anigala-rew.jp/chiikawa-review20230513/) | 줄을 선 회색·청회색 주민, 둥근 몸통과 짧은 발 | 뒷모습 위주입니다. 꼬리 형태는 확인할 수 없습니다. |
| [76화 춤 장면](https://otakomu.jp/archives/32633174.html) | 청회색 주민 여러 명의 작은 귀, 둥근 실루엣과 낮은 다리 | 방송사 원본 게시가 아닌 애니메이션 스틸 재게시입니다. |
| [140화 사진 촬영 장면](https://mezamashi.media/articles/gallery/14095) | 방송사 공개 스틸 두 장에서 회청색·회보라색 군중과 작은 귀·발을 확인했습니다. | 군중의 뒷모습이므로 얼굴 고증 자료로 사용하지 않았습니다. |

323·330·382화의 방송사 갤러리도 확인했으나, 공개 스틸에는 모브 주민의 몸 전체가 나오지 않아 외형 판단에 사용하지 않았습니다. 위 장면은 분위기·색·실루엣 참고이고, 후보의 얼굴은 게임용 창작입니다.

사용자가 추가로 제공한 애니메이션 장면에서는 무대 위의 색깔 옷을 입은 [파자마 파티즈](https://www.anime-chiikawa.jp/info.html?k=entry%2F240223)와 객석의 회색 주민을 구분했습니다. 앞선 회색 후보에는 객석의 작은 귀·한 덩어리 몸통·짧은 팔다리만 참고했고, 제공 이미지의 의상을 반영하지 않아 사용자의 의도와 달랐습니다.

## 적용

- 제공 이미지의 왼쪽 라벤더색 주민을 이미지 편집으로 분리한 원본: [`pajama_resident_lavender_reference_edit_20261026.png`](../art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png), SHA-256 `8f63576d2f7a3bdee269308b5e04fc1643ba2b366c648b994d3cbf2ccd209e0e`.
- 게임 크기로 포장한 로컬 후보: [`resident_pajama_lavender_v1.png`](../godot/assets/candidates/resident_mouse_poc/resident_pajama_lavender_v1.png), SHA-256 `b5cbd3fb3648099a198fe8fed7ddafcc2b5e169b3cbbc3e4b2567986bdcc74d5`. 실제 RGBA 128×128, 표시 영역 `(42,57)–(86,112)`, 발 기준점 `(64,112)`입니다.
- 네 색의 이미지 편집 원본과 게임용 후보는 아래 표에 기록했습니다. 모두 투명 PNG이며 같은 44×55 표시 영역과 발 기준점 `(64,112)`을 사용합니다.

| 배치 순서 | 의상 | 이미지 편집 원본 SHA-256 | 게임용 PNG SHA-256 |
| --- | --- | --- | --- |
| 0 | [라벤더](../godot/assets/candidates/resident_mouse_poc/resident_pajama_lavender_v1.png) | `8f63576d2f7a3bdee269308b5e04fc1643ba2b366c648b994d3cbf2ccd209e0e` | `b5cbd3fb3648099a198fe8fed7ddafcc2b5e169b3cbbc3e4b2567986bdcc74d5` |
| 1 | [연두](../godot/assets/candidates/resident_mouse_poc/resident_pajama_lime_v1.png) | `50a9fb22e66bd28cd0b55224e0e016e499e3e55bd7ccd00b3d54861edb4e91cb` | `c3bebef06dafd736743939dd4426fa3764336baec4fbc826d670fffd74bb727c` |
| 2 | [분홍](../godot/assets/candidates/resident_mouse_poc/resident_pajama_pink_v1.png) | `954cee05ffb042f47e58c004610bf23b0542270d5204a3a54655be9fb1a48910` | `aba8306980b9ac11265b2357fdfc19d6057040d1cc497b7f1a8fa61828350e36` |
| 3 | [흰색](../godot/assets/candidates/resident_mouse_poc/resident_pajama_white_v1.png) | `b22e172d96243795e3190658dc9c3dc7e6462becaae69ab45e17628564bbae38` | `89a64d28ee9f44076347d7fe2f5524eceec699498a79ba02474bb009da423044` |

이미지 편집 원본은 `art/characters/residents/pajama_resident_{색상}_reference_edit_20261026.png`에 보존했습니다. [`temporary_resident.gd`](../godot/scripts/temporary_resident.gd)는 배치 번호를 4로 나눈 나머지에 따라 위 순서대로 표시합니다. [네 후보 실제 크기 비교](images/captures/characters/residents/resident-pajama-four-128px.png), [라벤더·연두 Godot 화면](images/captures/characters/residents/resident-pajama-lavender-lime-900x600.png), [분홍·흰색 Godot 화면](images/captures/characters/residents/resident-pajama-pink-white-900x600.png)은 합성 Orca Worker fixture이며 Live 증거가 아닙니다.

### 보존한 이전 후보

- 생성 원본: [`original_resident_v3_source_20261026.png`](../art/characters/residents/original_resident_v3_source_20261026.png), SHA-256 `af815c34baed15e39ea631f5b8e94ee94bacc8e53c4a3e69c878b3b6344f5d82`.
- Godot 후보: [`resident_mouse_v3.png`](../godot/assets/candidates/resident_mouse_poc/resident_mouse_v3.png), SHA-256 `8208dd95dd928a00ec87ddac9bd1d3917bf410645be9fe521a471735cf02d0c4`.
- 기존 [`resident_mouse.png`](../godot/assets/candidates/resident_mouse_poc/resident_mouse.png)는 보존했습니다. 현재 런타임에서 사용하지 않으며, 새 후보가 없으면 기존 Godot 도형 fallback을 사용합니다.
- 큰 귀와 흰 배가 두드러진 앞선 [`resident_mouse_v2.png`](../godot/assets/candidates/resident_mouse_poc/resident_mouse_v2.png)는 비교용으로 보존하고 런타임에서는 사용하지 않습니다. v2 생성 원본도 그대로 보존했습니다.
- 이전 후보 역시 128×128 RGBA와 55px 높이를 사용했습니다. 새 후보의 포장 과정에서는 알파 10/255 이하의 희미한 배경 잡음을 제거했습니다.
- [이전 Godot 900×600 비교 화면](images/captures/characters/residents/resident-mouse-v1-v3-900x600.png)은 이 교체 전 기록입니다.

## 검증

`test_resident_mouse_poc.gd` headless와 실제 GUI가 종료 코드 0이었습니다. 네 색 적용 뒤 `test_resident_hamlet.gd`와 `test_resident_stroll.gd`도 통과했습니다. 라벤더 단일 후보 단계에서는 `test_resident_greeting.gd`도 통과했습니다. 네 주민이 각기 다른 후보를 로드하고, 55px 표시 크기·발 위치·투명 여백·클릭 상세·기존 이동 속도·라벨·fallback을 유지함을 확인했습니다. 제공 이미지 기반 편집의 원작 고증과 배포 적합성은 별도 검수 대상입니다.
