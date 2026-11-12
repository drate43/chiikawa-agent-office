# 새 마을과 실제 AI 세션 연결

2026-11-05 디렉터·개발 리더 설계입니다. 구현 상태는 [ROADMAP](ROADMAP.md)을 따릅니다. 세션 사실의 원본은 기존 [`bridge/registry.ts`](../bridge/registry.ts)의 `Session`과 [`live_agent_bridge.gd`](../godot/scripts/live_agent_bridge.gd)의 업데이트·스냅샷이며, 새 마을의 가상 생활 기록과 합치지 않습니다.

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

- 주민의 현재 생활 행동·2인 장면은 안전한 경계에서 마칩니다. 실제 턴이 끝나기 전에 업무 자리로 못 가면 작업 포즈를 만들지 않고 현재 경유점에서 종료 문구를 표시한 뒤 생활로 돌아갑니다.
- 머리 위 메시지는 `running`, `approval`·`input_required`, `turn_completed`, `failed`, `interrupted`, 연결 상태를 구분합니다. `turn_completed`는 **턴 종료**이며 성공 판정이 아닙니다. 명시적인 testResult가 없으면 ‘응답을 마쳤어요’처럼 확인된 사실만 말합니다. `activitySource.confidence=heuristic`의 활동명은 추정으로 표시합니다.
- 실제 업무 문구는 Provider 기록을 따릅니다. 주민 방문 중에는 `coding`→`grass_pull`, `researching`→`gathering`, `planning`→`studying`, `reviewing`→`sticker_work`, `testing`→`qualification_exam`, `debugging`→`hunting`의 V1 클립을 임시 게임 동작으로 재생합니다. 승인·입력 대기는 `waiting`, 미분류 활동은 중립 `codex_idle`을 씁니다. 실제 실패는 `codex_disappointed`, 중단은 `codex_surprised`로 짧게 반응하며 단순 턴 완료는 성공으로 읽히지 않도록 중립 자세를 유지합니다. 이 그림은 실제 AI가 풀을 뽑거나 시험을 치렀다는 증거가 아닙니다. `hunting`은 기존 시트에 앞면이 없어 오른쪽 프레임을 씁니다.
- 실제 세션 시작·대기는 가상 채집·복원·앨범의 보상이 아닙니다. Provider 이벤트 처리에서 생활 행동의 완료 함수를 호출하지 않습니다.

## 배역과 재접속

실제 세션 기록은 계속 유지하지만 화면 방문은 한 번에 주민 한 명만 맡고 6초 뒤 생활로 복귀합니다. 다른 주민은 자율 생활을 계속합니다. 새 `eventSequence` 방문은 대기열에서 순서대로 진행하며, 승인·입력 대기를 우선합니다. 같은 세션의 대기 이벤트는 최신 상태 하나로 합칩니다. 승인·입력 상태는 주민 방문 순서와 관계없이 상단에 즉시 표시하고, 확인된 해소 이벤트가 오면 지웁니다. 확인된 `coding`·`researching`·`planning`·`reviewing`·`testing`·`debugging`의 첫 활동만 기존 노동 갑옷 앞에서 잠깐 멈춥니다. 같은 활동의 후속 이벤트·미확인 활동·승인/입력 대기·완료·재접속 기준선은 경유하지 않습니다. 이는 [고증 근거](VILLAGE_CANON_RESEARCH.md)에서 분리한 게임 연출입니다.

세션 식별자는 `provider:sessionId`, 업데이트 순서는 `eventSequence`를 사용합니다. 같은 세션에서 이미 처리한 sequence 이하의 이벤트는 이동·반응을 다시 시작하지 않습니다. 최초 연결·재접속 스냅샷은 사실 기록의 기준선으로 삼고 화면 방문을 재생하지 않습니다. `session_end`는 예약을 해제합니다. Bridge 단절 직후에는 진행 중인 방문을 최대 15초간 보존하며 `연결 확인 중`으로 표시합니다. 짧은 방문의 자체 시간이 먼저 끝나면 주민은 생활로 복귀하고, 유예가 먼저 끝나도 배역을 반환합니다. 이 유예값은 검사에서 주입할 수 있게 둡니다. Bridge 인스턴스 ID가 없으므로 프로세스 재시작을 가로지르는 완전한 전역 순서는 보장하지 못합니다.

## 구현 경계와 수용 기준

새 순수 판정은 `godot/scripts/rules/`에, Bridge 이벤트를 주민별 상태로 바꾸는 어댑터는 `godot/scripts/idle_game/`에 둡니다. [`idle_village.gd`](../godot/scripts/idle_game/idle_village.gd)는 생활 행동과 실제 세션 사이의 좁은 전환 접점만, [`idle_resident.gd`](../godot/scripts/idle_game/idle_resident.gd)는 확인된 포즈·머리 위 문구만 담당합니다. 업무 자리와 경로는 기존 [`village.json`](../godot/data/idle_game/village.json)의 실제 접근점을 활용하고, 새 그림은 1배속 화면에서 재사용으로 읽히지 않을 때만 만듭니다.

검사는 단독 시작·작업·턴 종료, 진행 중인 2인 생활 장면, 이동 중 종료, 승인/입력/실패/중단, 세 세션 대기, 중복·역순·재접속·단절을 포함합니다. 이벤트 전후 가상 재료·앨범·복원·수풀 상태가 같아야 합니다. Fixture 이벤트 검증과 실제 Claude·Codex Bridge 이벤트 화면 검증은 별도로 기록합니다.

[활동별 화면 검사](../godot/tests/test_idle_live_world.gd)는 작업 중 Provider 활동이 바뀔 때 클립도 바뀌고 미분류·승인 대기가 각각 중립·대기 클립을 쓰는지, 가상 보상은 그대로인지 확인합니다. [종료 반응 검사](../godot/tests/test_idle_live_reactions.gd)는 실패·중단의 구분과 가상 보상 불변을 확인합니다. [다중 세션 월드 검사](../godot/tests/test_idle_live_queue_world.gd)는 네 실제 세션이 있어도 한 주민만 업무 자리를 짧게 방문하고, 다른 주민은 자율 생활을 이어가며, 네 방문 뒤 실제 세션 기록은 남는 흐름을 확인합니다.

[단절·재접속 월드 검사](../godot/tests/test_idle_live_reconnect_world.gd)는 짧은 업무 방문 중 재접속이 새 방문을 만들거나 위치를 옮기지 않고, 장시간 단절에서도 주민이 영구 점유되지 않는 경계를 확인합니다. 실제 Provider·네이티브 화면의 연결 단절 관찰은 별개입니다.

[격리 Bridge 전체 경로 검사](../tools/test_idle_live_bridge_e2e.mjs)는 임시 포트·토큰에서 실제 Bridge 서버와 Godot 새 마을을 시작하고 합성 Codex 세션 4개를 HTTP로 보냅니다. 한 명씩 노동 갑옷 경유·작업대 방문·생활 복귀, 다른 주민의 자율 생활, UI 진행/방문 대기 수, 뒤쪽 세션의 승인·입력 즉시 표시와 중복 합치기·우선 방문·해소 뒤 표시 제거, 재접속 스냅샷의 중복 방문 방지, 종료 뒤 표시 해제를 확인했습니다. 유료 Provider나 기존 실행 중 앱의 Bridge를 사용하지 않았으며 검사 PASS입니다.

실제 Claude Code CLI의 읽기 전용 턴을 격리 Bridge와 headless 새 마을에 연결한 결과는 [검증 기록](evidence/idle_game_20261105/claude_live_headless_report.json)에 있습니다. CLI 로그의 `session_end` 뒤에 늦게 도착한 `session_idle`이 종료 상태를 되돌리지 않도록 [`bridge/registry.ts`](../bridge/registry.ts)가 걸러냅니다. 실제 턴에서는 `turn_completed`가 관측되지 않아 종료 후 생활 복귀는 `session_end`로 확인했습니다. 실제 승인·입력 대기와 네이티브 화면은 별도 검증이 필요합니다.

로컬 실행기가 이미 켜진 인증 Bridge를 재사용할 때 Codex·Claude 로그 관찰 설정을 각각 적용합니다. `CHIIKAWA_CODEX_LOGS=0`이어도 Claude 관찰이 켜져 있고 Bridge 내부 Claude 감시가 꺼져 있으면 Claude 전달기를 별도로 시작합니다. [실행기 회귀](../tools/test_launch_local.mjs)는 격리 토큰·포트로 이 경계를 확인합니다.

읽기 전용 `pwd`가 명령 종류 `other`인데도 코드 작성으로 표시된 문제는 [`bridge/activity.ts`](../bridge/activity.ts)의 분류와 [`idle_live_session_rules.gd`](../godot/scripts/rules/idle_live_session_rules.gd)의 중립 문구를 고쳤습니다. 분류 근거가 없는 명령은 `실제 작업 중 (추정)`으로 표시합니다. 교정된 문구는 Bridge·Godot 회귀로 확인했으며 실제 Claude 새 턴 화면 재검증은 남았습니다.
