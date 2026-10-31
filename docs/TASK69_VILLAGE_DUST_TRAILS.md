# Task69 Village Movement Dust Trails

세 캐스트와 확인된 자식 주민이 실제로 움직일 때만 작은 지면 먼지가 나타나도록 구현했습니다. Godot 4.7.2의 단일 `Node2D` 드로잉으로 처리하며, 새 이미지 에셋은 만들지 않았어요. 실제 Live Worker 입력은 관찰하지 않았으므로 **Live NOT_TESTED**입니다.

## 이동과 렌더 계약

기존 `godot/scripts/`와 문서를 검색했을 때 동등한 dust/footstep 효과는 없었습니다. 캐스트의 좌표는 `mock_agent.gd`의 `move_and_slide()`, 주민의 좌표는 `temporary_resident.gd`의 입퇴장·인사·산책·작업 접근 경로에서 갱신돼요. 두 이동 연산 직전과 직후의 월드 좌표 차이만 효과에 전달합니다.

| 항목 | 구현 기준과 원본 |
|---|---|
| 캐스트 측정 | `mock_agent.gd`의 `ground_motion`, 실제 `move_and_slide()` 전후 좌표 |
| 주민 측정 | `temporary_resident.gd`의 `_process`와 `_advance_movement`, 모든 기존 이동 분기 |
| 생성 위치 | 캐스트 발 충돌 원점과 주민 그림자 중심인 Node2D 피벗 |
| 거리·시간 제한 | `village_movement_dust.gd`의 상수와 `record_motion` |
| 수명·총량 | 같은 파일의 `LIFETIME`, `MAX_PUFFS`와 `_process` |
| 월드 변환 | 월드 노드 아래에 두고 입력 월드 좌표를 `to_local`로 저장 |
| 레이어 | 지형과 배경 아트 위, 캐릭터·소품 아래의 지면 레이어 |
| 낮·밤 | `world_builder.gd::setup_day_night`의 환경 렌더러 목록에 포함 |
| 퇴장 정리 | 삭제 대기/해제된 소유자의 먼지와 보폭 기록을 제거 |

현재 값은 18px 이상 이동과 0.18초 경과를 모두 만족할 때 최대 한 번 생성하며, 3초 동안 옅어집니다. 전체 먼지는 최대 96개 기록이고 효과 노드는 1개예요. 32px를 넘는 단일 이동이나 0.25초를 넘는 프레임 간격은 새 먼지를 만들지 않습니다.

정지 상태의 idle/work/wait/disconnect와 몸 흔들기 애니메이션은 좌표 이동이 없으므로 생성하지 않아요. 외부 배치·텔레포트 좌표는 측정 구간 밖이며, 이미 생성된 먼지는 정상적으로 사라집니다. idle 활동을 가진 캐릭터가 실제 산책·인사 이동을 하는 동안에는 먼지가 생길 수 있습니다.

기존 2560×960 레이아웃, 세 슬롯, 8방향 이동과 작업·Bridge 활동 매핑을 유지했습니다. 원작 발 해부학을 그리지 않고 작은 중성색 원만 사용해요. 맵·에셋·Bridge·Task67 파일은 수정하지 않았고 외부 업로드도 하지 않았습니다.

## 검증 결과

모든 입력은 Fixture입니다. GUI는 headless 캡처가 아니라 별도 Godot 창에서 900×600으로 실행했어요. 최초 배치 이후 같은 인스턴스가 실제 이동·정지·퇴장하는 연속 프레임을 캡처했습니다.

| 검증 | 결과 | 근거 |
|---|---|---|
| 전용 Headless | PASS, exit 0 | 세 캐스트+확인된 주민 동시 이동, 정지 상태, 텔레포트, 연결 끊김, 수명, 거리/시간 제한 |
| 반복·상한 | PASS | 120회 왕복, 4,560 step, 장면 노드 460개 유지, 자연 이동 최대 먼지 40개 |
| 합성 반복 시간 | 118,311μs | 물리/주민/먼지 수동 step 전체 루프, 렌더 FPS 벤치마크와 구분 |
| 강제 상한 압력 | PASS | 서비스에 200회 입력 후 정확히 96개 제한 |
| 별도 GUI | PASS, exit 0 | 네 소유자 이동·정지·소멸, 낮/저녁/밤, 배율 1.0/1.4/1.8, 성공 퇴장 후 잔여 먼지 없음 |
| GUI 최대 먼지 | 20개 | 실제 프레임 연속 실행 중 관찰 |
| 기존 회귀 8개 | PASS, 모두 exit 0 | arrival/departure, day/night, navigation crossing, resident stroll, camera UX, resident foraging, character cast, resident coding/weeding |
| 실제 Live | NOT_TESTED | 실제 Live Worker 이동 입력 미관찰 |

전체 실행 출력은 [task69-validation.log](task69-validation.log)에 남겼습니다. 첫 day/night 실행은 환경 렌더러 개수 기대값에서 실패했고, 새 먼지 렌더러를 포함하도록 해당 기대값만 갱신했어요. 첫 foraging 실행은 입장 중인 주민에게 채집 예약을 기대하는 assertion에서 멈춰 프로세스를 종료했습니다. 이 테스트에 현재 입퇴장 계약의 대기 조건을 추가한 뒤 재실행해 통과했으며, 전용 반복 테스트도 재접속 Fixture 구성 이후 노드 수를 기준으로 측정하도록 고쳤습니다.

## GUI 연속 프레임

[시작](images/captures/world/effects/task69-dust-start.jpg) → [이동 20](images/captures/world/effects/task69-dust-walk-020.jpg) → [이동 40](images/captures/world/effects/task69-dust-walk-040.jpg) → [이동 60](images/captures/world/effects/task69-dust-walk-060.jpg) → [정지](images/captures/world/effects/task69-dust-stop.jpg) 순서입니다. 이어서 [저녁/1.0배](images/captures/world/effects/task69-dust-evening.jpg), [밤/1.8배](images/captures/world/effects/task69-dust-night.jpg), [정지 후 소멸](images/captures/world/effects/task69-dust-faded.jpg), [퇴장 중](images/captures/world/effects/task69-dust-departure.jpg), [퇴장 완료](images/captures/world/effects/task69-dust-departed.jpg)를 확인할 수 있어요.

![세 캐스트와 주민의 연속 이동 중 지면 먼지](images/captures/world/effects/task69-dust-walk-040.jpg)

## 재실행

프로젝트 루트에서 실행하면 돼요.

```sh
godot --headless --path godot --script res://tests/test_village_dust_trails.gd
godot --path godot --resolution 900x600 --position 60,60 --script res://tests/test_village_dust_trails.gd -- --gui
```

기존 회귀는 같은 Headless 명령에서 스크립트 이름을 각각 `test_resident_arrival_departure.gd`, `test_village_day_night.gd`, `test_navigation_crossing.gd`, `test_resident_stroll.gd`, `test_camera_ux.gd`, `test_resident_foraging.gd`, `test_character_cast.gd`, `test_resident_coding_weeding.gd`로 바꾸면 됩니다.
