# MVP 네이티브 1배속 관찰 · 2026-11-13

격리 저장으로 아래 명령을 실행했습니다. 실제 관찰은 약 60초이며, 프레임 갱신 이상을 확인한 즉시 프로세스를 종료하고 해당 격리 저장 파일만 제거했습니다. 기존 사용자 저장은 사용하지 않았습니다.

```sh
'dist/Chiikawa Agent Office MVP.app/Contents/Resources/Godot.app/Contents/MacOS/Godot' --path 'dist/Chiikawa Agent Office MVP.app/Contents/Resources/godot' --script /private/tmp/idle_mvp_native_session_20261112.gd
```

| 시각 | 엔진 렌더 프레임 | 화면 SHA-256 앞 12자리 | 게임 상태 |
| --- | ---: | --- | --- |
| 3초 | 163 | `377cdb6ea248` | 재료 0, 치이카와 `walk_E` |
| 30초 | 1,615 | `ba1390f0855f` | 재료 0, 치이카와 `clip_grass_pull_S` |
| 60초 | 1,615 | `ba1390f0855f` | 재료 2, 치이카와 `idle_S` |

3초와 30초의 PNG 해시가 달라 30초 화면은 이번 실행의 최신 프레임으로 확인했습니다. 30초와 60초의 렌더 프레임 수·PNG 해시가 같지만 게임 위치·재료는 계속 바뀌었습니다. 네이티브 화면 갱신 경로가 멈춘 원인은 특정하지 못했으며, 60초 화면을 최신 상태 증거로 사용하지 않습니다. 같은 조작은 반복하지 않았습니다.

| 대상 | 앞 | 뒤 | 왼쪽 | 오른쪽 | 발 접지 | 생활 순환 | 재료 화면 변화 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 치이카와 | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED |
| 하치와레 | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED | NOT_TESTED |

30초 최신 화면에서는 두 캐릭터의 작업 자세를 봤습니다. `walk_E` 로그 한 번은 오른쪽 방향 선택의 증거이나 연속 보행 프레임 판정에는 부족합니다. 재료는 내부 상태로 0→2가 관측됐지만 최신 렌더에서 숫자 변화를 확인하지 못했습니다. 5분 관람은 화면 갱신 이상 때문에 진행하지 않았습니다.

## 후속 원인 분리 · 2026-11-13

게임디렉터와 Godot 전문가가 별도 격리 저장으로 네이티브 앱을 약 111초 실행하고 `window_can_draw`, 포커스, 엔진 렌더·process 프레임, 재료, viewport PNG와 외부 창 PNG의 해시·시간 nonce를 함께 기록했습니다. 9.2초에 `window_can_draw=false`가 된 뒤 렌더 프레임은 420에서 고정됐지만 process는 470→5,664, 재료는 0→2로 진행했습니다. 단발 `RenderingServer.force_draw()` 뒤 내부·외부 PNG가 함께 바뀌었고, 창을 다시 보이게 하자 렌더가 재개됐습니다. **이번 재현의 정지는 macOS 창 가시성에 따른 Godot 렌더 생략**으로 판정합니다. 이전 60초 관찰 당시에는 창 가시성을 기록하지 않았으므로 그 순간 어떤 창이 가렸는지는 확정하지 않습니다.

게임 코드에 상시 강제 렌더를 넣지 않습니다. 다음 화면 관람에서는 `window_can_draw=true` 구간만 수용 대상으로 삼고, 화면 nonce·PNG 해시와 게임 상태를 함께 확인해야 합니다. 이 진단은 5분 연속 관람이나 보행·발 접지 합격 판정이 아닙니다.
