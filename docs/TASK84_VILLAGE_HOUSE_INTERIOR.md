# Task84 마을 집 실내 v1

확장 마을의 첫 번째 배정 집 한 채에 작은 실내를 연결했습니다. 확인된 주민이 문까지 걸어온 뒤 방 안에서 쉬고, 집을 클릭하면 실내를 볼 수 있어요.

## 구현 계약

실내 자격·문 위치·단일 거주자·관람 화면의 원본은 [`village_house_interior.gd`](../godot/scripts/village_house_interior.gd)입니다. 문은 [Task73 집 배정](TASK73_RESIDENT_DISTRICT_HOMES.md)의 첫 번째 집 `stroll_anchor`와 같은 위치이며, 기존 집 그림 바로 앞의 발판을 사용해요. 다른 집이나 초과 주민에게 실내를 만들지 않습니다.

주민은 기존 `temporary_resident.gd` 인스턴스 하나를 유지합니다. 외부 위치는 문에 남기고 외부 몸을 숨긴 뒤, 실내 화면에서 같은 인스턴스의 기존 텍스처와 `body_offset`을 그려요. 별도 주민 노드를 생성하거나 registry·작업 진척을 변경하지 않습니다. 명시적 Idle에서만 기존 `riverside_life.gd` 주민 휴식의 두 단계 몸 움직임을 사용합니다. `unknown`은 밖의 기존 중립 동작으로 돌아가며 실제 휴식이라고 표시하지 않아요.

작업 시작·승인 필요·활동 변경·단절은 문에서 원래 주민을 표시한 뒤 기존 이동·취소 처리를 이어갑니다. 성공 완료와 Claude `session_end`는 기존 도보 퇴장을, 실패·취소는 기존 즉시 제거를 유지해요. 집 배정 변경·Mock 전환·제거는 실내 거주자와 Tween을 정리합니다. [Task83 바구니 방문](TASK83_RESIDENT_SHARED_PANTRY.md)도 실내에서 먼저 문으로 나온 뒤 기존 그래프로 이동하고, Idle 귀가 후 다시 들어갈 수 있습니다.

확장 지도에서 첫 번째 집을 클릭하면 방을 열 수 있습니다. 빈집은 주민을 만들지 않고 빈 상태로 보여요. 돌아가기 버튼이나 Esc는 기존 카메라 위치·배율·Follow·캐릭터 선택을 유지하며, 실내 관람 중 카메라 이동과 수동 캐릭터 입력은 멈춥니다. 기존 지도 축소는 문에서 걸어 돌아오는 경로를 유지하고 실내 입구를 숨겨요.

## 검증

Godot `4.7.2.stable.official.ed1daf0bf`에서 격리 포트와 프로세스별 지도·복원 저장 경로를 사용했습니다. 입력은 모두 합성 Fixture이며 실제 자식 Worker를 실행한 Live E2E는 **NOT_TESTED**입니다.

```sh
CHIIKAWA_BRIDGE_PORT=19886 godot --headless --path godot --fixed-fps 60 --script res://tests/test_village_house_interior.gd
CHIIKAWA_BRIDGE_PORT=19885 godot --path godot --disable-vsync --resolution 900x600 --fixed-fps 60 --max-fps 60 --script res://tests/test_village_house_interior.gd
```

집중 headless는 4,429개 검사를 통과했습니다. 문 도착·실내 Idle·중복 스냅샷·집 구분·빈집·선택 및 카메라 보존·기존 작업 다섯 가지·바구니 왕복·unknown·승인·Orca/Bridge 단절·Mock 전환·실패·취소·완료·Claude 종료·제거·지도 축소를 확인했어요. 기존 회귀는 주민 채집·잡초 뽑기·시험·토벌·독서·입장/퇴장·집 배정·바구니와 카메라 UX의 9종이 통과했습니다. 카메라 UX 실행에는 기존 TCP no-delay 경고가 한 번 있었지만 검사는 통과했어요.

별도 실제 900×600 GUI는 4,000개 검사와 3,991개 연속 물리 프레임을 통과했습니다. 프레임 사이 최대 외부 이동 거리는 1.751px였으며, 화면과 좌표는 아래에 연결했어요. Fixture 표기는 제목 및 복귀 버튼과 겹치지 않는 하단에 배치했어요.

| 증거 | 파일 |
| --- | --- |
| 문으로 걸어가는 외부 주민 | [outside-approach](images/captures/world/homes/task84-outside-approach.png) |
| 집 클릭 후 실내 휴식 | [interior-rest](images/captures/world/homes/task84-interior-rest.png) |
| 돌아가기 클릭 후 기존 화면 | [click-back](images/captures/world/homes/task84-click-back.png) |
| 문에서 작업으로 출발 | [exit-to-work](images/captures/world/homes/task84-exit-to-work.png) |
| GUI의 전체 물리 프레임 좌표 | [continuous-frames](task84-continuous-frames.csv) |
| 명령과 최종 실행 출력 | [validation](task84-validation.log) |
| 기존 런타임 파일의 변경 비교 | [runtime patch](task84-runtime.patch) |

## 범위와 한계

실내는 Godot 기본 도형으로 그린 방 하나이며, 문 좌표를 유지하는 화면 전환 방식입니다. 실내 충돌 이동·추가 방·집 관리 구조나 새 이미지 에셋은 추가하지 않았어요. 테스트는 별도 Godot 프로세스로 실행했고 Bridge·대시보드·8765 포트·기존 사용자 GUI 프로세스와 이미지 원본을 변경하지 않았습니다. 기존 프로젝트 전체가 untracked이므로 파일을 삭제하거나 Git reset·merge·commit을 수행하지 않았어요.

## 후속: 치이카와 집 관람 화면

이 문서의 단일 **주민 거주** 계약은 그대로 유지합니다. 후속 작업에서 주거지의 치이카와 집을 클릭하면 [별도 빈 내부 배경 후보](../godot/assets/candidates/village_chiikawa_interior_v1/REPORT.md)를 같은 관람 UI로 열도록 추가했습니다. 캐릭터나 주민의 실제 입장·상태는 만들지 않습니다. 기본·확장 지도 모두에서 클릭할 수 있으며, 닫을 때 카메라 위치와 배율이 복원됩니다. Headless 및 [실제 1280×720 GUI](images/captures/world/homes/chiikawa-home-interior-1280x720.png)에서 확인했습니다.
