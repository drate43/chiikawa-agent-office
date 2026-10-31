# Task68 주민 입장과 퇴장

주민이 주거지에 즉시 나타나고 종료 즉시 사라지던 동작에 입장·퇴장 이동을 추가했습니다. 기존 입구에서 주거지까지 걸어온 뒤 기존 산책이나 확인된 활동을 이어가요. 성공 또는 Claude의 명시적 `session_end`를 받으면 자원 예약과 몸 트윈을 정리하고 입구로 걸어 나간 뒤 제거합니다.

실행 근거는 **Fixture**입니다. 실제 중첩 Orca Worker나 Claude 자식의 Live 입퇴장은 이번 작업에서 관측하지 않았으므로 **Live NOT_TESTED**입니다.

## 기존 코드 재사용과 변경 범위

- [`resident_manager.gd`](../godot/scripts/resident_manager.gd)의 `update_orca_resident`에서 입장·퇴장을 연결했습니다. 기존 Orca `parentDispatchId` 확인과 Claude `agentId`·`parentAgentId` 확인 분기는 유지했어요.
- [`resident_manager.gd`](../godot/scripts/resident_manager.gd)의 `resident_passage`는 기존 주민 `path_graph`와 레이아웃의 주거지 `entryPoints`를 사용합니다. 경로 구간이 기존 장애물 여유 공간이나 월드 경계를 침범하면 다른 기존 입구를 확인해요. 안전한 퇴장 경로가 없으면 즉시 제거합니다. 안전한 입장 경로도 없으면 주민 생성을 보류해요.
- [`temporary_resident.gd:150`](../godot/scripts/temporary_resident.gd#L150)의 `_process`에 입퇴장 이동 우선순위를 추가했습니다. 입장이 끝나면 최신 registry 활동으로 기존 `set_strolling`·`set_foraging`을 이어가요. 기존 `_release_foraging`이 자원 예약과 몸 트윈을 정리합니다.
- 초기 구현은 위 런타임 두 파일, [`test_resident_arrival_departure.gd`](../godot/tests/test_resident_arrival_departure.gd), 이 문서와 아래 PNG 일곱 개를 변경했습니다. 후속 작업에서는 아래 네 기존 회귀 테스트와 이 문서만 수정했어요. 런타임과 GUI 캡처는 추가로 변경하지 않았습니다.

입퇴장은 게임 화면 연출이며 registry의 활동·성공·작업 진척을 만들지 않습니다. `ready`·`in_progress`로 활동을 추정하거나 Provider Session ID로 Orca 부모 관계를 연결하지 않아요. 세 메인 슬롯과 2560×960 레이아웃은 유지했습니다. Bridge·Orca Adapter·에셋·맵·Task67 Gemini 파일은 수정하지 않았고 외부 업로드도 하지 않았어요.

## 종료와 연결 정책

| 입력 | 주민 처리 | 관측 상태 |
| --- | --- | --- |
| Orca 성공 또는 명시적 completed | 작업 정리 → 입구까지 이동 → 제거 | 기존 completed 유지 |
| Claude 명시적 session_end | 작업 정리 → 입구까지 이동 → 제거 | 기존 disconnected 유지, 성공으로 승격 없음 |
| failed·cancelled·interrupted | 기존 즉시 제거 | 기존 실패·중단 분류 유지 |
| Orca 또는 Bridge 단절 | 이동·작업 정지, 주민 유지 | 기존 disconnected 처리 |
| 같은 키 재연결 | 남은 입퇴장 경로 재개 | 동일 인스턴스 유지 |
| 중복 시작·종료 스냅샷 | 경로 재시작·중복 생성 없음 | 기존 eventSequence 정책 유지 |

## 실행 결과

Godot `4.7.2.stable.official.ed1daf0bf`에서 확인했습니다.

```sh
godot --headless --path godot --script res://tests/test_resident_arrival_departure.gd
godot --path godot --fixed-fps 60 --script res://tests/test_resident_arrival_departure.gd -- --gui
```

집중 headless 테스트는 PASS(종료 코드 0)입니다. 기존 입구 생성·이동 속도·도착 후 산책·작업 이동·예약/몸 동작 정리·걸어서 제거·중복 스냅샷·Orca/Bridge 단절과 재연결·Claude 종료·실패/취소·막힌 입구/없는 그래프에서 즉시 제거를 확인했어요. 입장 중 받은 작업은 입장 완료 후 추가 스냅샷 없이 시작합니다.

초기 작업 기록의 실제 별도 900×600 Godot GUI 결과는 PASS(종료 코드 0)입니다. 실제 창과 렌더 이미지 크기를 모두 검사했고 같은 주민 인스턴스가 아래 단계를 연속으로 이동하는 동안 캡처했어요. 주민 순간이동이나 합성 시간 진행은 GUI 검증에 사용하지 않았습니다.

| 연속 단계 | 실제 GUI 캡처 |
| --- | --- |
| 입구 등장 | [enter](images/captures/characters/residents/task68-resident-enter.png) |
| 입장 이동 | [enter-walk](images/captures/characters/residents/task68-resident-enter-walk.png) |
| 주거지 도착·산책 재개 | [arrive](images/captures/characters/residents/task68-resident-arrive.png) |
| 기존 잡초 작업 | [work](images/captures/characters/residents/task68-resident-work.png) |
| 성공 수신·작업 정리 | [tidy](images/captures/characters/residents/task68-resident-tidy.png) |
| 입구로 퇴장 이동 | [exit-walk](images/captures/characters/residents/task68-resident-exit-walk.png) |
| 도착 후 제거 | [removed](images/captures/characters/residents/task68-resident-removed.png) |

## 후속 회귀 갱신과 재실행

2026-10-25 KST에 네 기존 테스트의 실패를 직접 재현했습니다. `stroll`은 입장 이동을 산책 반경·속도로 검사했고, `hamlet`은 입장 표시 대신 즉시 상태 미확인 표시를 기대했어요. Claude 자식 테스트도 도착 전 산책·작업과 종료 즉시 제거를 기대했으며, `coding_weeding`은 도착 전 예약 assertion에서 멈춰 15초 프로세스 제한으로 종료됐습니다.

네 테스트에 `_finish_passage`를 추가했습니다. 기존 `_process(0.1)`로 실제 입퇴장 경로를 최대 1,000회(합성 시간 100초) 진행하며, 예상 단계 진입과 틱당 10.51px 이내 이동을 검사해요. 입장 완료 후 기존 행동을 검사하고, 성공·명시적 `session_end`는 퇴장 완료 후 제거를 검사합니다. 산책·일시정지·중복 입력·예약 소유권·몸/자원 반응·단절/재연결·레지스트리·세 메인 슬롯·실패/취소 즉시 제거 검증은 유지했습니다.

아래 다섯 headless 테스트를 각각 30초 프로세스 제한(`subprocess.run(..., timeout=30)`)으로 직접 실행했습니다. 모든 프로세스가 제한 시간 안에 PASS를 출력하고 종료 코드 0으로 끝났으며, assertion·스크립트 오류·런타임 오류는 없었어요.

```sh
godot --headless --path godot --script res://tests/test_resident_stroll.gd
godot --headless --path godot --script res://tests/test_resident_hamlet.gd
godot --headless --path godot --script res://tests/test_claude_child_resident.gd
godot --headless --path godot --script res://tests/test_resident_coding_weeding.gd
godot --headless --path godot --script res://tests/test_resident_arrival_departure.gd
```

| 테스트 | 이번 실행 | 유지한 행동 검증 |
| --- | --- | --- |
| [test_resident_stroll.gd](../godot/tests/test_resident_stroll.gd) | PASS, 종료 0 | 60초 산책·일시정지·반경/속도·작업 전환·중복·단절/재연결·완료 후 퇴장 |
| [test_resident_hamlet.gd](../godot/tests/test_resident_hamlet.gd) | PASS, 종료 0 | 부모 관계·슬롯·클릭/상세·이동·단절·완료/실패/취소·오래된 입력·Mock/Live 전환 |
| [test_claude_child_resident.gd](../godot/tests/test_claude_child_resident.gd) | PASS, 종료 0 | Claude 자식 식별·슬롯·중복·활동·연결·session_end 퇴장·명시적 종료 분류 |
| [test_resident_coding_weeding.gd](../godot/tests/test_resident_coding_weeding.gd) | PASS, 종료 0 | 예약·몸/잡초 반응·소모/재생·캐스트/주민 공존·취소 정리·성공/실패·활동 전환·자원 삭제 |
| [test_resident_arrival_departure.gd](../godot/tests/test_resident_arrival_departure.gd) | PASS, 종료 0 | 입장·작업·정리·퇴장·중복·단절/재연결·Claude 종료·안전 경로 fallback |

이번에 드러난 실패는 입퇴장 전후 검사 시점의 불일치였으며, 런타임 결함은 확인되지 않았습니다. 런타임을 수정하지 않았으므로 후속 지시의 조건에 따라 GUI는 재실행하지 않았어요. 위 GUI PASS와 PNG는 초기 작업의 증거이며 이번 headless 재실행 결과와 구분합니다.

초기 작업에서 `test_orca_world.gd`, `test_mock_village_demo.gd`, `test_navigation_crossing.gd`는 각각 PASS·종료 0으로 기록됐습니다. 이번 후속 작업에서는 이 세 테스트를 다시 실행하지 않았어요. 이전 Task66 및 통합 문서의 즉시 작업·제거 검증 기록은 당시 결과이며, 현재 입퇴장 동작과 검증 범위는 위 코드와 이 Task68 기록에서 확인해 주세요.

지정된 네 회귀 테스트와 집중 headless 검증에는 남은 실패가 없습니다. 실제 중첩 Orca/Claude 주민의 Live 입퇴장은 계속 **NOT_TESTED**이며, Gemini 에셋 승인은 기존 대기 상태를 유지합니다.


후속 Monitor 회귀에서도 기존 명시적 `session_end` 퇴장 계약을 확인합니다. `test_agent_monitor.gd`의 즉시 제거 기대값을 실제 경로 이동 완료 후 제거 검사로 교정했고, 기존 계약과 비교한 근거는 [Monitor 조사 기록](TASK78_AGENT_MONITOR_FAILURE.md)에 남겼어요.


후속 `resident_greeting` 실패는 입장 완료 전의 오래된 테스트 전제로 확인했습니다. 입장·인사·화답·집 복귀와 취소·예약 검사의 현재 근거는 [Task79 조사 기록](TASK79_RESIDENT_GREETING_FAILURE.md)에 정리했어요. 이 후속 작업에서 런타임은 변경하지 않았습니다.
