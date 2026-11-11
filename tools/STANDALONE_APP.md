# macOS 독립 실행 앱 패키징

`node tools/build_standalone_app.mjs --check`로 배포 입력을 검사하고, 통과하면 `node tools/build_standalone_app.mjs`로 `dist/Chiikawa Agent Office.app`을 만듭니다. 기존 개발용 `build_local_app.mjs`와 `launch_local.mjs`는 별개입니다.

로컬 기능 확인용 `node tools/build_local_app.mjs --idle-mvp`는 새 `idle_village.tscn`에서 실제 참조하는 스크립트·데이터·후보 그림·행동 클립만 MVP.app에 넣습니다. V1의 `main.tscn`과 `village_world.gd`는 이 로컬 MVP 번들에 들어가지 않습니다. 2026-11-11 분리 브랜치에서 Godot 리소스 폴더가 93MB에서 13MB로 줄었고, 번들 Godot으로 5분 가속 생활→방석 배치→저장·재실행 스모크가 통과했습니다. 후보 에셋을 쓰는 로컬 앱이며 아래 정식 릴리스 승인 게이트를 통과한 배포 앱은 아닙니다.

정식 `--idle-mvp --check`는 `idle_village.tscn`의 스크립트 의존성과 `village.json`의 실제 그림·주민별 선택 행동 클립을 따라갑니다. 후보 경로를 거절하고 `generated/` 걷기 출력은 캐릭터 승인 계약, 행동 클립은 개별 행동 승인 계약, 나머지 그림은 [`idle_asset_approval.schema.json`](../contracts/schemas/idle_asset_approval.schema.json)의 파일·참고 이미지 해시와 배포 권한으로 검사합니다. 통과한 경우 `--idle-mvp`는 그 의존성만 내보내므로 V1 월드가 들어가지 않습니다. 현재 후보 경로와 승인 기록 부재 때문에 검사 실패가 정상이며, 합성 승인 fixture에서만 전용 내보내기를 확인했습니다.

빌더는 Godot 4.7.x와 **같은 버전의 macOS export template**, Node.js 24 이상, `bridge/node_modules/ws`를 요구합니다. Godot의 [macOS 내보내기](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html)와 [CLI 내보내기](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html#exporting-from-the-command-line)를 사용합니다. 결과는 로컬 검증용 **미서명 앱**이며 공증·배포는 별도입니다. 기존 출력 앱을 덮어쓰지 않습니다.

빌드는 `godot/assets/generated/`의 걷기 캐릭터 출력이 `character.schema.json`·`animation.schema.json`의 필수 값과 맞는지, `reviews/approved/`의 수동 승인 시트 해시·배포 권한과 맞는지 확인합니다. 행동 클립(`*_action_clips`)은 index에 열거된 manifest·PNG만 허용하며, 각 시트의 해시·크기·배포 권한과 [`action_approval.schema.json`](../contracts/schemas/action_approval.schema.json)의 개별 승인 기록·참고 파일 해시를 검사합니다. 실행 코드가 `assets/candidates/`, `assets/samples/`, `addons/`, `tests/`를 참조해도 중단합니다. 단, 로컬 PoC의 `action_clips.gd` 후보 검색 루트는 임시 내보내기 입력에서 제거합니다. Godot 내보내기에는 실행에 필요한 `scripts/`, `scenes/`, `world/`, `data/`, 승인된 `assets/generated/`만 임시 복사합니다. 현재 런타임의 `res://assets/` 참조는 `candidates/`와 `generated/`뿐입니다. `art/`, `references/`, `reviews/`, `tools/`, Bridge 토큰은 앱에 넣지 않습니다. Bridge의 실행 코드·`ws`·Node 런타임은 앱에 넣습니다.

앱 실행기는 `~/Library/Application Support/Chiikawa Agent Office/bridge.token`에 토큰을 생성하며, 같은 절대 경로를 Bridge와 Godot에 `CHIIKAWA_BRIDGE_TOKEN_PATH`로 전달합니다. 이미 인증 가능한 Bridge가 같은 포트에 있으면 재사용하고, 앱이 시작한 Bridge만 게임 종료 시 닫습니다. Claude/Codex 훅 설치와 Orca CLI 설치는 앱에 포함하지 않습니다.

현재 프로젝트는 `generated/`와 승인 기록이 비어 있고 런타임에 후보 에셋 참조가 남아 있어 **검사에서 중단되는 것이 정상**입니다. 승인 에셋으로 해당 참조를 교체한 다음 빌드를 실행합니다. 이 환경에는 Godot 4.7.2 macOS export template도 설치되어 있지 않아 실제 Godot 앱 내보내기와 Finder 실행은 아직 검증하지 못했습니다. `node --test tools/test_build_standalone_app.mjs`의 격리된 fixture에서는 승인 해시 검사, 새 씬 전용 파일 허용 목록, Bridge 시작·종료와 토큰 전달을 확인합니다.
