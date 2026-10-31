# Task66 Orca 주민의 잡초 뽑기

확인된 Orca 자식 Worker 주민의 `coding`을 기존 살아 있는 잡초밭에 연결했습니다. 실제 예약한 잡초까지 길찾기로 이동하고 몸 전체를 숙였다 당긴 뒤, 잡초가 소모되면 다음 빈 자리를 찾아요. 빈 자원이 없으면 기다려요.

활동·부모 관계는 기존 Bridge 결과를 그대로 받습니다. `ready`·`in_progress`만으로 coding을 추정하지 않으며, Worker ID와 Provider Session ID를 임의로 연결하지 않아요. 실행·연결 상태이며 조치 요청이 없는 Orca 주민만 이 동작을 시작합니다. 조건 원본은 [`resident_manager.gd`의 `update_orca_resident`](../godot/scripts/resident_manager.gd)입니다.

[`temporary_resident.gd`의 `set_foraging`](../godot/scripts/temporary_resident.gd)는 Task61 채집 루프에 선택 활동 인자를 추가해요. 기존 researching 호출은 그대로 유지해요. 주민 인스턴스 ID로 기존 `reserve/start_work/release`를 사용하므로 다른 주민과 세 메인 캐스트의 예약을 가져오지 않습니다. 경로 끝은 예약 자원의 `action_position`이에요.

잡초 소모·재생 시간의 원본은 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)이며 변경하지 않았습니다. 활동 변경·승인 대기·연결 단절·종료·주민 제거는 기존 해제 경로를 재사용해요. 작업 중 자원이 삭제되어도 몸 트윈과 이동 경로를 정리하고 남은 자원을 찾습니다. 잡초 수량과 뽑기 횟수는 실제 코드 수정량·작업 진척·성공의 근거가 아니에요.

## 검증

- 신규 [`test_resident_coding_weeding.gd`](../godot/tests/test_resident_coding_weeding.gd)는 unknown 유지, 부모 관계, Provider ID 비매칭, 이동 경로, 예약 중복 방지, 몸/잡초 반응, 소모·재생, 세 메인 캐스트 및 두 주민의 공존, 전부 점유 중 대기, 중복 스냅샷, 중단·종료·자원 삭제, researching 전환, 레지스트리 불변을 확인합니다.
- 기존 `resident_stroll`의 경로 끝 기대 좌표만 예약 잡초의 `action_position`으로 동기화했습니다. 코디네이터가 허용한 한 줄 변경이며 이동 거리·산책 검사는 유지해요.
- 실제 900×600 Godot GUI에서 합성 Orca 스냅샷으로 [이동](images/captures/activities/grass_pull/task66-resident-move.png) → [몸과 잡초 반응](images/captures/activities/grass_pull/task66-resident-work.png) → [다음 자리 연속 작업](images/captures/activities/grass_pull/task66-resident-next.png)을 캡처했습니다. viewport와 실제 창 크기를 모두 검사했어요.

Headless 명령은 `godot --headless --path godot --script res://tests/test_resident_coding_weeding.gd`입니다. GUI 명령은 `godot --path godot --fixed-fps 60 --script res://tests/test_resident_coding_weeding.gd -- --gui`이며 실행 결과는 [검증 로그](task66-validation.log)에 남깁니다.

실제 중첩 Orca Worker의 공식 부모·자식 관계와 coding 도구 근거를 함께 관측하지 않았으므로 **Orca Worker Live는 NOT_TESTED**입니다. Bridge·이미지·맵·깊이 설정은 변경하지 않았으며, Claude Live를 실행하지 않았습니다.
