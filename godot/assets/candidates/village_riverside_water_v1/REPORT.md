# 강변 물 표면 후보 v1

기존 물터의 파란 사각형 물 표면만 게임용 이미지 후보로 바꿨습니다. 사용자가 제공한 초원·숲 장면과 기존 마을 화면의 색감을 참고했습니다. 원작에 동일한 물터가 있다는 근거는 없으며, 공식 원화를 복사한 에셋이 아닙니다.

- 이미지 생성: Codex 내장 이미지 모델 1회. 기존 [`task70-main-water.png`](../../../../docs/images/captures/world/riverside/task70-main-water.png)와 [마을 전체 화면](../../../../docs/images/captures/world/concepts/village-canon-style-overview.png)을 참고했습니다.
- 생성 원본: [`source.png`](source.png), SHA-256 `d6a3574a323d233d37bfd4e8cc08bbe3a926e5c3497fd35f9f8c7649acd0b118`.
- Godot 표시용: [`water.png`](water.png), SHA-256 `1e2c9b19372a41c49697a56b51fc8504093c5ae0c1ef668c6288fa9001d24929`. 실제 RGBA 248×64이며, 알파 10/255 이하의 희미한 배경 잡음을 제거하고 원형 비율에 가까운 240×56 표시 영역을 사용했습니다.
- 적용 위치: [`riverside_life.gd`](../../../scripts/riverside_life.gd)의 기존 물터 좌표입니다. 물 긷기 소품·물결·방문 예약·Navigation·맵 좌표는 유지했습니다.
- 물 앞 발판은 새 이미지를 생성하지 않고 기존 [`bench.png`](../village_bench_canon_style_v1/bench.png)의 목재 판자 부분을 잘라 표시합니다. 같은 색·선 스타일을 유지하며 기존 발판 위치를 사용합니다. [물 표면·발판 Godot 화면](../../../../docs/images/captures/world/riverside/riverside-water-step-v1-900x600.png)에서 확인했습니다.
- 검증: `godot --headless --path godot --fixed-fps 60 --script res://tests/test_riverside.gd`가 7285 checks, 종료 코드 0으로 통과했습니다. [Godot GUI 900×600 화면](../../../../docs/images/captures/world/riverside/riverside-water-art-v1-900x600.png)에서 배치와 색을 확인했습니다. 모두 Fixture이며 Live 방문은 검증하지 않았습니다.

이 파일은 로컬 배경 후보이며 `godot/assets/generated/`로 승격하지 않았습니다.
