# 하치와레 정면 걷기 기준 자세 시험 후보

- Orca Run: `run_cee9c42f1254` (Antigravity `ctx_9669587539b1` → Codex `ctx_f37d65275ca4`)
- 생성 입력: `references/local/hachiware/front_official.png`, `godot/assets/candidates/hachiware_actions_v2/raw/front_idle.png`. 2026년 공식 달력 공개 표지는 정면 실루엣의 보조 참고입니다. 월별 그림은 확인하지 않았습니다.
- 생성: Antigravity `generate_image`가 1024×1024 RGB JPEG를 반환했습니다. 첫 도구 요청은 클라이언트에서 취소되었고, 다음 요청에서 이미지 한 장이 생성되었습니다. 원본은 Orca Antigravity 세션의 `hachiware_walk_s_1792856654874.jpg`이며, SHA-256은 `bff363ba611189e3374b2ef5bbd226caa5a089490cf397786172abefb4863b7a`입니다.
- 후보: [hachiware_walk_s.png](hachiware_walk_s.png), 1024×1024 RGBA, SHA-256 `4c8c59c0d6d4776ce28cfeda3cecd69832350176f445dc90eefe2fc61bc59b90`. Antigravity Worker가 원본의 외곽 흰 배경을 투명 처리해 저장했습니다. 캐릭터 내부 흰색은 유지했습니다.
- 기술 검수: Codex Worker가 같은 경로와 해시로 수신했습니다. PNG 디코딩, 알파 채널, 잘리지 않은 외곽, 검은색·흰색 배경 잔여물, 128×128 축소 시 얼굴·귀·두 발·윤곽선 가독성을 확인했습니다. 원본의 불투명 경계는 `[122,92,899,952)`입니다.
- 런타임 판정: **보류**. 단순히 128×128로 축소하면 불투명 경계가 약 98×108px로, 현재 하치와레 정면 Walk의 77×85px보다 높이가 약 27% 큽니다. 발도 약 5px 내려가므로 크기와 발 Pivot을 맞춘 뒤 다시 확인해야 합니다. 이 한 장에는 발 교대 보행 위상이 없습니다.
- 격리 미리보기: `godot/tests/test_hachiware_walk_s_preview_gui.gd`는 원본 파일을 고치지 않고 메모리에서만 불투명 경계 77×85px, 발 Pivot `(64,114)`에 맞췄습니다. Godot 4.7.2 headless 검사와 실제 900×600 GUI 실행이 종료 코드 0으로 통과했습니다. [GUI 비교 캡처](../../../../docs/images/captures/characters/hachiware/hachiware-walk-s-preview-900x600.png)에서 정렬 후보, 기존 하치와레 Idle, 치이카와·우사기 정면을 같은 발 기준에 놓고 비교했습니다. 이 화면은 실제 월드 동작이나 Idle 전환의 연속 재생 검증은 아닙니다.
- 원작 고증: **미확정**. 공식 정면 참고의 팔은 옆으로 벌어져 있고 이 후보는 내려가 있습니다. 얼굴·발 세부와 채색 차이를 수동 검수해야 합니다. 이미지가 기술 검수를 통과했다는 사실은 고증·배포 승인과 다릅니다.
- 비교 결론: 기존 하치와레 Idle은 공식 정면 참고의 옆으로 벌린 팔에 더 가깝습니다. 새 후보의 아래로 내린 팔은 다른 정지 자세로 활용할 가능성은 있지만, 발 교대가 없어 현재 걷기 Placeholder를 개선하지는 못합니다. 따라서 런타임 교체를 진행하지 않습니다.
- Nano Banana 비교 가능성: Orca Run `run_792a336977ef`의 Antigravity Worker `ctx_baee179b24d6`가 현재 `generate_image` 도구를 읽기 전용으로 조사했습니다. 노출된 입력은 `Prompt`, `ImageName`, `AspectRatio`, `ImagePaths`이고 이미지 모델 지정값이 없으며, 과거 생성 응답에도 백엔드 모델 ID가 없습니다. 따라서 이 후보가 Nano Banana로 생성됐는지 확인할 수 없고, 모델을 고정한 새 비교 이미지도 만들 수 없습니다. 이 조사에서 추가 이미지는 생성하지 않았습니다.
- 생성 출처 추가 확인: 보존된 원본 JPG의 내장 C2PA에 `ChatGPT`, `gpt-image`, `OpenAI Media Service API`가 있으나, 입력 `front_idle.png`에도 같은 정보와 생성 시각이 있습니다. 메타데이터가 입력에서 이어졌을 가능성이 있어 **이번 생성 모델을 판정할 증거가 아닙니다.** 실제 Gemini 웹 이미지 시험 결과는 [별도 기록](../../../../art/characters/hachiware/walk/gemini_web_nano_banana_trial_20261025.md)에 있습니다.

기존 후보와 Godot 리소스는 바꾸지 않았으며, 이 파일은 미승인 시험 후보입니다.
