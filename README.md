# Chiikawa Agent Office V2

치이카와와 이웃들이 각자의 생활을 이어 가고, 로컬 AI 세션에 일이 생기면 마을 주민이 그 상태를 보여 주는 macOS용 방치형 게임입니다. AI를 연결하지 않아도 주민 8명이 식사·휴식·산책·일감을 스스로 고릅니다.

## 시작하기

**필수:** Godot 4.7.2. Claude Code·Codex 또는 Orca 연결에는 Node.js 24 이상도 필요합니다. 터미널에서 `godot`, `node`, `npm` 명령을 사용할 수 있어야 합니다.

### 마을만 실행

```sh
godot --headless --path godot --editor --import
godot --path godot res://scenes/idle_village.tscn
```

첫 명령은 새로 받은 프로젝트의 그림과 스크립트를 가져옵니다. 마을 저장은 Godot 사용자 데이터 디렉터리에 보관합니다.

### AI 세션과 함께 실행

```sh
npm ci --prefix bridge
sh tools/run_idle_mvp.command
```

로컬 실행기가 Bridge와 V2 마을을 시작합니다. 기본 연결 주소는 `127.0.0.1:8765`입니다. 상단의 실제 세션 목록에서 연결된 세션, 승인·입력 대기 여부와 최근 이벤트를 볼 수 있습니다. 배정된 주민을 누르면 Provider와 관측한 작업 상태가 표시됩니다. 원문 입력·출력은 세션 화면에 표시하지 않습니다.

- Codex·Claude 기록 관찰은 각각 `CHIIKAWA_CODEX_LOGS=0`, `CHIIKAWA_CLAUDE_LOGS=0`으로 끌 수 있습니다.
- Orca에서 감시할 프로젝트 지정, 포트 격리, 연결 상태와 활동 매핑은 [AI 세션 연결 안내](docs/IDLE_LIVE_SESSION_INTEGRATION.md)를 참고하세요.

## 마을에서 볼 수 있는 것

- **자율 생활** 주민마다 선호하는 장소와 생활 패턴이 다릅니다. 광장·숲·강변을 돌아다니다 다른 주민을 만나거나, 비가 오면 대피하고 밤에는 쉬러 갑니다.
- **일감과 사건** 주민이 표를 골라 풀뽑기, 채집, 스티커 붙이기 또는 토벌을 합니다. 일을 마치고 창구에 보고하면 재료를 받습니다. 토벌 조우·시장 방문·강변 사건 등 관찰한 장면은 생활 일기에서 볼 수 있습니다.
- **가게와 생활 공간** 포셰트 잠옷 노점, 라멘집 로우, 노동 창구, 헌책방과 주민 집이 있습니다. 배경과 시설의 참고 장면은 [마을 고증 기록](docs/VILLAGE_CANON_RESEARCH.md)에 정리했습니다.
- **관람과 꾸미기** 지도나 미니맵을 드래그해 이동하고 휠로 확대하거나 축소할 수 있습니다. `H`로 관람 모드를 전환합니다. 모은 재료로 소품을 구입하고 공동 그늘막과 정원을 가꿀 수 있습니다.

AI 세션이 연결되면 주민이 활동에 맞는 자리로 이동하고 상태를 말풍선에 표시합니다. 입력 대기·승인 대기·실패·연결 단절을 구분하며, 방문이나 작업이 끝나면 마을 생활로 복귀합니다. 실제 세션 연출과 마을 재료·진행은 별도로 저장합니다.

## 개발과 검증

```sh
bash tools/run_headless_tests.sh idle-engine
node tools/test_idle_live_bridge_e2e.mjs
node tools/test_idle_provider_ingestion_e2e.mjs
```

Bridge 통합 검사는 임시 저장, 합성 세션과 로컬 포트를 사용합니다. 게임 씬은 `godot/scenes/idle_village.tscn`, 주민·지도 데이터는 `godot/data/idle_game/`에 있습니다.

- [로드맵](docs/ROADMAP.md)
- [모듈과 실행 경계](docs/MODULES.md)
- [Blender 스프라이트 제작과 Godot 검증](docs/BLENDER_ASSET_PIPELINE.md)
- [패키징과 배포 승인 조건](tools/STANDALONE_APP.md)

현재 브랜치는 로컬 개발용 V2입니다. 런타임 그림은 로컬 후보를 포함하며, 공개 배포에는 승인 에셋과 배포 검증이 필요합니다.
