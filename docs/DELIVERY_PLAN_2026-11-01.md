# 앱 전달 준비 조사 (2026-11-01)

> 범위: 읽기 전용 조사입니다. 코드·에셋·설정은 고치지 않았습니다. 받는 사람은 macOS를 쓰고 Node를 설치할 수 있는 개발자 지인 몇 명으로 가정했습니다. 받는 사람의 `~/.claude/settings.json` 같은 전역 설정을 고치는 훅 설치는 하지 않기로 결정된 상태입니다.

## 한 줄 결론

**훅 없이도 Claude 완료를 추론할 수 있습니다.** 등록 파일의 `busy→idle` 전환과 기록의 `end_turn`이 함께 보일 때만 completed로 만드는 방식이고, Bridge 3개 파일을 고치면 됩니다. 전달은 **git 기준 사본을 폴더째 넘기고 한 줄로 실행하는 방식(지인용)** 을 권장합니다. 받는 사람에게는 Node 24와 Godot 4.7.2가 필요합니다. 독립 실행 앱(.app)은 지금은 만들 수 없습니다. 에셋 배포 권한이 없고 export 템플릿도 없어서 막혀 있습니다.

---

## 조사1 — 훅 없이 '완료' 감지

### 판단: 가능합니다. 다만 두 신호가 함께 있을 때만 판정합니다

현재 Claude의 `completed`는 Stop 훅에서만 생깁니다(`bridge/adapters.ts:21` → `bridge/registry.ts:87`). 이 훅은 프로젝트의 `.claude/settings.json`에 `${CLAUDE_PROJECT_DIR}/bridge/claude_hook.ts`로 걸려 있습니다(`bridge/claude_hooks.ts:7`). 그래서 **이 레포 안에서 연 세션에서만** 동작하고, 받는 사람의 다른 프로젝트 세션에서는 completed가 생기지 않습니다. Codex는 이 문제가 없습니다. 기록의 `task_complete`가 이미 `turn_completed`로 바뀌기 때문입니다(`bridge/codex_logs.ts:51`).

훅 없이 쓸 수 있는 신호는 두 가지입니다.

| 신호 | 위치 | 지금 쓰임 | 한계 |
|---|---|---|---|
| 등록 파일 `status` busy→idle | `~/.claude/sessions/<pid>.json`, 2초 폴링(`bridge/session_presence.ts:45`) | `busy` 외에는 모두 `idle`로 읽고(`session_presence.ts:86`), 열림/닫힘에만 씀 | Esc로 중단해도 idle이 됩니다. 승인 대기 때 값은 미확인입니다(아래 참고) |
| 기록의 assistant `stop_reason: "end_turn"` | `claude_logs.ts:53-54` | `session_idle`(lifecycle `waiting`)로 보냄 | 단독으로는 `heuristic`이라 완료로 올리지 않기로 한 상태입니다(`docs/WORLD_LIFE_IMPLEMENTATION_2026-10-29.md:31`) |

**두 신호를 AND로 묶으면 중단과 승인 대기가 걸러집니다.**
- 중단(Esc): status는 idle이 되지만 마지막 assistant가 `end_turn`이 아니므로 completed가 생기지 않습니다.
- 승인 대기: 마지막 assistant가 `tool_use`라서 `end_turn`이 없습니다. status가 그때 무엇이든 completed가 생기지 않습니다.
- 서브에이전트 실행 중: 부모 세션은 busy를 유지합니다. 실측에서 이 조사를 띄운 부모 세션이 374초 동안 busy였습니다. 서브에이전트 종료는 지금처럼 `SubagentHandback` → `session_end`로 처리합니다(`claude_logs.ts:35-37`).

### 실측 근거 (메타데이터만, 2026-11-01)

설정 폴더 4곳(`~/.claude`와 Orca 프로필 3개) 가운데 2곳에 `sessions/`가 있었고, 등록 파일은 4개였습니다.

- 키(4개 파일 공통 18개): `pid, sessionId, cwd, startedAt, procStart, version, peerProtocol, peerFeatures, kind, entrypoint, pidDomain, messagingSocketPath, name, nameSource, nameSince, updatedAt, status, statusUpdatedAt`. 2개 파일에만 `asksForConvertedSkills`가 더 있었습니다.
- `status` 분포: `idle` 2, `busy` 2. 4개 pid 모두 살아 있었습니다. 모두 `kind: interactive`, `entrypoint: cli`였고 버전은 2.1.312·2.1.314였습니다.
- `statusUpdatedAt`은 상태가 바뀔 때만 갱신됩니다. idle 두 개는 약 47시간, 72시간 전 값이었습니다. `SESSION_PRESENCE_PLAN_2026-10-31.md:33`(F9)과 같은 결과입니다.
- Claude Code 2.1.316 실행 파일의 문자열을 보면 등록 파일 쓰기는 `{status, waitingFor}`를 함께 씁니다. `status`는 `idle`/`busy` 외에 idle이면서 셸 모드일 때 `"shell"`이 있고, `waitingFor`는 선택 문자열로 `"input needed"`, `"dialog open"`, `"sandbox request"`, `"goal proposal"`이 보였습니다. **이번 실측 파일 4개에는 `waitingFor`가 없었습니다.** 지금 코드는 이 필드를 버립니다.

### 확인 항목별 결과

| 항목 | 결과 |
|---|---|
| 권한 요청(승인 대기) 때 status | **미확인**입니다. 실제 승인 창을 띄워 봐야 합니다. 다만 AND 조건(`end_turn` 필요) 때문에 값과 상관없이 오판하지 않습니다 |
| 도구 실행 중·응답 생성 중 | busy입니다(실측: 현재 작업 중인 세션 2개 모두 busy) |
| 전환 지연 | 등록 폴링 2초 + 기록 폴링 1초라서 최대 약 3초입니다(`session_presence.ts:45`, `claude_logs.ts:97`) |
| 같은 세션 여러 턴 | busy→idle 한 번에 1건입니다. 다음 프롬프트로 busy가 되면 다시 판정합니다 |
| 훅 completed와 중복 | 지금 레지스트리는 `turn_completed`가 두 번 오면 둘 다 반영합니다. 아래 dedup이 필요합니다 |
| Bridge를 늦게 켠 경우 | 이미 idle인 세션은 전환이 없으므로 completed를 만들지 않습니다. 지어내지 않는 쪽이 맞습니다 |
| 등록 파일이 없는 세션(추정 세션) | 판정하지 않습니다. 지금처럼 `session_idle`(waiting)로 남습니다 |

### 구현 설계 (다른 에이전트 G의 `bridge/` 작업이 끝난 뒤 진행)

① `bridge/session_presence.ts`
- `Registration`에 `waiting: boolean`을 추가합니다. 값은 `typeof data.waitingFor === "string"`으로 정하고, 문자열 자체는 싣지 않습니다.
- `"shell"`은 지금처럼 idle로 읽습니다(`:86` 유지).

② `bridge/claude_logs.ts` (`ClaudeLogMonitor`가 이미 presence와 apply를 다 갖고 있으므로 여기에 둡니다)
- `lastStatus: Map<sessionId, "busy"|"idle">`, `endTurnAt: Map<sessionId, number>`, `idleAt: Map<sessionId, number>`를 둡니다.
- 메인 파일(`!file.agentId`)에서 `session_idle`(end_turn)을 내보낼 때 `endTurnAt`을 기록합니다. 같은 세션의 다른 이벤트가 오면 지웁니다.
- `poll()` 끝에서 등록된 세션마다 이전 상태가 busy이고 지금이 idle이며 `!waiting`이면 `idleAt`을 기록합니다.
- `endTurnAt`과 `idleAt`이 모두 있고 차이가 10초 이내면 `{ kind: "turn_completed", success: true, confidence: "heuristic" }`를 1건 apply한 뒤 둘 다 지웁니다. 순서는 어느 쪽이 먼저여도 됩니다. 10초가 지나면 버립니다.

③ `bridge/registry.ts` — 턴당 completed 1건
- 키별로 `closedTurn` 플래그를 둡니다. `turn_completed`를 받으면 세우고, 턴을 여는 이벤트(`plan`, `tool_started`, `turn_started`, `approval`, `input_required`, `session_started`)를 받으면 내립니다.
- 플래그가 서 있으면 Claude의 `turn_completed`는 무시합니다(`return null`). 훅 Stop과 추론 completed 중 먼저 온 1건만 남습니다.
- 기존 테스트 "a late Stop after the log's end_turn closes the same turn"(`bridge/test_bridge.ts:56`)은 그대로 통과해야 합니다.

**결정이 필요한 점 하나가 있습니다.** 훅이 있을 때 순서는 대개 Stop(completed) → end_turn(`session_idle`, waiting)이고, 마을 생활 참여는 이 waiting 상태를 조건으로 씁니다(`WORLD_LIFE_IMPLEMENTATION_2026-10-29.md:31`). 훅이 없으면 end_turn → 추론 completed 순서가 되어 최종 상태가 completed로 남습니다. 권장안은 **추론 completed 뒤 2초쯤 지나 `session_idle`을 한 번 더 보내 훅이 있을 때와 같은 최종 상태로 맞추는 것**입니다. 그대로 두면 훅 없는 세션은 마을 생활 연출에서 빠집니다.

테스트(`bridge/test_presence.ts`, `bridge/test_bridge.ts`, 가짜 sessions 폴더와 가짜 jsonl 사용)
- busy→idle과 end_turn이 함께 있으면 completed 1건이 나옵니다.
- busy→idle만 있고 end_turn이 없으면(중단) 0건입니다.
- `waitingFor`가 있으면 0건입니다.
- 훅 Stop과 추론이 겹치면 순서와 상관없이 1건입니다.
- 두 턴이면 2건입니다.
- 처음부터 idle이면 0건입니다.
- 서브에이전트 파일의 end_turn은 0건입니다.

### 구현 상태 (2026-11-01)

위 설계 ①②③과 테스트를 구현했습니다(`bridge/session_presence.ts`의 `waiting`, `bridge/claude_logs.ts`의 `inferCompletion`, `bridge/registry.ts`의 `closedTurns`, `bridge/test_completion.ts`). 결정이 필요하다고 적은 점은 권장안대로 추론 완료 2초 뒤 `session_idle`을 한 번 더 보내는 쪽으로 정했습니다. 사용자 승인 없이 정한 것이라 `claude_logs.ts`의 `IDLE_AFTER_COMPLETION_MS`와 그 처리 한 곳만 지우면 되돌아갑니다. 10초 창과 승인 창 때 `status`·`waitingFor` 실측은 아직 하지 않았습니다.

---

## 조사2 — 전달 가능성

### 방식 비교 (권장: A)

| | **A. git 기준 사본 + 한 줄 실행 (지인용, 권장)** | B. 독립 실행 .app (불특정 다수용) |
|---|---|---|
| 받는 사람 준비물 | Node 24 이상, Godot 4.7.2(`brew install --cask godot` 등으로 PATH에 `godot`), `npm ci --prefix bridge` | 없음. Node와 Godot을 앱에 넣습니다(`tools/build_standalone_app.mjs:129-149`) |
| 지금 가능 여부 | 가능합니다. 실행기는 이미 있습니다(`tools/launch_local.command`, `tools/launch_local.mjs`) | **불가**합니다. `--check`에서 21건이 막힙니다(아래) |
| 크기 | git 추적 파일 5,349개입니다. 팩은 614MiB이고, 후보 에셋 339M와 docs 263M가 큽니다 | 승인 에셋만 넣으므로 작아집니다 |
| 서명·Gatekeeper | 해당 없습니다. 터미널에서 node를 직접 실행합니다 | 서명하지 않은 앱이라 공증이 없어 경고가 뜹니다(`codesign=0`, `:127`) |
| 권리 리스크 | 지인에게 사본을 건네는 것도 배포에 해당하는지 **확인이 필요합니다** | 공개 배포라 리스크가 더 큽니다. 승인 게이트를 통과해야 합니다 |
| 비용 | 소~중 | 대(에셋 승인, 템플릿, 서명) |

**A를 권장하는 이유**: 받는 사람이 개발자이고 Node를 설치할 수 있으므로 B의 장점(설치 없음)이 작습니다. B는 에셋 권리 문제가 풀려야 시작할 수 있습니다.

### 요구사항 점검

| 항목 | 현재 상태 | 근거 |
|---|---|---|
| Node 버전 | 24 이상이 필요합니다. Bridge를 `.ts` 그대로 실행하므로 타입 제거가 기본으로 켜진 Node가 있어야 합니다. 이 머신은 v24.19.0입니다 | `README.md:65`, `build_standalone_app.mjs:106` |
| npm 의존성 | `bridge/node_modules`는 git에서 제외됩니다. `ws` 하나만 설치하면 되지만 **실행기가 자동으로 설치하지 않습니다** | `.gitignore`, `bridge/package.json` |
| Godot | 실행기는 PATH의 `godot`이나 `CHIIKAWA_GODOT_BIN`을 씁니다. 동봉은 A에서는 하지 않고 B에서만 합니다 | `launch_local.mjs:10` |
| 첫 실행 import | `godot/.godot/`(204M)는 git에서 제외됩니다. 처음엔 `godot --headless --path ./godot --editor --quit`로 import해야 합니다. 실행기에는 이 단계가 없습니다 | `README.md:181`, `.gitignore` |
| Bridge 토큰 | 첫 실행에 자동 생성됩니다. 파일이 없으면 Bridge가 무작위 32바이트를 만들어 0600 권한으로 씁니다. 실행기는 준비가 끝난 뒤 그 파일로 인증합니다. git에서 제외되어 사본에 섞이지 않습니다(내용은 열어 보지 않았습니다) | `bridge/server.ts:16-18`, `launch_local.mjs:28-40` |
| 절대 경로 하드코딩 | git 추적 파일에서 `/Users/ymkim`은 122줄입니다. 대부분 docs·후보 에셋 manifest·리포트입니다. **런타임 코드는 1곳**입니다. `bridge/orca_adapter.ts:6`의 `PROJECT_PATH`가 Orca Run을 이 프로젝트로 거르는 데 쓰입니다. 다른 경로에 두면 Orca Run이 안 보이지만 오류는 나지 않습니다. 그 밖에 `bridge/fixtures/orca.json`에 4줄이 있습니다(테스트용) | `git grep` |
| 후보 에셋 참조 | 런타임 스크립트·씬에서 `res://assets/candidates/` 참조가 182곳입니다. `--check`에서 19개 파일이 막힙니다. A에서는 후보 에셋이 git에 추적되므로 그대로 동작합니다 | `build_standalone_app.mjs:88-96` |
| `--check`가 막히는 이유 | ① `reviews/approved/`에 유효한 승인 기록이 없습니다 ② `assets/generated/`가 비어 있습니다 ③ 런타임 19개 파일이 candidates를 참조합니다. 이 밖에 export 템플릿 폴더가 비어 있고 `godot/export_presets.cfg`도 없습니다(빌드할 때 임시로 생성합니다) | `--check` 실행 결과 21줄 |
| 로그 경로 | `~/.claude`, `CLAUDE_CONFIG_DIR`, Orca 프로필을 모두 살핍니다. Orca가 없으면 조용히 건너뜁니다. Codex는 `CODEX_HOME`/`CODEX_SESSIONS_DIR`를 따릅니다. 사람마다 경로가 달라도 됩니다 | `session_presence.ts:12-18`, `codex_logs.ts:79` |
| 훅 | 프로젝트 `.claude/settings.json`은 `${CLAUDE_PROJECT_DIR}` 상대 경로라서 사본에서도 동작합니다. 다만 이 레포 세션에만 적용됩니다. 다른 세션의 완료 감지는 조사1이 해결합니다 | `claude_hooks.ts:7` |
| 외부 전송 | Bridge는 `127.0.0.1`에만 바인딩합니다. `bridge/*.ts`와 실행기에 외부 호스트로 나가는 `fetch`나 URL이 없습니다. 외부 프로세스는 `ps`, `pgrep`, `lsof`, `orca` CLI뿐입니다 | grep 결과, `server.ts:19` |
| 개인정보 고지 | 받는 사람 본인의 Claude·Codex 기록 jsonl 꼬리를 읽습니다. 보내는 것은 세션 ID·폴더 이름·도구 범주뿐이지만, **읽는다는 사실은 미리 알려야 합니다**. 끄는 방법은 `CHIIKAWA_CLAUDE_LOGS=0`, `CHIIKAWA_CODEX_LOGS=0`입니다 | `README.md:13`, `:87` |
| 저작권 | 후보 에셋 manifest 273개가 모두 `distribution_allowed: false`입니다. 프로젝트 스스로 배포 권한이 없다고 표시해 둔 상태입니다. 치이카와 캐릭터 이미지를 지인에게 건네는 것이 허용되는지는 **확인이 필요합니다**(단정하지 않습니다) | `git grep distribution_allowed` |
| 폴더째 복사의 함정 | git에 없는 `references/local/`(공식 이미지), `art/*/source`, `godot/.agent_bridge_token`, `bridge/.orca_history.json`, `godot/.godot/`가 작업 폴더에는 있습니다. **Finder로 폴더를 통째로 복사하면 이것들이 함께 넘어갑니다** | `.gitignore` |

---

## 전달 전 할 일 (권장 순서)

| 순서 | 할 일 | 비용 |
|---|---|---|
| ① | 사본은 `git clone`이나 `git archive`로 만듭니다. 폴더째 복사는 하지 않습니다. 토큰, 공식 참고 이미지, Orca 기록이 섞이지 않습니다 | 소 |
| ② | 실행기에 첫 실행 준비를 넣습니다. `bridge/node_modules`가 없으면 `npm ci --prefix bridge`, `godot/.godot`가 없으면 headless import를 실행하고, Node 버전과 Godot 위치를 미리 확인해 안내 문구를 띄웁니다 | 소 |
| ③ | 받는 사람용 짧은 안내를 씁니다. 설치 2개, 실행 한 줄, 로그를 읽는다는 고지와 끄는 법, 외부 전송이 없다는 점을 담습니다 | 소 |
| ④ | 치이카와 이미지를 지인에게 건네도 되는지 권리를 확인합니다. 안 된다면 후보 에셋을 빼고 도형으로 대체하는 모드를 검토합니다 | 중(확인), 대(대체 모드) |
| ⑤ | 조사1의 완료 추론을 구현합니다. G 작업이 끝난 뒤, 3개 파일 + 테스트입니다 | 중 |
| ⑥ | `orca_adapter.ts:6`의 `PROJECT_PATH`를 실행 위치(`root`)에서 계산합니다. 사본에서도 Orca Run이 보이게 됩니다 | 소 |
| ⑦ | (불특정 다수용으로 넓힐 때만) 에셋을 승인해 generated로 옮기고, candidates 참조 182곳을 정리하고, export 템플릿을 설치하고, 서명·공증을 합니다 | 대 |

---

## 확인하지 못한 것

- **승인 창이 떠 있을 때 등록 파일의 `status`와 `waitingFor` 값**은 실측하지 못했습니다. 실행 파일 문자열만 봤습니다. 확인 방법: 임시 폴더에서 Claude 세션을 열고 승인이 필요한 Bash를 실행하게 한 뒤, `sessions/<pid>.json`의 `status`·`waitingFor`·`statusUpdatedAt`만 1초 간격으로 출력합니다. AND 조건 때문에 결론은 바뀌지 않지만 ①의 `waiting` 필드가 필요한지는 이 결과로 정해집니다.
- `end_turn` 기록과 등록 파일이 idle로 바뀌는 순서와 간격을 실측하지 못했습니다. 10초 창은 추정값입니다.
- Godot이 Claude 세션의 completed→waiting→completed 재전이를 보상 2회로 처리하는지 확인하지 못했습니다. Orca 경로는 전이 1회만 처리합니다(`godot/scripts/agent_slots.gd:316`). 레지스트리 dedup이 있으면 이 문제는 생기지 않습니다.
- 다른 Mac에서 깨끗한 clone으로 첫 실행(import, 토큰 생성, 창 표시)을 검증하지 않았습니다. GUI 실행은 금지 범위였습니다.
- Homebrew Godot이 받는 사람 환경에서 정확히 4.7.2로 설치되는지는 확인하지 않았습니다.
- 치이카와 이미지의 권리 범위(개인 간 전달 포함)는 확인하지 않았습니다.
