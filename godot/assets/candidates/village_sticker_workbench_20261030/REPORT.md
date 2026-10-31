# 스티커 작업대 로컬 후보

2026-10-30에 내장 GPT `image_gen`으로 한 종류의 낮은 목재 스티커 작업대를 생성했습니다. 공식 원작에서 확인한 소품 외형이 아니라 스티커 붙이기 행동을 설명하는 **게임용 창작(invented)**입니다. 로컬 마을 PoC 후보이며 수동 승인·릴리스 권한·`generated/` 승격은 받지 않았습니다.

## 입력과 보존

- 기존 `village_exam_desk_v1/exam_desk.png`를 눈으로 비교해 낮은 다리·목재 색·상판 원근을 맞췄습니다. 참고 원본은 수정하지 않았고 이미지 생성 입력으로 전송하지 않았습니다.
- `interaction_object.gd`의 `StickerDesk`는 `check_sheet`·`place_sticker` 마커를 사용합니다. `village_art.gd`의 review 구역에는 서류와 스티커가 있는 낮은 공용 작업대가 있습니다. 새 후보는 이 행동을 읽기 쉽게 만드는 한 종류의 소품입니다.
- 생성 도구 원본은 `/Users/ymkim/.codex/generated_images/01a18a29-e44e-7a82-a294-18a44d18364b/exec-5c1b16ba-5570-41cf-8ee0-756f95165056.png`에서 [source.png](source.png)로 바이트 그대로 복사했습니다.
- [build_preview.gd](build_preview.gd)는 Godot 내장 Image로 여백 정리와 Lanczos 축소만 합니다. 원본의 그림·색·알파를 다시 그리지 않습니다.

| 파일 | 형식·크기 | SHA-256 |
| --- | --- | --- |
| [source.png](source.png) | RGBA 1564×1006 생성 원본 | `fc84398b54161b621bc6ad0299254329edec7db2d50e601b10d4f3d5aa8d9676` |
| [sticker_workbench.png](sticker_workbench.png) | RGBA 284×135 여백 정리 후보 | `84d69114a67f8afc6594f0795bb6dafccea2442ba1221b11c97b7df7bb6e9001` |
| [scale_review.png](scale_review.png) | RGBA 320×120 검수 화면 | `99860fb7ca0949133f4baaf709baeae098f9869050888d596bcd74fcdc1b26a5` |

## 검수와 인계

원본 알파 범위는 0~255입니다. 알파>0 경계는 `(0,0)–(1550,1006)`이며 아주 옅은 주변 픽셀이 있습니다. 실물 경계인 알파>10은 `(80,195)–(1485,860)`입니다. 잘림 없이 여백 6px를 포함한 source Rect2는 **`Rect2(74,189,1417,677)`**입니다. 파생 PNG 전체는 `Rect2(0,0,284,135)`로 사용할 수 있습니다.

추천 표시 크기는 **72×34px**입니다. 당초 약 70×45px 범위에서 작업대를 높이 45px까지 늘리면 상판과 스티커가 세로로 찌그러지므로 비율을 유지했습니다. 검수 화면은 왼쪽이 새 후보 72×34px, 가운데가 기존 시험 책상 46×21px, 오른쪽이 새 후보의 2배 최근접 확대입니다. 실제 크기에서 흰 라벨 종이와 여섯 개의 파스텔 스티커가 구별되고 기존 시험 책상의 색·선·상판 원근과 어울립니다. 캐릭터·배경·글자·의자가 없으며 다리가 잘리지 않았습니다. 세부 목재 음영이 기존 책상보다 조금 부드럽지만 작은 배율에서 시각적 밀도가 튀지 않습니다.

`godot --headless --path godot --script res://assets/candidates/village_sticker_workbench_20261030/build_preview.gd`가 종료 코드 0으로 후보와 비교 화면을 생성했습니다. 로컬 로그 쓰기·macOS 인증서·검수용 디스크 이미지 로딩 경고가 있었지만 저장 검증은 성공했습니다. 런타임 연결·배치·이동 검증은 담당 구현자의 후속 범위이며 이 작업에서는 수행하지 않았습니다.

## 생성 프롬프트

```text
Use case: stylized-concept. Asset type: one tiny transparent 2D Godot village prop, a sticker-labeling workbench, displayed at 70 by 45 pixels. One isolated low wooden table, squat and wide, with four very short legs. Gentle high three-quarter top-down view, tabletop long horizontal edge aligned to screen. Rounded honey-beige wood tabletop with muted brown simple hand-drawn outline and almost no grain; pale pastel flat shading. On top: one plain white label paper on the left with two short faint gray horizontal strokes, and one white sticker sheet on the right bearing exactly six large round pastel stickers in two columns and three rows, alternating soft golden orange, muted sage green, dusty pink. Keep paper and sticker sheet distinct and easy to recognize at tiny size. No readable text. Friendly simple storybook anime drawing with thin warm brown outlines, minimal texture, no heavy painterly detail, matching a soft low wooden exam desk. Whole object fills roughly 80 percent of a landscape canvas. Complete silhouette visible with generous transparent margins. True transparent background, no ground, no background color, no cast ground shadow, no characters, no chairs, no books, no signs, no border, no watermark. This is an invented game-use prop, not a recreation of a canonical scene.
```
