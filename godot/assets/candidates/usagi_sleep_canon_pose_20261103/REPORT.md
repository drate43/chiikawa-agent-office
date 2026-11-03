# 우사기 원작 포즈 자는 키포즈 (2026-11-03)

미승인 로컬 후보이고 배포하지 않습니다(`distribution_allowed: false`). 경로·해시·시도별 프롬프트는 `manifest.json`과 `raw/`가 원본입니다.

- 근거: 사용자가 준 게임 속 우사기 자는 모습 스크린샷 한 장(`art/characters/usagi/sleep_context_v1/ref_user_game_screenshot.png`). 눈을 뜨고, 옆으로 눕고, 귀를 뒤로 눕히고, 코풍선이 있습니다. 장면 출처는 확인하지 못했고 게임용 재구성(`invented`)입니다.
- 생성: Gemini 웹 `3.1 Pro`, 요청 3회(성공 1, 재시도 2, 폐기 2). 3회차를 채택했습니다.
- 결과: `sleeping_S_0.png` 128×128, 발 기준점 (64,114), 몸 bbox (20,69)-(108,114).
- 채점(`docs/SPRITE_VISUAL_SCORING.md`): 동일성 17/20, 신체 26/30, 포즈 21/25, 선·색 12/15, 크기 9/10, 합계 **85**(통과). 감점: 얼굴이 기울어 정면 idle보다 알아보기 약하고, 귀가 원작처럼 수평이 아니라 아래로 처지며, 외곽선이 조금 가늘고, 높이가 이전 그림(66px)보다 낮습니다(45px).
- 게임 크기(1x) 판독: 눈 뜸 예, 귀 눕힘 예(약함), 코풍선 예(약함, 약 4px).
- 런타임 연결: `usagi_action_clips/context_sleeping/action.json`의 `sheet_path`. 이전 그림 폴더(`usagi_sleep_context_v1/`, `usagi_sleep_eyes_open_20261103/`)는 그대로 남겼습니다.

## 확인하지 못한 것

실제 창·집 안쪽에서의 크기와 위치, 머리 위 연출 기준 위치(높이가 낮아짐).
