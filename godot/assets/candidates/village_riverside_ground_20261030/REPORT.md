# 강변 물터 가장자리 지면 후보

`riverside_ground.png`는 로컬 마을 PoC의 **미승인 게임용 창작 후보**입니다. 원작의 특정 장면 또는 공식 원화로 취급하지 않습니다. [마을 고증 조사](../../../../docs/VILLAGE_CANON_RESEARCH.md), 현재 Godot 강변 화면(`/private/tmp/chiikawa-riverside-layout-20261030.png`), 기존 [`riverside_district_20261029/scene.png`](../riverside_district_20261029/scene.png)를 참고했습니다. 기존 원본은 수정하지 않았습니다.

- 제작: GPT 내장 이미지 생성 도구, 2026-10-30. 강변 물터 지면 한 요소를 새로 생성했습니다.
- 파일: `riverside_ground.png`, 1214×1296 RGBA. SHA-256 `353ad958eb490cdf26f1005216c7fb58df53c4a16b8918278df4e5e1247290f7`.
- 프롬프트 요지: 밝은 크림색 모래와 마른 자갈 둔덕을 그리고 오른쪽 아래로 갈수록 촉촉한 회갈색 자갈이 늘어나 물가 방향이 읽히게 합니다. 물·물통·발판·표지판·캐릭터는 그리지 않고 바깥을 투명하게 요청했습니다.
- 실제 배율 검수: 223×238px 미리보기 `/private/tmp/chiikawa-riverside-ground-at-runtime.png`. 작은 크기에서도 위쪽의 밝은 둔덕에서 오른쪽 아래의 물가 쪽으로 이어지는 방향이 보입니다. 네 모서리는 알파 0이며 중앙은 알파 252입니다.

이 후보에는 **물이 없습니다**. 현재 `riverside_life.gd`의 물 표현 및 물 긷기·복원 작업 위치와 실제 합성해야 합니다. 후보의 오른쪽 아래 자갈이 기존 물 가장자리와 겹칠 수 있으므로, 물 위에 덮이지 않게 레이어와 위치를 GUI에서 검수해야 합니다. 지면 바깥의 투명 영역은 기존 도로·풀밭이 보이도록 남겼습니다. 검수 전에는 `godot/assets/generated/`로 승격하지 않습니다.
