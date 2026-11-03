# 세션 존재 감지 기획 (2026-10-31)

작성 관점은 시니어 게임기획입니다(`skills/chiikawa-game-studio/personas/planner.md`). 코드는 바꾸지 않았고, 아래 사실은 모두 이 컴퓨터에서 읽기 전용 명령으로 확인했습니다. 세션 기록 파일은 파일명·수정 시각·크기만 보고 내용은 열지 않았습니다. 세션 ID는 앞 8자리만 적습니다.

## 1. 문제와 목표

사용자 말 원문: "활동안하고있는것도 계속잡히는거야..? 흐으으음 고민이되네 그게맞나". 사용자는 세션을 두 곳에서 돌리는데 한 곳만 마을에 보인다고도 했습니다.

현재 Bridge는 세션 기록 파일(`.jsonl`)의 마지막 수정 시각만 봅니다. Claude는 60분(`bridge/claude_logs.ts:10`), Codex는 5분(`bridge/codex_logs.ts:11`) 안에 바뀐 파일만 활성으로 보고, 그 시간이 지나면 `session_end`를 보냅니다(`bridge/claude_logs.ts:162-165`, `bridge/codex_logs.ts:160-161`). 그래서 열어 둔 채 쉬는 세션은 창 시간이 지나면 사라지고, 닫은 세션은 창 시간만큼 남습니다. 파일 시각으로는 "열려 있음"과 "최근에 썼음"을 구분할 수 없습니다.

목표는 아래와 같습니다.

| 항목 | 목표 | 허용 기준(초기 제안) |
|---|---|---|
| 열린 세션 | 쉬고 있어도 닫을 때까지 마을에 남는다 | 누락 0건. 확인 수단이 없는 출처(아래 Codex 데스크톱 앱)만 예외로 두고 화면에 "추정"으로 구분 |
| 닫은 세션 | 빨리 퇴장한다 | 닫은 뒤 10초 안에 `session_end` |
| 오탐 | 닫힌 세션이 열린 것으로 남지 않는다 | pid 재사용 등으로 남는 경우 0건(시작 시각 대조로 차단) |
| 중복 | 한 세션이 캐릭터 두 명이 되지 않는다 | 0건 |
| 개인정보 | 프롬프트·화면 내용을 새로 읽지 않는다 | 새로 읽는 것은 메타데이터(pid·세션 ID·cwd·상태)뿐 |

## 2. 확인한 사실

| # | 사실 | 근거(명령 또는 파일:라인) | 값 |
|---|---|---|---|
| F1 | 실행 중인 Claude 프로세스는 6개이고 모두 Orca 터미널 안에서 돈다 | `ps -axo pid,ppid,lstart,etime,comm`, 각 pid의 `ps eww`에서 `TERM_PROGRAM=Orca` | pid 34586·50125·84475·94963·33795·4670 |
| F2 | 프로세스 cwd는 lsof로 바로 나온다 | `lsof -a -p <pid> -d cwd -Fn` | ticketbay-admin-front 3개, ticketbay-front 1개, ticketbay-front 워크트리(GRW-514) 1개, chiikawa_agent_office 1개 |
| F3 | `--resume <id>` 인자는 일부 프로세스에만 있다 | `ps -o args= -p <pid>` | 50125(`cac688fc`), 33795(`264c6f48`)만 있음. 나머지 4개는 인자 없는 `claude` |
| F4 | `CLAUDE_CONFIG_DIR`가 설정된 Claude는 1개뿐이다 | `ps eww -o command= -p <pid>` | 84475만 `~/Library/Application Support/orca/claude-profiles/d05f505c-…/home`. 나머지 5개는 기본 `~/.claude` |
| F5 | **Claude 프로세스는 기록 파일(.jsonl)을 열어 두지 않는다** | `lsof -p <pid> \| grep -c jsonl` → 6개 모두 0. MCP 자식 node(34764 등)도 0. `lsof -c claude`로 `.claude` 경로 핸들 없음 | 0건 |
| F6 | **Claude Code는 pid별 세션 등록 파일을 쓴다**: `<설정 폴더>/sessions/<pid>.json` | `ls -la ~/.claude/sessions`, 필드 이름만 출력하는 python | 필드: `pid`, `sessionId`, `cwd`, `startedAt`, `procStart`, `version`, `kind`(interactive), `entrypoint`(cli), `status`(busy/idle), `updatedAt`, `statusUpdatedAt`, `name` 등. 대화 내용 필드는 없음 |
| F7 | 등록 파일은 살아 있는 Claude 프로세스 6개와 1:1로 맞는다 | `~/.claude/sessions/*.json` 5개 + Orca 프로필 `home/sessions/84475.json` 1개 | pid→세션 ID: 33795→`264c6f48`, 34586→`11e419f1`, 4670→`b7fd0b26`, 50125→`cac688fc`, 94963→`18a56822`, 84475→`554f5c6c`. 같은 cwd(ticketbay-admin-front)에서 도는 세 세션도 각자 ID로 갈린다 |
| F8 | 등록 파일의 `startedAt`·`procStart`가 실제 프로세스 시작 시각과 맞는다 | `ps -o lstart= -p 50125,33795`와 비교 | `procStart`는 UTC 문자열(예: 50125 `Wed Oct 28 13:52:56` = KST 22:52:56). pid 재사용 판별에 쓸 수 있다 |
| F9 | `status`는 busy/idle을 담지만 `updatedAt`은 상태가 바뀔 때만 갱신된다 | F6 출력 | idle인 33795의 `updatedAt`은 10/29, busy인 50125는 방금. 하트비트로는 못 쓴다 |
| F10 | 종료된 프로세스의 `.json`은 남지 않은 것으로 보인다 | `ls -la ~/.claude/sessions` | 8월의 pid 93855는 `.key`만 남고 `.json` 없음. 강제 종료(kill -9·크래시) 때 지워지는지는 **확인 못함** |
| F11 | **Orca 프로필의 `projects`는 `~/.claude/projects`로 가는 심볼릭 링크다** | `ls -la "~/Library/Application Support/orca/claude-profiles/*/home/"` | `projects -> ~/.claude/projects`. 같은 파일의 inode가 같음(`stat -f %i`, 190740348) |
| F12 | 반면 Orca 프로필의 `sessions`는 링크가 아닌 별도 폴더다 | 같은 `ls -la` 출력에 `sessions` 링크 없음, `home/sessions/`에 84475.json만 있음 | 등록 파일을 읽으려면 `~/.claude/sessions`와 각 프로필 `home/sessions`를 둘 다 봐야 한다 |
| F13 | 현재 `claudeLogRoots`는 같은 파일을 두 경로로 연다 | `bridge/claude_logs.ts:70-76`(경로 문자열로만 중복 제거), `bridge/claude_logs.ts:102`(파일 맵 키가 경로) + F11 | 한 세션 파일이 두 번 열려 이벤트가 두 번 들어간다. 세션 키는 같아서 캐릭터는 하나지만, `eventId`가 없는 `plan`(`claude_logs.ts:63`)·`session_idle`(`claude_logs.ts:54`)은 중복 제거가 안 된다(`bridge/registry.ts:32-39`) |
| F14 | 실행 중인 Codex CLI는 1개(pid 58390, Orca 안)이고 rollout 파일 5개를 열어 두고 있다 | `lsof -p 58390 \| grep rollout` | 열린 rollout의 마지막 수정: 341분 전 1개, 1668~1675분 전 4개 |
| F15 | **Codex CLI가 열려 있어도 Bridge의 5분 창에서는 보이지 않는다** | F14 + `bridge/codex_logs.ts:11,123` | 가장 최근 쓰기가 341분 전이라 발견 단계에서 제외된다 |
| F16 | ChatGPT 데스크톱 앱의 Codex는 `codex app-server` 프로세스(96946, 10172)와 `exec-server`(81108), `sandbox`(10160·10161)로 돈다 | `ps -o args=`, 부모가 `ChatGPT.app` 또는 `node_repl` | app-server는 `logs_2.sqlite`·`queue_1.sqlite`만 열고 rollout은 0개(`lsof -p 96946`, `lsof -p 10172`). 앱 안의 대화 하나하나를 프로세스로 구분할 방법은 **확인 못함** |
| F17 | Bridge는 두 로그 감시를 모두 켠 채 실행 중이다 | `ps eww -o command= -p 51757` | `CHIIKAWA_CLAUDE_LOGS=1`, `CHIIKAWA_CODEX_LOGS=1`, `CLAUDE_CONFIG_DIR`=Orca 프로필, PATH에 `/Applications/Orca.app/Contents/Resources/bin` 포함 |
| F18 | 프로젝트 훅(SessionStart·SessionEnd·Stop 등)은 이 레포의 `.claude/settings.json`에만 설치돼 있다 | `bridge/claude_hooks.ts:5-8,34`, `.claude/settings.json` 훅 이름만 출력 | 이 레포에서 연 Claude 세션만 훅을 보낸다. ticketbay-* 세션은 보내지 않는다. 전역 `~/.claude/settings.json`의 SessionStart·SessionEnd 훅은 Orca 것이고 Bridge로 오지 않는다 |
| F19 | Orca는 자체 훅 통로를 각 터미널에 주입한다 | `ps eww`의 `ORCA_AGENT_HOOK_PORT`·`ORCA_AGENT_HOOK_ENDPOINT`·`ORCA_TERMINAL_HANDLE`, `~/.codex/hooks.json`의 `orca-agent-hook-form` | Bridge가 이 통로를 쓰는 공식 방법은 **확인 못함** |
| F20 | `orca terminal list --json`은 살아 있는 Orca 터미널과 에이전트 종류를 준다 | `orca terminal list --json`(필드 이름·생존 필드만 출력, `preview`는 출력 안 함) | 7개: claude 6, codex 1. 필드 `agentIdentity`, `connected`, `orphaned`, `lastOutputAt`, `worktreePath`, `handle` 등. `handle`이 각 프로세스의 `ORCA_TERMINAL_HANDLE`과 맞음. 세션 ID 필드는 없음. `preview`는 화면 내용이라 개인정보 |
| F21 | `orcaConnection: disconnected`는 어떤 CLI 호출이든 한 번 실패하면 전체를 끊김으로 표시하는 구조에서 나온다 | `bridge/orca_adapter.ts:256-257`, 호출 제한 `CLI_TIMEOUT_MS = 2000`(`orca_adapter.ts:7`), worker-read 실패 재던짐(`orca_adapter.ts:202-205`) | 지금 같은 PATH로 직접 돌리면 `run-list` ok(0.5~0.8초, 92개 Run), 앞 20개 Run의 `task-list` 모두 ok, `worker-list` ok. 실제로 어떤 호출이 실패했는지는 Bridge `/status`를 읽지 않기로 해서 **확인 못함**. 남은 후보는 `worker-show`·`worker-read`의 실패나 2초 초과 |
| F22 | Orca Worker 연결은 사용자 대화 세션을 다루지 않는다 | `bridge/orca_adapter.ts:133-161`(Task spec에 이 레포 절대경로가 있는 Run만 수용), `docs/REAL_AGENT_INTEGRATION.md:47` | 사용자가 Orca 창에서 직접 연 Claude·Codex는 orchestration Worker가 아니다. 끊김을 고쳐도 세션 존재 문제는 풀리지 않는다 |
| F23 | 현재 캐릭터 표시 규칙: 대기·미확인이면 산책, 끊기면 그 자리에 멈춤, 종료면 퇴장 | `docs/CHARACTER_ASSIGNMENT.md:9,33-34`, `godot/scripts/social_director.gd:24`, `godot/scripts/resident_manager.gd:324` | 집 내부 장면 스크립트도 있다(`godot/scripts/village_house_interior.gd`) |

"한 곳만 감지된다"의 원인 추정: F11 때문에 Orca 프로필 경로 추가(`claude_logs.ts:73-74`)는 이 컴퓨터에서 새 파일을 찾지 못합니다. 대신 F15처럼 Codex CLI가 5분 창 밖으로 빠집니다. 사용자가 말한 "두 곳"이 Claude와 Codex라면 이것이 원인일 가능성이 큽니다. 다만 "두 곳"이 무엇인지는 **확인 못함**입니다.

## 3. 후보 비교

| 후보 | 정확도 | 닫힘 반응 | 구현 규모·수정 파일 | 개인정보 영향 | 실패 시 동작 | 테스트 방법 |
|---|---|---|---|---|---|---|
| ① 창 시간만 조정 | 낮음. 열림/닫힘을 원리상 구분 못 함(F9 이전 구조와 같음) | 창 길이만큼(현재 Claude 60분·Codex 5분) | 숫자 2개. `claude_logs.ts:10`, `codex_logs.ts:11` | 변화 없음 | 지금과 같음 | 기존 fixture 테스트 |
| ② 프로세스 감시 + cwd·`--resume`·최근 파일 N개 추정 | 중간. `--resume`이 없는 프로세스가 6개 중 4개(F3), Claude가 파일을 안 잡고 있어(F5) 같은 cwd 3세션은 추정이 된다 | 폴링 주기(수 초) | 중간. 새 감시 모듈 + `ps`·`lsof` 출력 파서, `claude_logs.ts`·`codex_logs.ts`·`server.ts` | `ps eww`로 환경변수 전체를 읽게 됨(토큰 포함, F19). 최소화 필요 | 추정이 틀리면 엉뚱한 세션이 닫힘·열림 | `ps`/`lsof` 출력 fixture 파서 테스트, 실제 열기·닫기 |
| ③ Claude 훅(SessionStart·SessionEnd) | 높음(정상 종료). 크래시·창 강제 닫기에서 SessionEnd 누락 가능(근거: `docs/REAL_AGENT_INTEGRATION.md:41`의 서브에이전트 종료 훅 누락 사례) | 즉시 | 훅 설치를 전역(`~/.claude/settings.json`)과 Orca 프로필 `settings.json` 둘 다로 넓혀야 함(F18). Codex는 해당 없음 | 훅 입력에 프롬프트가 포함되는 이벤트가 있어 필터가 필요(`bridge/adapters.ts` 경유) | Bridge가 꺼져 있을 때 시작·종료를 놓침. 놓친 종료는 영원히 남음 | 훅 fixture, 실제 열기·닫기 |
| ④ ②+① 하이브리드 | ②보다 약간 높음 | 수 초 | ②+α | ②와 같음 | 추정 실패 시 창 시간으로 정리 | ②와 같음 |
| ⑤ **등록 파일 + 생존 확인**: Claude는 `sessions/<pid>.json`(F6·F7), Codex CLI는 `lsof`로 열린 rollout(F14), 둘 다 없으면 지금의 창 시간 | 높음. Claude는 pid→세션 ID가 정확(F7), Codex CLI도 정확(F14). 데스크톱 Codex만 추정(F16) | 폴링 주기. 2초 제안 | 중간. 새 `bridge/session_presence.ts` + `claude_logs.ts`·`codex_logs.ts`·`server.ts` 연결 | 새로 읽는 것은 등록 파일의 메타데이터와 `lsof`의 파일 경로뿐. `ps eww` 불필요 | 등록 폴더를 못 읽거나 형식이 바뀌면 지금 방식(창 시간)으로 자동 후퇴 | 임시 sessions 폴더 fixture(살아 있는 pid = 테스트 프로세스 자신, 죽은 pid), `lsof` 출력 fixture, 실제 열기·닫기 |
| ⑥ `orca terminal list` 사용 | 중간. Orca 터미널만 보이고 세션 ID가 없음(F20). Orca 밖에서 연 세션은 못 봄 | 폴링 주기 | 작음 | `preview`에 화면 내용이 실려 옴. 버려도 받는 순간 노출 | Orca 미실행 시 전부 사라짐 | CLI fixture |

## 4. 권장안

**⑤를 권장합니다.** Claude는 `sessions/<pid>.json`과 pid 생존·`procStart` 대조로 "열림"을 정하고, Codex CLI는 `lsof`로 열린 rollout을 찾아 정합니다. 활동(무엇을 하는지)은 지금처럼 기록 파일 꼬리를 읽어 얻고, 등록 정보가 없는 세션에만 창 시간을 씁니다.

근거:
- Claude가 이미 pid와 세션 ID를 묶어 적어 두므로(F6·F7) 추정이 필요 없습니다. 같은 폴더의 세 세션도 정확히 갈립니다.
- 닫힘은 pid가 사라지는 순간이라 2초 폴링이면 2초 안에 압니다. 크래시로 `.json`이 남아도(F10, 미확인) pid 생존과 `procStart`를 보면 걸러집니다.
- `status`(busy/idle, F9)가 "활동 중/대기"를 기록 파일보다 먼저 알려 줍니다.
- 훅과 달리 Bridge가 늦게 켜져도 지금 열린 세션을 그대로 복원합니다.
- 실패하면 지금 방식으로 돌아가므로 지금보다 나빠지지 않습니다.

기각한 안:
- ①: 원리상 사용자 질문("활동 안 하는 것도 잡히는 게 맞나")에 답하지 못합니다. 창을 늘리면 닫은 세션이 남고, 줄이면 쉬는 세션이 사라집니다.
- ②·④: ⑤가 같은 정보를 정확하게 주므로 추정이 필요 없습니다. `ps eww`로 훅 토큰이 든 환경변수를 읽는 것도 피할 수 있습니다.
- ③: 이 레포 밖 세션에 쓰려면 사용자 전역 설정과 Orca 프로필 설정을 고쳐야 하고, 모든 세션에서 node가 매번 뜹니다. 종료 누락이 영구 잔류로 이어집니다. 다만 이 레포에 이미 설치된 훅은 그대로 두고, 들어오면 더 빠른 신호로 씁니다.
- ⑥: 세션 ID가 없어 기존 세션 키와 이을 수 없고, 화면 내용(`preview`)이 따라옵니다.

같이 고칠 것: F13의 중복 열기는 경로를 `realpath`로 풀어 한 번만 열도록 고칩니다. Codex 창 5분은 ⑤가 들어가면 데스크톱 앱 후퇴용으로만 남습니다.

## 5. 상태 전이와 캐릭터 표시

상태 정의(분 단위 값은 초기 튜닝 제안입니다):

| 상태 | 판정 | Bridge 이벤트 |
|---|---|---|
| 열림-활동 중 | 생존 확인 + (`status=busy` 또는 최근 도구 이벤트) | 지금처럼 `tool_started` 등 |
| 열림-대기 | 생존 확인 + `status=idle`, 마지막 활동 15분 이내 | `session_idle` |
| 열림-오래 쉼 | 생존 확인 + `status=idle`, 마지막 활동 15분 초과 | 새 이벤트 없음. Godot이 `lastEventAt`으로 판단 |
| 프로세스는 있는데 기록 없음 | 등록 파일은 있으나 그 세션 ID의 `.jsonl`이 아직 없음(새 세션, 첫 입력 전) | `session_started`. 프로젝트 이름은 등록 파일의 `cwd`에서 |
| 기록은 있는데 프로세스 없음 | `.jsonl`은 최근인데 등록·생존 정보가 없음(데스크톱 Codex, 구버전 Claude, 다른 OS) | 지금의 창 시간 방식, `confidence: heuristic` |
| 닫힘 | pid가 사라지거나 `procStart`가 다름(pid 재사용) | `session_end` |
| 확인 불가 | 등록 폴더 읽기 실패·형식 변경 | 창 시간 방식으로 후퇴 |

전이: 시작 → 기록 없음 → 활동 중 ⇄ 대기 → 오래 쉼 → (새 입력) 활동 중. 어느 상태에서든 pid가 사라지면 닫힘입니다. 서브에이전트(자식)는 지금처럼 자기 파일로 판단하되, 부모가 닫히면 함께 닫습니다.

캐릭터 표시 권장:

| 상태 | 연출 | 이유 |
|---|---|---|
| 활동 중 | 지금처럼 작업 구역 | 변경 없음 |
| 대기 | 지금처럼 산책(F23) | 짧은 쉼은 "곧 돌아올 사람"으로 읽혀야 한다 |
| 오래 쉼 | **자기 집으로 돌아가 쉰다**(낮잠 말풍선, 이름표 흐리게, 클릭하면 "쉬는 중 · N분째") | 열려 있다는 사실은 계속 보여야 사용자 질문에 답이 된다. 숨기면 "닫혔나?"와 구분이 안 되고, 끝없이 산책시키면 활동 중처럼 보여 관람 화면이 시끄러워진다. 집 내부 장면이 이미 있어(`village_house_interior.gd`) 새 장소가 필요 없다 |
| 기록 없음 | 대기와 같음 | 막 연 세션도 "와 있는" 상태다 |
| 닫힘 | 지금처럼 완료면 보수 수령 뒤 퇴장, 아니면 바로 퇴장(`docs/CHARACTER_ASSIGNMENT.md:33`) | 변경 없음 |
| 추정(heuristic) 세션 | 대기와 같되 상세에 "추정" 표시 | 정확도 차이를 숨기지 않는다 |

반복 피로: 오래 쉼으로 들어갈 때 집으로 걸어가는 연출은 긴 휴식마다 하고(2026-11-03부터 세션당 한 번 제한 없음), 다시 활동하면 집에서 나와 작업 구역으로 갑니다.

## 6. 구현 단계

| 단계 | 파일 | 내용 | 테스트 |
|---|---|---|---|
| 1 | `bridge/claude_logs.ts` | `claudeLogRoots`·파일 맵을 `realpath` 기준으로 중복 제거(F13) | 같은 파일을 가리키는 두 루트에서 이벤트가 한 번만 나오는지 |
| 2 | 새 `bridge/session_presence.ts` | `~/.claude/sessions` + `$CLAUDE_CONFIG_DIR/sessions` + Orca 프로필 `home/sessions`의 `<pid>.json` 읽기, `process.kill(pid, 0)` 생존 확인, 처음 본 pid는 `ps -o lstart=`로 `procStart` 대조. Codex는 `pgrep`으로 찾은 `codex` CLI pid에 `lsof -p <pid> -Fn`, rollout 경로만 추림 | 임시 폴더 fixture: 살아 있는 pid(테스트 프로세스 자신), 죽은 pid, `procStart` 불일치, 깨진 JSON. `lsof` 출력 fixture |
| 3 | `bridge/claude_logs.ts`, `bridge/codex_logs.ts` | 등록된 세션은 창 시간으로 끝내지 않고 presence의 닫힘으로만 끝냄. 등록 세션은 발견 단계의 창 제한을 받지 않음. 기록 없는 등록 세션은 `session_started` | 쉬는 열린 세션이 61분 뒤에도 남는지, pid 소멸 뒤 2초 안에 `session_end`가 나오는지 |
| 4 | `bridge/server.ts` | presence 모듈 시작·종료 연결, `/status`에 출처별 개수(등록/추정) 추가 | 기존 `bridge/test_bridge.ts` 통과 |
| 5 | Godot(`godot/scripts/resident_manager.gd`, `social_director.gd` 근처 — 정확한 위치는 구현 때 확인) | 대기 15분 초과면 집으로 가서 쉼, 상세에 "쉬는 중 · N분째"·"추정" 표시 | headless 테스트: 대기→오래 쉼→활동 복귀, 닫힘 퇴장 |
| 6 | 실제 확인(dev) | 이 컴퓨터에서 Claude 하나 열고 쉬게 두기 → 60분 넘게 남는지, 닫으면 몇 초 안에 퇴장하는지. Codex CLI도 같은 확인 | 수동 기록 |

구현 결과(2026-10-31): 단계 1~4를 `bridge/session_presence.ts`, `claude_logs.ts`, `codex_logs.ts`, `server.ts`에 반영했고 테스트는 `bridge/test_presence.ts`입니다. `/status`의 `presence`에 출처별 `registered`·`estimated`·`available`이 있습니다. 이 컴퓨터에서 임시 포트로 확인한 결과 Claude 6개·Codex rollout 5개가 등록 출처로 잡혔습니다.

단계 5 결과(2026-10-31): 오래 쉼은 `godot/scripts/rules/assignment_rules.gd`의 `long_rest`(대기 판정 + 마지막 이벤트 15분 초과)로 판단하고, `godot/scripts/agent_slots.gd`의 `tick_long_rest`가 캐릭터를 주거지의 자기 집(보수 수령 뒤 귀가하는 자리와 같은 `hamlet.interactionPositions`)으로 한 번 걸려 보낸 뒤 낮잠·이름표 흐림을 적용합니다. 상세의 `쉬는 중 · N분째`는 `godot/scripts/monitor_detail.gd`가 같은 판정으로 표시합니다. 열린 채 턴이 끝난 Codex 세션도 같은 규칙으로 집에서 쉬며 자리는 유지합니다(단, 끝난 지 6시간이 넘으면 자리를 놓습니다: [캐릭터 배정](CHARACTER_ASSIGNMENT.md) 유지와 해제의 예외). 동시에 쉬는 캐릭터는 서로 다른 집 앞 자리로 나눕니다. (2026-11-03 갱신: 쉴 때마다 자기 집으로 들어가 바닥에서 자는 방식으로 바뀌었고, 현재 동작은 [HANDOFF](HANDOFF.md)를 봅니다.) 집 내부 장면(`village_house_interior.gd`)은 첫 번째 집의 임시 주민 한 명 전용 계약이라 주인공 캐릭터에는 쓰지 않았습니다. 테스트는 `godot/tests/test_session_long_rest.gd`입니다.

단계 5 ② 결과(2026-10-31): 세션 레코드에 `presenceSource: "registered" | "estimated"`를 싣습니다(로그 감시기가 등록 여부로 붙이고 `registry.ts`가 레코드에 유지, `/status`·WebSocket 스냅샷·업데이트에 포함). 훅으로만 들어온 세션은 필드를 생략합니다. 상세 패널은 `estimated`일 때만 "추정" 줄을 표시합니다(`godot/scripts/monitor_detail.gd`, 테스트 `bridge/test_presence.ts`·`godot/tests/test_session_presence_source.gd`).

롤백: 단계마다 커밋을 나눠 되돌릴 수 있게 합니다. presence가 실패하면 코드 안에서 지금 방식으로 후퇴하므로 별도 스위치는 두지 않습니다.

다른 OS: 등록 파일 읽기와 `process.kill(pid, 0)`은 어디서나 되지만, `ps -o lstart`와 `lsof`는 macOS·Linux 전용이라 Windows에서는 Codex가 창 시간 방식으로 남습니다(Windows에서 Claude가 같은 등록 파일을 쓰는지는 **확인 못함**).

## 7. 사용자가 결정할 것

1. "두 곳"이 무엇인지: Claude와 Codex인지, Claude 두 군데인지. Codex CLI라면 F15가 원인이고 단계 3에서 같이 풀립니다.
2. 오래 쉼 연출: 권장은 "집으로 가서 쉼"입니다. 산책 유지나 숨김을 원하시면 단계 5만 바뀝니다.
3. 오래 쉼으로 넘어가는 시간: 제안은 15분입니다.
4. 오래 쉬는 세션이 추가 캐릭터 자리를 계속 차지해도 되는지(`docs/CHARACTER_ASSIGNMENT.md:9`의 "추가 캐릭터는 활성 세션이 더 있을 때만" 규칙과 맞물립니다).
5. ChatGPT 데스크톱 앱의 Codex 대화를 마을에 넣을지: 넣으면 정확도가 낮은 추정 표시로만 가능합니다(F16).

## 확인 못한 것

- 강제 종료·크래시 때 `sessions/<pid>.json`이 지워지는지(F10). 권장안은 pid 생존 확인으로 이 경우를 덮습니다.
- `/clear`나 세션 안에서 다른 대화를 재개할 때 등록 파일의 `sessionId`가 바뀌는지.
- 데스크톱 Codex 앱의 대화별 열림 판정 방법(F16).
- `orcaConnection: disconnected`를 일으킨 실제 호출(F21).
- 사용자가 말한 "두 곳"의 정체.
