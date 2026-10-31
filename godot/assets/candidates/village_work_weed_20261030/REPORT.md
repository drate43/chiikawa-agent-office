# 풀밭 작업용 잡초 로컬 후보

2026-10-30에 내장 GPT `image_gen`으로 밑동 하나에 넓고 긴 잎 네 장이 모인 잡초 한 종류를 생성했습니다. **게임용 창작(invented)** 후보이며 원작의 특정 식물이나 장면을 고증한 결과가 아닙니다. 로컬 마을 PoC 후보로만 전달하며 수동 승인·배포 권한·`generated/` 승격을 받지 않았습니다.

기존 `interaction_object.gd`의 `Weed`는 세 개의 녹색 선을 그리고 뽑기와 재성장에 따라 이동·축소합니다. 새 후보는 같은 행동 대상의 식별력을 높이도록 넓은 초록 색면과 갈색 외곽선으로 만들었습니다. 캐릭터·뿌리·흙덩이·화분·꽃·배경은 없으며 잎맥과 세밀한 질감도 없습니다. 공식 참고 원본을 생성 도구에 입력하지 않았습니다.

## 원본과 검수

생성 파일 `/Users/ymkim/.codex/generated_images/01a18a29-e44e-7a82-a294-18a44d18364b/exec-52bd4d67-80fc-4e24-b76c-c3987fad86c4.png`를 [source.png](source.png)로 바이트 그대로 보존했습니다. [build_preview.gd](build_preview.gd)는 Godot Image의 영역 추출과 Lanczos 축소만 수행합니다.

| 파일 | 형식·크기 | SHA-256 |
| --- | --- | --- |
| [source.png](source.png) | RGBA 1145×1374 원본 | `80637412152756026c0701c0904dcc0e5e26bd6518ad8ec19d82492cd3e50e91` |
| [work_weed.png](work_weed.png) | RGBA 207×191 여백 정리 후보 | `75903e04944b24fa082e19d0e84903e1a6206b56dc13dc8d10a80df6460c6659` |
| [scale_review.png](scale_review.png) | RGBA 160×100 검수 화면 | `7bd9dfa43872aa6574d9333e527e8d7518e511f8509918364a74113edb461420` |

알파 범위는 0~255입니다. 원본의 알파>0 경계는 `(33,120)–(1123,1253)`이며 미세한 주변 픽셀이 있습니다. 알파>10 실물 경계는 `(70,181)–(1094,1125)`입니다. 여백 6px를 포함한 **source Rect2는 `Rect2(64,175,1036,956)`**입니다. 파생 후보는 전체 **`Rect2(0,0,207,191)`**를 사용하면 됩니다.

추천 표시는 요청한 **20×24px**입니다. 원본은 옆잎이 펼쳐져 가로가 조금 더 넓으므로 화면에서는 가로를 좁혀 세로가 긴 작업용 잡초로 보이게 했습니다. 원본과 파생 후보의 비율은 보존했고, 이 표시 비율 조정은 검수 화면에서만 적용했습니다. [검수 화면](scale_review.png)은 왼쪽이 실제 20×24px이고 오른쪽이 최근접 3배 확대입니다. 잎 네 장과 하나로 모인 밑동이 구분되며, 가느다란 선 세 개보다 초록 잎의 면이 읽힙니다. 두 가지 초록 색면은 단순한 명암이며 잎맥이 아닙니다. 잎 끝과 밑동은 잘리지 않았습니다.

`godot --headless --path godot --script res://assets/candidates/village_work_weed_20261030/build_preview.gd`가 종료 코드 0으로 저장 검사를 통과했습니다. 환경의 로그 쓰기·macOS 인증서 경고가 있었지만 PNG 생성은 성공했습니다. 런타임 뽑기·재성장·이동 검증은 후속 구현 담당자의 범위입니다. 런타임과 공유 문서는 수정하지 않았습니다.

## 생성 프롬프트

```text
Use case: stylized-concept. Asset type: ONE tiny 2D Godot village work weed prop, transparent PNG, intended final display 20 by 24 pixels. Subject: one compact clump of exactly four long broad tapered green leaves, all joined at one single narrow base at the bottom. Two middle leaves point mostly upward, side leaves bend out gently, tallest middle leaf softly curved, asymmetric natural silhouette, roughly as wide as 0.8 of total height. Each leaf is a substantial solid pale muted green shape, not a thin stroke. Very simple flat pastel Japanese storybook anime drawing, warm thin muted brown outlines, large clean green color surfaces, at most a single subtle flat lighter green color variation. No leaf veins, no fine texture, no hatching, no brush grain, no tiny extra grass blades. The base joins cleanly without an exposed root or earth. Whole silhouette fully visible, centered with clear transparent margin. Recognizable at 20x24 pixels. Inert invented local game-use weed, not a claim of exact canonical botanical species. No characters, hands, soil clod, dirt, roots, pot, flowers, seeds, stems sticking below the base, stones, shadow, ground, background, border, text, watermark. Genuine transparent background. Make the four broad green leaf shapes easy to identify as a drawable game prop rather than a sparse three-line grass sketch.
```
