# Task 36 — Background Eco Mode 검증

Orca Run `run_a356a9d6ad78`의 변경 전 기준 측정입니다. 선행 Task 35는 입력 격리 900×600 GUI fixture에서 906초·90회 전환·종료 코드 0을 확인했습니다. 별도의 첫 장시간 시도가 277초에 원인 미확정으로 중단된 사실과 Live 장시간 미검증 범위는 [Task 35 보고](TASK35_AUTO_CAMERA_TOUR.md)에 남겼습니다.

## 측정 환경과 방법

- macOS의 Godot `4.7.2.stable.official.ed1daf0bf`, GL Compatibility, 900×600 GUI를 사용했습니다. `godot/project.godot`에는 FPS·VSync 값을 명시하지 않았고, 변경 전 런타임 `Engine.max_fps`는 0이었습니다.
- `/private/tmp/chiikawa_task36_baseline.gd`가 기존 마을에서 합성 Orca Worker 2명을 배정해 T 자동 투어를 실행했습니다. Bridge 포트는 18799로 격리했고 기존 8765 Bridge와 사용자 Godot 창은 조작하지 않았습니다.
- 시작 후 30초를 제외한 전경 119개 1초 샘플, 작은 별도 Godot 창이 OS 포커스를 가져간 뒤 30초를 제외한 배경 119개 샘플을 측정했습니다. 마지막 25개 샘플에서는 본래 창으로 포커스를 돌렸습니다. 창의 `focused` 값으로 실제 전환을 확인했으며 배경 구간 119개 모두 `false`였습니다.
- CPU·RSS는 같은 `ps` 샘플러가 매초 Godot PID와 기존 Bridge PID를 읽었습니다. JSONL/CSV 시작 시각의 약 17.46초 차이를 맞춰 구간을 계산했습니다. Bridge는 이 fixture와 연결되지 않았으므로 해당 값은 시스템 참고값입니다.

| 변경 전 구간 | Godot FPS 중앙값 (범위) | Godot CPU 중앙값 | Godot RSS 중앙값 | 창 포커스 |
| --- | ---: | ---: | ---: | --- |
| 전경 30~149초 | 85 (75~96) | 92.8% | 538,656 KiB | 119/119 `true` |
| 배경 180~299초 | 145 (144~145) | 53.0% | 539,296 KiB | 119/119 `false` |
| 전경 복귀 305~329초 | 85 (81~93) | 92.8% | 526,272 KiB | 25/25 `true` |

배경 FPS가 전경보다 높지만 CPU는 낮았습니다. 이 단일 실행만으로 원인을 코드나 OS 동작으로 단정하지 않습니다. 변경 효과는 동일 fixture의 변경 후 배경 구간과 CPU 분포를 비교해 판정합니다. 원본은 `/private/tmp/chiikawa-task36-baseline.jsonl`, `/private/tmp/chiikawa-task36-baseline-resources.csv`, `/private/tmp/chiikawa-task36-baseline.log`입니다.

## 구현과 변경 후 측정

Codex Worker `ctx_f3a697a25397`가 `godot/scripts/village_world.gd`의 창 포커스 알림에 절전 모드를 연결하고 `godot/tests/test_background_eco_mode.gd`를 추가했습니다. 코디네이터가 배경 상한을 30 FPS로 맞췄습니다. 포커스를 잃으면 기존 `Engine.max_fps` 값을 보관하고 30 FPS와 기존 상한 중 낮은 값을 적용합니다. 포커스가 돌아오면 정확히 원래 값을 복원합니다. 최소화 상태에서는 복원을 미루고, 월드 종료 시에도 복원합니다. 물리 처리, Bridge, Orca 조회는 중지하지 않습니다.

동일한 900×600 GUI 합성 Worker 2명과 T 투어 시나리오를 변경 후 다시 실행했습니다. 전경 30~145초의 115개 샘플은 모두 포커스 `true`·상한 0·FPS 중앙값 91(89~94)이었습니다. 배경 180~299초의 117개 샘플은 모두 포커스 `false`·상한 30·FPS 30이었습니다. 이 배경 구간의 Godot CPU 중앙값은 14.5%로 변경 전 배경 53.0%보다 약 72.6% 낮았습니다. T 투어 대상은 배경 120초 동안 12회 전환했으며 중앙 간격은 10초였습니다. 배경 CPU 분포는 11.7~34.5%였습니다. RSS는 변경 후 배경 중앙값 204,656 KiB였으나 OS 메모리 회수와 프로세스 상태의 영향을 받으므로 절전 효과의 단독 지표로 해석하지 않습니다. 원본은 `/private/tmp/chiikawa-task36-post.jsonl`, `/private/tmp/chiikawa-task36-post-resources.csv`, `/private/tmp/chiikawa-task36-post.log`와 화면 캡처 `/private/tmp/chiikawa-task36-post-240.png`입니다.

첫 변경 후 실행에서는 외부 창이 310초에 다시 포커스를 가져가 전경 복귀 120초를 연속으로 측정하지 못했습니다. 별도 실제 GUI 실행에서 최소화 후 복귀한 뒤 80~199초의 120개 샘플이 모두 포커스 `true`·상한 0이었고 FPS 중앙값은 92(88~104)였습니다. T 투어도 12회 전환했습니다. 이 실행의 로그는 `/private/tmp/chiikawa-task36-return.jsonl`, `/private/tmp/chiikawa-task36-return-resources.csv`, `/private/tmp/chiikawa-task36-return.log`입니다. 실제 창 최소화/복원 단독 검증에서도 `0 → 30 → 0 FPS` 상한과 창 모드 `normal → minimized → normal`을 확인했고, 캡처는 `/private/tmp/chiikawa-task36-minimize-restored.png`입니다.

## 실제 Orca Worker와 회귀

같은 Run의 읽기 전용 Codex Worker `ctx_bf6461142ff0`를 실행해 독립 Godot GUI에서 배정됐는지 관찰했습니다. 포커스가 없는 상태에서 상한 30으로 유지된 동안 `in_progress → succeeded`를 수신했고, 레지스트리는 `completed`가 됐으며 자동 투어 대상에서 제거됐습니다. Worker가 해제된 뒤 포커스를 되찾자 상한 0으로 복원됐습니다. 활동 종류는 확인되지 않아 `unknown`으로 남겼습니다. 증거는 `/private/tmp/chiikawa-task36-live.jsonl`, `/private/tmp/chiikawa-task36-live.log`, `/private/tmp/chiikawa-task36-live-{foreground,background-completed,restored}.png`입니다. 이 Live 실행은 상태 전달 확인용이며 15분 장시간 Live 구간은 수행하지 않았습니다.

- Headless `test_background_eco_mode.gd`, `test_auto_camera_tour.gd`, `test_agent_attention_notice.gd`, `test_orca_history.gd`: 각 종료 코드 0. 초점 테스트에서 FPS 0/60/120/10의 보관·복원, 최소화·중복 알림, 물리·Bridge 유지, Worker 3→2→1→0, T/H/F1/G/Quick Focus를 검사했습니다.
- GUI `test_large_snapshot_reconnect.gd`: 실제 Run ID `run_a356a9d6ad78`로 종료 코드 0, 버퍼 131072와 재연결 스냅샷 1회 확인. 이 테스트는 GUI·Run ID가 필요하므로 처음의 Headless 실행 실패는 유효한 회귀 결과로 세지 않았습니다.
- 사용자 Godot 창과 기존 포트 8765 Bridge는 건드리지 않았습니다. 비교 측정은 합성 Worker용 격리 포트 18799를 사용했고, 별도로 실제 Orca Worker GUI 상태 전이를 확인했습니다.

현재 코드에는 다른 컴포넌트가 배경 구간에 `Engine.max_fps`를 직접 변경하는 경우를 중재하는 규칙은 없습니다. 프로젝트 내 다른 FPS 쓰기는 확인되지 않았으며, 향후 그런 기능을 추가할 때 소유권 규칙을 정해야 합니다.
