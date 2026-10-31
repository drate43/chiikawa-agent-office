# 외곽 주거지 생활 터전 지면 후보

2026-10-30 GPT 이미지 도구로 만든 **게임용 창작 지면**입니다. 원작 공식 외곽 주거지나 배포 승인 에셋으로 취급하지 않습니다. 기존 집·지도·Godot 코드는 수정하지 않았습니다.

- 보존 원본: `ground_original.png` (RGBA PNG, 1536×1024px), SHA-256 `587fc04bee382fbbdb7062d47ab290c725634095da1d830b823945d0e1c6a86d`.
- 실제 표시 배율: `ground_520x347.png` (RGBA PNG, 520×347px), SHA-256 `cfb368789b8803e269a18f6c76535257e8d1b7cdd4099b8f32b85b22ba283304`.
- 생성 원본 경로: `/Users/ymkim/.codex/generated_images/01a18a6c-3fad-79a0-9de6-998f6de2747b/exec-22847f75-168f-4520-a93c-60f8f7651265.png`. 입력은 `../hamlet_shared_yard_20261030/yard_original.png`의 수채화 질감·투명 가장자리와 이전 외곽 지면 시안(`/Users/ymkim/.codex/generated_images/01a18a6c-3fad-79a0-9de6-998f6de2747b/exec-27c0c8da-da90-422f-ac59-d0ca36fed40c.png`)입니다. 두 입력 모두 공식 원화가 아닙니다. 생성·편집 지시는 [PROMPT.txt](PROMPT.txt)에 기록했습니다.
- 고증·후보 경계는 [마을 고증 조사](../../../../docs/VILLAGE_CANON_RESEARCH.md)와 [에셋 아키텍처](../../../../docs/ASSET_ARCHITECTURE.md)를 따릅니다.

## 실제 배율 검수

[scale_comparison.png](scale_comparison.png)는 520×347px 지면 위에 현재 두 집을 각각 게임 크기 96×95px로 겹친 비교 이미지입니다. 후보는 `outer_living` 중심 `(2070,1040)`에 놓는 520×347px 영역을 가정하고, `village_district_candidate.tres`의 집 오프셋 `(-100,-100)`, `(105,-95)`를 적용했습니다. 두 출입구 앞, 중앙 아래쪽, 왼쪽 강변 접근 공간에는 세워진 사물이 없습니다. 낮은 꽃은 외곽 위쪽과 오른쪽에 머뭅니다.

원본 alpha 범위는 0~254이고 네 모서리 alpha는 0입니다. `alpha > 16` 범위는 `(14,32)-(1523,997)`입니다. 생성 도구의 원본 보기에서는 투명 영역의 RGB값이 어둡게 보였으나, 불투명한 연녹색 바탕에 합성한 실제 배율 비교에서는 후광이 나타나지 않았습니다.

## 판정과 적용 조건

**로컬 배치 검토 후보**입니다. 520px 너비에서는 집과 터전의 비율이 안정적입니다. 실제 지도에서 520×347px을 어느 좌표에 두는지, 진입로와 강변 연결 길이 지면 위에 보이는지, 집 앞 이동이 막히지 않는지는 구현 담당자가 게임에서 확인해야 합니다. 기존 `outer_living` bounds는 400×350px이므로 이 이미지는 그보다 가로로 넓습니다. 후보를 bounds에 강제로 압축하면 집 배치와 꽃 가장자리 위치가 달라집니다.
