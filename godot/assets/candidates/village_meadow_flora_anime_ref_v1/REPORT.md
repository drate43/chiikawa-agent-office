# 초원 풀·꽃무리 후보 v1

- 생성일: 2026-10-26. 사용자 제공 일상 초원 장면과 2026년 극장판 숲 장면을 이미지 생성 도구의 참고 입력으로 사용했습니다. 원본 장면을 게임 에셋으로 자르거나 복사하지 않았습니다. 극장판 섬 축제 장면은 기본 마을 배치 근거로 사용하지 않았습니다.
- 출력: [flora.png](flora.png), 1774×887 RGBA PNG, SHA-256 `cf3b3228469e39339e5074c49914aa99c5a9a3254faa579104cb2961075bd79a`. 이미지 생성 원본은 보존하며 Godot에서 표시 영역만 선택합니다.
- 적용: `village_tile_background.gd`의 `MeadowFlora` 장식 레이어에 배치합니다. 초원·숲·동쪽 산책길의 기존 좌표에서 길과 42px 이상 떨어진 자리만 선택합니다. 충돌, 작업 구역, 이동 경로는 변경하지 않습니다.
- 검수: PNG·알파 채널 확인, Godot 기본·확장 지도 Headless 타일 검사 통과, 900×600 GUI에서 [전체 지도](../../../../docs/images/captures/world/concepts/village-canon-style-overview.png)와 [숲](../../../../docs/images/captures/world/concepts/village-canon-style-forest.png) 배치를 확인했습니다. 원작 배경 원화의 확정 복제 또는 릴리스 승인 에셋이라는 뜻은 아닙니다.
