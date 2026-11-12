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
