# Task 34 — 장시간 마을 관찰 안정성

Orca Run `run_07bcb8f82de6`에서 읽기 전용 Codex Worker 3명을 실제로 실행하고, 별도 900×600 Godot GUI를 **905초(15분 5초)** 연속 실행했습니다. 측정용 Godot 프로세스만 종료됐으며 기존 8765 Bridge와 사용자의 Godot 창은 조작하지 않았습니다.

## 실제 Live 결과

| 경과 | 배정 | 확인된 상태 | 그룹 카메라 |
| --- | ---: | --- | ---: |
| 시작 | 3 | `ctx_cd8178df8c96`·`ctx_dfc5ff09bfb1`·`ctx_6cf4c9540d49`가 서로 다른 슬롯 `[1, 2, 0]`에 배정 | 3명 |
| 280초 | 2 | 첫 Worker `succeeded`, 슬롯 해제 | 2명 |
| 468초 | 1 | 두 번째 Worker `succeeded`, 슬롯 해제 | 자동 종료 |
| 568초 | 0 | 마지막 Worker `succeeded`, 모든 슬롯 해제 | 종료 |
| 905초 | 0 | 성공 결과 3건 보존, Bridge 연결 유지, 표시 잔류 없음 | 종료 |

세 Worker의 실제 Task ID는 각각 `task_ed47451c7038`·`task_dfb833f12247`·`task_a7b4c805b56e`입니다. `worker_done`을 각각 확인하고 터미널을 해제했습니다. Orca의 세부 Activity는 확인되지 않아 `unknown`으로 유지했습니다. Provider Session ID는 연결하지 않았습니다.

## 측정값

| 지표 | 시작·초기 | 중간 | 종료·후반 |
| --- | --- | --- | --- |
| Godot FPS | 로딩 직후 2, 30초 뒤 145 | 453초 145 | 905초 145; 30초 이후 전체 범위 141~146, 중앙값 145 |
| Godot 정적 메모리 | 299.95 MB | 453초 299.79 MB | 299.84 MB |
| Godot RSS | 외부 측정 시작 시 557,856 KiB; 초기 로딩 후 감소 | 300~600초 평균 196,306 KiB | 600~870초 평균 197,493 KiB |
| Godot CPU (`ps %cpu`) | 60~300초 평균 56.5% | 300~600초 평균 57.4% | 600~870초 평균 56.8% |
| 기존 Bridge RSS | 60~300초 평균 41,616 KiB | 300~600초 평균 42,704 KiB | 600~870초 평균 45,863 KiB |
| 기존 Bridge CPU (`ps %cpu`) | 60~300초 평균 0.5% | 300~600초 평균 0.5% | 600~870초 평균 0.4% |

Godot RSS는 로딩 직후 급감한 뒤 후반 두 구간에서 비슷했습니다. Bridge RSS는 약 4 MiB 높아졌지만 이 한 차례 관찰만으로 지속 누수라고 판정하지 않았습니다. 연결 끊김은 0회였고, 마지막 샘플의 Registry 기록은 이전 기록을 포함해 29건으로 유지됐습니다. 카메라 위치의 **1초 간격** 최대 차이는 약 89.8px였으며, 프레임 단위 순간 이동 여부를 계측한 값은 아닙니다.

측정 원본은 `/private/tmp/chiikawa-task34-stability.jsonl`과 `/private/tmp/chiikawa-task34-resources.csv`입니다. 화면은 `/private/tmp/chiikawa-task34-start.png`, `/private/tmp/chiikawa-task34-middle.png`, `/private/tmp/chiikawa-task34-end.png`에 저장했습니다.

## 발견한 결함과 검증

반복 headless fixture에서 화면 영역이 작은 경우 `Rect2.grow(-10).has_point()`에 음수 크기 영역이 전달돼 Godot 오류가 반복됐습니다. `godot/scripts/village_world.gd`에서 화면 영역 크기를 양수로 제한하고, 표시 공간이 20px 이하이면 방향 표시를 숨기도록 수정했습니다. 900×600 GUI의 표시 계산은 그대로 동작합니다.

- **LIVE GUI:** 905초 연속 실행·3→2→1→0명·완료 반영·연결 유지 PASS. 시작 화면에서 게임 내 인사 효과를 확인했으나 이를 실제 Worker 간 협업으로 해석하지 않았습니다.
- **GUI FIXTURE:** 실제 Run `run_07bcb8f82de6`을 사용한 별도 WebSocket 재연결·대형 Snapshot 테스트 PASS. 화면 밖 표시 900×600 회귀 PASS.
- **HEADLESS FIXTURE:** `test_orca_churn_stability.gd`에서 20개 합성 Run, 60건 완료, 100회 중복 Snapshot, 늦게 온 `ready` 상태의 완료 역전 방지, 슬롯·그룹 정리 PASS. `test_orca_world.gd`, `test_orca_group_camera.gd`, `test_social_interaction.gd`, `test_social_moment_focus.gd`, `test_offscreen_companion_indicator.gd` PASS.
- **NOT_TESTED:** 15분 연속 실행 중 마우스 줌·드래그, 키보드 Quick Focus, Live/History 전환을 직접 조작하지 않았습니다. 해당 기능은 개별 회귀 테스트 범위에서만 확인했습니다. 장시간 소셜 장면 반복과 실제 Live 화면 밖 동료 표시는 재현하지 않았습니다.

테스트 GUI의 G 그룹 시작, 5분 지점의 H·F1 전환, Worker 완료 후 0명 상태는 관측했습니다. 성능 저하가 확인되지 않아 추가 최적화는 적용하지 않았습니다.
