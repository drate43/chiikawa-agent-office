# Agent Monitor 반복 실패 조사 및 수정

반복 실패는 Monitor 런타임 결함이 아니라 초기화와 퇴장 동작의 변경을 반영하지 못한 테스트에서 발생했습니다. `test_agent_monitor.gd`만 수정했고 Registry·Monitor·월드·Bridge 런타임은 그대로 유지했습니다.

실제 실행 식별자는 Worker `ctx_231546bd4a81`, Task `task_d7f52319e3ce`, Run `run_ee15a916773f`입니다. 아래 Monitor 입력의 `ctx_monitor_test` 등은 기존 합성 Fixture ID이며 실제 Worker ID로 해석하지 않아요. 실제 Orca/Provider Live E2E는 **NOT_TESTED**입니다.

## 관측한 원인

- 원본 테스트는 한 physics frame만 기다립니다. 월드 `_ready`는 네 physics frame 뒤 기본 활동을 지정하므로 테스트의 `coding` 지정 이후 기본 `testing`이 도착했습니다. [계측 로그](task78-monitor-diagnostic.log)에서 process 3 / physics 4에 `idle` 이력 1개와 `coding` 요청을 확인했고, 다음 physics에서 Registry의 `coding` 이력 2개와 Controller의 `testing`, 이어 process 5에서 `testing` 이력 3개를 관측했습니다. 당시 기대 이력 수는 2개였어요. 선택은 계속 `1/mock:1`이었어요.
- 초기화 완료 후 기존 `+1` 이력 기대값을 그대로 검사하면 `idle → testing → coding`, 기대 3개 / 실제 3개가 됩니다. 여섯 physics frame과 process frame을 기다리고, Overview의 `queue_free`는 선택 후 다음 process frame에서 검사하도록 했어요. 새 신호나 런타임 대기 규약은 추가하지 않았어요.
- 위 순서만 교정한 임시 프로브는 기존 `session_end` 즉시 제거 검사에서 실패했습니다. [Task 68](TASK68_RESIDENT_ARRIVAL_DEPARTURE.md)의 기존 계약과 `test_claude_child_resident.gd`는 입구로 걸어간 뒤 제거하도록 명시합니다. Monitor 테스트도 `departing` 진입, 실제 `_process(0.1)` 경로 이동과 틱당 10.51px 상한, 최대 합성 시간 100초, 최종 제거와 disconnected 기록·부모 유지까지 검사합니다. 순간이동이나 Registry 기대값 완화는 하지 않았어요.

격리된 포트에서 같은 실패가 재현됐고 관측한 이벤트가 초기화 코드와 일치하므로 외부 Live 입력이나 포트 충돌이 원인은 아니에요. 첫 실패는 테스트와 비동기 초기화의 순서 경쟁, 두 번째는 오래된 퇴장 기대값으로 판정했습니다.

## 동일 조건 비교

Godot `4.7.2.stable.official.ed1daf0bf`, `CHIIKAWA_BRIDGE_PORT=19779`, `--fixed-fps 60`, 같은 프로젝트·머신을 사용했습니다. 기존 파일은 `/tmp/task78-original/test_agent_monitor.gd`로 먼저 보존했어요. 900×600 비교용 원본은 창/루트 크기만 맞춘 `/tmp/task78-monitor-baseline-900.gd`이며 검사 순서와 기대값은 원본 그대로입니다.

| 실행 | 수정 전 | 수정 후 |
|---|---|---|
| 원본 Headless | [FAIL](task78-monitor-before.log), Mock activity/history | [PASS](task78-monitor-after.log), 기존 +1 이력·다른 Mock 격리 유지 |
| 동일 900×600 루트 Headless | [FAIL](task78-monitor-before-900.log), 동일 위치 | 위 수정 후 테스트도 루트 900×600 |
| 별도 실제 GUI, 900×600, max-fps 60 | [FAIL](task78-monitor-before-gui.log), 동일 Mock 위치 | [PASS](task78-monitor-gui.log), OS 창·렌더 크기 900×600 검사와 [캡처](images/captures/ui/monitor/task78-monitor-900x600.png) |
| 관련 Headless 8종 | 8/8 PASS | 8/8 PASS |

회귀 8종은 Quick Focus, Orca History, quick filter, Live search, filter reset, keyboard focus, Claude child resident Fixture, resident arrival/departure입니다. [명령·종료 코드](task78-monitor-regressions.json)와 각 `task78-before-*.log` / `task78-after-*.log`를 남겼습니다. 이 회귀 비교의 before/after는 변경 전후 런타임 동작 비교이며, 두 배치 모두 동일한 변경 없는 런타임을 사용했습니다. 회귀 스크립트도 원본 그대로예요.

확인된 Orca 시간의 정상 표시 외에, 동일 Worker/다른 Run과 동일 Run/다른 Worker를 함께 제공해 다른 시간의 오매칭을 거부하는지 검사했습니다. 이후 빈 스냅샷에서 직전 시간이 남지 않고 unknown Activity가 유지되는 것도 통과했어요. 기존 역순 이벤트 거부·중복 억제·부모/자식 분리·Provider 세션 미추정·계획 없는 진행률 미표시 검사는 유지했습니다.

GUI는 별도 테스트 프로세스에서 열고 종료했으며 사용자 실행 창·설정·포트 8765는 조작하지 않았어요. 새 Live Worker 활동·Claude Live 재실행·Provider 세션 대응·실제 승인 이벤트 검증은 수행하지 않았습니다. Bridge/dashboard 재작성, resident_greeting 변경, 에셋·Gemini 데이터 작업, reset/merge/commit은 없었습니다. 저장소 전체가 기존 untracked 상태이므로 다른 파일을 정리하지 않고 이번 파일 목록만 별도로 남겨요.
