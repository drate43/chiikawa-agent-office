# 갑옷 매니저 로컬 후보

2026-10-26에 기존 노동 갑옷 스프라이트와 [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)의 포셰트·라멘 갑옷 그림을 각각 참고하여 별도의 투명 PNG 후보를 만들었습니다. 공식 원화는 로컬 참고용으로만 읽었고, 앱 에셋에는 포함하지 않았습니다. 생성 PNG는 승인된 릴리스 에셋이 아닙니다.

| 후보 | 원본 PNG | SHA-256 | 기술 검사 |
| --- | --- | --- | --- |
| 포셰트 갑옷 | `pochette_armor.png` | `77f82dbbc1130d1ac3e1dba5728684a0d6d0000233e7cb5a890718b0605fa386` | 1044×1507 RGBA, 네 모서리 알파 0, 인물 외곽 잘림 없음 |
| 라멘 갑옷 | `ramen_armor.png` | `a47991f5d68eb3163dbf70571f5fa2bb97ba5775bd3b50ebeb46a3dd0ef17c98` | 1044×1507 RGBA, 네 모서리 알파 0, 인물 외곽 잘림 없음 |

게임에서는 원본을 보존한 채 Godot import에서 최대 128px와 mipmap을 사용합니다. [전체 지도 GUI](../../../../docs/images/captures/world/map/village-compact-expanded-v15-1280x720.png)와 [포셰트](../../../../docs/images/captures/world/staff/pochette_armor-gesture-1280x720.png)·[라멘](../../../../docs/images/captures/world/staff/ramen_armor-gesture-1280x720.png) 확대 화면에서 위치·크기·손짓을 확인했습니다. 두 후보는 기존 노동 갑옷보다 선이 굵고 라멘 갑옷의 노란색이 두드러져, 전체 스타일 통일과 확대 화면의 얼굴·갑옷 검수는 남았습니다. 포셰트는 주거지 가판, 라멘은 동쪽 가판의 비에이전트 NPC입니다. 이 배치는 게임용 재구성이며 공식 지리 관계가 아닙니다.
