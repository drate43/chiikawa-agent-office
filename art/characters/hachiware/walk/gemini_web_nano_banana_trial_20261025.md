# Gemini 웹 이미지 후보 비교

- Gemini 웹 대화: https://gemini.google.com/app/9c24df393776a41b
- 이미지 화면에 `Nano Banana 2 사용`이라고 표시된 로그인 계정에서 공식 하치와레 정면 참고와 기존 게임 `front_idle.png`를 첨부했습니다. 이후 대화 모드를 `3.1 Pro`로 변경했습니다. 실제 이미지 생성 백엔드의 모델 ID는 응답에서 확인하지 못했습니다.
- 요청: 하치와레 정면 S 방향의 발 교대 걷기 키포즈 한 장. 캐릭터 외형·팔 2개·다리 2개·투명 배경을 지정했습니다.
- 첫 요청(`3.8 Flash`): Gemini가 `I am currently unable to generate or edit direct image files in this mode.`라고 응답하고 제작 안내 문장만 반환했습니다. 이미지 파일은 생성되지 않았습니다.
- 두 번째 요청(`3.1 Pro`, 같은 첨부 참고): 실제 이미지가 생성됐습니다. 원본 크기 다운로드 버튼은 브라우저 다운로드 이벤트를 반환하지 않아, 화면에 표시된 1024×1024 이미지 픽셀을 캔버스로 복사해 [시험 후보](gemini_web_pro_left_step_20261025.png)로 저장했습니다. 이 경로는 원본 다운로드 파일이나 메타데이터 보존본이 아닌 **화면 렌더 복사본**입니다. SHA-256: `5ded176fd18d27d93ac3a819c2f95de15958c11b976d00e4dfb8ef999fcae2f8`.
- 기술 검수: PNG RGBA 1024×1024이지만 알파가 모두 255로, **흰 불투명 배경**입니다. 팔 2개·다리 2개는 연결돼 있고 이전 실패 후보의 고리형 발은 없습니다. 눈·입·몸통은 기존 `front_idle.png`와 유사합니다.
- Godot 미리보기: `godot/tests/test_gemini_web_hachiware_preview.gd`가 후보를 메모리에서만 77×85px/발 Pivot `(64,114)`에 맞춰 기존 Idle과 비교했습니다. Headless와 실제 GUI가 통과했고 [760×420 비교 캡처](../../../../docs/images/captures/characters/hachiware/hachiware-gemini-web-128-preview.png)를 육안으로 확인했습니다. 이 크기에서는 양발 교대가 거의 보이지 않아 정지 자세와 구별하기 어렵습니다. 흰 배경도 그대로 드러납니다.
- 비교 판정: Gemini 웹 후보는 앞선 Antigravity 도구 후보보다 얼굴과 팔 자세가 기존 `front_idle.png`에 가깝습니다. 하지만 걷기 프레임으로는 부족합니다. 투명화·연속 보행·원작 고증은 미완료이며, **Godot 런타임 에셋은 변경하지 않았습니다.**

별도 Orca Antigravity `generate_image`가 반환한 JPG는 [시험 후보 보고](gemini_left_step_trial_20261025_report.md)에 기록했습니다. 그 JPG의 C2PA 제작 정보는 입력으로 넣은 `front_idle.png`에도 나타나므로 **생성 백엔드 판정에는 사용할 수 없습니다.** Antigravity 도구가 실제 사용한 이미지 모델은 미확인입니다.
