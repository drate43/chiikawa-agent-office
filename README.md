# Chiikawa Agent Office V2

치이카와와 이웃들이 사는 마을을 지켜보면서 **Codex와 Claude Code의 작업 상태**도 확인할 수 있는 macOS용 방치형 게임입니다. 작업 세션이 시작되면 주민 한 명이 그 일을 맡습니다. 여러 세션이 동시에 진행되면 각자 다른 자리에서 일합니다. 연결된 세션이 없어도 여덟 주민과 세 명의 모브가 각자의 하루를 보냅니다.

![V2 마을의 상단 메뉴와 미니맵, 하단의 소품과 관람 버튼](docs/evidence/v2_village_ui.png)

*1차 테스트판에서 임시 저장으로 실행한 화면입니다. 실제 작업 세션은 연결하지 않았습니다.*

## 마을에서 보내는 하루

- **주민과 친구들** · 치이카와, 하치와레, 우사기, 모몽가, 쿠리만쥬, 랏코, 시사, 카니가 함께 삽니다. 하치와레가 친구들을 초대하면 세 친구가 풀밭에 모여 연주를 즐깁니다.
- **일감과 외출** · 풀뽑기, 채집, 스티커 붙이기, 토벌을 마친 주민이 창구에서 보수를 받습니다. 랏코가 차를 타고 떠나거나 카니가 헌책방을 지키는 모습도 만날 수 있습니다.
- **생활 일기와 앨범** · 자리를 비운 동안의 소식을 확인하고, 앨범에서 주민의 몸짓이나 고블린과 만난 장면을 다시 봅니다. 모은 재료로 소품을 배치하거나 그늘막과 정원을 가꿀 수 있습니다.

[세 친구의 기타 연주](docs/evidence/v2_routines_20261214/guitar.mp4) · [쿠리만쥬의 한잔](docs/evidence/v2_routines_20261214/kurimanju-stump.mp4) · [랏코의 드라이브](docs/evidence/v2_routines_20261214/drive.mp4) · [토벌 출발](docs/evidence/v2_routines_20261214/flight.mp4) · [몬스터 조우](docs/evidence/v2_routines_20261214/scout.mp4)

## 시작하기

**1차 테스트판**은 Apple Silicon Mac에서 확인했습니다. 테스트용 ZIP을 받은 경우 압축을 풀고 `Chiikawa Agent Office V2.app`을 여세요. 기존 개발판과 같은 마을 저장을 사용하므로 한 번에 하나만 실행합니다. 이 빌드는 로컬 서명만 적용한 개발판이며, 공개 배포용 앱은 아직 제공하지 않습니다.

### 소스에서 V2 실행하기

Godot 4.7.2가 필요합니다. 터미널에서 `godot` 명령을 사용할 수 있어야 합니다. 세션 연동에는 Node.js 24 이상과 npm도 필요합니다.

```sh
git clone --branch v2/idle-village --single-branch https://github.com/drate43/chiikawa-agent-office.git
cd chiikawa-agent-office
godot --headless --path godot --editor --import
npm ci --prefix bridge
sh tools/run_idle_mvp.command
```

처음 한 번만 그림과 스크립트를 가져오고 의존성을 설치합니다. 다음부터는 `sh tools/run_idle_mvp.command`만 실행하면 됩니다. Godot 에디터의 기본 씬은 구버전입니다. **마을만 실행**하려면 가져오기 후 다음 명령으로 V2 씬을 직접 여세요. 이때 Node.js나 세션 연동은 필요하지 않습니다.

```sh
godot --path godot res://scenes/idle_village.tscn
```

### 화면 조작

| 조작 | 동작 |
| --- | --- |
| 지도 또는 미니맵 드래그 | 원하는 장소로 이동합니다. |
| 마우스 휠 | 마을을 확대하거나 축소합니다. |
| 주민 클릭 | 현재 행동과 배정된 작업 상태를 확인합니다. |
| `H` | 관람 모드와 꾸미기 모드를 전환합니다. |
| `F1` / `F2` | 도움말 또는 이동·대기 상태를 확인합니다. |

마을 진행 상황은 Godot 사용자 데이터 폴더의 `idle_village_v2.json`에 저장됩니다. macOS에서는 Finder의 **이동 → 폴더로 이동**에서 아래 경로를 열 수 있습니다.

```text
~/Library/Application Support/Godot/app_userdata/Chiikawa Agent Office/
```

## 작업 세션과 주민 AI

**AI 세션**을 누르면 [세션별 담당 주민](docs/evidence/v2_session_work.png)과 작업 상태를 볼 수 있습니다. 목록에서 세션을 선택하고 **따라가기**를 누르면 담당 주민에게 이동합니다. 입력이나 승인을 기다릴 때도 담당 주민은 바뀌지 않습니다.

작업 세션은 로컬 Bridge가 `127.0.0.1:8765`에서 연결합니다. 마을 상단에는 진행 중인 세션 수와 응답이 필요한 건수가 표시됩니다. 기본 실행기는 이 Mac의 Codex·Claude Code 로그를 관찰합니다. 게임 화면에는 대화 원문을 표시하지 않습니다. 로그 관찰을 끄려면 실행 전에 해당 환경 변수를 지정하세요.

```sh
CHIIKAWA_CODEX_LOGS=0 CHIIKAWA_CLAUDE_LOGS=0 sh tools/run_idle_mvp.command
```

Orca 프로젝트 지정, 포트와 연결 상태는 [세션 연결 안내](docs/IDLE_LIVE_SESSION_INTEGRATION.md)에서 확인할 수 있습니다.

**주민 AI**는 별도의 선택 기능입니다. Apple Silicon Mac에 `uv`가 설치되어 있으면 아래 명령으로 Qwen3-0.6B 4비트 모델과 실행 환경을 한 번 내려받습니다. 앱을 다시 열면 같은 로컬 모델을 사용합니다.

```sh
bash tools/setup_resident_qwen.sh
```

여덟 주민은 [각자의 성격과 최근 행동](godot/scripts/idle_game/resident_habits/)을 바탕으로 외출할 곳, 현장에서 할 동작, [친구와 나눌 대화](docs/V2_RELATIONSHIP_SOURCES.md)를 고릅니다. 예를 들어 같은 밤에도 집에 들어간 주민은 잠들거나 깨어 쉴 수 있습니다. 길에서는 눕지 않습니다.

설정에서 **Qwen**에 포인터를 올리면 이번 실행에서 실제로 적용한 개인 동작, 만남, 랏코의 이동 수단 선택 횟수를 확인할 수 있습니다. 게임이 현재 위치에서 가능한 행동을 추리고, 로컬 모델이 그중 하나를 고릅니다. 이동, 충돌 처리, 약속된 이벤트 순서와 작업 세션의 전환은 게임이 맡습니다. 모델을 끄거나 응답이 늦으면 [마을 규칙](docs/MODULES.md#로컬-주민-ai)으로 이어갑니다.

## 개발과 검증

| 위치 | 역할 |
| --- | --- |
| [V2 시작 씬](godot/scenes/idle_village.tscn) · [게임 로직](godot/scripts/idle_game) | 주민 활동, 동선, 초대, 일감, 카메라와 저장을 처리합니다. |
| [마을 데이터](godot/data/idle_game) | 주민, 공간, 친구 관계와 돌발 사건을 정의합니다. |
| [Bridge](bridge) · [로컬 Qwen](tools/resident_qwen.py) | 작업 상태를 전달하고 주민의 다음 행동을 선택합니다. |
| [캐릭터 제작](art/characters) · [에셋 파이프라인](tools/asset_pipeline) | Blender 모델을 방향별 스프라이트와 행동 클립으로 만듭니다. |

```sh
bash tools/run_headless_tests.sh idle-engine
node --test tools/test_build_standalone_app.mjs tools/test_launch_local.mjs
node tools/test_idle_live_bridge_e2e.mjs
node tools/test_idle_provider_ingestion_e2e.mjs
```

세션 통합 검사는 임시 저장과 합성 세션을 사용합니다. [macOS 빌드 안내](tools/STANDALONE_APP.md)에서 Node.js를 포함한 로컬 앱 제작 방법과 정식 배포 승인 조건을 확인하세요.

## 제작 기록

- [개발 현황](docs/ROADMAP.md) · [모듈 구조](docs/MODULES.md) · [Blender 작업 흐름](docs/BLENDER_ASSET_PIPELINE.md)
- [마을과 장소](docs/VILLAGE_CANON_RESEARCH.md) · [주민 관계](docs/V2_RELATIONSHIP_SOURCES.md) · [표정과 행동](docs/V2_RESIDENT_EXPRESSION_REFERENCES.md)

개인이 개발하는 비공식 팬 프로젝트입니다. 일부 동선과 사건은 게임을 위해 구성했습니다. 현재 로컬 테스트에 쓰이는 후보 에셋의 승인 상태는 [에셋 관리 기준](docs/ASSET_ARCHITECTURE.md)을 따릅니다.
