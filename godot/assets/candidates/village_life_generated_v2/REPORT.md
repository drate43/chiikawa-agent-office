# 마을 배경 후보 2차 (2026-10-26)

원본 PNG를 수정하지 않았습니다. 세 이미지 모두 실제 RGBA 알파를 포함하지만 공식 원화 또는 릴리스 승인 에셋이 아닙니다.

| 파일 | 크기 | SHA-256 | 판정 |
| --- | ---: | --- | --- |
| `hachiware_cave_exterior.png` | 1536×1024 | `2e09e42cf1fb9b0ac33c1d7aefc70c6ed9c9b2267ee82b6bd48ae9782c058c53` | 로컬 PoC에 적용. 하치와레의 동굴 거처라는 [세가 공식 제품 설명](https://www.sega.jp/topics/detail/241024_4/)을 형태 근거로 사용했습니다. 정확한 지리적 위치는 미확인입니다. |
| `leaning_tree.png` | 1290×1219 | `740792a275b90968da16ffc2b1fc8149f7d6ceb55888033cd422e3b4e91e640a` | 로컬 PoC에 일부 나무 변형으로 적용. 사용자 제공 숲 장면을 시각 참고로 사용했습니다. |
| `worn_clearing.png` | 1774×887 | `b42f16d3163ecddeca2d0a271a2861e6a74cfa734027e795b1248c969c5663fe` | 화면 검수 실패. 기존 길 위에서 밝은 얼룩처럼 보여 런타임 사용을 중단했습니다. |

첫 적용 화면은 [기본 지도](../../../../docs/images/captures/world/map/village-compact-base-v5-1280x720.png)와 [확장 지도](../../../../docs/images/captures/world/map/village-compact-expanded-v5-1280x720.png)에서 확인했습니다. 이후 [수정된 기본 지도](../../../../docs/images/captures/world/map/village-compact-base-v6-1280x720.png)에서 기존 주거지의 두 번째 집 자리를 동굴로 교체했습니다. 동굴 입구와 실제 주거 동선·충돌·출입 행동은 새 지도 설계에서 검토해야 합니다.
