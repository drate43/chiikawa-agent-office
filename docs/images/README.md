# 이미지 폴더 안내

이미지의 **용도**를 먼저 구분합니다. 여기 있는 `captures/`는 Godot 실행 화면과 검증 결과이며, 캐릭터 원본이나 게임 배포용 에셋이 아닙니다.

| 용도 | 폴더 | 분류 |
| --- | --- | --- |
| 캐릭터 편집·검수 원본 | [`art/characters/`](../../art/characters/) | 치이카와·하치와레·우사기 등 캐릭터별 |
| 게임용 미승인 후보 | [`godot/assets/candidates/`](../../godot/assets/candidates/) | 캐릭터명 또는 마을 요소명과 동작·버전별 기존 폴더 |
| 승인된 게임 에셋 | [`godot/assets/generated/`](../../godot/assets/generated/) | 검수·권한 게이트를 통과한 결과만 |
| 화면 캡처 | [`captures/`](captures/) | 아래 주제별 폴더 |

화면 캡처는 `characters/{캐릭터}/{종류}`, `activities/{행동}`, `world/{지도·집·조명·소품}`, `ui/{표시 기능}`, `agents/live`로 나눴습니다. 여러 캐릭터가 함께 나오는 행동은 `activities/`에, 캐릭터 고유 외형을 확인하는 그림은 `characters/`에 둡니다. 파일명은 기존 검증 문서·해시 기록과 대조할 수 있도록 유지했습니다.

새 GUI 캡처를 추가할 때에는 해당 주제 폴더에 저장하고, 문서 링크 및 테스트 저장 경로를 같은 작업에서 갱신합니다. 원본 이미지나 Godot 런타임 후보를 화면 캡처 폴더로 옮기지 않습니다.
