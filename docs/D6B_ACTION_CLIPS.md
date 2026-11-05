# D6b 행동 클립 계약 연결과 생성 이미지 후처리

에셋 트랙이 `action.schema.json`을 따르는 클립을 넣으면 코드 수정 없이 재생하고, 없으면 기존 연출(Godot 소품·Tween, 기존 grass_pull 후보)을 그대로 씁니다. 모든 산출물은 미승인 후보입니다.

## 클립 추가 방법

1. `godot/assets/candidates/<character_id>_action_clips/`(승인 뒤에는 `godot/assets/generated/<character_id>_action_clips/`)에 클립 폴더를 만듭니다. `generated/`가 먼저 검색됩니다.
2. 클립마다 `action.json`(스키마 필수 필드 + `sheet_path`)과 시트 PNG를 둡니다. `behavior`는 `contracts/action_catalog.json`의 ID입니다. 시트는 128px 셀이며 **행 = `directions` 순서의 그린 방향(`mirrored_from`의 키는 행이 없음), 열 = 프레임**입니다. 크기는 `frames_per_direction*128` × `그린 방향 수*128`이어야 합니다.
3. 같은 폴더의 `index.json`에 매니페스트 경로를 한 줄 추가합니다.

릴리스용 클립은 `godot/assets/generated/<character_id>_action_clips/<clip_id>/action.json`·`sheet.png`와 index를 사용합니다. manifest의 `distribution_allowed: true`는 권한 확인 후에만 설정합니다. 각 시트에는 [`action_approval.schema.json`](../contracts/schemas/action_approval.schema.json)에 맞는 별도 승인 기록을 `reviews/approved/`에 둡니다. 기록의 `sheet_path`·SHA-256·캐릭터/행동 ID가 실제 파일과 같고, 수동 승인·공식 참고 존재·참고 파일 해시가 확인되어야 배포 검사를 통과합니다. `generated/`로 복사만 해서는 승인되지 않습니다. 배포 빌드는 `ActionClips`의 후보 검색 루트를 임시 내보내기 입력에서 제거합니다. 현재 후보들은 이 조건을 통과하지 않았습니다.

```json
{ "version": 1, "character_id": "chiikawa", "clips": ["hunting/action.json", "surprised/action.json"] }
```

형식 예시는 `godot/tests/fixtures/action_clips/chiikawa_action_clips/`(합성 시트이며 에셋이 아님)입니다. 스키마와 어긋나거나 시트 크기가 틀린 클립은 경고(`Action clip skipped`)와 함께 건너뛰고 기존 연출을 씁니다. 한 behavior에 클립이 여럿이면 캐릭터 프로필의 `behavior_variants`가 요청한 `animation_id`를 먼저 찾고, 없으면 인덱스에서 먼저 나온 클립을 씁니다. `animation_id`를 생략하면 `action_id`가 재생 ID입니다.

`ActionClips.new(character_id)`는 기존처럼 전체 인덱스를 로드합니다. 독립 새 마을은 `ActionClips.new(character_id, clip_ids)`로 `village.json.action_clip_ids`의 클립 폴더만 로드합니다. 이 선택 목록은 실제 사용 행동의 시트 의존성을 나타내며 후보의 승인 상태를 바꾸지 않습니다.

## 재생 규칙

- `display_scale`은 선택 양수이며 클립의 모든 프레임에 적용하는 명시적 균일 배율입니다. 귀·꼬리·갈기·소품을 제외한 얼굴 기준으로 크기를 맞출 때 사용하며, 지정하면 `body_height` 자동 맞춤보다 우선합니다. 프레임마다 배율을 달리하지 않습니다. 생략하면 기존 `body_height` 또는 캐릭터 기본 배율을 사용합니다.

- `body_height`는 선택 필드이며, 귀·꼬리·무기를 제외한 원본 셀의 몸 높이(px)입니다. 지정하면 `frame_geometry.gd`의 목표 몸 높이에 맞춰 가로·세로를 같은 배율로 조정하고 발 피벗을 유지합니다. 생략한 클립은 기존 캐릭터 배율을 사용합니다.
- `weapon_in_art`는 선택 boolean입니다. true인 사냥 클립은 그림 안에 무기가 있으므로 Godot의 대체 무기를 추가로 그리지 않습니다. 생략하면 기존 연출을 유지합니다. 필드 정의의 원본은 `contracts/schemas/action.schema.json`입니다.
- `furniture_in_art`가 true이면 해당 클립이 실제 재생 중일 때 작업 지점의 책·책상 그림을 생략합니다. 예약·작업 주기·마커는 유지하며 걷기·수면·작업 해제 시 소품 표시가 복원됩니다. 우사기 쓰기 후보의 작은 책상 중복을 막는 데 사용합니다.
- F2의 현재 클립 고증은 로드된 manifest의 `canon_status`를 애니메이션별로 보관해 표시합니다(`action_clips.gd.clip_provenance`). 행동 카탈로그의 `BEHAVIOR_CANON`과는 별개입니다. 등록되지 않은 애니메이션과 후보의 승인 상태는 `미확인`으로 남깁니다.

- 선택: 활동 → 행동은 `behavior_controller.gd`의 `ACTIVITY_ACTIONS`가 정하고(`exam`은 카탈로그의 `qualification_exam`), `waiting_approval`은 `waiting`, `unknown`은 `idle`, 음식이 있는 휴식 지점의 idle은 `eating`, 그 밖의 idle은 `resting`을 찾습니다. 같은 활동의 다른 behavior(idle의 `resting`·`eating`)는 서로 대신하고, 클립이 없으면 기존 resting 플레이스홀더 모션을 그대로 씁니다. `waiting`은 `approval_wait` 반응(`REACTION_ACTIVITY`)으로, `idle`은 `unknown` 상태의 정지 자세로 재생하며 이 둘은 `minimum_duration` 대기를 적용하지 않습니다. 활동·behavior 대응은 `scripts/action_clips.gd`의 `BEHAVIOR_ACTIVITY`(카탈로그 런타임 사본)입니다. `contracts/`는 `res://` 밖이라 실행 중 읽을 수 없어 `frame_geometry.gd`와 같은 방식으로 사본을 두며, `test_action_clips.gd`가 카탈로그와 같은지 검사합니다. 카탈로그의 활동·behavior를 바꾸면 이 사본도 함께 바꿉니다.
- 반응: 작업 실패 `startled` → `surprised`, 확인된 테스트 `test_passed` → `celebrating`, `test_failed` → `disappointed`. `show_reaction`/`clear_reaction`에 붙어 있어 반응 시간이 지나면 기존대로 해제됩니다.
- 방향: 요청한 방향의 클립이 있으면 그것, 없으면 정면(S) 클립, 그 밖은 추측하지 않고 기존 연출입니다. `mirrored_from` 방향은 로드할 때 원본 방향 프레임을 좌우 반전해 별도 애니메이션(`clip_<behavior>_<DIR>`)으로 만듭니다.
- `loop_policy`: `loop`는 반복, `once`·`hold_last`는 한 번 재생하고 마지막 프레임에 머뭅니다(다음 방문 때 처음부터). `once`가 끝난 뒤 자동으로 idle로 돌아가는 동작은 아직 없습니다.
- `minimum_duration`: 작업 클립은 `BehaviorController.MINIMUM_DWELL_SECONDS`(6초)와 비교해 더 긴 쪽만큼 활동 전환을 미룹니다. 반응 클립은 반응 시간(0.9초·1.8초)과 비교해 긴 쪽을 씁니다.
- `required_props`: 작업 지점의 `InteractionObject.kind`가 필요한 소품 목록을 모두 만족하는 클립만 선택합니다. 조건이 맞지 않으면 같은 행동의 다른 클립이나 기존 연출을 사용합니다.
- `interrupt_priority`: 새 활동에 쓸 수 있는 클립의 값이 현재 클립보다 클 때만 현재 작업의 최소 체류 시간을 앞당겨 전환합니다. 값이 같거나 낮으면 기존 대기를 유지합니다. 캐릭터 고유 동작이 겹칠 때도 높은 우선순위가 낮은 동작을 보호합니다.
- 캐릭터 지원 범위는 캐릭터별 인덱스와 매니페스트의 `character_id` 일치로 검증합니다. 구역은 `village_layout.tres`의 활동→구역 매핑이 원본이며 클립 매니페스트의 `world_location`은 이동 경로를 바꾸지 않습니다.
- 기존 grass_pull 후보(`CharacterActionManifest`)는 그대로 둡니다. 계약 클립이 있으면 먼저 쓰고 없으면 기존 매니페스트 경로가 동작합니다. 잡초 뽑기 클립이 있으면 Godot의 당기기 프레임 미리보기 연출은 건너뜁니다.
- 이름 규칙: 클립 애니메이션은 `clip_<animation_id>_<DIR>`입니다. `animation_id`를 생략한 기존 클립은 `action_id`를 사용합니다.

## 검증

```sh
CHIIKAWA_BRIDGE_PORT=19xxx perl -e 'alarm 120; exec @ARGV' godot --headless --path godot --fixed-fps 60 --script res://tests/test_action_clips.gd
```

합성 픽스처로 ① 클립 재생(반전 방향 W 포함), ② 클립이 없을 때 기존 조회 결과 유지, ③ 카탈로그 사본 일치를 검사합니다.

## 생성 이미지 후처리

`godot/tests/postprocess_generated.gd`가 이미지 생성기(agy) 결과의 흰 배경 한 장(N포즈, 가로 한 줄 또는 격자)을 128×128 투명 PNG N장으로 바꿉니다.

```sh
godot --headless --path godot --script res://tests/postprocess_generated.gd -- res://path/to/postprocess_spec.json
```

| 스펙 키 | 의미 | 기본 |
| --- | --- | --- |
| `input` | JPG/PNG 경로 | 필수 |
| `output_dir`, `name_pattern` | 출력 폴더와 파일명(`walk_S_%d.png`, 0부터 행 우선) | 필수 |
| `columns`, `rows` | 포즈 배치. 셀은 이미지를 균등 분할 | 필수, 1 |
| `target_height` | 모든 포즈의 평균 몸 높이(px). 공통 배율 하나로 맞춤 | 필수 |
| `body_fill` | 몸 채움 색 `[r,g,b]`. 이 색(±`body_tolerance`)은 배경으로 보지 않음 | `[248,247,245]` |
| `body_tolerance` / `shadow_luma_min` / `chroma_max` / `speck_min_area` | 몸색 허용 거리 / 그림자로 볼 최소 밝기 / 무채색 판정 폭 / 잡티 최소 면적 | 7 / 180 / 14 / 40 |

배경은 이미지 가장자리에서 시작하는 flood fill로 지웁니다(흰색과 옅은 회색 그림자만 통과). 전역 색 키가 아니라서 외곽선이 끊긴 곳이 있어도 `body_fill`과 같은 몸 채움은 남습니다. 포즈 하단 행은 피벗 y(114) 바로 위(마지막 불투명 행 113, 기존 걷기 프레임과 같음)에, 알파 질량 중심은 피벗 x(64)에 놓습니다. 외곽선 색은 포즈의 어두운 픽셀 평균으로 추정해 투명 픽셀에 채운 뒤 Lanczos로 축소합니다. 입력 이미지는 수정하지 않습니다.

한계: 포즈가 셀 경계를 넘으면 잘립니다. 외곽선 안쪽에 갇힌 배경 조각(팔과 몸 사이 구멍)은 지우지 않습니다.

### 실측 비교 (2026-10-25)

`chiikawa_walk_v2_pilot/raw_attempt1.jpg`(1376×768, 4포즈, 그림자 없음)를 `{"columns": 4, "target_height": 104}`로 처리해 같은 폴더의 커밋된 `walk_S_0..3.png`(Python 스크립트 결과)와 비교했습니다. 출력은 임시 폴더(`candidates/_postprocess_check/`)에 쓰고 비교 뒤 지웠습니다. 공통 배율 0.318(Python 0.317), 외곽선 추정색 `#3b221d`.

| 포즈 | 크기 | 불투명 영역(위치·크기) 새/기존 | 마지막 불투명 행 | 알파≥0.5 픽셀 새/기존 | IoU | 알파 질량 중심 x 새/기존 |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 128×128 | (18,11) 92×103 / 같음 | 113 / 113 | 6709 / 6725 (-0.2%) | 0.993 | 63.8 / 63.8 |
| 1 | 128×128 | (19,10) 91×104 / 같음 | 113 / 113 | 6719 / 6772 (-0.8%) | 0.989 | 64.1 / 64.1 |
| 2 | 128×128 | (18,10) 92×104 / 같음 | 113 / 113 | 6760 / 6824 (-0.9%) | 0.990 | 63.6 / 63.5 |
| 3 | 128×128 | (18,10) 92×104 / 같음 | 113 / 113 | 6766 / 6776 (-0.1%) | 0.991 | 63.7 / 63.7 |

기존 결과에만 불투명한 픽셀은 포즈당 31~67개(외곽선 가장자리 안티앨리어싱 1px)이고, 몸 채움이 투명해진 곳은 없습니다. 그림자가 있는 입력은 이 실측에 없으므로 `shadow_luma_min`·`chroma_max`는 그림자 샘플이 생기면 맞춰야 합니다.
