# 우사기 눈 뜨고 자는 키포즈 (2026-11-03)

미승인 로컬 후보이고 배포하지 않습니다(`distribution_allowed: false`). 경로·해시·생성 횟수는 `manifest.json`이 원본입니다.

- 이유: 우사기는 눈을 뜬 채 잔다는 사용자 지적. 이전 그림(`usagi_sleep_context_v1`)은 눈을 감고 있었습니다. 원작 장면은 직접 확인하지 못했고 사용자 말씀을 근거로 했습니다(`canon_status: invented` 유지).
- 생성: Gemini 웹 `3.1 Pro`, 1회(재시도·폐기 0), 대화 https://gemini.google.com/app/ada54cb60c518402. 이전 그림을 포즈 기준, 평소 idle을 눈 모양 기준으로 넣어 눈만 바꿨습니다.
- 결과: `sleeping_S_0.png` 128×128, 발 기준점 (64,114), 몸 bbox (20,48)-(108,114)(이전과 동일).
- 채점(`docs/SPRITE_VISUAL_SCORING.md`): 동일성 18/20, 신체 25/30, 포즈 21/25, 선·색 13/15, 크기 10/10, 합계 **87**(통과). 감점: 눈 하이라이트가 idle보다 조금 크고, 뒷발 경계가 모호하며, 그림만으로는 "자는 중"보다 "누워서 멍하니 있음"으로 읽힐 수 있습니다.
- 런타임 연결: `usagi_action_clips/context_sleeping/action.json`의 `sheet_path`. 이전 그림 폴더는 그대로 남겼습니다.

## 확인하지 못한 것

실제 창과 집 안쪽 화면에서의 모습.
