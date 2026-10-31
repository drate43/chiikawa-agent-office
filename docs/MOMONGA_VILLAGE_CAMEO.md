# 모몽가 마을 방문 PoC · Task58 / Task59

개발 빌드의 오른쪽 조작 패널에서 **개발용 모몽가 방문 시작/정지 (Esc 종료)** 버튼을 누르면 별도 방문객으로 휴식 공간에 모몽가가 나타납니다. 같은 버튼이나 Esc로 종료합니다. 이 방문객 PoC는 일반 시작에서 `MomongaGuest` 노드나 방문객용 텍스처를 만들지 않습니다. 실제 Live/Orca 캐스트의 모몽가 대기·걷기 그림은 [Codex 미니펫 임시 후보](../godot/assets/candidates/codex_minipet_pack/SOURCE.md)를 사용합니다. 릴리스 빌드에는 방문 데모 버튼이 없고 시작 함수도 `OS.is_debug_build()` 검사에서 반환합니다. 릴리스 내보내기 자체는 이번에 실행하지 않았습니다.

구현 원본은 [guest_visitors.gd](../godot/scripts/guest_visitors.gd)의 `start_momonga_guest_demo`, `stop_momonga_guest_demo`, `create_rest_guest`, `update_guest_bob`입니다. 쿠리만쥬의 이미지·이름표 생성과 전체 스프라이트 상하 움직임을 공유합니다. 데모 동안 쿠리만쥬도 보이며, 종료하면 기존 게임 시간 기반 방문 규칙으로 돌아갑니다. 카메라는 데모에서 변경하지 않으므로 휴식 공간으로 화면을 이동해 확인합니다. Task59에서 치이카와가 중립 상태일 때만 방문객에게 다가가는 만남을 추가했어요. 기존 작업을 휴식으로 강제 전환하지는 않습니다.

이 방문객 인스턴스는 휴식 공간의 고정 방문객이며 이동·충돌·상호작용 슬롯이나 Agent/Worker 기록이 없습니다. 후보는 1:1 배율이고 발 기준 y=114를 유지합니다. 평소에는 모몽가의 전체 스프라이트가 6초 주기로 위아래 최대 0.35px 움직입니다. 만남 중 화답은 같은 스프라이트에 작은 상하 움직임을 더하며, 걷기나 부위별 애니메이션은 추가하지 않았어요. 2560×960 지도, 브리지, Worker 슬롯, 캐스트 슬롯 수는 그대로입니다.

## 후보와 남은 한계

사용 파일은 `godot/assets/candidates/momonga_front_poc/front_reference_S.png`이며 SHA-256은 `ad68e53a6ec839668c6f033c9531fdd5d607b55679d2eac5492322ab6acc3a3e`입니다. 테스트 전후 해시와 런타임 이미지 픽셀을 대조했습니다. PNG 원본은 수정하지 않았으며 `assets/generated/`로 옮기지 않았습니다.

이 정면 후보는 별도 방문객 PoC에서만 사용합니다. 실제 세션이 배정된 모몽가 캐스트는 정면 대기와 옆·대각 걷기에 Codex 미니펫 후보를 사용하고, 앞·뒤 방향 및 행동에는 기존 후보를 유지합니다. 원본 PNG와 v1 걷기 후보는 수정하지 않습니다.

[정면 출처 감사 기록](../art/characters/momonga/front_source_audit_20261025.md)에 기재된 **귀 상단 한계가 남아 있습니다.** 공식 아틀라스에서 귀 윗선이 y=0 경계에 닿아 미세한 상단 선의 완전성을 확인할 수 없습니다. 미승인 정면 방문 PoC이며, 걷기·행동 시트·배포 승인으로 취급하지 않습니다. 별도 Gemini 귀 보정 시안은 사용하지 않았습니다.

## 집중 검증 결과

2026-10-25, macOS / Godot 4.7.2 stable, 아래 세 명령 모두 종료 코드 0으로 통과했습니다.

```sh
godot --headless --path godot --script res://tests/test_momonga_guest.gd
godot --headless --path godot --script res://tests/test_rest_guest.gd
godot --path godot --resolution 900x600 --script res://tests/test_momonga_guest.gd
```

- `MOMONGA GUEST PASS`: 일반 시작에서 미생성, 원본 해시·픽셀 일치, 고정 좌표·1:1 배율, 상하 0.35px 움직임과 실제 process 경과, 세 캐스트 슬롯 유지, 쿠리만쥬 동시 표시, Worker/모니터 기록 미생성, 중복 시작, Esc 종료·반복 종료·씬 해제를 확인했습니다.
- `REST GUEST PASS` 및 `REST GUEST LIFECYCLE PASS`: 기존 쿠리만쥬 방문 위상·페이드·재진입·큰 시간 변화·정상 휴식 예약 검사를 통과했습니다.
- 실제 GUI는 Apple M4 Pro / OpenGL Compatibility에서 실행했습니다. OS 창과 캡처 크기가 모두 900×600인지 검사하고 시작 전·표시 중·종료 후 화면을 저장했습니다. 육안으로 표시 중 세 친구와 두 방문객을 확인했고, 종료 후 두 방문객이 사라지는 것을 확인했습니다. 쿠리만쥬도 사라지는 이유는 테스트가 방문 시간 밖인 위상 0.50에서 종료했기 때문입니다.

GUI 테스트에서만 기존 세 친구를 같은 화면에 배치하고 이동을 멈추며 카메라를 휴식 공간에 맞춥니다. Live 브리지는 테스트 시작 직후 비활성화하므로 실제 Live/Worker 연결 검증은 아닙니다. `ResourceLoader.has_cached` 검사는 리소스 캐시를 확인하며, 직접 이미지 읽기 경로의 일반 시작 격리는 후보 경로가 디버그 시작 함수 안에만 있다는 코드 경계와 함께 확인했습니다.

[시작 전 화면](images/captures/characters/momonga/momonga-cameo-before.png) · [세 친구와 두 방문객](images/captures/characters/momonga/momonga-cameo-visible.png) · [종료 후 화면](images/captures/characters/momonga/momonga-cameo-after.png)


## Task59: 치이카와와 모몽가의 만남

Mock 모드에서 개발용 방문 데모가 켜져 있고 치이카와의 기존 행동이 중립·휴식으로 안정됐을 때만 시작해요. Task64의 Live 방문 조건과 슬롯 지원 범위는 [확인된 Live Idle 방문](TASK64_LIVE_IDLE_NPC_ENCOUNTER.md)을 따릅니다. 작업 중이라면 먼저 현재 작업을 유지해요. 기존 `CharacterActor` 구현인 `mock_agent.gd`의 `assign_task` 경로 이동·도착 신호와 `social_greet` 반응을 재사용해요. 행동 상태 판단은 기존 `BehaviorController`·레지스트리 값을 확인하며, 별도 NPC 에이전트나 모니터 항목은 만들지 않아요.

접근은 기존 AStar 경로와 CharacterActor의 내비게이션으로 처리해요. 도착 후 치이카와가 1초 동안 인사하고, 모몽가는 0.8초 동안 전체 정면 스프라이트를 최대 1.5px 들어 화답해요. Mock에서는 끝나면 기존 휴식 예약·이동을 다시 사용하고 `unknown` 같은 관측 상태를 유지해요. Task64의 확인된 Live Idle 방문은 출발점까지 먼저 복귀합니다. 완료·취소 후에는 20초 동안 다시 시작하지 않으며, 접근이 60초 안에 끝나지 않으면 종료합니다. 값과 조건의 원본은 [guest_visitors.gd](../godot/scripts/guest_visitors.gd)의 `tick_momonga_encounter`·`momonga_encounter_available`·`end_momonga_encounter`입니다.

작업·승인 대기·대기 중 작업·조치 요청·연결 끊김·NPC 제거·수동 이동·기존 소셜 장면이 감지되면 만남을 취소합니다. 만남 종료 처리에서는 새 작업의 경로나 반응을 유지하며, 모몽가 종료 버튼과 Esc는 중립 상태에서 정상 휴식으로 복귀시켜요. 별도 방문객 인스턴스는 Agent 캐스트·Worker·레지스트리·상호작용 슬롯에 등록하지 않고, 실제 Live/Orca 캐스트의 모몽가 세션과는 분리합니다.

### Task59 검증과 화면 증거

2026-10-25, macOS / Godot 4.7.2 stable / Apple M4 Pro OpenGL Compatibility에서 실행했습니다.

```sh
godot --headless --path godot --script res://tests/test_momonga_encounter.gd
godot --path godot --resolution 900x600 --script res://tests/test_momonga_encounter.gd
```

- 집중 테스트는 실제 물리 프레임의 접근·인사·화답·휴식 복귀, 전체 화답 움직임, 쿨다운과 재시작을 검사해요. 각 접근·인사·화답 단계에서 작업·승인·대기 작업·조치 요청·브리지/Orca 연결 끊김·NPC 제거·데모 종료·소셜 장면 취소도 검사해요.
- 합성 Orca 스냅샷으로 실제 임시 주민 생성 경로를 통과시키고 세 캐스트·주민·쿠리만쥬의 공존과 새 Worker 작업의 우선권을 확인했습니다. 관측 `unknown`과 NPC 미등록도 유지돼요.
- 실제 GUI 창·렌더링 이미지 크기는 모두 900×600입니다. 시작 전부터 접근·인사·화답·휴식 복귀·종료 후까지 361개 연속 프레임을 저장했고, [연속 영상](momonga-encounter-continuous.mp4)은 그 프레임을 30fps로 인코딩한 재생용 증거예요. 원래 실행 시간과 동일한 녹화 속도를 주장하지 않습니다.
- **Fixture PASS / Live NOT_TESTED**입니다. 테스트는 브리지를 비활성화하고 시작 위치·카메라·합성 스냅샷·시간을 제어합니다. 접근과 복귀는 실제 CharacterActor 물리·내비게이션을 실행하며, 취소 단계의 위치 지정은 별도 fixture입니다. 실제 Live Worker를 관찰한 결과로 해석하면 안 돼요.
- 후보 PNG의 SHA-256은 위 기록과 동일하며, 새 이미지 생성·캐스트 등록·generated 승격·지도/브리지/Orca 어댑터 변경은 없습니다. 미승인 상태와 귀 상단 한계도 유지됩니다.

[시작 전](images/captures/characters/momonga/momonga-encounter-before.png) · [접근 후 인사](images/captures/characters/momonga/momonga-encounter-greet.png) · [모몽가 화답](images/captures/characters/momonga/momonga-encounter-reply.png) · [휴식 복귀](images/captures/characters/momonga/momonga-encounter-resumed.png) · [종료 후](images/captures/characters/momonga/momonga-encounter-after.png)


Task59 관련 기존 회귀 중 `momonga_guest`, `rest_guest`, `social_interaction`, `resident_greeting`, `character_cast`, `behavior_interactions`는 모두 종료 코드 0입니다. `navigation_contacts`는 Agent 0의 작업 슬롯 도착 검사에서 실패했어요. 이번 만남 변경만 제거한 별도 임시 프로젝트에서도 같은 테스트·같은 오류가 재현되어 기존 실패로 기록하며, 이 작업에서 이동 충돌 로직을 변경하지 않았습니다. 전체 실행 출력은 [검증 로그](momonga-encounter-validation.log)에서 확인할 수 있습니다.

## Task60: 이름표와 대사 배치

방문객 이름표의 첫 줄을 이름으로 줄이고, 만남 중에는 기존 소셜 `Label`의 대사와 경계가 겹치는 라벨만 숨기도록 조정했습니다. 완료·취소·NPC 제거 후 복원과 배율별 GUI 증거는 [Task60 검증 기록](TASK60_NPC_LABELS.md)에서 확인할 수 있어요.
