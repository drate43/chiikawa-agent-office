# 강변 물통 이미지 시안

- 용도: 강변 공동 물터의 작은 소품 후보. 현재 Godot 도형은 그대로 유지합니다.
- 생성: Codex 내장 이미지 모델 2회. Gemini/Antigravity는 호출하지 않았습니다.
- 참고: `docs/images/captures/world/riverside/task70-main-water.png`의 기존 마을 화면. 원작 공식 이미지가 아니므로 원작 고증 근거로 사용하지 않습니다.
- `source.png`: 1324×1188 RGBA PNG, SHA-256 `46e5222e10fa50ac8b772d097ed61637dd1419b2d1e55d7936cd97f0120f0c5a`. 투명 영역이 있으며 나뭇결·명암이 현재 마을 도형보다 복잡합니다.
- `source_attempt2.png`: 1324×1188 RGBA PNG, SHA-256 `6f540a616d03e9d39b25c9289d199496fad4ad2b83f7ca3679f8adca9bcf531b`. 외형은 단순해졌지만 그라데이션과 손잡이 안쪽의 밝은 잔여 픽셀이 남았습니다.

두 번 모두 현재 맵의 단순한 평면 스타일과 맞지 않아 런타임과 `godot/assets/generated/`에 등록하지 않았습니다. 이 모델로 같은 물통을 반복 생성하지 않습니다.
