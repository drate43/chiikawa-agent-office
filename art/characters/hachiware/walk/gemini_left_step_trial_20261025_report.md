# 하치와레 정면(S) 걷기 한 걸음 키포즈 신규 시험 보고 (`gemini_left_step_trial_20261025`)

**출처 확인:** 파일명의 `gemini`는 Antigravity Worker로 생성하려던 작업명을 뜻할 뿐, 실제 이미지 모델의 증거가 아닙니다. 원본 JPG의 내장 C2PA에는 `ChatGPT`·`gpt-image`·`OpenAI Media Service API`가 있으나 **입력으로 사용한 기존 `front_idle.png`에도 같은 제작 정보와 생성 시각이 있습니다.** 입력 메타데이터가 이어졌을 가능성이 있으므로 이 정보만으로 이번 생성 백엔드를 판정할 수 없습니다. Antigravity 도구 응답에도 모델 ID가 없어 실제 이미지 모델은 **미확인**입니다. 릴리스 에셋이나 걷기 프레임으로 적용하지 않습니다.

- **Orca Run / Dispatch**: `run_862a3bc8774c` / `ctx_024ac9cd3a96` (`task_fa10632b0ff0`)
- **호출 횟수**: `generate_image` 정확히 1회 호출 (재생성 없음, 외부 패키지 설치 및 과금 설정 변경 없음, 기존 런타임·Godot 파일 수정 없음)
- **참고 입력**:
  - `references/local/hachiware/front_official.png` (326×370 RGBA PNG, SHA-256 `33f1d048e98dc6538522468aec8f07985f35a9408ba41bff9e9f6581e8ec25c6`)
  - `godot/assets/candidates/hachiware_actions_v2/raw/front_idle.png` (1222×1287 RGBA PNG, SHA-256 `f8846606360fcbf0a044206caac9df38537afabc3a057e5eab0110dc7fd7a246`)
  - 비교 대조군: `godot/assets/candidates/hachiware_walk_s_test_20261025/hachiware_walk_s.png` (1024×1024 RGBA PNG, SHA-256 `4c8c59c0d6d4776ce28cfeda3cecd69832350176f445dc90eefe2fc61bc59b90`), `art/characters/hachiware/walk/rejected_left_step_20261025.jpg` (1024×1024 RGB JPEG, SHA-256 `be67b314ecfa6735b4c28e587fe43b2d0aa4fc3040c7736b3a0ff502eb3227ac`)

## 1. 생성 파일 경로·해시·크기·형식

1. **도구 반환 원본 아티팩트**
   - 경로: `/Users/ymkim/Library/Application Support/orca/antigravity-chat/antigravity-acp/brain/a00fc49d-5cce-4654-9712-25ca54e8cea4/hachiware_left_step_trial_1792858647041.jpg`
   - 형식 / 해상도 / 크기: JPEG (`RGB`, 알파 없음), `1024×1024`, `281,224` bytes
   - SHA-256: `fda19bd9808d3b324f71c2d91377c96c91af26cb15b39b6c64f0b1cd9aa3592b`
2. **보존된 원본 복사본 (신규 경로)**
   - 경로: `art/characters/hachiware/walk/gemini_left_step_trial_20261025.jpg`
   - 형식 / 해상도 / 크기: JPEG (`RGB`, 알파 없음), `1024×1024`, `281,224` bytes
   - SHA-256: `fda19bd9808d3b324f71c2d91377c96c91af26cb15b39b6c64f0b1cd9aa3592b` (도구 반환 원본과 바이트 단위 동일)
3. **외곽 배경 투명화 PNG 시험 후보 (신규 경로)**
   - 경로: `art/characters/hachiware/walk/gemini_left_step_trial_20261025.png`
   - 형식 / 해상도 / 크기: PNG (`8-bit/color RGBA`), `1024×1024`, `408,878` bytes
   - SHA-256: `fe6a5fc76916fe2d3fc59e94cc200d17e19e1110d3c3ebec4077cdaba5c7c3eb`
   - 알파 처리 내역: 단순 포맷 변환이 아니라 이미지 외곽 테두리에서 시작하는 흰 배경 영역(`609,064` px)만 Flood-fill로 `alpha=0` 처리하고, 윤곽선 안쪽의 캐릭터 몸통·눈 하이라이트 등 내부 흰색(`439,512` px)은 불투명으로 보존했습니다. 불투명 경계(Opaque BBox)는 `[165, 76, 859, 948)` (`694×872` px)입니다.

## 2. 육안 검수 및 이전 후보와의 차이

- **실패 후보(`rejected_left_step_20261025.jpg`) 대비 구조 오류 해소**:
  - 이전 실패본에서 화면 오른쪽 발(캐릭터 왼발)이 몸통과 분리된 고리·도넛 형태로 왜곡되었던 문제가 해소되어, 양발 모두 몸통 하단과 자연스럽게 이어진 독립된 U자형 짧은 다리로 생성되었습니다.
  - 이전 실패본에서 끊어졌던 양쪽 귀 하단 외곽선도 이번 후보에서는 머리·귀·볼·몸통·팔다리 전체에 걸쳐 끊김 없이 연속된 짙은 갈색/검정 외곽선으로 연결되었습니다.
- **기존 정면(`front_idle.png`) 및 이전 정지 후보(`hachiware_walk_s.png`) 대비 보행 위상 차이**:
  - `hachiware_walk_s.png`는 팔이 몸통 옆으로 내려가고 양발 하단 높이가 사실상 동일해 발 교대 보행 위상이 없었습니다.
  - 이번 후보는 양팔이 독립되어 있고 발끝 높이에 1024px 기준 `24px` 차이(`y_max = 947` 및 `923`)가 있습니다. 다만 시각상 정지 자세와 크게 구분되지 않으며, 128×128로 줄인 뒤 실제 보행 위상으로 읽히는지는 검증하지 않았습니다.

## 3. 고증 및 기술 미확정 항목

- **Gemini 사용 증거 없음**: Antigravity `generate_image` 도구는 모델 선택 인자를 제공하지 않습니다. 원본 JPG의 C2PA 제작 정보는 입력 이미지와 겹치므로 이미지 생성 백엔드의 증거가 아닙니다. Nano Banana 계열 사용 여부를 확인할 수 없으며, 이 도구로 통제된 모델 비교를 할 수 없습니다.
- **원작 고증 미통과**: 공식 참고(`front_official.png`)와 나란히 보면 눈·입이 더 크고 몸통이 길어 보여 기존 게임 캐릭터와의 일관성이 부족합니다. 귀·가르마 색감과 볼 터치도 추가 검수가 필요합니다.
- **런타임 정렬 미확정**: 현재 원본 불투명 경계는 `694×872` px이므로, 실제 Godot 런타임(`128×128` 캔버스 내 불투명 경계 `77×85` px 및 발 Pivot `(64, 114)`)에 적용하려면 스케일·발 기준점 정렬과 반대 발 스텝 프레임 및 `front_idle`과의 연속 재생 검증이 추가로 필요합니다.
