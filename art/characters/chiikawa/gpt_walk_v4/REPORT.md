# 치이카와 걷기 단일 방향 시험

조회일: 2026-10-26. 이 폴더는 미승인 제작 후보입니다. 128×128 캔버스와 발 기준선 `(64,114)`는 게임 계약이고, 공식 자료의 픽셀 크기를 뜻하지 않습니다.

## 정면 S 참고팩

| 자료 | 원본 URL / 로컬 경로 | SHA-256 | 확인되는 것 | 프롬프트 역할 |
| --- | --- | --- | --- | --- |
| 공식 애니메이션 캐릭터 소개 | <https://www.anime-chiikawa.jp/chara.html> / `references/local/chiikawa/front_official.png` | `cf4f830525e8efe61c78d56dbcd15ec8edc3e094f206e2166897855c1fddd0d6` | 정면 얼굴·귀·몸통·두 발. 팔 하나는 안쪽으로 굽었습니다. 걷기 동작은 보이지 않습니다. | 얼굴 크기·색·선·전체 정체성의 최우선 기준 |
| Fuji TV 공식 정면·측면·후면 클리어파일 | <https://eshop.fujitv.co.jp/c/g_anime/B007088/31335> / `references/local/redraw_preview_archive/fuji-clearfile-official.jpg` | 원본 `5198e4ebb6200f64d00c46daef5f600b20504f144543ac0e6a4a2de6135b755b`, 입력 정면 크롭 `/private/tmp/chiikawa_walk_v4/fuji_front_crop.png`: `fbd5d8fa04ec12f0df3e515f33dc9860489edc69bf9bcc0b74c5f9d42b4c3883` | 정면의 다리 길이와 하단 실루엣. 정지 그림입니다. | 머리·몸·발의 상대 비율 보조 기준 |
| 공식 애니메이션 227화 배급 화면 | <https://abema.tv/video/episode/19-181_s1_p227> / `/private/tmp/chiikawa-anime-ep227.png` | 입력 크롭 `/private/tmp/chiikawa_walk_v4/episode227_front_crop.png`: `e92e044824201053e14b723ca613c39965a8163a821c0a71038b6486ef9235e6` | 정면 전신과 가까이 붙은 짧은 두 발. 눈을 감고 있어 중립 얼굴의 근거는 아닙니다. | 발 길이·접지 위치만 참고 |

Fuji TV 입력 크롭은 원본의 `(335,325)–(475,475)`, 227화 입력 크롭은 원본의 `(240,20)–(565,402)`입니다. `/private/tmp`의 크롭은 작업용 임시 파일이고, 공식 그림을 앱 에셋에 복사하지 않았습니다.

공식 자료 3장은 정면의 정지 자세 또는 단일 장면입니다. 한 발을 드는 순서와 팔 반동은 직접 확인되지 않아 게임용 재구성입니다. 사용자 제공 ChatGPT Pet 시트도 공식 원작 근거가 아닌 보행 박자 참고 자료입니다. 사선 NE·SE의 독립적인 전신 공식 자료는 이번 참고팩에 넣지 않았습니다.

## 생성 전 단일 포즈 프롬프트

> Draw ONE new full-body Chiikawa south/front-facing walking key pose as a game reconstruction. Input 1, official anime character front, is the controlling identity reference: small round ears, face feature spacing, blush size, cream body, thin dark-brown outline, round head/body and short arms. Input 2, Fuji TV official full-body front, controls lower contour and short foot-to-belly proportion; do not copy its static stance. Input 3, official anime episode 227 frontal full-body frame, controls how the two tiny feet join the rounded belly; do not copy its closed-eye expression, shadow or background. Draw exactly one character in a front-facing walking phase: weight supported by the character's left foot (viewer right), the other short foot lifted slightly forward with a visible gap; both feet remain attached and legible at 60px. Opposite arm moves subtly forward. Keep the neutral open-eyed official face and the exact head-to-body ratio from Input 1. No backpack, tool, prop, shadow, floor, gradient, red outline noise, extra limb, large ears, inflated eye or cheek, thick polished contour, detached toe, or side-facing tail. Fully transparent background, crisp flat 2D line drawing. Full figure including ears and feet with margins for placement in a 128×128 RGBA cell at foot pivot (64,114), scaled to approximately 104px visible height. This is one pose, not a contact sheet or a full walk cycle.

## 반려한 다방향 시험

공식 정면과 Fuji TV 3면 크롭을 입력한 2행(N/NE)·3행(E/SE/S) 생성은 `raw/multirow_rejected_N_NE.png` (`9ba4519abad58256f8634e85299b33cbddf401e4c6795a95988012936d1abb90`)와 `raw/multirow_rejected_E_SE_S.png` (`507c726306cca392a9119b178baac49a988c64bef3e117b5e31389feec36483d`)에 원본 그대로 보존했습니다. N과 NE는 얼굴·꼬리 위치가 지나치게 비슷하고, E/SE/S는 공식 자료보다 눈·볼·몸통·선이 두꺼워졌습니다. 방향·포즈 검수에서 반려했으며 프레임 분리·런타임 연결을 하지 않았습니다.

## 정면 S 한 포즈 시험 결과

- 입력: 위 공식 정면·Fuji TV 정면 크롭·227화 정면 크롭 3장. 펫 시트와 기존 GPT 그림은 이 호출에 입력하지 않았습니다.
- 생성 원본: `raw/walk_s_single_pose_source.png`, SHA-256 `86158e941940d467979155a4f96b0d73a875be673c1c7ae8661045d2467f8711`. 원본은 수정하지 않았습니다.
- 검사용 128×128 정렬: `qa/walk_s_single_pose_128.png`, SHA-256 `352015bcb9335cda5f681362ac90a7ee1dc7b42f01b99dc2bfa2c5ff42e5def1`. 원본 알파 16/255 이하를 무시하고 104px 높이, 발 아래 y114로 정렬한 파생본입니다.
- 정면 공식 기준·기존 v3 정면 0번·새 시안을 같은 높이로 비교한 [128px](qa/comparison_128.png) (`90c484a88a6644d513570c895b357f144feb67390f37a1b9d82992935fe92b70`) 및 [60px](qa/comparison_60.png) (`b984f831cf12e28c56357fee0db7dc9e7ee7aa16740d5bf90b8c1e2abd885851`) 자료를 만들었습니다.
- 판정: **반려**. 공식 정면의 얼굴 배치에는 가까워졌지만, 들어 올린 발이 원형 말림으로 변형됐고 60px에서는 발 교대가 보행으로 읽히지 않습니다. 한 포즈부터 목표에 미달했으므로 나머지 프레임과 방향은 만들지 않았습니다. 후보 승인·Godot 리소스·마을 연결도 하지 않았습니다.

공식 정면 정지 그림 3장을 추가하는 방법만으로는 보행 발 모양을 제어하지 못했습니다. 다음 시도에는 같은 S 각도의 **연속 애니메이션 프레임**에서 실제 양발의 접지·들림이 보이는 자료가 필요합니다. 확보 전까지 이 입력을 반복하지 않습니다.
