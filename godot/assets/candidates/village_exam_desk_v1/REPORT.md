# 시험 책상 후보 v1

2026-10-26에 작은 시험 책상과 종이 한 장을 생성해 기존 `ExamDesk`에 연결했습니다. 원작 시험장의 확정 외형을 재현한 에셋은 아니에요. 원작 근거의 한계는 [마을 고증 조사](../../../../docs/VILLAGE_CANON_RESEARCH.md)에 있으며, 이번 후보는 로컬 마을 PoC용 게임 재구성입니다.

## 입력과 출력

내장 `image_gen`을 한 번 사용했어요. [기존 벤치](../village_bench_canon_style_v1/bench.png)는 목재 색과 선의 비교 참고이며, 공식 원작 참고 자료가 아닙니다.

| 파일 | 형식과 크기 | SHA-256 |
| --- | --- | --- |
| [source.png](source.png) | 생성 원본, 1715×917 RGBA | `03cf78b8edb51170a3d2a92d12357ea41df241aaa590b5f84b435be72b2422a1` |
| [exam_desk.png](exam_desk.png) | 런타임 후보, 232×104 RGBA | `e0b9135421097473c9daacd0f9e9a9fdb67f586957fc4354eaf5971027a22895` |

원본을 보존한 채 Godot `Image.get_region(Rect2i(275,266,1168,526))`과 Lanczos 축소로 여백을 정리했습니다. 원본의 알파 10 이상 영역은 `(281,272)–(1437,786)`으로, 책상 다리와 외곽선을 포함합니다. 배경은 투명하며 생성 도구로 그린 종이와 목재를 다시 그리지 않았어요.

사용한 프롬프트는 다음과 같습니다.

```text
Use case: stylized-concept. Asset type: one tiny 2D Godot village prop, a small low wooden exam writing table with one white sheet of paper. Transparent background. Game reinterpretation, not a claim about a canonical anime exam site. Subject only: one squat simple honey-beige wood tabletop, softly rounded rectangle corners, four very short legs only partially visible, one plain cream white exam paper centered on top with three tiny soft gray strokes and NO readable text; no pencil because the game animates its own pencil. Gentle high three-quarter top-down view looking south, tabletop long horizontal edge aligned to screen, paper fully visible. Warm muted brown thin hand-drawn outlines, flat pastel anime storybook shading, minimal texture, matching the existing soft pale wooden bench style. Low visual density, clean friendly silhouette readable at only 46 by 30 pixels. Single centered isolated object filling 80% canvas width, complete silhouette, no environment, no characters, no chair, no extra books, no signs, no ground, no border, no watermark.
```

## 적용과 검증

[interaction_object.gd](../../../scripts/interaction_object.gd)의 `EXAM_DESK_TEXTURE`와 `ExamDesk` 그림 분기에 연결했습니다. 실제 표시 크기는 코드에 있으며 예약·해제·시험 마커·연필 동작과 좌표는 유지해요.

- `test_character_actions_v12.gd`가 통과했습니다. 시험 결과 반응과 활동 중단 시 해제를 포함합니다.
- `test_resident_testing_exam.gd`가 380개 검사로 통과했습니다. 주민 시험 진입·예약·해제는 fixture 범위이며 실제 Orca Live는 검사하지 않았어요.
- [900×600 Godot GUI 캡처](exam-desk-v1-gui.png)에서 세 책상의 종이·다리·투명 외곽을 실제 배치로 확인했습니다. 배율은 2.0이며 기존 길과 캐릭터 행동 위치를 유지합니다. 화면 밖 창으로 실행했고 캡처는 새 경로에 저장했어요.

GUI는 샌드박스에서 macOS hiservices 초기화가 멈춰 권한 확장 후 성공했습니다. Headless에는 기존 인증서·비연결 Bridge 로그가 있지만 테스트 종료 코드는 모두 0입니다. 릴리스 승인이나 `generated/` 승격은 하지 않았어요.
