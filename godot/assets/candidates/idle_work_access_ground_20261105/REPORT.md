# 작업 자리 접근 흔적 파생 지면

2026-11-05 / **FAIL, 적용 불가인 미승인 후보**입니다.
요청보다 약 134px 왼쪽에 줄기가 생성되어 공동 수풀 공간을 침범했습니다.
추가 생성은 하지 않았어요.
원본 지면과 Godot·JSON·공유 문서·30분 QA 앱 창은 변경하지 않았습니다.

## 입력과 생성

입력은 이번에 생성한 `idle_village_loop_ground_right_wide_20261105/right_wide_ground_1440x810.png` 한 장이며, 내장 imagegen 편집 1회를 실행했습니다.
비공개 원화·캐릭터·스크린샷은 외부 전송하지 않았어요.
Gemini 요청은 없었고, imagegen에는 허용된 생성 지면 1장만 첨부했습니다.
자동 승인 거절은 없었습니다.

프롬프트는 기존 지면 전체를 유지하면서 `(1090,300)→(1090,395)`에서 `(1030,420)/(1150,420)`으로 갈라지는 폭 24~32px의 닳은 풀·연한 흙 흔적만 추가하도록 지정했어요.
주 고리보다 가늘고 낮은 대비, y440 아래 연장 금지, 수풀 `(900,445)`·바구니 `(1125,480)` 보존, 시설·잡초·인물·표식 금지를 명시했습니다.
출력 원본은 1672×941px이며, 1440×810px 후보는 전체 축소본입니다.
허용 원본의 픽셀 단위 보존을 보장하는 편집 결과는 아니에요.

생성 원본은 `/Users/ymkim/.codex/generated_images/01a1a693-63ef-7b02-ab81-67f33ae5444d/exec-050f3562-ee5b-44f0-98f1-9d216d243042.png`에 보존했습니다.
게임용 창작 지면이며 공식 지도·원화가 아닙니다.

## 실제 1× 중심선과 폭

중심선은 1440×810 후보에서 직접 읽은 근사 좌표예요.
폭은 중심선 법선 방향 0.5px 간격으로 `R−G≥−8, R>220, R−B>40`인 연한 흙색을 측정했으며, 희미한 녹색 번짐 전체의 폭과는 구분했습니다.

| 구간 | 실제 중심 좌표 | 읽히는 흙색 법선 폭 |
| --- | --- | --- |
| 상단 길 접속 | (956,324) | 기존 주 길과 합류 |
| 줄기 상부 | (956,350) | 12.5px |
| 줄기 중부 | (956,380) | 14px |
| 줄기 하부 | (956,400) | 10px |
| 분기 | (955,420) | 분기부라 단일 폭 제외 |
| 왼쪽 가지 | (922,438) → (891,452) | (922,438)에서 10.5px |
| 오른쪽 가지 | (989,436) → (1008,449) | (989,436)에서 4px, 끝부분 대비 약함 |

요청 중심선은 `03_painted_vs_requested_1x.png`에 파란색, 실제 칠해진 선은 붉은색으로 비교했어요.

| 검수 항목 | 판정 | 근거 |
| --- | --- | --- |
| 작업 목적지 연결 | FAIL | 양 끝이 요청 (1030,420)/(1150,420)에 도달하지 않음 |
| 수풀 공간 유지 | FAIL | 왼쪽 가지가 수풀 직사각형 x835~965/y366~446을 통과 |
| 바구니 공간 유지 | PASS | x1103~1147/y458~502에 새 흔적 없음 |
| 시설·인물·잡초 배경 고정 금지 | PASS | 후보 지면에 시설 그림 없음 |
| 화풍·표식 | PASS | 수채 지면과 같은 질감, 사각 경계·문자·생성 표식 미발견 |
| 다른 지면 보존 | 제한 | 주 고리의 형태는 유사하나 전체 재합성으로 원본 픽셀 보존 불가 |

`02_requested_facility_space_1x.png`는 주민 77px, 수풀 130×80px, 잡초 60×70px, 바구니 44×44px을 로컬에서 합성한 점유 공간 검수입니다.
잡초와 주민을 같은 목적지에 중첩한 비교이므로 실제 작업 포즈나 렌더 순서의 승인 자료는 아니에요.
추가 생성 대신 기존 지면에서 길 그림 없는 짧은 풀밭 진입을 실제 GUI로 검사하는 방향을 디렉터에게 인계했습니다.

## SHA-256

| 역할·파일 | SHA-256 |
| --- | --- |
| 허용된 편집 입력: `godot/assets/candidates/idle_village_loop_ground_right_wide_20261105/right_wide_ground_1440x810.png` | `66a4594ea2345cc7a6ee71ab109e45f068cea5ffa75ef92541bd3099627c89bf` |
| 로컬 주민 치이카와: `godot/assets/candidates/chiikawa_user_sheet_v2/idle_S.png` | `4cbdb352a0db1892ccfb4470069332acc842d3c6b914d597290506c5ad8986c6` |
| 로컬 주민 하치와레: `godot/assets/candidates/hachiware_actions_v2/frame_S.png` | `a50cd87a64eacc5cffd4f1507f1ee6dcafe68ff2c47a59d622e2343e0e3b91bc` |
| 로컬 수풀: `godot/assets/candidates/idle_shared_garden_bush_20261105/state_02_leaves.png` | `7c361fa548274f731bf510b56c6d2147c11eea5bdd7a45cc08be6da41b71af2e` |
| 로컬 잡초: `godot/assets/candidates/village_work_weed_20261030/work_weed.png` | `75903e04944b24fa082e19d0e84903e1a6206b56dc13dc8d10a80df6460c6659` |
| 로컬 바구니: `godot/assets/candidates/village_pantry_basket_20261030/basket.png` | `6476ca8f9f9980e9b9dc7a0d914a4a9b5452efce27bbfd50cfa64b8251289643` |
| `01_imagegen_edit_source.png` | `346e20459726c23cfd1c16dbca844272b9c48e10fe1828bb59aa4da41a8f6bad` |
| `02_requested_facility_space_1x.png` | `0b84afd95b730d4d52f68ad7966f9446ab545c06b13a364d2312b99db23c1ec0` |
| `03_painted_vs_requested_1x.png` | `152f638cb7e357ccc0c4940fb9d2ed68e1458e2c2fce2140414ee0f0060a6342` |
| `work_access_ground_1440x810.png` | `de31ead5c6d65d44367daa2c82910e66f1e895ee806efee53df7133eaa23b492` |
