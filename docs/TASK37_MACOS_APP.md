# Task 37 — macOS 로컬 개발 앱 실행 검증

Orca Run: `run_cb100fa00d84` · Godot `4.7.2.stable.official.ed1daf0bf` · Node.js `v24.19.0`

## 판정

기존 `dist/Chiikawa Agent Office Dev.app`을 **원본 Desktop 프로젝트 경로에서 Launch Services로 두 번 실행**했고, 두 실행 모두 실제 Godot GUI의 마을·세 캐릭터 로딩, 별도 Bridge 연결·끊김·재연결, Godot 종료 코드 0을 확인했습니다. 세 번째 앱 실행에서는 같은 프로젝트에 정확히 배정한 실제 Orca Worker의 캐릭터 배정, 성공 결과 수신, 슬롯 해제를 확인했습니다. 실행기 코드를 바꿀 필요가 있는 현재 실패는 재현되지 않았습니다.

Task 17의 Desktop 실행 거부 원인은 확정하지 못했습니다. 그때 기록은 `/bin/bash`의 `Operation not permitted`였으나, 이번 같은 경로의 정상 실행만으로 당시의 macOS 권한 상태나 실패 경로를 역추정할 수 없습니다. **현재 원본 Desktop Launch Services 실행은 PASS, Task 17 당시 실패의 정확한 원인은 UNKNOWN**입니다. Finder에서 직접 더블클릭한 검증은 `NOT_TESTED`입니다.

이 앱은 **LOCAL DEVELOPMENT APP**입니다. `tools/build_local_app.mjs`가 만드는 번들에는 `Info.plist`와 셸 실행 파일만 있고, 같은 프로젝트의 `tools/launch_local.mjs`, 설치된 Node.js와 Godot을 사용합니다. 실행 파일은 POSIX 셸 스크립트이며 번들은 서명되지 않았습니다. `CFBundleIdentifier`는 `local.chiikawa-agent-office.dev`입니다. Godot Export Preset은 없고 `~/Library/Application Support/Godot/export_templates` 아래 설치된 템플릿 버전도 없습니다. 기존 후보 캐릭터 에셋은 승인된 배포 에셋이 아니므로 정식 내보내기나 배포 준비 완료로 판정하지 않습니다.

## 실제 검증

| 검증 | 결과 | 증거 |
| --- | --- | --- |
| 원본 Desktop `.app` Launch Services 실행 2회 | PASS | `/private/tmp/chiikawa-task37-{original,relaunch}-stdout.log`의 `CONNECTION DISPLAY PASS`와 `Godot closed (0)` |
| 마을·세 캐릭터 GUI 및 Bridge 연결·재연결 | PASS | `/private/tmp/chiikawa-task37-original-{connected,disconnected,reconnected}.png`, 두 번째 실행의 대응 캡처 |
| 자체 시작 Bridge 정리, 기존 8765 Bridge 유지 | PASS | 테스트 포트 54783 종료 후 연결 거부, 8765 연결 유지; `tools/test_launch_local.mjs` 1/1 통과 |
| 실제 Orca Worker → 앱 캐릭터 → 완료·슬롯 해제 | PASS | `/private/tmp/chiikawa-task37-app-live.jsonl`, `/private/tmp/chiikawa-task37-exact-stdout.log`, `/private/tmp/chiikawa-task37-app-live-{assigned,completed}.png` |
| World 8방향 이동, Orca World, 카메라, T 투어, Eco Mode, History, Monitoring | Headless 7/7 PASS | 각 `godot --headless --path ./godot --script res://tests/<test>.gd` 종료 코드 0 |
| Finder 마우스 더블클릭 | NOT_TESTED | Launch Services 명령 실행과 별개 |
| 정식 Godot macOS Export, 독립 실행 및 배포 | NOT_READY | 템플릿·Preset 없음, 미승인 후보 에셋 사용 |

앱 실행에는 `open -n -W --env CHIIKAWA_BRIDGE_PORT=<별도 포트> --stdout <로그> --stderr <로그> -a <앱 경로> --args --script <GUI 테스트>`를 사용했습니다. 포트 54783·54784는 GUI 재연결, 포트 54786은 실제 Orca Worker 검증용입니다. 테스트는 기존 포트 8765 Bridge와 사용자 Godot 창을 종료하거나 재시작하지 않았습니다. `/private/tmp`의 자동 검증 스크립트는 테스트 산출물이며 앱 기능 파일이 아닙니다.

## Orca Worker 경로 주의

Orca 구현 Worker `ctx_df0cf77aedd8`는 `--worktree current`로 실행했으나 실제로는 별도 Orca 선택 폴더에 배정됐습니다. 파일 변경은 없었고, 해당 Worker의 테스트 주장은 **이 프로젝트 검증으로 세지 않았습니다**. 읽기 전용 Live Worker `ctx_4cebcdb5d2b3`도 같은 경로 문제로 실패·해제했습니다. 새 Worker `ctx_94e37825a72b`는 `--worktree path:/Users/ymkim/Desktop/playground/chiikawa_agent_office`로 배정해 실제 `pwd`와 앱의 `orca:ctx_94e37825a72b` 수신을 확인했습니다. 이후 `succeeded → released`가 Godot 레지스트리와 UI에 반영됐습니다. 이 경로에서는 Orca Activity가 `unknown`이고 Provider Session ID 대응값도 없으므로 추정하지 않았습니다.

## 변경과 남은 범위

실행기·Godot·Bridge·캐릭터 에셋은 수정하지 않았습니다. 현재 사실을 반영하기 위해 이 검증 기록과 README만 갱신했습니다. 프로젝트 전체를 `/private/tmp`로 새로 복제해 현재 버전을 재빌드하는 검증, Finder 더블클릭, 15분 이상 실제 Live Worker 관찰은 이번에 수행하지 않았습니다. 독립 실행 앱을 목표로 할 때는 Godot Export Templates, Export Preset, 외부 Node.js·Godot 의존성, 배포 승인된 에셋과 서명·공증 정책을 별도로 다뤄야 합니다.
