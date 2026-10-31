# 마을 ② 힘을 뺀 콘셉트 — GPT 비교

상태: **시안 검토 중**. Godot 런타임·승인 에셋에 연결하지 않았습니다.

## 근거와 입력

- 사용자 순서: 고증 조사 → 힘을 뺀 콘셉트 → 콘셉트 → 요소별 그림 → 그림 간 비교 → 배치. 세부 기준은 [`VILLAGE_CANON_RESEARCH.md`](../../../../docs/VILLAGE_CANON_RESEARCH.md)의 ①~⑥을 따릅니다.
- 대상 배치: 현재 [Godot 기본 지도 캡처](../../../../docs/images/captures/world/concepts/village-ground-v1-base.png). 길·구역 좌표는 `godot/world/village_layout.tres`가 원본입니다.
- 색 참고: 기존 [`village_ground_v1/ground.png`](../village_ground_v1/ground.png).
- 분위기 참고: [공식 Chiikawa Pocket 홍보 화면](https://gl.chiikawa-pocket.com/en/)의 `cherry_mock.Bs5PBlLw.png`를 로컬 검수용 `references/local/village/chiikawa_pocket_mock.png`에 보관했습니다(SHA-256 `46c5d682b253a45cebd7ac50aa82bb0bf0707c24734cbd26d3b7a73ccc3b80e3`). **별도 공식 게임의 화면**이며 이 프로젝트 지도 배치의 원작 근거가 아닙니다.
- 프롬프트 방법: [OpenAI 이미지 가이드](https://help.openai.com/en/articles/11084440-images-in-chatgpt)의 참고 이미지·부분 수정과 [Google 이미지 프롬프트 가이드](https://ai.google.dev/gemini-api/docs/imagen-prompt-guide)의 대상·맥락·스타일 구분을 적용했습니다. 현재 지도=배치, 공식 게임 화면=분위기, 지면 PNG=색이라는 역할을 지정했습니다.

## 결과

| 파일 | 검수 |
| --- | --- |
| [`attempt1.png`](attempt1.png) | 1983×793 RGB PNG, SHA-256 `442b56df294d6b3bdec6363f8aa7e376947bf7c3e0c46e4e94ffd152d97fa40f`. 독립 생성으로 시도했으나 나무 묘사가 지나치게 구체적이고 길 연결이 바뀌어 ② 단계에서는 불합격입니다. |
| [`edit_candidate.png`](edit_candidate.png) | 2048×768 RGB PNG, SHA-256 `3b22ee6d9c12f5cd7d2fb83b312c30dd29bd2bf6b4c8f800925d9602349f4372`. 현재 지도 화면을 편집 대상으로 지정해 색 면과 수목 덩어리를 단순화했습니다. 낮은 밀도와 분위기는 검토 가능하지만 길의 정확한 곡선·교차점은 원본과 다르므로 실제 지도 이미지로 사용할 수 없습니다. |

두 파일 모두 **색·밀도 검토용 시안**입니다. 현재 지면, 길, 충돌, Navigation, 미니맵은 유지합니다. ③ 콘셉트로 진행하려면 ②의 분위기를 비교하고 실제 길 좌표는 코드에서 가져오는 방향을 확정해야 합니다. 개별 길·나무 PNG와 Godot 배치는 그 뒤 단계입니다.
