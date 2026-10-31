# 휴식용 벤치 후보 v1

- 원본: `bench.png`, 1715×917 RGBA PNG. SHA-256 `9c0a0cb156f36650d883f68ffb01bfb553dbe93c2f91d3eb9b200b1092f8b0d9`.
- 제작: 현재 Godot 휴식 공간 화면을 색·크기 참고로 입력해 한 번 생성했습니다. 공식 원작 배경 자료를 직접 입력하지 않았고, 원작 고증 승인 그림도 아닙니다. 원본 PNG는 수정하지 않았습니다.
- 기술 검사: 알파 16 초과 본체 범위는 `(481, 307)`~`(1232, 658)`이며, 네 모서리 알파는 0입니다. 런타임에서 해당 영역을 84×40px 타일로 축소합니다.
- 적용: [`village_tile_background.gd`](../../../scripts/village_tile_background.gd)의 `Furniture` 타일 레이어에 기존 쉼터 벤치 좌표로 배치합니다. 선택형 확장 지도에서는 외곽 주거지의 두 번째 벤치에도 같은 타일을 재사용합니다. 길·충돌·상호작용 좌표는 그대로입니다.
- GUI 확인: [쉼터 근접 화면](../../../../docs/images/captures/world/concepts/village-tile-background-rest.png). 로컬 PoC 후보로만 사용합니다.
