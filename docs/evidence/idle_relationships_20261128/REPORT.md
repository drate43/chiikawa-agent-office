# 주민 관계에 따른 동행과 사건

2026-11-28, Godot 4.7.2. 친구 방문·탐험 인사·산책·공부·토벌 훈련에서 같은 주민이라도 활동에 따라 상대가 달라진다. 공유 파일은 [통합 패치](integrate.patch)로 전달한다. 아래 실행 결과는 이 패치를 적용한 격리 프로젝트에서 얻었다. 런타임 에셋은 원래 프로젝트의 파일을 심볼릭 링크로 참조했다.

## 관계의 근거

| 관계 | 공식 자료에서 확인한 범위 | V2에서 정한 행동 |
| --- | --- | --- |
| 치이카와와 하치와레 | 두 캐릭터는 친한 친구이고, 107화에서 함께 시험 공부를 한다. [캐릭터 소개](https://www.chiikawaofficial.com/characters) · [후지TV FOD 107화](https://fod.fujitv.co.jp/title/5j00/5j00110106) | 친구 방문·인사·아침 산책 후보, 쉬는 시간에 함께 문제를 보는 짝 |
| 치이카와와 우사기 | 공식 소개에서 우사기를 치이카와의 친한 친구로 명시한다. [캐릭터 소개](https://www.chiikawaofficial.com/characters) | 친구 방문·인사·아침 산책 후보 |
| 헌책방 주인(카니)과 모몽가 | 두 캐릭터는 친구이고, 모몽가가 게 머리띠를 선물했다. [캐릭터 소개](https://www.chiikawaofficial.com/characters) | 친구 방문·인사·아침 산책 후보 |
| 쿠리만쥬와 시사 | 336화에서 쿠리만쥬가 시사의 공부를 가르친다. [후지TV 336화](https://mezamashi.media/articles/-/284925) | 시사가 문제를 보다가 쿠리만쥬의 도움을 받는 장면과 탐험 인사 |
| 라코와 하치와레 | 249화에 함께 찻집에 가고 332화에 훈련을 시작한다. [후지TV 249화](https://mezamashi.media/articles/-/125505) · [후지TV 332화](https://mezamashi.media/articles/-/278785) | 방문 후보와 기존 X12 발걸음 연습에서의 동행 선호 |

확인 범위는 공식 캐릭터 소개와 회차 줄거리다. 작업일 현재 공식 사이트에는 107~110화 리바이벌 공지가 있고, 방송사의 최신 신규 회차는 9월 29일의 382화다. 장소 배치, 거리, 시간, 대사와 선호 수치는 V2 창작이다. [애니메이션 공식 사이트](https://www.anime-chiikawa.jp/) · [후지TV 382화](https://mezamashi.media/articles/-/351941)

## 마을에서 달라지는 점

- **방문.** 기존 ‘친구를 찾아요’ 행동이 가까운 후보 중 해당 관계를 48px만큼 더 가깝게 평가한다. 하치와레는 직전에 함께한 라코보다 다른 가까운 주민을 우선할 수 있다. 공동 방문을 마쳐야 기존 최근 동행 기록이 갱신된다. 새 친구 방문은 밤, 비, 급한 식사·휴식, AI 요청·반환 중, 수행 중인 일감과 충돌하면 시작을 미룬다.
- **인사.** 같은 탐험 구역에서 96px 안에 있는 적합한 주민을 살피고, 아는 상대에게 24px의 선호를 준다. 기존 45초 인사 제한, 실제 접근과 상호 인사 판정을 사용한다.
- **산책 R02.** 맑은 아침, 산책·휴식 장소에서 가까이 멈춘 친구 둘이 같은 방향으로 36px씩 걷고 각자의 생활 선택으로 돌아간다. 하루 1회, 재시도 대기 1,050초다. 테스트는 초원의 카니·모몽가 양쪽 이동과 명령 완료를 확인했다. [네이티브 산책 화면](walk.png)
- **공부 R01.** 맑은 낮, 쉬고 있는 치이카와 곁에는 하치와레가, 시사 곁에는 쿠리만쥬가 있어야 시작된다. 실제 공부 클립과 상대별 대사를 사용한다. 하루 1회, 재시도 대기 1,200초다. [네이티브 공부 화면](study.png)
- **토벌 훈련 X12.** 라코가 기존 훈련 후보 중 같은 조건이면 하치와레를 고른다. 최근 사건에 더 많이 참가했거나 직전 동행이면 다른 후배에게 차례가 간다. 토벌장 접근·양보·도착·복귀는 기존 X12 실행기를 따른다.

관계별 활동은 [관계 데이터](../../../godot/data/idle_game/resident_relationships.json)에, 새 사건의 장소·시간·행동과 반복 제한은 [사건 정의](../../../godot/data/idle_game/relationship_world_events.json)에 있다. 구체적인 짝에 대한 기록이 없는 주민도 일반 만남에 계속 참여한다.

## 실행 검증

| 실행 | 결과 |
| --- | --- |
| 독립 Bridge + 실제 Claude stdin 훅 + Godot WebSocket | 75/75. 합성 PreToolUse(Edit)와 Stop을 각 1회 수신했다. 진행 중인 공부가 취소되고, 치이카와가 현재 위치에서 업무 자리 (1030, 420)까지 걸었다. 종료 후 배역을 반환하고 새 생활 목적지로 20px 넘게 이동했다. 중단 건의 일기·재료·앨범 증가량은 0이다. [실행 로그](bridge.log) |
| macOS 네이티브 창, 지정된 후보와 시간 | 74/74. 공부 두 짝과 산책 한 짝이 실제 어댑터 명령을 끝내고 관찰된 각 장면의 일기가 한 건씩 기록됐다. 이 실행의 업무 화면은 격리 Codex 세션 레코드를 앱의 실제 세션 신호에 주입해 촬영했다. [실행 로그](native.log) · [업무 화면](work.png) |
| 기존 인접 회귀 | 10/10 스크립트가 종료 코드 0. 동행 선택, 인사 반복 제한, 배역 분산, 최근 동행 재회, 토벌 훈련, 동행 중 작업, 탐험 관찰, 실내 복귀, 3인 짝 자리, 기본 생활 루프를 포함한다. [회귀 로그](regression.log) |

위 검사는 실제 장면·실제 걸음·쿨다운·부적합한 후보의 배제를 재현하기 위해 시작 상태를 지정했다. 자연 플레이에서의 발생 빈도와 유료 모델 로그인 세션은 검증 범위 밖이다. 산책 화면에서는 기존 지명이 모몽가에 일부 겹친다.

## 통합과 재현

기존 작업 트리에는 규칙 3개, 전용 JSON 2개, 검사 2개와 이 보고서의 증거 파일을 작성했다. 공유 월드의 카탈로그·관측·후보 연결, 확장 카탈로그의 X12 필드 한 줄, 로컬 앱의 새 JSON 포함 목록 두 줄은 패치에 들어 있다. 총괄 작업 트리에서 다음 순서로 적용·재현할 수 있다.

```sh
git apply --check docs/evidence/idle_relationships_20261128/integrate.patch
git apply docs/evidence/idle_relationships_20261128/integrate.patch
godot --headless --path godot --script res://tests/test_idle_resident_relationships.gd
python3 tools/test_idle_relationship_bridge.py
```

게임 규칙 파일은 [주민 선택](../../../godot/scripts/rules/idle_resident_rules.gd), [탐험 인사](../../../godot/scripts/rules/idle_exploration_choice_rules.gd), [사건 배역](../../../godot/scripts/rules/idle_world_event_rules.gd)이다. 검사 진입점은 [Godot 월드 검사](../../../godot/tests/test_idle_resident_relationships.gd)와 [격리 Bridge 검사](../../../tools/test_idle_relationship_bridge.py)다.
