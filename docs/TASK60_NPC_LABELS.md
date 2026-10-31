# Task60: 방문객 이름표와 만남 대사 겹침

모몽가와 쿠리만쥬 이름표의 긴 첫 줄이 서로 겹쳤고, 만남 중 치이카와 이름표도 같은 영역에 들어왔습니다. 기존 `Label`을 재사용해 방문객 첫 줄을 이름만 남기고, 인사·화답 대사와 실제 화면 경계가 겹치는 이름표·상태표만 잠시 숨깁니다.

배치와 복원 처리의 원본은 [guest_visitors.gd](../godot/scripts/guest_visitors.gd)의 `create_rest_guest`, `update_momonga_speech_labels`, `end_momonga_encounter`입니다. 대사 없는 상태에서는 폰트가 계산한 최소 크기로 두 방문객 이름표를 가운데 정렬해요. 만남 종료·작업 취소·방문객 제거 때 숨겼던 라벨과 기존 소셜 대사 배치를 복원합니다. 원래 숨겨져 있던 라벨은 표시하지 않으며, 대사는 화면 가장자리 안쪽으로 제한해요.

## 실제 GUI 증거

2026-10-25, Godot 4.7.2 stable / macOS Apple M4 Pro / OpenGL Compatibility의 실제 900×600 창에서 실행했습니다. 수정 전에도 기존 만남 테스트를 GUI로 실행해 같은 겹침을 재현했어요. 아래 화면은 원본 에셋을 편집한 이미지가 아니라 실제 렌더 결과입니다.

[수정 전 인사](images/captures/ui/labels/task60-before-greet.png) · [수정 전 화답](images/captures/ui/labels/task60-before-reply.png)

| 배율 | 보기 | 인사 | 화답 | 종료 후 이름표 |
| --- | --- | --- | --- | --- |
| 0.8 | H | [인사](images/captures/ui/labels/task60-z0_8-H-greet.png) | [화답](images/captures/ui/labels/task60-z0_8-H-reply.png) | [복원](images/captures/ui/labels/task60-z0_8-H-restored.png) |
| 0.8 | 패널 | [인사](images/captures/ui/labels/task60-z0_8-panels-greet.png) | [화답](images/captures/ui/labels/task60-z0_8-panels-reply.png) | [복원](images/captures/ui/labels/task60-z0_8-panels-restored.png) |
| 1.0 | H | [인사](images/captures/ui/labels/task60-z1_0-H-greet.png) | [화답](images/captures/ui/labels/task60-z1_0-H-reply.png) | [복원](images/captures/ui/labels/task60-z1_0-H-restored.png) |
| 1.0 | 패널 | [인사](images/captures/ui/labels/task60-z1_0-panels-greet.png) | [화답](images/captures/ui/labels/task60-z1_0-panels-reply.png) | [복원](images/captures/ui/labels/task60-z1_0-panels-restored.png) |
| 1.55 | H | [인사](images/captures/ui/labels/task60-z1_55-H-greet.png) | [화답](images/captures/ui/labels/task60-z1_55-H-reply.png) | [복원](images/captures/ui/labels/task60-z1_55-H-restored.png) |
| 1.55 | 패널 | [인사](images/captures/ui/labels/task60-z1_55-panels-greet.png) | [화답](images/captures/ui/labels/task60-z1_55-panels-reply.png) | [복원](images/captures/ui/labels/task60-z1_55-panels-restored.png) |

[연속 렌더 영상](task60-labels-continuous.mp4)은 각 구도의 접근·인사·화답·종료 프레임을 순서대로 연결한 30fps 재생 자료입니다. 실제 실행 시간과 같은 속도는 아니에요. H 보기와 패널 보기는 기존 표시 상태를 테스트에서 설정하며, 패널이 열린 구도는 방문객이 패널 뒤에 가리지 않도록 테스트 카메라만 옮겨 방문객에 초점을 맞춥니다. H 보기에서는 세 친구와 두 방문객을 함께 확인해요. 최대 배율에서는 우사기 상태표의 상단도 잘리지 않도록 테스트 카메라 높이를 조정해요. 런타임 카메라 정책은 변경하지 않았습니다.

화면 경계 검사는 이번 대사와 방문객 이름표를 대상으로 합니다. 패널 최대 배율에서는 기존 미니맵이 쿠리만쥬 하단을 가리며, 위쪽 친구들의 일부 상태표는 화면 밖에 있습니다.

## 검증 명령과 범위

```sh
godot --headless --path godot --script res://tests/test_momonga_labels.gd
godot --path godot --resolution 900x600 --script res://tests/test_momonga_labels.gd
```

[집중 테스트](../godot/tests/test_momonga_labels.gd)는 기존 만남 테스트의 fixture와 실제 CharacterActor 이동을 재사용해요. 여섯 구도의 대사 경계·겹치는 라벨만 숨김·대사 없는 이름표 분리·완료/작업 취소/방문객 종료·제거 후 복원·화면 가장자리 제한·클릭 통과를 확인합니다. 직접 배우 선택 검사와 viewport 마우스 입력 검사를 함께 실행해요.

기존 `momonga_encounter`, `momonga_guest`, `rest_guest`, `social_interaction`, `resident_greeting`, `character_cast`, `behavior_interactions`, `agent_monitor` 회귀를 실행했습니다. 쿨다운과 모든 만남 단계의 작업·승인·대기·연결 취소, 합성 스냅샷의 세 캐스트·임시 주민·두 방문객 공존은 기존 테스트에서 확인해요. 실행 출력과 종료 코드는 [검증 로그](task60-validation.log)에 기록했습니다.

`navigation_contacts`는 수정 전과 후 모두 `Agent 0 missed its reserved work slot`으로 실패했습니다. 기존 내비게이션 문제의 비교 기록이며, 이번 작업에서는 해당 로직을 변경하지 않았어요.

**Fixture PASS / Live NOT_TESTED**입니다. 실제 Worker는 관찰하지 않았으며 테스트에서 브리지 처리를 끄고 위치·카메라·시간·합성 입력을 제어해요. 이름표의 `로컬 PoC 게스트 · 미승인` 문구와 기존 후보 상태를 유지했습니다. 두 후보 PNG 해시는 기존 값과 같으며, PNG 원본·지도·브리지·Worker 데이터·캐스트·후보 승인 기록은 변경하지 않았어요.
