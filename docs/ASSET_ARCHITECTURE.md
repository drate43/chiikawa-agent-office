# Asset Architecture v0.4

V2의 [지면](../godot/scripts/idle_game/idle_open_ground.gd), [시설 외관과 주민 자리](../godot/assets/candidates/v2_building_models/SOURCE.json), [실내](../godot/assets/candidates/v2_interior_models/SOURCE.json), [소품](../godot/assets/candidates/v2_object_models/SOURCE.json), [초목과 바위](../godot/assets/candidates/v2_nature_models/SOURCE.json)는 분리된 후보입니다. [이전 수채 지면](../godot/assets/candidates/idle_village_loop_ground_right_wide_20261105/REPORT.md)은 보존했습니다. 기본 배치는 [마을 설정](../godot/data/idle_game/village.json)과 [추가 주민 설정](../godot/data/idle_game/roster_additions.json)에서 읽습니다. [시설과 길목](../godot/scripts/idle_game/idle_v2_layout.gd)의 위치를 기준으로 시설·캐릭터·소품을 지면 위에 따로 그립니다. 로컬 PoC 후보는 배포 승인 에셋이 아닙니다. `generated/`에는 검수·권한을 통과한 결과만 넣습니다.

새 그림이나 동작을 만들기 전에 이전 버전과 기존 후보의 화풍·실루엣·상태 구분을 실제 게임 크기로 비교해 재사용합니다. 새 제작은 해당 장면에서 부족한 한 요소로 좁히고, 원본·파생·해시·검수 결과를 후보 폴더에 남깁니다. 그늘막 착석과 수풀 관찰에는 기존 resting과 look 동작을 연결했습니다. 작업대와 공동 식탁은 생활 소품 목록에서 읽고 주민별 몸짓에는 [전용 시트](../godot/assets/candidates/v2_personal_motion/SOURCE.json)와 기존 클립을 사용합니다. 모두 로컬 PoC 후보이며 원작 검수·배포 승인을 뜻하지 않습니다.

새 마을의 실제 런타임 참조는 [릴리스 사전 감사 목록](evidence/idle_game_20261105/asset_release_audit.md)에서 해시와 후보 기록을 확인합니다. 목록은 `tools/audit_idle_release_assets.mjs`로 갱신하며, 패키징 게이트는 `tools/build_standalone_app.mjs --idle-mvp --check`입니다. 걷기·행동 클립 외의 그림 승인 필드는 [`idle_asset_approval.schema.json`](../contracts/schemas/idle_asset_approval.schema.json)을 따릅니다. 목록의 후보 기록은 배포 승인 증거가 아닙니다. 감사와 패키저는 `idle_runtime_dependencies.mjs`에서 씬·스크립트·월드 리소스·JSON의 직접 참조를 재귀적으로 읽습니다. 감사 목록에는 실행 중 조합하는 경로를 별도로 표시하고, 동일 SHA-256이 기록된 생성 시안에는 원본 보고서를 연결합니다.

행동 클립의 릴리스 경로는 [D6B 계약](D6B_ACTION_CLIPS.md#클립-추가-방법)과 [`action_approval.schema.json`](../contracts/schemas/action_approval.schema.json)을 따릅니다. 배포 빌드는 승인된 클립의 시트·참고 파일 해시와 권한을 확인하고 후보 검색 루트를 패키지에서 제거합니다. 현재 실제 승인된 클립은 없습니다.

## 데이터 이동 흐름

```mermaid
flowchart LR
    A[Asset Authoring<br/>art/] --> B[Asset Build]
    B --> T[후보 시트·SpriteFrames·미리보기<br/>godot/assets/candidates/]
    R[원작 출처<br/>references/] --> C[Canon Inspector]
    T --> C
    C --> V[검수 JSON<br/>reviews/]
    V --> B
    B -->|검수·권한 통과| G[게임 에셋<br/>godot/assets/generated/]
    G --> W[Godot Runtime]
```

## 폴더 책임

| 영역 | 책임 | 앱 런타임 포함 |
| --- | --- | --- |
| `art/source/`, `art/characters/`, `art/poses/8dir/`, `art/frames/` | 편집 원본·검수 작업 파일, 방향별 기준 PNG, 개별 걷기 PNG입니다. | 아니요 |
| `references/metadata/`, `references/private/`, `references/local/` | 원작 출처와 로컬 비공개·공식 참고 이미지입니다. | 아니요 |
| `reviews/` | Inspector 검수 JSON, 수정 요청, 승인 이력을 보관합니다. | 아니요 |
| `contracts/schemas/` | 캐릭터·걷기 애니메이션·행동 애니메이션([action.schema.json](../contracts/schemas/action.schema.json))·기존 검수 JSON의 계약입니다. | 아니요 |
| `tools/asset_pipeline/` | PNG 검사, 패킹, 검수·배포 권한 게이트입니다. | 아니요 |
| `tools/sprite_studio/` | GPT 단일 PNG 프레임 반입·정렬·검사·후보 시트·미리보기·Godot 내보내기 CLI입니다. 원본과 가공본은 분리합니다. | 아니요 |
| `godot/assets/candidates/` | 검수 후보 시트, SpriteFrames, 미리보기 씬입니다. | 아니요 |
| `godot/assets/generated/` | Inspector 검수와 배포 권한을 통과한 결과입니다. | 예 |
| `godot/assets/samples/` | 합성 테스트 전용 이미지입니다. | 아니요 |
| [`docs/images/captures/`](images/README.md) | Godot GUI 검증 화면을 캐릭터·행동·마을·UI·Live 종류별로 보관합니다. 제작 원본이나 승인 에셋이 아닙니다. | 아니요 |
| `godot/addons/character_canon_inspector/` | 에디터 전용 비교·검수 도구입니다. | 아니요 |

## 검수와 빌드 게이트

제작 중 포즈별 진행 여부는 [캐릭터 포즈 시각 점수](SPRITE_VISUAL_SCORING.md)의 현재 기준을 사용합니다. 이 점수는 아래 수동 승인·배포 권한 게이트를 대체하지 않습니다.

- [입력 예시](../art/chiikawa/source.example.json)는 캐릭터 ID, FPS, 발 기준점, 8방향 기준 이미지의 경로·SHA-256·수동 승인, 32개 개별 프레임의 경로를 보여줍니다. 각 PNG를 독립적으로 교체할 수 있습니다. 계약대로 5방향만 그리는 캐릭터는 최상위 `mirrored_from`(예: `{"W": "E", "NW": "NE", "SW": "SE"}`)을 선언하며, 이 방향에는 기준 이미지·프레임 파일을 적지 않습니다.
- [build.gd](../tools/asset_pipeline/build.gd)는 그린 방향 기준 이미지의 승인과 해시를 확인한 뒤 각 PNG의 RGBA8, 128×128px, 투명 배경, 발 바닥의 기준점 근접성(세로 6px·가로 24px), 누락 프레임을 검사합니다. 반전 방향은 원본 방향이 모든 검사를 통과한 뒤 프레임을 좌우 반전해 만들며(승인은 원본 방향을 따릅니다) 반전 결과에도 같은 검사를 적용하고, `animation.json`에 `mirrored_from`을 기록합니다. `mirrored_from`이 없는 기존 source는 8방향을 모두 그려야 합니다. 발의 해부학적 정확성과 원작 고증은 사람이 판단합니다.
- 빌더는 방향을 `N, NE, E, SE, S, SW, W, NW` 행 순서로, 4프레임을 열 순서로 패킹합니다. 후보 폴더에는 512×1024px `walk.png`, 8개 걷기 애니메이션을 담은 `walk.res`, `preview.tscn`, 기존 [animation.schema.json](../contracts/schemas/animation.schema.json)과 호환되는 `animation.json`, [character.schema.json](../contracts/schemas/character.schema.json)에 맞는 `character.json`을 저장합니다.
- `review_path`에 연결한 JSON은 기존 [review.schema.json](../contracts/schemas/review.schema.json)과 [canon_data.gd](../godot/addons/character_canon_inspector/canon_data.gd)의 v1 형식을 유지합니다. 기존 [asset_validator.gd](../tools/asset_pipeline/asset_validator.gd)가 시트·Reference 해시, stale, 공식 자료 확인, 수동 승인, 배포 권한을 모두 통과시켜야 `generated/`에 등록됩니다. 승인 이력은 `reviews/approved/`에 파일별로 보관합니다.
- 자동 검사는 공식성이나 배포 권한을 판정하지 않습니다. 입력 PNG, 공식 원화, 편집 원본은 수정하지 않습니다. `walk.res`는 현재 Godot 내장 `ImageTexture`를 포함하므로 `walk.png`와 이미지 데이터가 중복 저장됩니다.

범용 단일 프레임 경로는 [Sprite Studio 사용법](../tools/sprite_studio/README.md)을 따릅니다. `CharacterDefinition`·`AnimationDefinition`·`AnimationBatch` 계약은 `contracts/schemas/sprite_studio/`에 있고, GPT 출력 PNG는 `art/sprite_studio/imports/`에서 `sources/`로 SHA-256과 함께 보존합니다. 검증 보고서와 미리보기는 배포 에셋이 아닙니다. 후보 승인 배치만 시트와 Godot 전달 Manifest로 빌드하며, `godot/scripts/sprite_studio/export_sprite_frames.gd`가 명시한 새 후보 경로에 SpriteFrames를 생성·재로드합니다. `sprite_playback.gd`는 별도 재생 어댑터입니다. 기존 Inspector·배포 권한 게이트와 메인 월드 캐릭터 등록은 자동으로 통과하지 않습니다. 현재 14프레임 Idle·Walk·Run·Sleep 검증은 합성 테스트 이미지로 수행했습니다. 회색 주민 GPT Walk S 4프레임은 기술 검증을 통과했으나 승인·Sprite Studio 빌드는 하지 않았습니다. 게임 창에서 움직임을 확인하기 위해 별도 55px 미리보기 프레임을 만들고, `CHIIKAWA_GRAY_MOB_PREVIEW=1`일 때 첫 번째 임시 주민에만 연결했습니다. 출처와 상태는 [후보 기록](../art/characters/residents/gray_mob_gpt_v2/REPORT.md)에 있습니다.

마을 PoC의 두 번째·세 번째 모브는 [삼각 귀 주민 후보](../godot/assets/candidates/anonymous_pointed_ears_20261030/REPORT.md)와 [처진 귀 주민 후보](../godot/assets/candidates/anonymous_drooped_ears_20261030/REPORT.md)의 인계 매니페스트를 사용합니다. 공식 익명 주민의 해당 귀 외형은 확인되지 않았으므로 두 후보는 게임용 재구성이며 배포 승인 상태가 아닙니다. 런타임 선택 경로는 `godot/data/ambient_villagers.json`을 따릅니다.

치이카와의 정면 기본 포즈에서 제작한 S방향 걷기는 별도 **로컬 후보**입니다. 픽셀 변형 v3을 반려한 뒤, 짧고 둥근 발·팔의 주요 형태를 유지한 v5 2D 키포즈를 85점 제작 기준으로 통과시켜 마을 PoC에 적용했습니다. 세부 점수·출처·해시는 [정면 기준 및 S방향 기록](../art/characters/chiikawa/front_base_2025/REPORT.md)을 따릅니다. Inspector 승인이나 앱 릴리스 에셋 등록은 수행하지 않았습니다.

```bash
godot --headless --path ./godot --script ../tools/asset_pipeline/build.gd -- art/chiikawa/source.json
godot --path ./godot --scene res://assets/candidates/chiikawa/preview.tscn
```

미리보기는 S 방향으로 시작하며 ←/→로 방향을 바꾸고 Space로 재생·일시정지합니다. `generated/`에 등록된 캐릭터라면 해당 폴더의 `preview.tscn`도 열 수 있습니다.

## Godot Runtime 경계

임시 토벌·공부·시험 모션의 단계 전환은 `godot/scripts/interaction_object.gd`의 마커와 `godot/scripts/mock_agent.gd`의 `ACTION_MARKERS`를 따릅니다. `testing` 활동의 `exam`은 게임 속 검정시험 연출이며, 합격·불합격 반응은 `bridge/registry.ts`에서 성공 여부가 확인된 실제 도구 테스트 결과만 연결합니다.

토벌·공부·시험의 현 단계 캐릭터 동작은 `godot/scripts/mock_agent.gd`의 AnimationPlayer 모션과 기존 걷기 스프라이트를 재사용하는 **임시 연출**입니다. 행동 매핑은 `godot/scripts/behavior_controller.gd`, 소품의 접촉 신호는 `godot/scripts/interaction_object.gd`가 원본입니다. 새 캐릭터 PNG를 승인된 게임 에셋으로 등록하지 않았습니다. 치이카와·하치와레의 사스마타와 우사기의 토벌봉 종류는 [공식 상품](https://chiikawamarket.jp/products/4571609354956)에서 확인했습니다. 공부와 검정시험의 등장 자체는 [애니메이션 회차 소개](https://tv.apple.com/jp/episode/%E3%81%AA%E3%81%8F%E3%81%95%E3%82%81%E3%82%8D%E6%B3%A3%E3%81%84%E3%81%A1%E3%82%83%E3%81%A3%E3%81%9F%E8%8D%89%E3%82%80%E3%81%97%E3%82%8A%E6%A4%9C%E5%AE%9A%E5%8F%A4%E6%9C%AC%E5%8B%89%E5%BC%B7%E4%B8%AD%E3%81%8A%E6%98%BC%E3%81%93%E3%81%AF%E3%82%93%E4%BB%96/umc.cmc.1nj7kd1weulfm0pxyrdsdlkt?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)에서 확인했습니다. 세 캐릭터가 같은 책상에서 같은 시험을 보는 구성과 게임용 공격·공부·시험 자세 및 박자는 `inspired`입니다.

로컬 마을 PoC의 Main Scene은 치이카와 걷기로 `godot/assets/candidates/chiikawa_walk_s_round_v3/walk.res`의 미승인 SpriteFrames를 임시로 참조합니다. `godot/tests/build_walk_from_frames.gd`가 S방향 4프레임과 기존 `chiikawa_walk_v2_runtime/walk.res`의 N·NE·E·SE 프레임을 결합하고, 계약의 `mirrored_from`(W·NW·SW 좌우 반전)을 적용합니다. 이전 8방향 후보의 출처와 대체 방향은 [D6A_WALK_INGEST.md](D6A_WALK_INGEST.md)에 있습니다. 발 기준선은 `scripts/frame_geometry.gd`가 계약의 `foot_pivot`에서 가져옵니다. 릴리스 전에는 승인된 `generated/` 에셋으로 교체해야 합니다. 게임은 공식 원화나 검수 이력을 실행 중 로드하지 않습니다. Inspector는 EditorPlugin이며 Main Scene의 의존성이 아닙니다. macOS 앱 내보내기에서는 `art/`, `references/`, `reviews/`, `tools/`, `godot/assets/candidates/`, `godot/assets/samples/`, `godot/tests/`, `godot/addons/`를 제외해야 합니다. 특히 `references/local/`의 공식 이미지와 공식 레이어가 포함된 `art/characters/*/review/*.ora`는 로컬 검수 전용입니다. 독립 실행 앱의 내보내기 입력 검사는 [패키징 명령](../tools/STANDALONE_APP.md)에 있으며, 현재는 승인 에셋 부재와 런타임 후보 참조 때문에 빌드가 차단됩니다.

모몽가 정면 후보는 개발용 방문 데모에서만 지연 로드하며 캐스트에 등록하지 않습니다. 런타임 경계·검증·미승인 근거는 [모몽가 마을 방문 PoC](MOMONGA_VILLAGE_CAMEO.md)를 따릅니다.

조작용 산책 주민의 화면 에셋은 `godot/scripts/village_explorer_actor.gd`가 선택합니다. 기본 실행에서는 주민 이미지를 표시하며, `CHIIKAWA_WALK_PREVIEW=1`로 실행하면 같은 조작 액터에 치이카와 걷기 후보를 표시합니다. `P`로 등장시킨 뒤 S 또는 ↓ 키로 정면 걷기를 확인할 수 있습니다. 조작·카메라 흐름은 `village_explorer.gd`가 담당하고, Agent/Worker 행동은 `mock_agent.gd`가 담당합니다.

## 캐릭터 추가 절차

1. 입력 예시를 `art/chiikawa/source.json`으로 복사하고 Krita 등에서 만든 기준 PNG와 걷기 PNG의 경로를 채웁니다(그린 방향마다 PNG 4장, 반전 방향은 `mirrored_from`으로 대체). 공식 원화 URL·작품 출처는 `references/metadata/`에 기록하고 로컬 원화는 `references/private/`에 둡니다.
2. 그린 방향의 기준 이미지를 사람이 검수한 뒤 `shasum -a 256 art/poses/8dir/chiikawa/N.png`처럼 각 파일의 SHA-256을 구해 `approved: true`와 함께 기록합니다. 이미지가 바뀌면 해시와 승인을 다시 확인합니다. `distribution_allowed`는 별도 권한 판단입니다.
3. 빌더를 실행해 후보 시트와 미리보기를 확인합니다. 그린 방향의 기준 이미지가 하나라도 미승인 상태면 빌드가 중단됩니다.
4. Canon Inspector에서 공식 Reference와 후보 `walk.png`를 비교하고 방향·프레임별 검수 JSON을 `reviews/approved/chiikawa_walk.json`에 저장합니다. 그 경로를 `source.json`의 `review_path`에 연결합니다.
5. 공식 자료 존재, 수동 검수 승인, 배포 권한을 각각 확인하고 빌더를 다시 실행합니다. 기존 검증기를 통과하면 `generated/`에 등록됩니다. 시트나 Reference가 바뀌어 검수가 stale이면 등록되지 않습니다.

원작의 방향별 공식 근거는 [Reference Catalog](../references/chiikawa_reference_catalog.md)를 확인해 주세요. 현재 사용 중인 걷기 시트는 로컬 PoC용 후보이며, 원작 고증 또는 배포 승인 결과가 아닙니다.

잡초 뽑기에는 현재 `godot/assets/candidates/chiikawa_grass_pull_v1/`의 **미승인** 4프레임 `grass_pull_N` SpriteFrames와 `interaction_object.gd`의 `contact`·`pull` 마커를 사용합니다. 이 후보는 Codex 이미지 생성으로 만든 후면 키포즈 3장을 `godot/tests/build_grass_pull_candidate.gd`에서 128×128 RGBA로 정렬한 결과입니다. 원작의 잡초 뽑기 행동을 참고한 `inspired` 연출이며 공식 장면 재현이나 배포 승인 결과가 아닙니다. 캐릭터 Scene에는 `action_manifest.tres`를 연결하고, 이 리소스가 캐릭터 ID와 행동별 SpriteFrames 이름을 지정합니다. 새 캐릭터를 추가할 때에는 각자의 걷기 에셋과 행동 매니페스트를 함께 연결해야 합니다. 매니페스트를 해제하면 기존 `idle_N.png`를 이용한 `grass_pull_N_preview`로 돌아갑니다. 실제 활동에서 행동 유형으로의 대응은 `behavior_controller.gd`의 `ACTIVITY_ACTIONS`가 원본이며, 매니페스트에 해당 행동 이미지가 있으면 `AnimatedSprite2D`가 재생하고 없으면 기존 오브젝트 반응과 임시 동작을 사용합니다. 작업 중 활동이 바뀌어도 UI는 즉시 갱신되며, 잡초를 당기는 중이면 당기기 구간이 끝난 뒤 이동합니다. 생성 실패와 입력 자료는 [grass_pull_antigravity_prompt.md](../art/characters/chiikawa/actions/grass_pull_antigravity_prompt.md)에 기록했습니다.

정면 `grass_pull_S`가 캐릭터 프로필·행동 매니페스트·SpriteFrames에 모두 등록된 경우에는 잡초 지점에서 정면으로 돌아서 해당 키포즈와 캐릭터별 Godot 당기기 모션을 재생합니다. 정면 잡초의 표시 위치는 `village_world.gd`에서 행동 지점 앞에 맞추고, `interaction_object.gd`에서 작업 종료 시 원래 위치로 복원합니다. 등록되지 않은 캐릭터는 기존 후면 `grass_pull_N` 경로를 사용합니다. 현재 정면 재생 후보는 하치와레 한 명이며, 치이카와와 우사기의 정면 PNG는 신체 구조·소품 문제로 런타임에 연결하지 않았습니다. 세 파일의 발견·검수 결과는 각 캐릭터의 `generation_report.md`에 있습니다.

행동 클립 계약 연결: `action.schema.json`을 따르는 캐릭터별 클립은 인덱스 파일에 등록하는 것만으로 `mock_agent.gd`가 재생하며, 없으면 위의 기존 임시 연출을 씁니다. 형식·명령은 [D6B_ACTION_CLIPS.md](D6B_ACTION_CLIPS.md)가 원본입니다. 이미지 생성 결과의 배경 제거·정렬은 같은 문서의 `postprocess_generated.gd`가 맡습니다.

## Character Action Expansion v1.1

월드의 캐릭터 등록 원본은 `godot/scripts/village_world.gd`의 `CHARACTER_CAST`입니다. 캐릭터별 매니페스트·프로필·걷기 리소스·속도를 함께 보관하며, `godot/tests/test_character_cast.gd`가 ID 중복, 리소스 대응, 런타임 8방향 프레임을 검사합니다. 현재 로컬 마을 PoC에는 기존 세 캐릭터에 모몽가·쿠리만쥬·랏코·시사·카니를 더한 8명이 등록되어 있습니다. 추가 다섯 캐릭터는 미승인 임시 에셋을 사용하므로 앱 릴리스 전에 승인된 외형과 검수 근거로 교체해야 합니다. Live/Orca 세션에 배정된 캐스트의 정면 대기와 옆·대각 걷기는 [Codex 미니펫 임시 후보](../godot/assets/candidates/codex_minipet_pack/SOURCE.md)에서 가져오며, 미등록 세 캐릭터는 후보로만 보관합니다. 이들의 별도 정지 이미지 손님 연출은 기본 실행에서 중복 생성하지 않으며, 기존 연출 검증용 명시적 fixture에서만 사용합니다.

마을 PoC에는 치이카와·하치와레·우사기의 독립적인 `CharacterBehaviorProfile`과 `CharacterActionManifest`가 있습니다. 프로필은 캐릭터별 행동 변형, 속도, 반응 강도, 쿨다운, 고증 상태를 지정합니다. 에이전트의 실제 활동은 기존 `BehaviorController.ACTIVITY_ACTIONS`가 결정하며, 프로필은 같은 활동의 표현만 바꿉니다. 세 캐릭터의 Coding은 현재 각각 `grass_pull_N`, `cheerful_grass_pull_S`, `energetic_grass_pull_N`을 재생합니다. 하치와레 정면은 한 장의 키포즈와 캐릭터별 AnimationPlayer 모션으로 표현하며, 세 캐릭터 모두 잡초 오브젝트의 당김 타이밍과 동기화합니다. 이미지가 없으면 기존 `AnimatedSprite2D` 임시 동작으로 돌아갑니다.

하치와레와 우사기의 원본 키포즈, 128×128 투명 프레임, SpriteFrames, 매니페스트, 프로필은 각각 `godot/assets/candidates/hachiware_actions_v2/`와 `godot/assets/candidates/usagi_actions_v3/`에 있습니다. 하치와레·우사기 행동의 이전 버전 폴더는 보존하며 기존 월드 런타임에 사용하지 않습니다. `godot/tests/build_character_action_candidates.gd`로 현재 프레임과 리소스를 재생성합니다. 우사기 v3의 당기기 프레임은 신체 구조가 깨진 생성 그림 대신 정상 후면 자세를 Godot 위치·회전 연출로 움직이는 임시 동작입니다. 이 폴더의 `walk_placeholder.res`는 캐릭터가 이동 중 치이카와 이미지로 바뀌지 않게 하는 임시 8방향 리소스이며, 완성된 8방향 걷기 원화가 아닙니다. 독립 새 마을은 [기존 v3 걷기 후보를 재패키징한 로컬 PoC 리소스](../godot/assets/candidates/hachiware_existing_walk_20261105/SOURCE.md)를 사용합니다. Idle과 Completed의 성격별 반응은 기존 스프라이트의 Godot 변형을 사용합니다. 세 캐릭터의 행동·걷기 후보는 모두 `inspired` 및 **미승인** 상태이며, Inspector 검수와 배포 권한 게이트를 통과하지 않았습니다. 제작 근거와 해시는 [하치와레 기록](../art/characters/hachiware/actions/grass_pull_source.md), [우사기 기록](../art/characters/usagi/actions/grass_pull_source.md)에 있습니다.

우사기의 긴 귀와 다른 두 캐릭터의 몸통 폭을 함께 맞추는 화면 표시 비율·발 위치와 이름표 위치는 `godot/scripts/mock_agent.gd`의 `USAGI_SPRITE_SCALE`·`USAGI_FOOT_OFFSET`, `godot/scripts/cast_director.gd`의 `name_label.position`이 원본입니다. 세 캐릭터의 정면 불투명 영역 폭과 발 Pivot은 `godot/tests/test_character_cast.gd`에서 비교합니다.

위 이름표 위치는 초기 앵커입니다. 밀집 화면에서의 표시 축약·이동은 [`overview_panel.gd`](../godot/scripts/overview_panel.gd)의 `layout_actor_labels`가 담당하며, [화면 구분 계약](CHARACTER_ASSIGNMENT.md#화면-구분)을 따릅니다. 액터·게스트 연출이 제어하는 `visible`은 바꾸지 않습니다.

Task 07 GUI 점검에서 Godot의 오래된 가져오기 캐시가 치이카와 정면 원본과 다른 프레임을 표시하는 현상을 확인했습니다. `godot --headless --editor --path godot --import`로 캐시를 갱신했고, 현재 정면 불투명 영역 높이는 치이카와 83px·하치와레 85px입니다. `test_character_actions_v12.gd`는 원본 PNG를 디스크에서 직접 읽어 런타임 가져오기 결과의 불투명 경계와 비교합니다. 우사기의 귀 포함 높이 112px와 별도 표시 배율은 의도된 차이입니다. 원본 PNG는 수정하지 않았습니다.

[장소 확대 화면](../godot/scripts/idle_game/idle_interior_view.gd)은 헌책방·노동 창구·포셰트 노점의 그림을 개별적으로 읽습니다. 검정 공부 자리는 [장소 데이터](../godot/data/idle_game/canon_places.json)의 `yard_preview_asset`에서 읽습니다. [확대 화면 제작법](IDLE_MVP_TEMP_ASSETS.md)에서 배경과 움직이는 주민을 따로 관리합니다. 월드 책방 마당은 같은 장소 데이터의 `yard_ground_asset`에 [Gemini 지면 후보](../art/previews/bookyard_ground_gemini_v1/REPORT.md)를 연결합니다. 테두리를 투명하게 혼합해 기존 초원에 이어 붙이며, 시설 그림과 실제 출입로·정차점은 각 지도 데이터에 남습니다.

`village.json.ground_overrides`는 상점 뒤뜰, 강변, 숲, 토벌장, 동쪽 초원·전망 자리, 남쪽 들판·쉼터 지면 후보를 지도 구역 ID와 연결합니다. 같은 파일은 한 번만 읽습니다. 실제 패치의 종횡비로 중앙을 사용하고 가장자리는 투명하게 혼합합니다. 동쪽 초원은 원본의 종이색 끝을 피하도록 중앙 영역을 먼저 90%로 제한합니다. 수면, 길, 토벌장 수풀 테두리와 입체 소품은 기존 레이어에 남습니다.
