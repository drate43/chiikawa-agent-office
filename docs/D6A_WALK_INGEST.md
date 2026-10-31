# D6a 걷기 에셋 계약 연결

에셋 트랙과 개발 트랙은 에셋 계약에서만 만납니다. 새 걷기 그림은 코드 수정 없이 아래 도구를 다시 실행해 반영합니다. 모든 산출물은 미승인 후보이며 `godot/assets/generated/`에는 넣지 않습니다.

## 다시 만드는 명령

`walk_<DIR>_0..3.png`(128×128 RGBA)가 `godot/assets/candidates/chiikawa_walk_v2_pilot/`에 새로 들어오면 실행합니다.

```sh
godot --headless --path godot --script res://tests/build_walk_from_frames.gd -- res://assets/candidates/chiikawa_walk_v2_runtime/build_spec.json
godot --headless --path godot --import
```

치이카와 S방향 팔·발 걷기 v1 시험 후보는 움직임 검수에서 반려됐지만 기록으로 보관합니다. 위 명령으로 이전 8방향 후보를 준비한 뒤 아래 명령으로 재생성할 수 있습니다.

```sh
godot --headless --path godot --script res://tests/build_walk_from_frames.gd -- res://assets/candidates/chiikawa_walk_s_source_v1/build_spec.json
```

현재 마을 PoC에 등록된 짧고 둥근 발·팔의 S방향 후보는 아래 명령으로 빌드합니다. 나머지 방향은 이전 8방향 리소스를 재사용합니다.

```sh
godot --headless --path godot --script res://tests/build_walk_from_frames.gd -- res://assets/candidates/chiikawa_walk_s_round_v3/build_spec.json
```

- 그리는 방향(N·NE·E·SE·S)과 반전 대응(W←E, NW←NE, SW←SE)은 `contracts/action_catalog.json`의 `walk`에서 읽습니다.
- 출력은 `chiikawa_walk_v2_runtime/`의 `walk.png`(512×1024), `walk.res`, `animation.json`(`animation.schema.json` 검증 통과, `mirrored_from` 포함)입니다.
- 다른 캐릭터는 `build_spec.json`(`character_id`, `source_dir`, `fallback_frames`, `fps`, 선택 `idle_frame`·`idle_frames`)을 새로 만들어 같은 명령에 넘깁니다. `idle_frame`을 주면 방향마다 그 걷기 프레임(보통 1번 통과 자세)으로 `idle_*`를 만듭니다. `idle_frames`에는 특정 방향의 정지 프레임 번호를 지정할 수 있습니다(현재 치이카와 S=0). 걷기 리소스에 `idle_*`가 없으면 런타임이 치이카와 정지 그림(`mock_agent.gd`의 `IDLE_ASSET_DIR`)으로 채우므로, 치이카와가 아닌 캐릭터는 반드시 지정합니다. 치이카와와 우사기 후보 모두 지정했습니다.

## 없는 방향의 대체

방향 프레임 4장이 모두 없거나 크기가 틀리면 `fallback_frames`(현재 `chiikawa_agy_motion_poc/chiikawa_walk_8dir.res`)의 같은 방향으로 대체하고, 실행 로그에 `WALK BUILD FALLBACK`을 출력하며 `animation.json`의 `fallback_directions`에 기록합니다. 대체 프레임도 없으면 실패(종료 코드 1)합니다. 대체 애니메이션의 프레임이 4장보다 적으면(예: 2프레임 플레이스홀더) 순서대로 반복해 채웁니다. 반전 방향은 대체된 프레임을 그대로 뒤집습니다.

현재 NE가 없어 이전 후보의 NE로 대체되고 NW는 그 반전입니다. `walk_NE_0..3.png`가 들어온 뒤 명령을 다시 실행하면 `fallback_directions`가 비어 그림이 반영됩니다.

## 발 기준선

`godot/scripts/frame_geometry.gd`가 `frame_size` 128과 `foot_pivot` [64, 114]의 런타임 사본입니다(`res://` 밖의 `contracts/`는 실행 중 읽을 수 없기 때문입니다). `mock_agent.gd`와 `guest_visitors.gd`의 스프라이트 위치가 여기서 나오며, `test_character_cast.gd`가 스키마 값과 같은지 검사합니다. 계약 값을 바꾸면 이 파일의 값도 함께 바꿉니다. 캐릭터는 기존 모습 그대로 피벗보다 2px 아래(`AGENT_GROUND_SINK`)에 서고, 방문객은 피벗 그대로입니다.
