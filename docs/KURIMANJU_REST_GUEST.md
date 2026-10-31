# 쿠리만쥬 휴식 공간 게스트 검증

2026-10-25, macOS Apple M4 Pro와 Godot 4.7.2에서 확인했습니다. 컵을 든 정면 후보의 근거는 [원본·해시·미승인 사유](../art/characters/kurimanju/front_source_20261025.md)에서 볼 수 있어요.

배치는 [`guest_visitors.gd`의 `setup_rest_guest()`](../godot/scripts/guest_visitors.gd)가 담당합니다. 별도 행동 스크립트 없이 하나의 `Node2D` 게스트와 원본 `Sprite2D`를 사용하며, 표지는 `로컬 PoC 게스트 · 미승인`으로 표시합니다. 위치·발 기준점·이미지 경로는 해당 함수가 원본입니다. 게스트의 구역 내 위치는 고정되며, 표시 중에는 스프라이트 전체만 아주 작게 상하로 움직여요. 후보 이미지가 없거나 로드되지 않으면 게스트를 생성하지 않습니다. 이미지 재생성·재작화·걷기·깜박임·완료 연출은 추가하지 않았습니다.

## 게임 시간에 따른 방문

게임 시간은 기존 [`village_day_night.gd`](../godot/scripts/village_day_night.gd)의 `phase`만 읽습니다. 실제 Worker 상태나 시계와 연결하지 않아요. 방문 시작·종료 위상과 페이드 길이의 기본값은 [`guest_visitors.gd`](../godot/scripts/guest_visitors.gd)의 `rest_guest_start_phase`, `rest_guest_end_phase`, `rest_guest_fade_seconds`가 원본이며 Inspector에서 조정할 수 있습니다.

기본 방문은 저녁부터 밤 초반까지 이어집니다. 현재 위상에서 투명도를 직접 계산하여 처음과 끝을 부드럽게 처리하고, 구간 밖에서는 표지까지 숨겨요. 시작 위상이 종료 위상보다 크면 자정을 통과하는 구간으로 해석하며, 두 값이 같으면 방문하지 않습니다. 페이드는 방문 구간의 절반을 넘지 않도록 제한합니다.

`_update_rest_guest()`가 표시와 원본 스프라이트 전체의 작은 움직임을 담당합니다. 게임 시간이 멈추면 움직임도 멈추며, 큰 시간 점프에서는 도착한 위상에 맞춰 곧바로 표시를 결정해요. 따라서 건너뛴 방문을 뒤늦게 재생하지 않습니다. 게스트 노드는 생성 후 재사용하고 장면과 함께 해제하며, 재호출이나 빠른 위상 변경에서 추가 생성하지 않습니다.

## 수명 주기 검증과 GUI 증거

2026-10-25, Godot 4.7.2에서 아래 명령이 모두 종료 코드 0으로 통과했습니다.

```bash
godot --headless --path ./godot --script res://tests/test_rest_guest.gd
godot --headless --path ./godot --script res://tests/test_idle_rest.gd
godot --headless --path ./godot --script res://tests/test_village_day_night.gd
godot --path ./godot --script res://tests/test_rest_guest.gd
```

확장한 `test_rest_guest.gd`는 초기 낮/방문 중 위상, 진입·퇴장 페이드 중간값, 다음 주기 재등장, 자정 통과 설정, 빠른 전환과 반복 초기화, 0/큰 delta, 장면 재시작, 후보 누락을 확인합니다. 원본 픽셀·배율·작은 움직임 범위, 세 에이전트 슬롯, 기존 휴식 예약, 모니터 미등록 검사도 유지했어요. 기존 `test_idle_rest.gd`와 `test_village_day_night.gd`도 함께 통과했습니다.

실제 GUI는 Apple M4 Pro의 OpenGL 4.1 Metal Compatibility 렌더러에서 실행했습니다. 아래 세 화면을 직접 열어 휴식 공간의 등장과 퇴장을 확인했어요. 캡처는 저장소 밖 임시 경로에 있으며 새 이미지를 에셋으로 추가하지 않았습니다.

| 단계 | 게임 위상 | GUI 캡처 |
| --- | --- | --- |
| 등장 전 | 0.50 | [before](images/captures/characters/kurimanju/kurimanju-lifecycle-before.png) |
| 휴식 중 | 0.60 | [visible](images/captures/characters/kurimanju/kurimanju-lifecycle-visible.png) |
| 퇴장 후 | 0.90 | [after](images/captures/characters/kurimanju/kurimanju-lifecycle-after.png) |

아래 기존 화면과 이후 실행 기록은 시간대 방문을 추가하기 전의 고정 게스트 검증 기록입니다. 이번 GUI는 위 세 캡처이며, 기존 `kurimanju-rest-guest.png`는 그대로 유지했어요.

## 실제 Godot 렌더 화면

![1280×720, 배율 1.0의 쿠리만쥬 휴식 공간 게스트](images/captures/characters/kurimanju/kurimanju-rest-guest.png)

위 화면은 OpenGL 4.1 Metal Compatibility 렌더러에서 캡처했습니다. 상단의 `GUI 테스트 fixture · Mock 세 친구 / Live 세션 없음`과 게스트 표지로 테스트 화면의 성격을 구분합니다. GUI 테스트만 휴식 공간으로 카메라를 옮기며, 앱의 기본 카메라 동작은 변경하지 않았어요.

## 실행한 검증

프로젝트 루트에서 아래 명령을 실행했습니다. `test_navigation_contacts.gd`를 제외한 게임 검증은 종료 코드 0으로 통과했어요.

```bash
godot --headless --editor --path ./godot --import
godot --headless --path ./godot --script res://tests/test_rest_guest.gd
godot --path ./godot --script res://tests/test_rest_guest.gd
godot --headless --path ./godot --script res://tests/test_kurimanju_front_preview.gd
godot --headless --path ./godot --script res://tests/test_idle_rest.gd
godot --headless --path ./godot --script res://tests/test_character_cast.gd
godot --headless --path ./godot --script res://tests/test_world.gd
godot --headless --path ./godot --script res://tests/test_village_life.gd
godot --headless --path ./godot --script res://tests/test_agent_monitor.gd
godot --headless --path ./godot --script res://tests/test_navigation_contacts.gd
godot --headless --path ./godot --script /private/tmp/chiikawa-navigation-without-guest.gd
```

[`test_rest_guest.gd`](../godot/tests/test_rest_guest.gd)는 다음 조건을 확인합니다.

- 후보 SHA-256과 런타임 RGBA 바이트의 일치, 원래 배율과 발 기준점을 확인합니다.
- 게스트가 휴식 구역 안에 고정되며 기존 휴식 지점을 소비하지 않는지 확인합니다.
- 캐릭터·컨트롤러·에이전트 키가 각각 3개인지 확인합니다.
- 게스트를 클릭해도 에이전트 모니터가 열리지 않는지 확인합니다.
- 모니터와 히스토리에 기존 Mock 3개만 있으며 Live·Worker·완료 기록을 만들지 않는지 확인합니다.

첫 실행은 아직 가져오지 않은 PNG의 `preload`에서 실패했습니다. 가져오기 후에도 텍스처 데이터가 원본 PNG 바이트와 달라, 기존 정면 비교 테스트처럼 디스크 이미지를 직접 읽어 `ImageTexture`로 표시하도록 바꿨어요. 최종 테스트에서는 원본 파일과 런타임 이미지의 RGBA 바이트가 일치했습니다.

## 검증 범위와 제한

기존 휴식 테스트는 세 캐릭터의 실제 경로 도착·예약·휴식·승인 대기·보수 수령 분리를 확인했습니다. 월드 테스트는 8방향 이동과 독립 경로를, 모니터 테스트는 기존 클릭·Follow·이벤트·연결 상태 동작을 확인했습니다. GUI 캡처는 Mock fixture이며 실제 Live 세션이나 Agent Bridge 통신을 연결한 검증은 아닙니다.

추가로 실행한 10명 경로 테스트는 `Agent 1 missed its reserved work slot`으로 종료 코드 1을 반환했습니다. 같은 테스트를 임시 파일로 복사해 초기화 직후 `KurimanjuGuest`를 제거한 대조 실행에서도 같은 오류가 나왔어요. 위 `/private/tmp/chiikawa-navigation-without-guest.gd`는 이 대조용 파일이며 저장소에 추가하지 않았습니다. 게스트가 없는 조건에서도 재현됐으므로 이번 작업에서 기존 경로 로직을 고치지는 않았어요.

후보는 `assets/candidates/`에 유지했습니다. `assets/generated/`나 배포 승인 기록은 변경하지 않았으며, 릴리스 빌드·배포 권한·걷기 원화 검수는 이번 범위에 포함하지 않았어요. Godot 가져오기 과정에서 후보 PNG의 `.import` 메타데이터와 새 테스트의 `.gd.uid`가 자동 생성됐습니다.
