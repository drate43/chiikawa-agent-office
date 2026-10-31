# 카니 열매 채집 S 키포즈 후보

판정은 **시각 후보 통과, 런타임·배포 승인 보류**입니다. 사용자께서 GPT 전환을 승인한 범위에서 imagegen으로 한 장만 생성했습니다.

- 원본 `gathering_S_raw.png`는 1358×1159 RGBA이며 SHA-256은 `150f12f49c50e21d5fad82a97a3c5d671c8199d70d062b5528b30ee5f83a1b94`입니다. 생성 원본을 수정하지 않고 복사해 보존했습니다.
- 정면 기준으로 `../kani_action_clips/kani_v1_look_around/sheet.png`(SHA-256 `5818a59b1c81e5b7fcb5e76688a3e231e37cb24699ce64ca5accf0ebf0d7a7ea`), 보조 외형으로 `../kani_v1_walk_candidate/idle_open.png`(`8b01c12429785288a25f0f3ec9e27c40d7a35cfb039bd28a55f660cb42b01119`), 행동 구분용으로 `../kani_action_clips/kani_v1_field_work/sheet.png`(`5886b4e367e794e80759fa44945668755c8adb8155bc3844c03d5b5b0b08bb28`)를 실제 확인하고 reference paths에 전달했습니다. 입력 원본은 수정하지 않았습니다.
- 프롬프트는 작은 몸통·얼굴·게 모양 머리 장식과 짧은 손발을 유지하며 낮은 수풀의 붉은 열매를 손으로 따도록 지정했습니다. 머리 장식을 실제 게의 신체로 바꾸지 않도록 명시했습니다.
- Reference Catalog에는 카니 열매 채집의 공식 근거가 없습니다. 행동·포즈는 `invented` 게임 재구성이며 입력 후보는 공식 원화나 승인 에셋이 아닙니다.
- 실제 알파 0~255를 확인했습니다. 주 피사체의 알파 128 초과 bbox는 `(407,389,969,912)`입니다. 128px 비교본은 이 영역을 잘라 기존 정면 장식 포함 높이 85px에 맞췄습니다. 모든 PNG 해시는 `checks.json`에 있습니다.
- `comparison_1x.png`와 3배 정수 확대본에서 얼굴·장식·몸통·선 굵기를 비교했습니다. 두 팔·두 발이 연결되며 열매를 잡은 손이 읽힙니다. 앞쪽에 새로운 꼬리를 추가하지 않았습니다. 장식·몸통 비율과 선 굵기가 기존 후보에 가깝고, 수풀과 빨간 열매가 풀뽑기와 구별됩니다. 원본 후보의 약간 기운 자세 대신 이번 포즈는 대칭 정면에 가깝습니다.
- 128px 파일은 비교용 파생본입니다. Godot 실행·애니메이션 제작·런타임 연결·manifest/index·공용 문서·커밋은 수행하지 않았습니다. 실제 월드 표시에서 주변 오브젝트와의 겹침 검수는 남아 있습니다.
## 2026-10-30 로컬 런타임 연결

생성 키포즈를 기존 같은 캐릭터의 중립 복귀 프레임과 함께 `sheet.png` 4프레임으로 구성했습니다. 시트 SHA-256은 `1f168b3cc440374bb9140b0a8046ce41ba20457f02b6bfdb05fb2115f53fb4c0`이며 `kani_action_clips/gathering/action.json`에 연결했습니다. 초기 정지·풀 뽑기·채집의 실제 배율 비교는 `docs/images/captures/characters/cast/gpt_gathering_20261030/idle_pull_berry.png`에 있습니다. 로컬 PoC 후보 상태이며 독립 채집 4원화나 배포 승인은 아닙니다.

