# Task65 · 실제 Codex Idle과 개발용 NPC 방문

실제 Codex App Server 세션을 기존 Bridge와 Godot 슬롯 0에 연결해 개발용 시사 방문을 검증했습니다. 합성 이벤트를 보내지 않았으며, `turn/completed`를 Idle로 추정하지 않았어요. Orca Worker ID와 Codex thread ID의 공식 대응값은 없으므로 두 기록은 연결하지 않습니다.

## 실행 환경과 격리

- 작업 경로는 첫 명령 `pwd`로 `/Users/ymkim/Desktop/playground/chiikawa_agent_office`를 확인했습니다.
- 설치 버전은 Codex CLI `0.163.0`, Godot `4.7.2.stable.official.ed1daf0bf`입니다.
- 사용자 Bridge `127.0.0.1:8765`, PID `37462`는 중단하거나 교체하지 않았습니다. 기존 `server.ts`를 포트 `18765`에서 실행하고 같은 인증·Registry·WebSocket 계약을 재사용했어요. Orca 이력 파일만 `/tmp/task65-orca-history.json`으로 격리했습니다.
- Codex App Server는 별도 stdio 자식 프로세스 한 개를 실행했습니다. 새 Codex thread 한 개에 도구·파일 변경 없이 `OK`만 답하는 짧은 턴을 보냈고, 모든 턴에 읽기 전용 sandbox와 `approvalPolicy=never`를 지정했습니다. 기존 Codex 설정·인증 파일은 수정하지 않았어요.
- 실제 GUI는 별도 Godot 창에서 900×600으로 실행했습니다. 검증 스크립트는 시사를 표시하고 카메라·화면 문구를 조정할 뿐 세션 딕셔너리 주입, 슬롯 강제 배정, 캐릭터 순간이동, 이벤트 추정은 하지 않습니다.

## Provider 세션 0개의 원인

인증된 최초 `/status`는 `received={claude:17,codex:28,mock:0}`, `sessions=[]`, `codexLogsEnabled=false`, `orcaConnection=connected`였습니다. [최초 상태](task65-original-status.json)에 실행 값을 남겼습니다. `SessionRegistry.snapshot()`은 연결된 세션만 반환하므로 이 결과는 수신 이력이 없다는 뜻이 아닙니다. 현재 연결된 Provider가 없었고, Orca 연결은 별도 경로였어요. 두 연결은 독립적입니다.

기존 `codex_app_server.ts`는 첫 턴이 끝나자마자 `session_end`를 보내고 자식 App Server를 종료했습니다. `--list`로 확인한 기존 세션 20개도 이 별도 서버에서는 모두 `notLoaded`였으며, 목록 조회만으로 Desktop·Orca 세션을 구독하거나 등록할 수는 없습니다. 새 thread 없이 기존 Orca Worker ID를 Codex ID처럼 쓰지도 않았어요.

## 공식 지원과 실제 발견

[공식 OpenAI App Server 문서](https://learn.chatgpt.com/docs/app-server)를 조회하고, 설치 CLI의 `app-server --help` 및 `app-server generate-ts --out /tmp/task65-schema`로 로컬 프로토콜도 확인했습니다. 생성된 `ClientRequest`에 `thread/start`·`turn/start`, `ServerNotification`에 `thread/status/changed`, `ThreadStatus`에 `idle`이 존재합니다. [설치 버전의 프로토콜 근거](task65-protocol-support.log)를 함께 남겼어요. 웹 문서와 설치 버전 차이는 로컬 생성 타입과 실제 응답을 우선했습니다.

실제 수신 순서는 다음과 같았습니다. 시각은 래퍼가 원본 알림을 수신해 정규화한 Unix 밀리초이며, 원본 이벤트·thread ID를 [Provider 로그](task65-provider-live.log)에 기록했어요.

| 실제 알림 | 최초 관측 시각 | 결과 |
| --- | --- | --- |
| `thread/started` | `1792865920645` | 실제 session 등록 |
| `turn/started` | `1792865920812` | 작업 종류는 `unknown` |
| `thread/status/changed`, `status.type=idle` | `1792865924589` | 명시적 `session_idle` |
| `turn/completed` | `1792865924591` | Idle보다 2ms 뒤에 도착 |

기존 Registry는 마지막 행이 확인된 Idle을 `completed`로 덮어 방문 조건을 잃었습니다. 코디네이터의 추가 승인으로 `registry.ts`와 `test_bridge.ts`를 최소 수정했어요. Codex에서 **같은 turn ID의 성공 완료 바로 직전에 명시적 Idle이 있는 경우에만** 런타임 Idle·연결·Idle 관측 시각을 보존합니다. 턴의 `taskProgress`는 완료로 갱신하며, 완료 이벤트를 Idle의 활동 근거로 기록하지 않습니다. 새 턴·실패·세션 종료는 이 보존 조건에 들어가지 않아요. 원본 규칙은 [Registry 구현](../bridge/registry.ts)에 있습니다.

래퍼에는 `--interactive`를 추가해 같은 thread의 구독을 유지하고 표준입력 한 줄로 다음 읽기 전용 턴을 보냅니다. EOF에서 기존 `session_end` 경로로 종료해요. `thread/started`에 빈 fallback thread ID를 덮어 실제 `thread.id`를 가리던 처리도 제거했습니다. Adapter·Bridge 서버·Godot 월드 코드는 수정하지 않았어요.

## 실제 Live 관측

- Provider thread ID: `01a16f22-e5f7-7f11-80bc-85412859aead`
- Bridge key: `codex:01a16f22-e5f7-7f11-80bc-85412859aead`
- 기존 캐릭터 배정: 슬롯 `0`, 치이카와입니다. 새 Godot의 실제 WebSocket snapshot이 Provider를 먼저 배정했으며 이후 Orca snapshot도 그대로 수신했습니다. 기존 같은 Provider 중복 방지 규칙을 우회하지 않았어요.
- 정상 방문 시 Bridge 상태는 `currentActivity=idle`, `lastEvent=session_idle`, `lifecycle=waiting`, `connected=true`, `connectionStatus=connected`입니다. [실제 Idle 상태](task65-idle-status.json)와 각 GUI 단계의 Registry 기록으로 대조할 수 있습니다.
- 방문객은 기존 개발용 시사이며 로컬 PoC·미승인 표시를 유지했습니다. 원화·에셋 파일은 수정하지 않았어요.

[관측 스크립트](task65-live-gui.gd)는 실제 `live_sessions` 배정만 읽습니다. 정상 이동은 기존 월드의 `_tick_momonga_encounter`와 물리 길찾기가 수행하며, 성공한 만남이 출발점으로 복귀한 뒤 다음 만남 중 실제 새 턴을 보냅니다. 새 턴 검사에는 직전 프레임의 만남 단계가 비어 있지 않은지 확인하는 assertion도 포함했어요. 단계별 시각과 actor 위치는 [GUI 로그](task65-live-gui.log), 별도 디스플레이 없는 실제 Provider 경로는 [Live Headless 로그](task65-live-headless.log)에 있습니다.

[접근](images/captures/activities/social/task65-live-approach.png) · [인사](images/captures/activities/social/task65-live-greet.png) · [화답](images/captures/activities/social/task65-live-reply.png) · [복귀 이동](images/captures/activities/social/task65-live-return.png) · [출발점 복귀](images/captures/activities/social/task65-live-returned.png) · [다음 방문](images/captures/activities/social/task65-live-before-cancel.png) · [실제 새 턴 중단](images/captures/activities/social/task65-live-cancelled.png)

캡처는 실제 viewport 이미지와 실제 창 크기가 모두 900×600인지 검사한 뒤 저장했습니다. 화면의 `Provider Live Codex`와 실제 thread ID, `Orca identity: unmapped` 문구로 출처를 구분합니다. Orca의 근거 없는 활동은 계속 `unknown`이며, 기존 공식 transcript 근거가 있는 활동은 기존 Adapter 결과를 그대로 표시해요. Provider Idle을 Orca Worker Idle로 복사하지 않았습니다. **Orca Worker Live Idle 방문은 NOT_TESTED**입니다.


최종 GUI는 `2026-10-25 03:25:42~03:26:42 KST`에 아래 시각을 기록했습니다. 초기 접근이 한 번 정리된 뒤 성공한 인사·화답·복귀의 출발점은 `(1718.675, 576.4575)`였고, 복귀 좌표 `(1725.899, 576.5517)`는 그 지점에서 약 7.2px 이내입니다. 최초 접근 출발점 `(702.011, 719.5411)`으로 복귀했다고 해석하지 않습니다.

| 단계 | 실제 관측 Unix 초 | 좌표 |
| --- | --- | --- |
| approach | `1792866342.33983` | `(703.841, 719.652)` |
| greet | `1792866376.17264` | `(2179.491, 573.5579)` |
| reply | `1792866377.16867` | `(2179.491, 573.5579)` |
| return | `1792866377.96985` | `(2175.942, 574.4796)` |
| returned | `1792866382.10638` | `(1725.899, 576.5517)` |
| before-cancel | `1792866402.10646` | `(705.0338, 720.8049)` |
| cancelled | `1792866402.20592` | `(710.3041, 722.3778)` |

중단 직전 `before-cancel`은 `1792866402.10646`초, 원본 `turn/started` 정규화는 `1792866402139`ms, GUI 중단 캡처는 `1792866402.20592`초입니다. 직전 프레임이 `approach`였다는 assertion을 통과했고, 67ms 뒤 캡처한 [실제 세션 기록](task65-cancelled-session.json)은 `lastEvent=turn_started`, `eventSequence=13`, `lifecycle=running`, `currentActivity=unknown`, `encounter={}`였습니다. `turn/completed`나 다음 Idle을 받은 뒤의 결과는 아니에요. 게임의 기존 캐릭터 이름 라벨은 unknown 알림에서 직전 `Live idle` 문구를 유지하지만, 실제 Registry와 만남 해제는 새 턴을 반영합니다.

이전 GUI 중단 시도는 새 턴을 보낼 때 직전 만남 단계가 비어 있어 assertion이 실패했으며 PASS 근거에서 제외했습니다. [거부된 시도 로그](task65-late-turn-rejected.log)를 보존했어요. 초기 Headless 스크립트의 PASS 출력 역시 진행 중인 만남 assertion 이전 버전이므로, 그 실행은 실제 세션 왕복·새 턴 수신만 확인한 것으로 제한합니다.

## 실행 검사와 남은 제한

| 검사 | 결과 |
| --- | --- |
| `npm run check --prefix bridge` | PASS |
| `npm test --prefix bridge` | PASS; 동일 turn Idle 순서·관측 시각·완료 진행·새 turn·다른 turn·실패·종료 초점 검사 포함 |
| 기존 `test_live_idle_npc_encounter.gd` Headless | PASS, 5,431 checks; 합성 fixture이며 실제 Live 증거와 분리 |
| 실제 Provider → Bridge → Godot Headless | 왕복·새 턴 수신 관측; 진행 중 중단은 강화된 assertion이 없어 NOT_TESTED |
| 실제 Provider → Bridge → Godot 900×600 GUI | PASS; 실제 새 턴 시각·직전 approach·running 상태·만남 해제 대조 |
| 기존 `test_momonga_encounter`, `test_shisa_encounter`, `test_character_cast` | PASS |
| 기존 `test_orca_world` | 미사용 포트 `19765`로 외부 세션 유입을 차단한 fixture 실행 PASS |
| 기존 `test_agent_monitor` | FAIL; Mock 이력/활동 검사가 기존 시작 상태 전환과 충돌 |

[Bridge 검사 로그](task65-bridge-tests.log), [Headless fixture 로그](task65-headless.log), [회귀 로그](task65-regression.log), [격리 회귀 로그](task65-regression-isolated.log)를 남겼습니다. 최초 `test_orca_world`는 실행 중인 8765의 실제 Worker snapshot이 fixture 슬롯에 들어와 실패했지만 미사용 포트 실행은 통과했어요. `test_agent_monitor`는 Bridge 처리를 끄고 Mock만 사용하는 구간에서 실패했습니다. 임시 진단 복사본으로 확인한 값은 예상 이벤트 수 2회 대비 실제 3회, 활동 `testing`이었고 [진단 로그](task65-monitor-diagnostic.log)에 기록했습니다. 이 구간에는 이번 TypeScript 변경이 실행되지 않으며, 관련 Godot 소스와 기존 테스트는 수정하지 않았습니다. 대시보드 회귀 전체가 통과했다고 주장하지 않습니다.

## 재현

```sh
CHIIKAWA_BRIDGE_PORT=18765 CHIIKAWA_ORCA_HISTORY_PATH=/tmp/task65-orca-history.json node bridge/server.ts
CHIIKAWA_BRIDGE_PORT=18765 node bridge/codex_app_server.ts --interactive 'Reply only OK. Do not use tools or change files.'
# 위 출력의 실제 thread ID를 넣습니다. 다른 터미널에서 실행합니다.
TASK65_THREAD=<actual-thread-id> CHIIKAWA_BRIDGE_PORT=18765 godot --path godot --resolution 900x600 --script "$PWD/docs/task65-live-gui.gd"
# TASK65 READY FOR REAL NEXT TURN이 나오면 래퍼 표준입력에 다음 작업 한 줄을 보냅니다.
# Headless는 같은 명령에 --headless를 추가합니다.
```

코드 수정 파일은 `bridge/codex_app_server.ts`, `bridge/registry.ts`, `bridge/test_bridge.ts`입니다. 사용법의 기존 서술과 맞추기 위해 `README.md`에 interactive 실행과 이 문서 포인터를 추가했어요. Godot 런타임·대시보드·Orca Adapter·캐스트·에셋은 변경하지 않았고 커밋·푸시·병합도 수행하지 않았습니다.

검증 종료 후 래퍼 표준입력 EOF로 이 관리 세션과 자식 App Server를 정상 종료하고, 임시 Bridge PID `6998`만 종료했습니다. [종료 직전 상태](task65-cleanup-status.json)는 두 포트의 Provider 세션이 모두 0개이며, 원래 8765의 Orca 연결은 `connected`, 임시 18765의 Orca 연결은 `disconnected`였음을 보여줘요. 마지막 포트 검사에서도 8765의 기존 PID `37462`는 그대로였고 18765 리스너만 제거됐습니다.
