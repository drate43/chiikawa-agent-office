# v1 추가 캐릭터 임시 행동 이미지

모몽가·쿠리만쥬·랏코·시사·카니의 v1 행동 이미지 47개를 캐릭터별 후보 클립으로 변환했습니다. 원본은 인접한 `agent-office-next` 프로젝트의 `src/character-actions.json`, `public/assets/character-actions/frame-layout.json`과 각 시트 PNG입니다. 원본 파일은 수정하지 않았습니다. 각 `action.json`에 원본 시트 경로·SHA-256, 변환 결과 SHA-256, v1 클립 ID와 시트 행을 기록했습니다.

다섯 캐릭터의 `shisa/<v1 ID>/walk.webp`와 `eyes_open.png`·`eyes_closed.png`도 `<캐릭터>_v1_walk_candidate/`에 128px 걷기 시트와 정지 후보로 변환했습니다. v1의 `frame-bounds.json`으로 자르고 `src/office-scene.ts`의 방향 행 선택(정면 S, 오른쪽 E, 후면 N, 왼쪽 W)을 대조했습니다. 각 `candidate.json`에 원본·결과 해시를 기록했습니다. **v1에는 대각 방향이 없습니다.** 이 후보는 4방향이며 현재 프로젝트의 8방향 걷기 계약을 충족하거나 런타임 캐스트에 연결된 결과가 아닙니다. 모몽가는 v1 런타임에서 몸통 시트와 꼬리를 분리해 연출하지만, 이 후보는 원본 `walk.webp`에 합쳐진 그림을 사용합니다.

런타임 캐스트 등록에 쓸 임시 리소스는 별도 `<캐릭터>_v1_walk_runtime/walk.res`입니다. 4방향 후보를 그대로 복사해 `idle_*` 1프레임·`walk_*` 4프레임을 8방향 이름으로 포장했습니다. 대각 NE·SE에는 E 프레임, NW·SW에는 W 프레임을 사용했으며 `animation.json`의 `estimated_directions`·`estimated_from`에 표기했습니다. 이 복사는 방향별 원화나 정식 검수를 대신하지 않습니다. 런타임 시트·원본 후보의 SHA-256과 배포 금지 상태도 매니페스트에 기록했습니다.

| 캐릭터 | 후보 폴더 | v1 원본 클립 수 |
| --- | --- | ---: |
| 모몽가 | `momonga_action_clips/` | 10 |
| 쿠리만쥬 | `kurimanju_action_clips/` | 9 |
| 랏코 | `rakko_action_clips/` | 9 |
| 시사 | `shisa_action_clips/` | 9 |
| 카니(후루혼야) | `kani_action_clips/` | 10 |

현재는 **이미지 후보만** 있습니다. 이 다섯 캐릭터를 마을의 에이전트 캐스트로 등록하거나 행동 트리거를 추가하지 않았습니다. 기존 행동 카탈로그의 의미와 가까운 `behavior`를 붙여 클립 로더가 읽을 수 있게 했습니다. 정확히 맞지 않는 경우 매니페스트의 `representative_picture: true`로 표시합니다. 행동 클립은 모두 정면 S 방향 후보이며 승인 에셋이나 원작 애니메이션 프레임이 아닙니다.

v1의 캐릭터 그림은 팬아트 파생 자료입니다([v1 고지](../../../../agent-office-next/public/assets/shisa/NOTICE.md)). 후보 매니페스트에 `distribution_allowed: false`를 기록했으며 `generated/`나 앱 릴리스에 옮기지 않습니다.

재생성 명령: `godot --headless --path godot --script res://tests/build_v1_extra_cast_clips.gd -- /Users/ymkim/Desktop/playground/agent-office-next`.

임시 런타임 걷기 생성: `godot --headless --path godot --script res://tests/build_v1_extra_cast_runtime_walks.gd`.

검증 명령: `CHIIKAWA_BRIDGE_PORT=19443 godot --headless --path godot --script res://tests/test_v1_extra_cast_clips.gd`와 `CHIIKAWA_BRIDGE_PORT=19445 godot --headless --path godot --script res://tests/test_v1_extra_cast_runtime_walks.gd`. 행동 47개, 4방향 걷기 시트 5개(각 16프레임), 정지 이미지 10개, 8방향 임시 SpriteFrames 5개(각 방향 4프레임)와 해시를 검사합니다.

기획서 공통 행동 가운데 v1 원본에 없는 슬롯은 사용자가 허용한 대로 **같은 캐릭터의 기존 임시 그림을 재사용**했습니다. 원본 47개 매니페스트와 시트는 그대로 두고, [재사용 스크립트](../../tests/build_v1_placeholder_manifests.gd)가 행동별 별칭 매니페스트만 추가합니다. 시트 PNG는 중복 저장하지 않으며 `reused_from_manifest`·`sheet_sha256`·`representative_picture: true`·`distribution_allowed: false`로 구별합니다. 행동과 그림의 의미가 맞지 않을 수 있으므로 고증 자료나 승인 에셋으로 취급하지 않습니다. [전체 행동 조회 검사](../../tests/test_v1_placeholder_manifests.gd)가 여덟 캐릭터의 슬롯과 시트 해시를 확인합니다.
