# Task 35 — Orca Worker 자동 카메라 투어

Orca Run `run_4c8ba25ccdf3`에서 Codex 구현 Worker `ctx_26c13836ff3e`와 읽기 전용 Live 확인 Worker `ctx_8783d331475a`·`ctx_b595a45cfccb`를 실행했습니다. 세 Worker의 `worker_done`을 수신했으며, Orca의 reclaimable Worker 목록은 비어 있습니다. 기존 사용자 Godot 창과 8765 Bridge는 유지했습니다.

## 구현

`godot/scripts/camera_director.gd`의 기존 Camera2D·Quick Focus·그룹 카메라·관람 화면을 재사용합니다. `T`를 누르면 현재 스냅샷에서 실제 캐릭터 슬롯에 배정된 비종료 Orca Worker만 슬롯 순서로 약 10초씩 순회합니다. 시작 시 패널을 숨겨 가장자리 캐릭터를 볼 수 있게 하고, `H`로 패널을 다시 표시할 수 있습니다. `T`로 종료하면 이전 카메라 위치·배율·Follow와 자동으로 숨긴 패널을 복원합니다. 직접 드래그·휠·`0`·`G`·Quick Focus·캐릭터 선택은 투어를 종료하고 해당 조작을 수행합니다. 새 타이머·Tween은 만들지 않으며, Worker가 0명이면 카메라를 움직이지 않습니다. 실제 Activity가 확인되지 않으면 `unknown`으로 유지하고 Provider Session ID를 추정하지 않습니다.

## 검증 결과

| 범위 | 결과 | 근거 |
| --- | --- | --- |
| 실제 Orca Live GUI | PASS | 별도 Godot GUI에서 두 Worker의 배정과 카메라 이동, 완료에 따른 대상 2→1→0 변화를 확인했습니다. `/private/tmp/chiikawa-task35-live-tour.log`, `/private/tmp/chiikawa-task35-live-tour-{4,44,88,one,zero}.png` |
| 900×600 GUI fixture | PASS | 세 대상의 32초 연속 순회와 카메라 이동, 패널에 가리지 않는 대상 위치를 관측했습니다. `/private/tmp/chiikawa-task35-tour-{4,44,84,124}.png` |
| Headless fixture | PASS | `test_auto_camera_tour.gd`가 슬롯 순서·10초 체류·3→2→1→0·새 Worker·재연결·조작 우선순위·패널 복원·중복 일정 방지를 확인했습니다. 관련 카메라·Orca·소셜 회귀 7개도 통과했습니다. |
| 15분 연속 GUI fixture | PASS (입력 격리) | 별도 900×600 Godot GUI에서 900회 1초 대기를 906초에 마쳤습니다. 두 대상을 90번 전환했고 H·F1 전환 뒤에도 순회했습니다. 종료 코드 0, `TASK35_LONG_TOUR_PASS`. |

첫 장시간 시도의 가려짐은 오른쪽 대상의 화면 투영 위치가 패널의 가리지 않는 범위 밖에 있음을 계측해 확인했습니다. 수정 후 32초 GUI fixture와 가장자리 화면 캡처 `/private/tmp/chiikawa-task35-edge-before.png`에서 대상이 보이는 것을 확인했습니다.

수정 후 처음 실행한 15분 fixture는 277초에 투어가 꺼져 실패했습니다. 종료 원인은 당시 로그만으로 특정하지 못했습니다(`/private/tmp/chiikawa-task35-long-tour-first-failure.jsonl`). 같은 시나리오에서 **테스트 창으로 들어오는 외부 키·마우스 입력만 차단**하고 H·F1·T는 fixture가 직접 전달한 재실행이 906초 동안 통과했습니다. 따라서 입력 격리 조건에서의 장시간 반복 안정성은 확인했지만, 첫 실행의 중단 원인이나 사람이 15분간 상호작용하는 경우까지 확인한 결과로 확대하지 않습니다. 테스트 입력 격리는 `/private/tmp/chiikawa_task35_long_tour_probe.gd`에만 적용했으며 제품 코드는 바꾸지 않았습니다.

30초 간격 30개 GUI 샘플의 FPS 중앙값은 145, 범위는 134~145였습니다. Godot 정적 메모리는 첫 30초 샘플 294,389,661바이트에서 마지막 294,251,791바이트였습니다. 외부 `ps`의 60~870초 구간 Godot CPU 중앙값은 52.4%, RSS 중앙값은 233,152 KiB였습니다. RSS는 로딩 후 약 3분에 크게 내려간 다음 216,160~236,160 KiB 수준을 유지했습니다. 이는 한 번의 합성 장면 측정이며 실제 Live Worker의 장시간 부하나 다른 시스템 부하까지 대표하지 않습니다. 원본은 `/private/tmp/chiikawa-task35-long-tour.jsonl`, `/private/tmp/chiikawa-task35-long-tour-resources.csv`, `/private/tmp/chiikawa-task35-long-tour-{start,middle,end}.png`입니다.

실제 Live Worker를 대상으로 한 **수정 후 15분 지속 실행은 NOT_TESTED**입니다. 수정 전 Live 2→1→0과 수정 후 입력 격리 GUI fixture 결과는 서로 다른 검증 범위입니다. 장시간 fixture는 합성 Orca 스냅샷으로 카메라 반복 순회를 검증합니다.

원본 동작 계약은 `godot/scripts/camera_director.gd`, 재현 가능한 집중 검사는 `godot/tests/test_auto_camera_tour.gd`입니다.
