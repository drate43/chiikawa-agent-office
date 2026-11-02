# v1 라멘 가게 실내 임시 그림

인접한 `agent-office-next` 프로젝트의 `public/assets/world/v2/ramen-interior.png`(1536×1024 RGBA)를 그대로 복사했습니다. 원본 파일은 수정하지 않았고, 새 그림을 생성하거나 편집하지 않았습니다.

| 항목 | 값 |
| --- | --- |
| 원본 경로 | `agent-office-next/public/assets/world/v2/ramen-interior.png` |
| 원본·사본 SHA-256 | `dc7581b14ee9acf0b4cd59997a04dc69b52edbc7ba4ad6f091931d0d379eb6fe` |
| v1 사용 영역 | `src/village-assets.json`의 `ramen` rect `[0,130,1536,760]`, `ramen-counter` rect `[259,680,1016,123]` |
| 고증 상태 | invented (v1 팬아트 파생, 원작 장면 아님) |
| distribution_allowed | false |

v1의 그림은 팬아트 파생 자료입니다([v1 고지](../../../../../agent-office-next/public/assets/shisa/NOTICE.md)). 비상업 로컬 확인용이며 `generated/`나 앱 릴리스에 옮기지 않습니다.

런타임은 Godot import 리소스(`ramen-interior.png.import`)로 불러옵니다. 스툴 8개 상단 좌표는 빨간 좌석 픽셀을 분석해 `godot/data/ramen_interior.json`에 적었고, 카운터 앞면은 v1의 `ramen-counter` 영역을 같은 그림에서 잘라 손님 위에 다시 그립니다. 사용처는 `godot/scripts/ramen_visits.gd`, 검사는 `godot/tests/test_ramen_interior.gd`입니다.
