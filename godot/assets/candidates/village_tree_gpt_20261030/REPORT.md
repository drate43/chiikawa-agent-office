# 단순 수관 나무 로컬 후보

2026-10-30, GPT 내장 이미지 도구로 나무 한 종류를 생성했습니다. 기존 GUI 전경 나무의 세밀한 잎과 픽셀처럼 보이는 경계를 줄이기 위한 게임용 창작(`invented`)이며 원작 고증·릴리스 승인을 뜻하지 않습니다.

- 원본: `tree_source.png`, 1230×1278 RGBA. 생성 결과를 그대로 복사했으며 수정하지 않았습니다.
- SHA-256: `8f7fca5f7b65964d9f86cc65f3d35dcb1c29dbc8ac0594b2a5459d90ff38331b`
- 도구 원본: `/Users/ymkim/.codex/generated_images/01a18a12-c180-7473-afbc-26d84093d16b/exec-5ccff5ad-d0f4-411e-800b-107b5c1b9e1b.png`
- 입력 이미지: 없음. 제작자가 현재 GUI 전경 나무와 배경을 비교했으며 생성 입력에는 첨부하지 않았습니다.
- 형식 검사: 알파 범위 0~255, 알파 8 초과 본체 경계 `(223,196)-(1041,1050)`. 여백에 낮은 알파 잔여가 있어 권장 소스 영역은 `Rect2(221,194,822,858)`입니다.
- 원본 육안 검사: 하나의 연결된 수관, 짧은 갈색 줄기, 넓은 연녹색 명암면입니다. 배경·바닥·별도 그림자·문구·점묘·잘림이 없습니다. 아래쪽 잎 층은 요구한 두세 층보다 조금 많지만 기존 전경 나무보다 세부가 크게 줄었습니다.
- 배치 인계: 기본 세 변형은 같은 원본을 서로 다른 표시 크기로 사용합니다. 원본 검수는 통과했으며 실제 게임 배율의 층 구분·캐릭터 가림은 런타임 통합 후 확인합니다. 코드와 승인 에셋은 수정하지 않았습니다.

## 생성 프롬프트

ONE isolated small deciduous tree sprite for a gentle 2D cartoon village game, truly transparent background. One single round leafy canopy above a short light brown trunk. Three simple broad gently scalloped pale green leaf color masses total, not individual leaves: light yellow-green upper canopy, soft sage middle green, muted warm green lower shadow. Thin soft warm brown organic outline. Very restrained clean hand-drawn children's picture book design, low contrast, extremely simple readable silhouette at only 100x104 pixels. Short slightly tapered trunk visible below canopy with at most one tiny fork; no roots. Near frontal mild elevated game view, not isometric. Match cute small hand-drawn characters on bright pale yellow-green watercolor meadow. Keep whole tree centered with transparent padding, no cropping. NO other trees, background, ground, grass, flowers, cast shadow, soil, border, lettering, photorealism, texture noise, individual leaf details, stippling, pixel art, black outlines or black pixels. This is an invented game prop, not a recreation of an official design.

## 실제 게임 배율 검수

`village_prop.gd`의 네 나무 슬롯에 같은 원본을 연결하고 기존 표시 크기·충돌 크기를 유지했습니다. 기본·확장 전체 지도와 숲·휴식 구역 GUI에서 수관과 줄기가 읽히며 기존 점묘 명암보다 배경과 자연스럽게 이어지는 것을 확인했습니다. 지면 타일이 앞나무를 덮던 렌더 순서도 함께 조정했습니다. [최종 숲 화면](../../../../docs/images/captures/world/visual_cleanup_20261030/final_forest.png)에서 확인할 수 있습니다. 로컬 후보 적용은 통과이며, 원작 고증·릴리스 승인은 아닙니다. 같은 나무의 크기 변형을 재사용해 형태 다양성은 이전보다 줄었습니다.
