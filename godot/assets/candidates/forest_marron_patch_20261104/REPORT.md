# 마롱글라세 숲길 작업점 후보

2026-11-04에 게임용 지면 소품으로 생성했습니다. 공식 306화 소개에서 확인되는 것은 세 주인공의 숲 채취 활동이며, 이 잎 배치·열매 외형·작업점 수는 원작 장면의 재현이나 승인 에셋이 아닙니다. 상태는 **로컬 PoC 후보 / game_reinterpretation / 배포 미승인**입니다.

| 상태 | 원본 | SHA-256 | 런타임 PNG |
| --- | --- | --- | --- |
| 채집 전 | `full_source.png` | `d36d4fbcea67f3e0e90478014ba49290bf3dda9b7add62e96b54eec38f2f9222` | `full.png` (192×64) |
| 채집 후 | `empty_source.png` | `67b9d655e6370d667e39bea5eb993e054b44ead0d974137fa8bd538989257e81` | `empty.png` (192×67) |

원본 PNG는 보존했습니다. 런타임 PNG는 투명도 24 미만 가장자리를 제거하고 내용 경계로 자른 뒤 최대 192×80으로 축소했습니다. `interaction_object.gd`가 76×27 월드 크기로 그리고, 작업 중 집은 뒤와 재생 중에는 빈 그림을 사용합니다. `godot --headless --editor --path godot --import`로 Godot 가져오기를 마쳤고, `test_forest_marron_route.gd`를 GUI로 실행해 기본·확장 지도 이동과 [확대 화면](../../../../docs/images/captures/world/forest_marron_20261104/expanded.png)을 확인했습니다.
