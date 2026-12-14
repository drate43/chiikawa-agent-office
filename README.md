# Chiikawa Agent Office V1

Claude Code와 Codex의 작업 상태를 치이카와 마을에서 볼 수 있는 macOS용 Godot 프로토타입입니다. 실제 세션이 연결되면 캐릭터가 마을에 나타납니다. 작업 중에는 작업 구역으로 이동하고, 대기 중에는 산책하거나 쉬며, 연결이 끊기면 재연결을 기다립니다.

![Chiikawa Agent Office V1의 마을 전경](docs/images/captures/world/visual_cleanup_20261030/final_v2_overview.png)

*V1 마을 실행 화면입니다.*

## 빠른 시작

macOS에서 Godot 4.7.2를 `godot` 명령으로 실행할 수 있도록 설치합니다. Live 모드에는 Node.js 24와 관찰할 Claude Code 또는 Codex CLI가 필요합니다.

```bash
git clone https://github.com/drate43/chiikawa-agent-office.git
cd chiikawa-agent-office
npm ci --prefix bridge
./tools/launch_local.command
```

실행기는 로컬 Bridge와 V1 마을을 함께 엽니다. 연결할 AI 세션이 없다면 `godot --path ./godot`으로 마을을 열고 **Mock 시뮬레이션**을 선택해 캐릭터와 화면을 둘러볼 수 있습니다. `F1`은 조작 안내, `F`는 전체 지도, `H`는 패널 숨기기, `P`는 직접 산책하기입니다.

## 주요 기능

- **Live 모니터**에서 세션의 실행 상태와 조치 필요 여부를 확인합니다. 캐릭터가 배정된 세션을 선택하면 카메라가 해당 캐릭터로 이동합니다.
- **마을 관람**에서 미니맵과 카메라로 마을을 둘러보거나, 직접 조작하는 산책 캐릭터로 이동할 수 있습니다.
- **Canon Inspector**는 Godot 에디터에서 캐릭터 프레임과 후보 에셋을 검수하는 워크스페이스입니다.

![에이전트 모니터와 마을이 표시된 V1 화면](docs/images/captures/ui/monitor/task78-monitor-900x600.png)

## 기술 스택과 참고 저장소

마을과 에디터 플러그인은 Godot 4.7의 GDScript로 구현했습니다. 로컬 Bridge는 Node.js 24에서 TypeScript로 실행하며, Godot과의 WebSocket 통신에 `ws`를 사용합니다. [Bridge 의존성](bridge/package.json), [ws 저장소](https://github.com/websockets/ws)

README 구성을 조사할 때 Godot 오피스와 Bridge를 소개하는 [Agentic Corporation](https://github.com/pvella/agentic-corporation)과 에이전트 상태 및 연결 방법을 소개하는 [Star Office UI](https://github.com/ZHAOYAN-lab/star-office-ui/blob/master/README.en.md)를 참고했습니다.

V1 마을은 기본 씬인 `main.tscn`에서 실행됩니다. 방치형 마을의 세션 연결은 [별도 MVP 문서](docs/IDLE_LIVE_SESSION_INTEGRATION.md)에서 확인할 수 있습니다. 에셋 검수와 릴리스 기준은 [에셋 아키텍처](docs/ASSET_ARCHITECTURE.md), 개발 상태는 [로드맵](docs/ROADMAP.md)을 참고해 주세요.

## 실행 환경과 Bridge 설정

```bash
godot -e --path ./godot
```

에디터 상단의 **Canon Inspector**를 선택합니다. `godot/project.godot`에서 플러그인이 기본 활성화되어 있습니다. 프로젝트 실행은 `godot --path ./godot`입니다.

macOS에서 마을과 로컬 Bridge를 함께 실행하려면 [launch_local.command](tools/launch_local.command)를 더블클릭하거나 터미널에서 `tools/launch_local.command`를 실행합니다. 설치된 Node.js와 Godot 명령이 필요하며, Bridge가 없으면 먼저 시작하고 인증된 기존 Bridge가 있으면 재사용합니다. Godot 창을 닫으면 실행기가 직접 시작한 Bridge만 종료합니다. 터미널 종료 신호도 같은 방식으로 처리합니다. 포트가 다른 서비스에 점유돼 인증할 수 없으면 Godot을 시작하지 않습니다. 기본 포트는 8765이며, 격리 실행 시 `CHIIKAWA_BRIDGE_PORT`를 설정하면 Bridge와 Godot이 같은 포트를 사용합니다. 이 실행기는 로컬 프로젝트용이며 앱 내보내기 패키지는 아닙니다. 로컬 실행기는 Claude Code·Codex 기록에서 이벤트 종류와 도구 범주 같은 메타데이터를 읽기 전용으로 관찰합니다. Claude의 프롬프트·도구 입력·출력과 절대 경로는 Bridge로 보내지 않습니다. 각각 `CHIIKAWA_CLAUDE_LOGS=0`, `CHIIKAWA_CODEX_LOGS=0`으로 관찰을 끌 수 있습니다. 기존 Bridge의 관찰이 꺼져 있으면 실행기가 읽기 전용 메타데이터 전달기를 띄우고 앱 종료 시 전달기만 정리합니다.

GPT가 만든 단일 캐릭터 프레임 PNG를 검증·정렬·시트화하고 Godot SpriteFrames 후보로 내보내는 CLI는 [Sprite Studio](tools/sprite_studio/README.md)를 확인해 주세요. 후보 승인과 앱 릴리스 승인은 별도입니다.

로컬 개발용 앱은 `node tools/build_local_app.mjs`로 `dist/Chiikawa Agent Office Dev.app`에 만듭니다. 앱은 이 프로젝트의 기존 실행기를 열며 프로젝트 폴더와 설치된 Node.js·Godot이 계속 필요합니다. 앱 안에는 게임 에셋·Bridge 토큰·Godot 실행 파일을 넣지 않습니다. 배포용 내보내기나 독립 실행 앱이 아닙니다. 원본 Desktop 경로에서 Launch Services로 실행해 GUI·Bridge 재연결·실제 Orca Worker 완료를 확인했습니다. 과거의 파일 접근 거부 원인은 확정되지 않았고 Finder 더블클릭은 검증하지 않았습니다. 자세한 결과는 [Task 37 앱 검증](docs/TASK37_MACOS_APP.md)에 있습니다.

독립 실행 앱 패키징 명령과 승인 에셋 검사는 [패키징 안내](tools/STANDALONE_APP.md)에 있습니다. 현재는 승인 에셋과 Godot 내보내기 템플릿이 없어 정식 앱 생성이 차단됩니다.

## 마을 PoC

휴식 공간에는 컵을 든 쿠리만쥬를 **로컬 PoC 게스트 · 미승인**으로 고정 배치했습니다. 기존 세 친구의 에이전트 슬롯과 별개이며, 작업 현황·Worker·완료 기록에는 등록하지 않습니다. 공식 원본 픽셀에서 만든 정면 후보를 그대로 표시하며, 걷기·중립 Idle·배포 승인으로 취급하지 않아요. [원본과 후보 기록](art/characters/kurimanju/front_source_20261025.md), [Godot 게임 배율 화면과 검증 명령](docs/KURIMANJU_REST_GUEST.md)에서 확인할 수 있습니다. 개발 빌드에는 [모몽가 방문 데모](docs/MOMONGA_VILLAGE_CAMEO.md)도 있으며, 일반 시작에서는 모몽가 후보를 로드하지 않습니다.

`godot --path ./godot`으로 실행합니다. 오른쪽 **마을 산책 캐릭터 등장** 버튼이나 `P` 키를 누르면 Agent/Worker 슬롯과 분리된 주민 외형의 체험 캐릭터가 나타납니다. WASD 또는 방향키로 걷고, `C`로 카메라 따라가기를 다시 켜며, `P`로 종료합니다. 체험 중에는 Agent 1의 수동 입력만 잠시 멈추고 실제 Worker 배정과 상태는 유지합니다. [실제 GUI 화면](docs/images/captures/world/concepts/village-explorer-active.png)에서 등장 모습을 확인할 수 있습니다. 체험 전에는 기존처럼 WASD 또는 방향키로 Agent 1을 이동할 수 있습니다. 마우스 가운데/오른쪽 버튼 드래그로 카메라를 이동하고 휠로 확대·축소할 수 있으며, `F` 키로 전체 지도를 화면 안에 담을 수 있습니다. 작은 창에서는 시작 배율을 지도 높이에 맞춰 조정합니다. 왼쪽 아래 미니맵을 클릭하거나 드래그하면 해당 위치로 이동하고, `0` 키로 기본 배율을 복원합니다. 오른쪽 제어 패널이나 에이전트 모니터 위에서 휠을 굴리면 카메라 배율은 바뀌지 않습니다. 모니터 목록에서 캐릭터에 배정된 에이전트를 선택하면 카메라가 해당 캐릭터로 이동하고 상세 정보가 열립니다. **선택한 캐릭터 따라가기**를 켜면 이동 후에도 추적합니다. 배정되지 않은 Worker는 상세 정보만 표시합니다. 나무와 돌은 충돌 및 Navigation 메시에서 제외되며, 좁은 창에서는 오른쪽 제어 패널을 스크롤할 수 있습니다.

`H` 키를 누르면 오른쪽 조작·모니터와 왼쪽 작업 현황 패널을 숨겨 마을을 관람할 수 있고, 다시 누르면 이전 패널 상태가 복원됩니다. 에이전트 목록을 클릭한 직후에도 사용할 수 있습니다. 선택 정보·Follow·카메라 배율은 유지되며, 선택 메뉴 등 다른 UI 컨트롤에 포커스가 있을 때는 단축키가 실행되지 않습니다. Mock 마을 시연의 자동 패널 숨김과도 함께 동작합니다.

조작·에이전트 모니터·작업 현황·조치 알림·미니맵·F1 안내·F2 디버그 패널은 **상단 제목 표시줄을 왼쪽 버튼으로 드래그**해 옮길 수 있습니다. 표시줄 오른쪽 `−` 버튼으로 접고 `□` 버튼으로 다시 펼칩니다. 이동 위치는 실행 중 창 크기를 바꿔도 화면 안으로 보정됩니다.

`T` 키로 현재 캐릭터에 배정된 Live Orca Worker의 자동 카메라 순회를 시작하거나 끝낼 수 있습니다. 카메라는 슬롯 순서로 각 캐릭터를 약 10초씩 관찰하며, 끝낼 때 이전 위치·배율·Follow를 복원합니다. 시작할 때는 기존 H 관람 화면으로 패널을 숨겨 월드 경계의 캐릭터도 보이게 하며, 관람 중 H로 패널을 다시 표시할 수 있습니다. 완료·미배정 Worker는 순회하지 않고, 배정이 없으면 이동하지 않습니다. 드래그·휠·`0`·`G`·Quick Focus·캐릭터 직접 선택은 자동 관람을 종료하고 해당 조작을 수행합니다. 세부 활동은 추정하지 않으며 구현 계약은 `godot/scripts/camera_director.gd`를 확인해 주세요.

`F1` 키로 현재 구현된 조작 안내를 열고 닫을 수 있습니다. 마을 관람 모드에서도 열리며, 닫으면 이전에 사용하던 UI 컨트롤로 포커스가 돌아갑니다. 안내 문구(`godot/scripts/control_panel.gd`의 `Guide`)는 실제 입력 처리(`input_router.gd`·`camera_director.gd` 등)와 함께 유지합니다.

Live 목록 행의 눈 아이콘을 클릭하거나 선택한 에이전트에서 `V` 키를 누르면 그 캐릭터를 마을에서 숨기고 다시 표시합니다. 숨기면 몸·이름표·말풍선·발 먼지만 그리지 않으며 이동·행동·슬롯·현황·조치 필요 알림은 그대로입니다. 미니맵 점은 흐려지고 `T` 순회와 `G` 그룹 보기에서 빠집니다. 실행 중에만 유지합니다. `F2` 키는 디버그 패널을 열고 닫습니다. 에이전트를 선택하면 활동·`confidence`·행동·재생 클립과 출처·`canon_status`, 실제 이벤트와 게임 연출을 구분한 최근 20건을 보여 줍니다. 선택 여부와 관계없이 세션 없는 생활 사건은 공용 ‘가상 마을 연출’ 목록에 최근 20건까지 표시합니다. 둘 다 다른 UI 컨트롤에 포커스가 있으면 실행되지 않습니다. 계약은 [docs/D7_VISIBILITY_DEBUG.md](docs/D7_VISIBILITY_DEBUG.md)를 확인해 주세요.

실제 Orca Run의 배정된 Worker를 Live 목록에서 선택한 뒤 `G` 키를 누르면 같은 Run의 배정 캐릭터가 2명 이상일 때 그룹 카메라로 함께 볼 수 있습니다. 다시 누르면 이전 카메라 위치·배율·Follow로 돌아갑니다. 그룹 보기 중에도 캐릭터 이동에 따라 구도가 갱신되며, 한 명만 남으면 종료됩니다. 드래그·휠·`0`·다른 캐릭터 Quick Focus는 그룹 보기를 끝내고 해당 조작을 수행합니다. 기존 배율 범위 0.8~1.55에서 모두 담을 수 없는 경우에는 화면에 제한을 알립니다. 실제 Run ID가 없거나 캐릭터가 배정되지 않은 Worker에는 그룹 보기를 적용하지 않습니다. 카메라 계약은 `godot/scripts/camera_director.gd`를 확인해 주세요.

그룹 보기 중 같은 Run의 배정 캐릭터 두 명이 게임 내 인사 또는 응원을 시작하면 약 1.5초 동안 두 캐릭터를 부드럽게 확대해 보여준 뒤 일반 그룹 구도로 돌아갑니다. 두 명을 보는 일반 구도는 확대 여유를 위해 최대 1.4배를 사용하고, 소셜 장면은 기존 최대 1.55배 안에서 강조합니다. 카메라를 직접 조작하거나 그룹 보기를 끝내면 연출도 즉시 끝납니다. 인사·응원은 게임 연출이며 실제 Worker 간 코드 협업을 뜻하지 않습니다. 원본 소셜 장면은 `godot/scripts/social_director.gd`, 카메라 계약은 `godot/scripts/camera_director.gd`를 확인해 주세요.

그룹 보기의 배율 한계로 같은 Run의 배정 캐릭터가 화면 밖에 있으면, 빈 화면 가장자리에 이름과 방향을 표시합니다. 캐릭터가 화면 안으로 돌아오거나 그룹 보기가 끝나면 표시가 사라집니다. 다른 Run·미배정·완료 Worker는 표시하지 않습니다. 표시는 카메라와 캐릭터 위치만 읽으며 캐릭터 행동을 바꾸지 않습니다. 판정과 배치의 원본은 `godot/scripts/camera_director.gd`를 확인해 주세요.

에이전트 모니터의 Live 목록이 열려 있을 때 `[`·`]` 키로 이전·다음 실제 에이전트를 선택할 수 있습니다. 목록 끝에서는 처음으로 순환하며, 선택한 Worker의 상세 정보와 배정된 캐릭터의 카메라 이동은 기존 목록 클릭과 같습니다. History 화면이나 다른 UI 입력에 포커스가 있을 때는 이 단축키를 사용하지 않습니다.

Live 목록 위의 **전체·실행 중·조치 필요** 버튼은 현재 Run·Provider·상세 상태 필터와 함께 적용되고 각 결과 건수를 보여줍니다. 실행 중에는 연결된 Worker의 확인된 실행 상태만 포함하며, 조치 필요에는 확인된 질문·승인·입력 대기만 포함합니다. 필터가 선택한 Worker를 숨겨도 상세 정보의 대상은 바뀌지 않으며, `[`·`]` 키는 화면에 보이는 실제 에이전트 사이에서만 이동합니다.

Live 에이전트를 선택한 뒤 **정보 복사**를 누르면 현재 확인된 Provider·Worker·Task·Run·상태·활동·출처만 클립보드에 복사합니다. 값이 없는 ID는 생략하며 선택된 에이전트가 없거나 History 화면이면 버튼을 사용할 수 없습니다. 복사는 버튼을 누를 때만 실행되고 완료 안내는 잠시 표시됩니다. 구현 계약은 `godot/scripts/monitor_detail.gd`를 확인해 주세요.

Live 목록의 검색창에는 확인된 Worker·Task·Run ID 일부를 입력할 수 있습니다. 대소문자를 구분하지 않고 현재 필터와 함께 적용하며 결과 건수와 빈 결과 안내를 표시합니다. 검색어는 입력창의 지우기 버튼으로 지울 수 있고, 검색창에 포커스가 있는 동안 입력한 `[`·`]`·`H`·`0`은 게임 단축키로 실행되지 않습니다. 결과를 선택하면 기존 상세 정보와 Quick Focus가 열립니다.

Live 검색·Run·Provider·상세 상태·빠른 필터 중 기본값이 아닌 항목이 있으면 **필터 적용 중 (N개)**와 **필터 초기화**를 표시합니다. 초기화는 Live 필터만 기본값으로 돌리고 목록을 즉시 갱신합니다. 선택한 Worker가 남아 있으면 상세 정보와 카메라 위치를 유지하며 History 필터는 건드리지 않습니다. 구현 계약은 `godot/scripts/monitor_filters.gd`를 확인해 주세요.

실제 Orca Worker의 질문·승인·입력 요청이나 Claude/Codex 세션의 확인된 승인·입력 요청은 화면 왼쪽의 작은 **조치 필요** 알림에 표시됩니다. 알림을 누르면 기존 모니터의 해당 상세 정보가 열리고, 캐릭터가 배정된 경우 카메라가 이동합니다. 해결된 요청은 알림에서 사라지며, Orca의 `unverifiable` 상태나 단순 연결 끊김은 승인 요청으로 표시하지 않습니다. 관람 모드에서도 알림을 확인할 수 있습니다.

에이전트 모니터 목록에서는 관측된 시작·완료·실패 또는 확인된 조치 필요 상태로 바뀐 Worker 행을 약 3초간 강조하고 `★`를 표시합니다. 선택된 행에서도 표식이 보여 변화를 알아볼 수 있습니다. 처음 연결했을 때와 같은 상태의 반복 조회에서는 강조하지 않으며, 선택 행·필터·History 화면은 유지됩니다.

마을 배치는 [`godot/world/village_layout.tres`](godot/world/village_layout.tres)에 Zone ID, 위치, 범위, 입구, 작업 지점 수, Activity, 환경 소품, 길 연결을 보관합니다. 기존 7개 활동 구역과 주거지·Activity 매핑을 유지하고, 2048×1152 기본 지도에 동쪽 산책길을 연결하고, 선택형 2560×1440 확장 후보를 마련했습니다. 현재 크기는 최종 맵 크기로 확정한 값이 아닙니다. 같은 Orca Run에서 부모 Worker ID가 확인된 자식 Worker와 Claude Code 훅이 실제 `agentId`·`parentAgentId`를 함께 보내는 자식 세션은 메인 세션 다음 순서로 빈 주인공을 받고, 주인공이 모두 찼을 때만 임시 주민으로 표시됩니다. 메인 세션은 주인공 자리를 유지하며, 배정 순서·역할 선호·종료 후 자유 주민 전환은 [캐릭터 배정 규칙](docs/CHARACTER_ASSIGNMENT.md)을 따릅니다. 연결 끊김에서는 주민을 멈추고 같은 세션의 재연결을 기다리며, `session_end`에서는 성공을 추정하지 않고 퇴장시킵니다. 활동이 미확인 또는 Idle이면 주거지 안에서 짧게 산책하고, 조치 대기·연결 끊김이면 멈춥니다. 임시 주민은 미승인 오리지널 로컬 PoC 이미지 후보를 우선 표시하고 후보가 없으면 기존 Godot 도형을 사용합니다. 확인된 작업 완료 상태의 주인공은 생활 광장으로 걸어가 보수 주머니를 한 번 수령한 뒤 휴식 상태로 돌아갑니다. 실패·중단·미확인 결과에는 수령 연출을 실행하지 않습니다. 길과 공터는 곡선과 불규칙한 형태로 연결되고, 풀·나무·작업 오브젝트는 가볍게 움직입니다.

같은 Run에서 관계가 확인된 부모 Worker와 임시 주민이 모두 중립 상태로 쉬고 있으면 주민이 잠깐 찾아와 인사한 뒤 주거지로 돌아갑니다. 말풍선의 인사·화답은 게임 연출이며 실제 Worker 간 협업의 증거로 표시하지 않습니다. 작업·조치 대기·연결 끊김이 생기면 인사를 중단합니다. 확인된 조사 활동의 주민은 마롱글라세 숲길 작업점을 예약해 게임 채집을 반복합니다. 조건·취소·검증 범위는 [주민 채집 기록](docs/TASK61_RESIDENT_FORAGING.md)을 확인해 주세요.

체험 캐릭터가 없고 Agent 1에 Live 세션이 배정되지 않았을 때는 WASD 또는 방향키로 Agent 1을 이동할 수 있습니다. Agent 1이 Live 세션에 배정되면 조작 패널에 수동 조작 불가 안내가 표시됩니다. 화면 오른쪽에서 Agent와 Mock 상태를 선택한 뒤 **상태 적용**을 누르면 해당 장소의 빈 작업 지점으로 이동합니다. **Mock Agent 추가**로 최대 10명을 만들고 **자동 Mock 시나리오**를 재생할 수 있습니다. 이동할 때는 걷기 프레임을, 멈추면 마지막 방향의 기존 정지 PNG를 표시합니다. 도착하면 잡초·수풀·책·시험지·몬스터·휴식 오브젝트가 각각 움직입니다. Idle 캐릭터는 휴식 공간으로 걸어가 기존 스프라이트의 작은 움직임으로 쉬며, 채집물을 소지한 경우에는 음식 소품으로 식사합니다. 승인 대기와 활동 미확인 상태에는 음식이 나타나지 않습니다. 선택한 Agent의 BehaviorState, 장소, 작업 지점, 애니메이션, 최근 전환 로그가 오른쪽에 표시됩니다. 세 캐릭터의 색과 행동 속도 차이는 게임용 재해석이며, 같은 후보 시트를 쓴 플레이스홀더는 원작 검수·배포 승인을 받지 않았습니다.

### 실제 AI 세션 연결

Node.js 24와 설치된 Claude Code·Codex CLI를 사용합니다. 브리지에는 `ws` WebSocket 패키지 하나가 필요합니다.

```bash
npm ci --prefix bridge
node bridge/server.ts
godot --path ./godot
```

브리지는 기본 포트 `127.0.0.1:8765`에 바인딩하며, 실행 시 만든 `godot/.agent_bridge_token`으로 HTTP와 WebSocket을 인증합니다. Godot은 `CHIIKAWA_BRIDGE_TOKEN_PATH`가 있으면 그 경로의 토큰을 읽고, 없으면 프로젝트의 토큰을 읽습니다(`godot/scripts/live_agent_bridge.gd`). Bridge 서버도 같은 환경변수를 사용합니다. 토큰 파일은 로컬 전용이며 배포 패키지에 넣지 않습니다. 브리지를 먼저 실행한 뒤 이 프로젝트에서 새 Claude Code 세션을 시작하면 기존 `.claude/settings.json`의 훅이 상태만 전송합니다. 기존 훅 설정은 이번 통합 작업에서 변경하지 않았습니다. 훅을 설치·제거해야 하는 다른 프로젝트에서는 설정 변경을 승인한 뒤 `node bridge/claude_hooks.ts install|remove [프로젝트 경로]`를 사용합니다.

Codex App Server 관리 세션은 다음 명령으로 시작합니다. `--list`는 공식 `thread/list` 읽기 API에서 이 프로젝트의 세션 상태만 보여줍니다. 기존 Desktop·CLI 세션이 `notLoaded`라면 이 별도 App Server의 실시간 구독 대상으로 표시하지 않습니다. 기존 CLI 구조화 이벤트 래퍼도 사용할 수 있습니다.

```bash
node bridge/codex_app_server.ts --list
node bridge/codex_app_server.ts "Reply only OK."
node bridge/codex_app_server.ts --interactive "Reply only OK."
node bridge/codex_run.ts -s read-only "Reply only OK."
node bridge/status.ts
```

`--interactive`는 첫 턴 뒤에도 같은 thread 구독을 유지합니다. 준비 메시지 뒤 한 줄씩 다음 읽기 전용 작업을 보내고 EOF로 종료해요. 명시적 Idle의 실제 이벤트 순서와 Godot 방문 검증은 [Task65 기록](docs/TASK65_CODEX_LIVE_IDLE.md)을 참고하세요.

Claude Code와 Codex의 로컬 JSONL 기록 관찰은 **로컬 실행기에서 기본으로 켜집니다**. `CHIIKAWA_CLAUDE_LOGS=0` 또는 `CHIIKAWA_CODEX_LOGS=0`으로 각각 끌 수 있습니다. Bridge를 단독 실행할 때는 `CHIIKAWA_CLAUDE_LOGS=1`·`CHIIKAWA_CODEX_LOGS=1`을 설정해야 합니다. Claude 관찰은 `~/.claude/projects`의 최근 변경 세션 기록에서 세션 ID·프로젝트 폴더명·도구 종류만 추출하며, 프롬프트·도구 입력·출력은 전송하지 않습니다. 기존 인증 Bridge를 재사용하면 `tools/forward_claude_logs.ts`와 `tools/forward_codex_logs.ts`가 안전한 이벤트 메타데이터만 전달합니다. 두 기록 감시기는 읽기 전용 휴리스틱이며 공식 실시간 구독이 아닙니다. Codex는 `CODEX_HOME` 또는 `CODEX_SESSIONS_DIR`로 기록 위치를 지정할 수 있고, 두 감시기 모두 5분 동안 기록 갱신이 없으면 세션 연결을 해제합니다.

오른쪽 패널에서 **Live 자동 연결 / Mock 전용**을 전환할 수 있습니다. 실제 세션 목록에는 제공자, 현재 Activity, Lifecycle, 마지막 이벤트가 표시됩니다. 읽기·검색은 숲, 파일 수정은 풀밭, 계획·검토는 공부 공간, 테스트는 시험장, 명시적인 디버거 실행은 토벌 구역, 승인 요청은 생활 광장의 의뢰 게시판, 완료는 생활 광장의 보수 수령대로 이동합니다. 게시판 옆의 노동 갑옷은 에이전트가 아닌 장식 NPC로, 승인 대기·보수 수령 도착 때 손짓만 하며 작업 현황에는 나타나지 않습니다. 세션 시작만으로는 작업 종류를 추측하지 않습니다. 상태 UI는 즉시 갱신하고, 이동은 1.5초 이벤트 집계와 도착 후 최소 6초 체류를 적용합니다. 이동 중 들어온 상태는 최신 상태만 도착 뒤 반영합니다. 승인 대기는 휴식 행동으로 표시하지 않고, 머리 위에 점 세 개 말풍선을 띄웁니다. 확인된 작업 전체 실패(Claude/Codex 턴 실패, Orca Worker 실패)가 관찰되면 그 자리에서 약 1.8초 놀라는 반응을 한 번 재생하며, 도구 실패·중단·연결 끊김·미확인에는 재생하지 않습니다. 오브젝트 반복 연출은 실제 작업 진행률이나 테스트 합격을 뜻하지 않습니다. 시험 합격·실패 반응은 명시적인 `testResult`가 있을 때만 재생하며, Codex 명령 완료 이벤트에 숫자 `exitCode`가 있는 경우에만 브리지가 그 결과를 제공합니다. 원본 프롬프트·명령문·소스 본문은 브리지 이벤트와 Godot로 보내지 않습니다. CLI 래퍼도 최종 답변 본문과 원본 진단 로그를 기본 출력하지 않습니다. 실제 검증 결과와 제한은 [통합 검증 기록](docs/REAL_AGENT_INTEGRATION.md)에 있습니다.

토벌 숲의 첫 훈련 대상은 공격·반응 연출 후 잠시 사라졌다가 3초 뒤 복귀합니다. 캐릭터는 그동안 다른 빈 대상으로 이동하거나 기다립니다. 이는 마을 연출이며 실제 디버깅 성공으로 표시하지 않습니다.

화면 왼쪽의 작은 작업 현황 목록과 캐릭터 위 상태 표시에서 현재 활동을 볼 수 있습니다. 월드에서 캐릭터를 클릭하거나 목록을 누르면 오른쪽 상세 패널이 열립니다. Provider·상태로 목록을 걸러보고 **선택한 캐릭터 따라가기**를 켜면 카메라가 이동합니다. **접기**로 기존 Mock 제어 패널로 돌아갑니다. 실제 계획 단계가 관측된 경우에만 체크리스트와 `확인된 계획 단계 완료` 비율을 표시하고, 계획이 없으면 퍼센트를 표시하지 않습니다. Claude/Codex 세션의 이벤트 타임라인은 세션별 최근 20건을 표시하며, 메모리에는 최대 200건을 보관합니다. 이 세션 기록은 앱 재시작 후 복원되지 않습니다. 브리지가 보내지 않는 작업 제목은 `정보 없음`으로 표시합니다. Mock 이벤트에는 `시뮬레이션` 표시가 붙습니다. Claude/Codex 활동이 이벤트로 확인되면 상세 패널에 활동 근거의 이벤트 종류·Provider·세션 ID를 표시하고, 이벤트에 시각이 있을 때만 관측 시각을 표시합니다. Orca Worker의 `unknown` 활동에는 이 근거를 붙이지 않습니다.

Orca Worker는 공식 작업 기록에서 최근 도구 호출이 확인되면 기존 읽기·편집·테스트·디버깅 행동으로 이동하고, 상세 패널에 제한된 활동 근거를 표시합니다. 기록이 없거나 오래되면 중립 행동으로 돌아갑니다. Orca Worker ID를 Codex/Claude 세션 ID와 연결해 추정하지 않습니다.

`researching`은 숲길의 마롱글라세 채취로 표시합니다([공식 애니메이션 306화 소개](https://mezamashi.media/articles/-/240825)). 숲길의 첫 작업점은 한 번 채집하면 약 25초 동안 다시 자라고, 캐릭터는 다른 빈 작업점으로 이동합니다. 채집물을 한 개 소지해 휴식 때 먹는 흐름은 게임 연출이며, 실제 AI 작업 진행률이나 결과 및 306화에서 확인된 식사 장면을 뜻하지 않습니다.

모니터의 **History** 모드에서는 Bridge가 실제로 관측한 Orca Run·Task·Worker 상태 전환을 Run과 Worker별로 걸러보고 이전/다음 이벤트로 이동할 수 있습니다. 이 기록은 로컬에 저장되어 Bridge와 Godot을 다시 열어도 조회할 수 있습니다. Orca 조회가 끊긴 구간은 공백으로 표시하며 그 사이의 상태 변화는 추정하지 않습니다. 세부 저장 계약과 보존 한도는 [통합 검증 기록](docs/REAL_AGENT_INTEGRATION.md)과 `bridge/orca_history.ts`에 있습니다.

**Mock 세 친구 소셜 데모**에서 세 캐릭터의 인사·화답·모임·응원·축하·휴식을 연속 재생할 수 있습니다. 같은 Orca Run의 Worker가 실제로 캐릭터에 배정된 경우에는 Run 소속만으로 모임을 연출하며, 확인된 성공 결과가 있을 때만 축하합니다. 이 연출은 실제 Worker 간 메시지 교환이나 Provider 활동을 뜻하지 않습니다. 작업·승인 대기·연결 끊김이 우선이며 소셜 동작은 취소됩니다. 실제 동시 Worker GUI 검증 범위는 [통합 검증 기록](docs/REAL_AGENT_INTEGRATION.md)에 있습니다.

**Mock 마을 작업 시연**은 치이카와의 잡초 뽑기, 하치와레의 공부, 우사기의 토벌부터 세 친구의 인사, 하치와레의 시험과 명시적인 Mock 결과·완료 반응, 휴식 복귀까지 이어집니다. 시연 중에는 월드를 가리던 양쪽 패널을 접고 `Esc`로 중단할 수 있으며 종료 후 패널이 돌아옵니다. 화면의 시험 결과와 작업 완료는 시연용 데이터이며 실제 Worker 결과가 아닙니다.

앱은 최대 1440×810 창으로 시작하고 화면에 맞춰 가운데 배치합니다. 휠로 확대·축소하고, 오른쪽 또는 가운데 버튼 드래그로 화면을 이동하며, 왼쪽 아래 미니맵을 클릭하거나 드래그해 위치를 바꿀 수 있습니다. `0`은 배율을 초기화합니다. 저장된 확장 지도를 복원해도 시작 배율 0.85와 조작 안내를 유지합니다. 미니맵은 현재 구역·길·등장한 캐릭터와 확인된 임시 주민 위치, 카메라가 보는 범위를 표시합니다. [시작 화면](docs/images/captures/ui/navigation/village-startup-controls-1440x810.png)과 [기존 900×600 미니맵 검사 화면](docs/images/captures/ui/navigation/chiikawa-minimap-900x600.png)에서 확인할 수 있습니다.

마을 배경과 소품은 인게임 12분 주기로 낮·저녁·밤 색이 천천히 바뀝니다. 캐릭터·말풍선·대시보드·미니맵의 색과 실제 작업 상태는 바뀌지 않습니다. [낮](docs/images/captures/world/lighting/chiikawa-day-night-day-900x600.png)·[저녁](docs/images/captures/world/lighting/chiikawa-day-night-evening-900x600.png)·[밤](docs/images/captures/world/lighting/chiikawa-day-night-night-900x600.png) 화면은 900×600 Godot GUI에서 캡처했습니다.

Godot 창이 포커스를 잃으면 렌더링을 최대 30 FPS로 제한하고, 포커스를 되찾으면 이전 FPS 상한을 복원합니다. 최소화 중에도 Bridge 수신과 Orca Worker 상태 처리는 계속됩니다. 실제 GUI 성능·Live Worker 검증 범위는 [Task 36 절전 모드 기록](docs/TASK36_ECO_MODE.md)에 있습니다.

여러 에이전트가 같은 작업 구역으로 이동할 때는 `mock_agent.gd`의 정체 감지·양보 이동과 `village_world.gd`의 풀밭 외곽 진입 경로를 사용합니다. 마주 오는 캐릭터는 한쪽이 일찍 측면으로 양보해 긴 화면 겹침을 줄입니다. 10명 예약 지점 도착과 3명 교행은 자동 검사를 통과했지만, 교행 초기에 캐릭터 그림이 잠깐 겹칠 수 있습니다. 검사 조건과 전후 GUI 캡처는 [통합 검증 기록](docs/REAL_AGENT_INTEGRATION.md)에 있습니다.

```bash
npm run check --prefix bridge
npm test --prefix bridge
node --test tools/test_launch_local.mjs
godot --headless --path ./godot --script res://tests/test_world.gd
godot --headless --path ./godot --script res://tests/test_organic_village.gd
godot --headless --path ./godot --script res://tests/test_agent_spacing.gd
godot --headless --path ./godot --script res://tests/test_mock_village_demo.gd
godot --headless --path ./godot --script res://tests/test_navigation_diagnostic.gd
godot --headless --path ./godot --script res://tests/test_navigation_contacts.gd
godot --headless --path ./godot --script res://tests/test_navigation_crossing.gd
godot --headless --path ./godot --script res://tests/test_behavior_interactions.gd
godot --headless --path ./godot --script res://tests/test_agent_monitor.gd
godot --headless --path ./godot --script res://tests/test_agent_attention_notice.gd
godot --headless --path ./godot --script res://tests/test_agent_state_highlight.gd
godot --headless --path ./godot --script res://tests/test_agent_keyboard_focus.gd
# 실제 GUI 렌더러에서 900x600 패널 배치를 캡처
godot --path ./godot --script res://tests/test_village_gui.gd
# 브리지를 켠 상태에서만 실행
godot --headless --path ./godot --script res://tests/test_live_bridge.gd
# 실제 Claude/Codex 세션과 동시에 실행할 때
AGENT_TEST_PROVIDER=codex AGENT_TEST_ACTIVITY=testing godot --headless --path ./godot --script res://tests/test_real_agent_flow.gd
# 실제 Claude·Codex 세션을 동시에 실행하면서 Native GUI 화면 저장
godot --path ./godot --script res://tests/test_real_multi_gui.gd
# 실제 Codex 완료 이벤트와 종료 후 휴식 검증
godot --headless --path ./godot --script res://tests/test_real_completion.gd
```

```bash
godot --headless --path ./godot --script res://tests/test_world.gd
```

## 검수 방법

1. **원작 Reference PNG**와 **스프라이트 시트 PNG**를 선택합니다. Reference는 RGBA PNG이고, 시트는 RGBA PNG 512×1024px이어야 합니다. 원본 파일은 읽기만 합니다.
2. 방향 `N, NE, E, SE, S, SW, W, NW`와 0~3 프레임을 고릅니다. 각 프레임은 128×128px입니다. **걷기 재생**은 현재 방향의 4프레임을 반복합니다.
3. 겹침 슬라이더로 시트 투명도를 0~100% 조절합니다. 휠로 확대·축소하고 드래그로 화면을 이동합니다. **시트 X/Y**는 Reference에 대한 시트 위치를 픽셀 단위로 조정합니다.
4. 현재 방향·프레임의 8개 부위마다 `pending`, `pass`, `fix`, `unknown`과 수정 메모를 입력합니다.
5. **공식 원작 자료 존재 확인**과 **수동 검수 승인**을 각각 입력합니다. 자료의 공식 여부는 자동 판정하지 않습니다. 합성 테스트 에셋을 공식 자료로 표시하지 마세요.
6. **검수 JSON 저장/복원**으로 작업을 이어갑니다. JSON에는 파일 경로와 SHA-256 해시가 저장됩니다. 선택된 이미지의 내용이 바뀌면 2초 이내에 `stale`로 표시되고 승인이 취소됩니다. **새 이미지로 검수 재시작**은 기존 부위별 기록을 비운 뒤 현재 이미지 해시를 기준으로 다시 시작합니다.

검수 상태와 메모는 방향·프레임별로 저장됩니다. 이미지 위치 조정 값과 재생 상태는 JSON에 저장하지 않습니다.

## 합성 테스트 에셋

`godot/assets/samples/`의 PNG 세 파일은 원작 이미지가 아닌 합성 캐릭터입니다. 방향마다 색상과 왼쪽 위 짧은 막대의 길이가 다르고, 프레임마다 오른쪽 위 점의 개수와 움직임이 다릅니다.

- `sample_reference.png`: 128×128px 비교용 Reference
- `sample_walk_8dir.png`: 512×1024px, 8방향 × 4프레임
- `invalid_sheet.png`: 128×128px 크기 오류 확인용

필요하면 `godot --headless --path ./godot --script res://tests/generate_assets.gd`로 다시 생성할 수 있습니다.

## 치이카와 정면 검수 준비

사용자가 정면 초안이라고 확인한 800×800px 이미지를 `art/characters/chiikawa/source/front_draft.png`에 원본 그대로 복사했습니다. 요청한 `~/Downloads/front_draft.png`는 없어 첨부본을 사용했습니다. 공식 페이지의 정면 그림은 `references/local/chiikawa/front_official.png`에 로컬 검수용으로 저장했습니다. 출처와 파생 이미지의 구분은 [Reference Catalog](references/chiikawa_reference_catalog.md)를 확인해 주세요.

Krita 호환 `art/characters/chiikawa/review/front_editable.ora`에는 원본, 정렬한 공식 Reference, 비율 가이드, RGBA 작업본, 빈 수정 레이어가 따로 들어 있습니다. 초안의 열린 외곽선 때문에 자동 배경 제거는 내부 형태까지 지워져 적용하지 않았으며 작업본은 흰 배경과 원래 형태를 유지합니다. Inspector에서는 `front_official_inspector.png`를 **원작 Reference PNG**, `front_inspector_sheet.png`를 **스프라이트 시트 PNG**로 열고 방향 `S`, 프레임 `0`을 선택합니다. 나머지 칸은 비어 있는 검수 전용 시트입니다.

정면 외형을 실제로 다시 그린 작업 후보는 `art/characters/chiikawa/review/front_corrected_v1.png`입니다. 양팔을 내린 중립 정면 자세로 만들었으며, `front_corrected_v1.ora`에는 수정된 래스터 레이어와 보존된 원본 레이어가 따로 있습니다. `front_before_after.png`에서 전후를 비교하고 `front_correction_report.json`에서 미해결 고증 문제를 확인할 수 있습니다. Inspector에서 이 후보를 보려면 기존 Reference와 `front_corrected_v1_inspector_sheet.png`를 열고 `S:0`을 선택합니다. 정면 자세의 공식 승인과 Krita GUI 확인은 아직 하지 않았습니다.

v2 정면 후보는 `front_corrected_v2.png`이며, 게임용 배경 제거본은 `front_corrected_v2_transparent.png`입니다. v1 비율을 바탕으로 귀·외곽선·얼굴·팔·발을 직접 벡터 경로로 다시 그렸고 이미지 생성 AI는 사용하지 않았습니다. `front_corrected_v2.ora`에는 Body Outline, Ears, Face, Arms, Legs, Blush의 실제 픽셀 레이어와 숨긴 공식 Reference·원본 초안이 있습니다. `front_v1_v2_comparison.png`와 `front_correction_v2_report.json`에서 변경점과 미승인 항목을 확인할 수 있습니다. Inspector에서는 기존 Reference와 `front_corrected_v2_inspector_sheet.png`를 열어 `S:0`만 확인합니다. 다른 31칸은 의도적으로 비어 있습니다. Krita와 Godot GUI에서의 실제 화면 확인은 아직 하지 않았습니다.

현재 정면 기준 모델은 v1입니다. 확대 검수에서 v3의 열린 귀 선은 수평 절단면과 픽셀 흔적이 보여 해당 부분을 v1 픽셀로 되돌렸습니다. 현재 `front_corrected_v3.png`에는 외곽선 바깥쪽 일부를 1px 줄인 차이만 있으며, 이를 검증된 개선으로 채택하지 않았습니다. v1 디자인을 바꾸지 않고 배경 알파만 분리한 게임용 파생본은 `front_corrected_v1_transparent.png`, Inspector용 시트는 `front_corrected_v1_transparent_inspector_sheet.png`, 실제 크기 미리보기는 `front_corrected_v1_128_preview.png`입니다. 두 시트 모두 S:0만 채워져 있습니다. `front_v1_v2_v3_comparison.png`는 왼쪽부터 v1·v2·v3 순서이고, 상세 검수 결과는 `front_correction_v3_report.json`에 있습니다. Krita 5.3.4.1에서 v1 ORA의 이미지와 레이어 표시, 공식 참고 PNG의 표시를 확인했습니다. 원작 고증 승인은 보류 중입니다.

## 자동 검증

```bash
godot --headless --path ./godot --editor --quit
godot --headless --path ./godot --script res://tests/test_canon.gd
godot --headless --path ./godot --quit-after 1
```

테스트는 이미지 로딩·유효성 검사, 32프레임 추출, JSON 저장·복원, 파일 내용 해시 변경, 비교 텍스처 생성, 방향·프레임 선택, 프레임 반복, 부위별 상태·메모 입력을 검사합니다. GUI에서 확인할 사항은 [수동 검증 목록](docs/manual-verification.md)에 기록했습니다.

## 에셋 제작 경계

[Asset Architecture v0.3](docs/ASSET_ARCHITECTURE.md)에 제작·원작 근거·Inspector 검수·에셋 빌드·Godot 런타임의 데이터 흐름을 정리했습니다. 검수 JSON v1 형식은 유지하며, 배포 권한은 별도 캐릭터 manifest에서 관리합니다. 다음 명령으로 검증합니다.

```bash
godot --headless --path ./godot --script "$PWD/tools/asset_pipeline/validate.gd" -- \
  /absolute/path/character.json /absolute/path/animation.json /absolute/path/review.json
godot --headless --path ./godot --script "$PWD/tools/asset_pipeline/test_asset_pipeline.gd"
godot --headless --path ./godot --script "$PWD/tools/asset_pipeline/test_build.gd"
```

8방향 기준 PNG와 32개 걷기 프레임을 준비하면 [입력 예시](art/chiikawa/source.example.json)를 `art/chiikawa/source.json`으로 복사해 경로·기준 이미지 해시·수동 승인 여부를 채웁니다. 아래 빌드는 먼저 `godot/assets/candidates/<character_id>/`에 시트·미리보기·SpriteFrames를 만듭니다. 기존 Inspector 검수와 별도 배포 권한까지 통과해야 `generated/`에 등록합니다. 합성 에셋 테스트는 후보 생성만 검증하며 원작 승인으로 취급하지 않습니다.

```bash
godot --headless --path ./godot --script ../tools/asset_pipeline/build.gd -- art/chiikawa/source.json
```

## 구조

- `godot/scenes/`: 실행 가능한 Main Scene
- `godot/addons/character_canon_inspector/`: 독립 EditorPlugin, 비교 뷰어, 검수 데이터
- `godot/assets/samples/`: 합성 테스트 PNG
- `godot/tests/`: 에셋 생성 및 Headless 테스트
- `contracts/schemas/`: 제작·애니메이션·검수 JSON 계약
- `art/`, `references/`, `reviews/`: 제작 원본, 출처 메타데이터, 검수 기록
- `tools/asset_pipeline/`: PNG 빌더와 승인 전 자동 검증기
- `godot/assets/candidates/`: 검수 전 시트·SpriteFrames·걷기 미리보기
- `godot/assets/generated/`: 승인된 런타임 에셋 배치 위치
- `bridge/`: Claude 훅·Codex 로컬 기록 감시·관리형 CLI 이벤트 정규화, 세션 상태, 로컬 인증 WebSocket

플러그인 구현은 Godot 공식 [메인 화면 플러그인 가이드](https://docs.godotengine.org/en/stable/tutorials/plugins/editor/making_main_screen_plugins.html)의 API를 따릅니다.
