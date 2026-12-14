# 새 마을과 실제 AI 세션 연결

2026-11-05 디렉터·개발 리더 설계입니다. 구현 상태는 [ROADMAP](ROADMAP.md)을 따릅니다. 세션 사실의 원본은 기존 [`bridge/registry.ts`](../bridge/registry.ts)의 `Session`과 [`live_agent_bridge.gd`](../godot/scripts/live_agent_bridge.gd)의 업데이트·스냅샷이며, 새 마을의 가상 생활 기록과 합치지 않습니다.

Orca에서 다른 작업 경로를 추적하려면 Bridge를 시작할 때 `CHIIKAWA_ORCA_PROJECT_PATH`에 해당 프로젝트 경로를 지정합니다. 기본 경로와 일치 판정은 [Orca 어댑터](../bridge/orca_adapter.ts)가 관리합니다. [격리 연결 검사](../tools/test_idle_live_bridge_e2e.mjs)는 임시 Orca 응답을 실제 로컬 Bridge로 전달해 작업 질문·이력과 외부 프로젝트 제외를 확인합니다.

## 화면에서 일어나는 일

```mermaid
flowchart LR
  A[자율 생활] --> B[실제 턴 시작: 안전 전환]
  B --> C{확인된 새 작업인가}
  C -->|예| M[노동 갑옷 앞 1회 경유]
  C -->|아니요| W[기존 길로 업무 자리 이동]
  M --> W
  W --> D[실제 상태를 6초간 표시]
  D --> E[생활로 복귀]
  E --> A
  B -->|이동 중 턴 종료| E
  D -->|연결 끊김| F[연결 확인 중]
  F -->|방문 시간 종료| E
  F -->|스냅샷 복구| D
```

- 주민의 현재 생활 행동·2인 장면은 안전한 경계에서 마칩니다. 실제 턴이 끝나기 전에 업무 자리로 못 가면 작업 포즈를 만들지 않고 현재 위치에서 종료 문구를 표시한 뒤 생활로 돌아갑니다.
- 머리 위 메시지는 `running`, `approval`·`input_required`, `turn_completed`, `failed`, `interrupted`, 연결 상태를 구분합니다. `turn_completed`는 **턴 종료**이며 성공 판정이 아닙니다. 명시적인 testResult가 없으면 ‘응답을 마쳤어요’처럼 확인된 사실만 말합니다. `activitySource.confidence=heuristic`의 활동명은 추정으로 표시합니다.
- 주민을 누르면 Provider·세션/에이전트 ID·프로젝트·현재 상태와 최근 이벤트, 존재하는 작업 제목·현재 단계·활동·최근 도구·시각·대기/오류 사유가 표시됩니다. 세션이 대기로 돌아와도 최근 턴의 종료·실패·중단 사실이 수신된 경우 상세에 별도로 표시합니다. 진행 숫자와 최근 계획 단계는 `explicit_plan`일 때만 표시합니다. 앱 실행 중 실제로 수신한 해당 세션 이벤트는 메모리에 최대 20개 보관하고 최근 5개만 상세창에 표시합니다. 스냅샷은 새 이벤트로 기록하지 않고 활동명은 수신 분류로 표기합니다. 연결되지 않은 주민은 자율 생활 중이라고 표시하며, Provider 원문 입력·출력은 표시하지 않습니다.
- 실제 업무 문구는 Provider 기록을 따릅니다. 주민 방문 중에는 `coding`→`grass_pull`, `researching`→`gathering`, `planning`→`studying`, `reviewing`→`sticker_work`, `testing`→`qualification_exam`, `debugging`→`hunting`의 V1 클립을 임시 게임 동작으로 재생합니다. 승인·입력 대기는 `waiting`, 미분류 활동은 중립 `codex_idle`을 씁니다. 장소는 [`village.json`](../godot/data/idle_game/village.json)의 `live_activity_stations`가 정합니다. 코딩은 잡초, 조사는 수풀, 계획·검토는 책상 부근, 테스트는 윗길, 디버깅은 오른쪽 아랫길, 대기는 관리인 근처의 기존 경로 노드를 사용합니다. 이동 중 활동이 바뀌면 처음 도착한 뒤 한 번만 목적지를 다시 고릅니다. 그 뒤에도 다른 장소의 활동으로 바뀌면 상태만 갱신하고 현재 자리에서 중립 자세를 유지합니다. 승인·입력 대기는 이동 중 다음 경유점에서 우선 전환합니다. 해당 활동의 접근점에 실제로 도착했을 때만 그 장소의 동작을 재생합니다. 남서쪽 대기석을 쓰는 임시 배역은 상태 말풍선과 중립 자세를 사용합니다. 이 위치의 전용 배경·소품 그림은 아직 없습니다. 실제 실패는 `codex_disappointed`, 중단은 `codex_surprised`로 짧게 반응하며 단순 턴 완료는 성공으로 읽히지 않도록 중립 자세를 유지합니다. 이 그림은 실제 AI가 풀을 뽑거나 시험을 치렀다는 증거가 아닙니다. `hunting`은 기존 시트에 앞면이 없어 오른쪽 프레임을 씁니다.
- 실제 세션 시작·대기는 가상 채집·복원·앨범의 보상이 아닙니다. Provider 이벤트 처리에서 생활 행동의 완료 함수를 호출하지 않습니다.
- Provider의 `testResult=passed/failed`가 확인된 작업 중에만 각각 환호·놀람 임시 클립을 표시합니다. 이는 테스트 한 번의 결과이며 턴 전체 성공·실패나 가상 보상을 뜻하지 않습니다.
- 디버깅 방문 중 치이카와·우사기는 기존 `*_unique_02`를 짧게 거쳐 `hunting`으로 돌아옵니다. 하치와레는 115px 이내에 다른 주민이 있을 때만 응원 `hachiware_unique_02`를 표시합니다. 활동·테스트 결과가 바뀌면 이전 동작을 즉시 중단하며, 이 임시 토벌 반응에 가상 재료를 지급하지 않습니다.

## 배역과 재접속

실제 세션 기록은 계속 유지하지만 화면 방문은 한 번에 주민 한 명만 맡고 6초 뒤 생활로 복귀합니다. 다른 주민은 자율 생활을 계속합니다. 방문 중 수신한 같은 세션의 신호는 현재 배역에 바로 반영합니다. 생활로 돌아가는 도중 같은 턴의 도구 신호가 이어져도 주민을 다시 부르지 않습니다. 새 턴과 승인·입력 요청은 복귀 중에도 접수합니다. [방문 대기열](../godot/scripts/idle_game/idle_live_sessions.gd)은 세션마다 최신 상태 하나만 보여 주고, 같은 우선순위에서 도구 신호가 반복돼도 처음 들어온 순서를 유지합니다. 승인·입력 대기가 가장 먼저 방문합니다. 승인·입력 상태는 주민 방문 순서와 관계없이 상단에 즉시 표시하고, 확인된 해소 이벤트가 오면 지웁니다. 승인·입력 필요 문구를 누르면 기존 검색 필터를 풀고 응답을 기다리는 첫 세션을 엽니다. 이 동작이 승인이나 답변을 대신 보내지는 않습니다.

[세션 상세](../godot/tests/test_idle_live_queue_world.gd)에서 현재 담당 주민과 방문 단계, 대기 순번을 확인할 수 있습니다. 방문이 끝난 뒤에도 진행 중인 작업은 세션 목록에 남습니다. ‘작업 중만’을 켜면 화면에 배정 중인 주민만 보입니다. 연결이 끊기면 목록에는 ‘연결 확인 중’을 표시하고 상세에서는 마지막으로 수신한 상태와 구분합니다.

확인된 `coding`·`researching`·`planning`·`reviewing`·`testing`·`debugging`의 첫 활동만 기존 노동 갑옷 앞에서 잠깐 멈춥니다. 같은 활동의 후속 이벤트·미확인 활동·승인/입력 대기·완료·재접속 기준선은 경유하지 않습니다. 이는 [고증 근거](VILLAGE_CANON_RESEARCH.md)에서 분리한 게임 연출입니다.

세션 식별자는 `provider:sessionId`, 업데이트 순서는 `eventSequence`를 사용합니다. 같은 세션에서 이미 처리한 sequence 이하의 이벤트는 이동·반응을 다시 시작하지 않습니다. 최초 연결·재접속 스냅샷은 사실 기록의 기준선으로 삼고 화면 방문을 재생하지 않습니다. `session_end`는 예약을 해제합니다. Bridge 단절 직후에는 진행 중인 방문을 최대 15초간 보존하며 `연결 확인 중`으로 표시합니다. 짧은 방문의 자체 시간이 먼저 끝나면 주민은 생활로 복귀하고, 유예가 먼저 끝나도 배역을 반환합니다. 이 유예값은 검사에서 주입할 수 있게 둡니다. Bridge 인스턴스 ID가 없으므로 프로세스 재시작을 가로지르는 완전한 전역 순서는 보장하지 못합니다.

## 구현 경계와 수용 기준

새 순수 판정은 `godot/scripts/rules/`에, Bridge 이벤트를 주민별 상태로 바꾸는 어댑터는 `godot/scripts/idle_game/`에 둡니다. [`idle_village.gd`](../godot/scripts/idle_game/idle_village.gd)는 생활 행동과 실제 세션 사이의 좁은 전환 접점만, [`idle_resident.gd`](../godot/scripts/idle_game/idle_resident.gd)는 확인된 포즈·머리 위 문구만 담당합니다. 업무 자리와 경로는 기존 [`village.json`](../godot/data/idle_game/village.json)의 실제 접근점을 활용합니다. 장소별 그림은 기능을 고정한 뒤 행동 에셋과 함께 묶어 제작·검수합니다.

검사는 단독 시작·작업·턴 종료, 진행 중인 2인 생활 장면, 이동 중 종료, 승인/입력/실패/중단, 세 세션 대기, 중복·역순·재접속·단절을 포함합니다. 이벤트 전후 가상 재료·앨범·복원·수풀 상태가 같아야 합니다. Fixture 이벤트 검증과 실제 Claude·Codex Bridge 이벤트 화면 검증은 별도로 기록합니다.

[활동별 화면 검사](../godot/tests/test_idle_live_world.gd)는 작업 중 Provider 활동이 바뀔 때 클립도 바뀌고 미분류·승인 대기가 각각 중립·대기 클립을 쓰는지, 가상 보상은 그대로인지 확인합니다. [종료 반응 검사](../godot/tests/test_idle_live_reactions.gd)는 실패·중단의 구분과 가상 보상 불변을 확인합니다. [다중 세션 월드 검사](../godot/tests/test_idle_live_queue_world.gd)는 네 실제 세션이 있어도 한 주민만 업무 자리를 짧게 방문하고, 다른 주민은 자율 생활을 이어가며, 네 방문 뒤 실제 세션 기록은 남는 흐름을 확인합니다.

[주민 상세 검사](../godot/tests/test_idle_live_detail.gd)는 클릭 시 실제 세션 식별자·확인된 단계와 최근 수신 이벤트를 표시하고 원문 필드를 노출하지 않는지 확인합니다.

[격리 Bridge 전체 경로 검사](../tools/test_idle_live_bridge_e2e.mjs)는 배역이 없는 네 번째 승인 세션을 상단 버튼에서 바로 열고, 해소 뒤 상태·이력이 선택한 세션 키에 머무는지 확인합니다. 목록은 현재 수신한 안전한 `snapshot().records`만 읽으며 배역·가상 보상·저장을 바꾸지 않습니다. `H` 관람 중에도 승인·입력 표시는 숨기지 않습니다([주민 상세 검사](../godot/tests/test_idle_live_detail.gd)).

[활동별 장소 검사](../godot/tests/test_idle_live_activity_routes.gd)는 여섯 활동과 승인 대기가 선택한 장소에 도달 가능한지, 미분류 활동은 중립 자리로 돌아가는지 확인합니다.

[단절·재접속 월드 검사](../godot/tests/test_idle_live_reconnect_world.gd)는 짧은 업무 방문 중 재접속이 새 방문을 만들거나 위치를 옮기지 않고, 장시간 단절에서도 주민이 영구 점유되지 않는 경계를 확인합니다. 실제 Provider·네이티브 화면의 연결 단절 관찰은 별개입니다.

[격리 Bridge 전체 경로 검사](../tools/test_idle_live_bridge_e2e.mjs)는 임시 포트·토큰에서 실제 Bridge 서버와 Godot 새 마을을 시작하고 Godot 검사가 합성 Codex 세션 4개를 Bridge의 HTTP 이벤트 접점에 직접 보냅니다. 이 실행에서 Provider 로그 감시는 꺼져 있으며 Godot 로그는 임시 실행 경로에 저장합니다. 한 명씩 노동 갑옷 경유·작업대 방문·생활 복귀, 다른 주민의 자율 생활, UI 진행/방문 대기 수, 뒤쪽 세션의 승인·입력 즉시 표시와 중복 합치기·우선 방문·해소 뒤 표시 제거, 재접속 스냅샷의 중복 방문 방지, 종료 뒤 표시 해제를 확인했습니다. 유료 Provider나 기존 실행 중 앱의 Bridge를 사용하지 않았으며 검사 PASS입니다.

[Provider 입력부터 마을까지 검사](../tools/test_idle_provider_ingestion_e2e.mjs)는 격리한 Claude 훅 표준 입력과 Codex 롤아웃 파일을 실제 전달기·Bridge·Godot에 연결합니다. 업무 자리 도착, 입력과 승인 구분, 도구 실패와 턴 종료·중단, 생활 복귀, 원문 비노출을 확인합니다. [종료·광장 경계 검사](../godot/tests/test_idle_live_terminal_boundaries.gd)는 이동 중 종료된 배역의 반환, 광장 경계의 발 간격, 대기로 전환된 세션의 최근 턴 표시를 검증합니다. 이 검사에서는 실제 계정에 로그인하거나 사용자의 롤아웃 파일을 읽지 않습니다.

실제 Claude Code CLI의 읽기 전용 턴을 격리 Bridge와 headless 새 마을에 연결한 결과는 [검증 기록](evidence/idle_game_20261105/claude_live_headless_report.json)에 있습니다. CLI 로그의 `session_end` 뒤에 늦게 도착한 `session_idle`이 종료 상태를 되돌리지 않도록 [`bridge/registry.ts`](../bridge/registry.ts)가 걸러냅니다. 실제 턴에서는 `turn_completed`가 관측되지 않아 종료 후 생활 복귀는 `session_end`로 확인했습니다. 실제 승인·입력 대기와 네이티브 화면은 별도 검증이 필요합니다.

로컬 실행기가 이미 켜진 인증 Bridge를 재사용할 때 Codex·Claude 로그 관찰 설정을 각각 적용합니다. `CHIIKAWA_CODEX_LOGS=0`이어도 Claude 관찰이 켜져 있고 Bridge 내부 Claude 감시가 꺼져 있으면 Claude 전달기를 별도로 시작합니다. [실행기 회귀](../tools/test_launch_local.mjs)는 격리 토큰·포트로 이 경계를 확인합니다.

읽기 전용 `pwd`가 명령 종류 `other`인데도 코드 작성으로 표시된 문제는 [`bridge/activity.ts`](../bridge/activity.ts)의 분류와 [`idle_live_session_rules.gd`](../godot/scripts/rules/idle_live_session_rules.gd)의 중립 문구를 고쳤습니다. 분류 근거가 없는 명령은 `실제 작업 중 (추정)`으로 표시합니다. 교정된 문구는 Bridge·Godot 회귀로 확인했으며 실제 Claude 새 턴 화면 재검증은 남았습니다.
