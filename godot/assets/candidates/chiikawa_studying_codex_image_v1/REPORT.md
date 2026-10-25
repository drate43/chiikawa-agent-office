# 치이카와 공부 키포즈 후보 1회 생성 (2026-10-26)

- 이미지 모델: Codex 내장 `image_gen` 1회. Gemini/Antigravity 이미지 생성은 호출하지 않았습니다.
- 입력: `references/local/chiikawa_walk_pilot_refs/front_official.png` (SHA-256 `cf4f830525e8efe61c78d56dbcd15ec8edc3e094f206e2166897855c1fddd0d6`), `walk_v2_S_style_ref.png` (SHA-256 `e523498d7e8676f7c3fb8143a9f0a06bf32d72c12f7212a01f8f93696bf62a00`). 참고 원본은 수정하지 않았습니다.
- 출력 원본: `source.png` (1254×1254 RGBA, SHA-256 `ed59583f3e20752b3411fa74ff111618938c516bc231de9d31fd452e12dcb2a2`). 원본 복사본은 Codex 생성 이미지 보관 경로에 남아 있습니다.
- Godot 기존 후처리기: `postprocess_generated.gd`와 `postprocess_spec.json`으로 `studying_S_0.png` 생성. 결과는 128×128 RGBA, SHA-256 `8815c15b41f3d511c77d261c6a6248a67c1e970b9376b51fa91c461dbf50c2c4`입니다.

## 검사 결과

| 항목 | 결과 |
| --- | --- |
| PNG 로딩·크기·실제 알파 | 통과. 원본 네 모서리 알파 0, 후보의 불투명 영역 `(14,10)~(113,113)` |
| 외곽 잘림·검은 배경 | 눈으로 확인한 범위에서 없음. 발의 마지막 행은 기존 프레임과 같은 y=113 |
| 신체 구조 | 두 귀·두 팔·두 발 확인. 책을 양손에 들고 있음 |
| 기존 정면 스프라이트 일치 | **미통과**. 후보 불투명 폭 100px, 기존 걷기 S 프레임 폭 92px. 얼굴선과 전체 머리 비율도 다르게 보임 |
| 원작 고증·사용 승인 | 미승인. 자동 검사로 판정하지 않음 |

**판정:** 기술적 샘플로 보존하되 런타임 클립·`generated/`에 등록하지 않습니다. 추가 생성 없이 기존 공부 소품·모션을 유지합니다. 캐릭터 비율을 맞춘 시안이 확보되면 Canon Inspector에서 실제 표시 크기로 다시 비교합니다.
