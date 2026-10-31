# 둥근 바위 로컬 후보

2026-10-30, GPT 내장 이미지 생성 도구로 바위 한 종류를 제작했습니다. 원작 특정 소품을 재현한 그림이 아니라 게임용 창작(`invented`)이며 릴리스 승인 에셋이 아닙니다.

현재 GUI 전체 지도와 기존 `village_rock_canon_style_v1/rock.png`를 비교했습니다. 기존 바위는 작은 표시 크기에서 이끼·균열·여러 음영이 뭉쳐 보이므로 단일 실루엣과 낮은 대비의 명암으로 단순화했습니다. 좌표·충돌은 바꾸지 않습니다.

- 원본: `rock_source.png` (1517×1037, RGBA). 생성 결과를 그대로 복사했으며 수정하지 않았습니다.
- SHA-256: `173b80f1c277fb63c778a2f39ce03b5428699c8b2f407cd9a6d7f8db8298c4b9`
- 도구 원본: `/Users/ymkim/.codex/generated_images/01a18a12-c180-7473-afbc-26d84093d16b/exec-ed6fa95b-f4b7-4c25-9ff6-bcd4531c4a68.png`
- 입력 이미지: 없음. 기존 GUI·바위는 제작자가 비교했으며 생성 입력에 첨부하지 않았습니다.
- 형식 검사: 알파 범위 0~255. 알파 8 초과 본체 경계 `(466,382)-(1049,709)`이며 캔버스 가장자리에 닿지 않습니다. 여백의 매우 낮은 알파 잔여는 본체 소스 영역으로 제외합니다.
- 런타임 연결: [`village_prop.gd`](../../../scripts/village_prop.gd)의 `ROCK_TEXTURE`와 바위 그리기에 적용했습니다. 표시 영역과 소스 영역의 원본은 해당 코드입니다.
- 원본 육안 검사: 단일 돌, 글씨·배경·추가 물체 없음, 실루엣 잘림 없음. 실제 GUI의 전체 지도와 토벌 구역 확대 화면에서도 단일 돌로 읽히며 투명 사각 테두리·잘림·길 가림이 없는 것을 확인했습니다. 이전 이끼·균열의 뭉침이 줄어 로컬 후보 적용은 통과입니다. [검수 화면](../../../../docs/images/captures/world/visual_cleanup_20261030/after_battle.png)에서 확인할 수 있습니다. 지면에 원래 그려진 푸른 돌과 나무의 세밀한 명암은 이번 교체 대상이 아니므로 배경 전체의 화풍 통일 완료를 뜻하지 않습니다.

## 생성 프롬프트

Create ONE isolated small rounded field stone game sprite on a truly transparent background, no other objects. Intended use: gentle 2D storybook village game, rendered only 44 pixels wide by 30 pixels high next to cute small characters. Shape: single asymmetrical smooth low pebble/boulder, broad squat oval base, rounded top, width-to-height around 1.5. Mild elevated front view, not isometric. Style: very simple clean hand drawn Japanese children's cartoon background prop, thin warm gray-brown outline with slight organic waviness, pale warm gray-beige flat fill, ONE restrained muted taupe shadow shape on lower right. Only one tiny short curved mark on surface. Restrained low contrast. Avoid photorealism, granular textures, watercolor grain, complex cracks, moss, foliage, highlights, rocky facets, piles, ground, cast shadow, scenery, text, border. Keep the entire single stone inside generous transparent padding, centered. This is an invented village prop, not an official reference recreation.
