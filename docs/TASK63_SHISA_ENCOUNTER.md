# Task63 · 시사 산책길 방문과 치이카와 만남

개발 빌드의 `개발용 시사 산책길 방문 시작/정지 (Esc 종료)` 버튼으로 동쪽 산책길에 시사를 표시합니다. 같은 버튼은 시사만 종료하며, Esc는 두 개발용 방문객을 모두 종료해요. 일반 시작에서는 시사 이미지와 노드를 만들지 않습니다.

구현 원본은 [`guest_visitors.gd`](../godot/scripts/guest_visitors.gd)의 시작·종료 처리와 기존 단일 만남 상태입니다. 모몽가와 상태 슬롯·중단 훅·쿨다운을 공유하며, 이미 진행 중인 상대를 바꾸지 않습니다. 둘 다 표시된 상태에서 새 만남을 시작할 때는 시사를 선택해요. 시사는 작업 슬롯·캐스트·Worker 레지스트리에 등록하지 않았습니다.

Mock 모드에서는 치이카와가 중립 휴식 상태이고 작업·승인·연결·기존 소셜의 우선 조건을 통과하면 AStar 경로와 기존 NavigationAgent로 접근합니다. Task64에서 실제 슬롯 0~2의 확인된 Provider Idle도 같은 만남 상태를 사용하도록 확장했으며, 허용 근거와 지원 범위는 [Live Idle 방문](TASK64_LIVE_IDLE_NPC_ENCOUNTER.md)을 따릅니다. 기존 인사와 화답 뒤에는 **출발했던 실제 위치까지 길찾기로 돌아온 다음** 기존 휴식 예약을 다시 사용해요. 이 복귀도 같은 상태 슬롯 안에서 진행합니다. Mock의 `unknown`은 그대로 유지하며, Live의 `unknown`은 방문을 시작하지 않습니다.  작업·대기 중 작업·조치 요청·연결 단절·방문객 제거·수동 조작·소셜 전환이 있으면 새 상태를 보존하고 만남을 중단합니다.

시사는 Task62의 `godot/assets/candidates/shisa_front_poc/official_front_S.png`를 디스크에서 지연 로드합니다. 이름표의 `로컬 PoC 게스트 · 미승인` 표시를 유지하고 전체 정면 Sprite의 미세 움직임만 사용해요. 원본 수정·새 이미지 생성·`generated/` 승격·정식 캐릭터 등록은 하지 않았습니다. SHA-256은 `7f0a9306dec37def311622e666530b263ab36e475634b72c258c4860306c6bae`이며 테스트에서 보존을 확인합니다. 시사 배율은 `(1,1)`, 불투명 영역은 96×86px이고 같은 배율의 기존 치이카와는 76×83px입니다.

이름표와 대사는 [`guest_visitors.gd`](../godot/scripts/guest_visitors.gd)의 `update_momonga_speech_labels` 기존 충돌 방지 처리를 재사용합니다. 시사와 임시 주민 라벨도 대사와 겹칠 때만 숨겼다가 복원해요. 원래 숨겨진 라벨은 표시하지 않아요.

## 검증

[`test_shisa_encounter.gd`](../godot/tests/test_shisa_encounter.gd)는 실제 접근·인사·화답·출발점 복귀·휴식 재예약, 순간이동 없음, 중복 시작·재방문 제한, 모든 단계의 작업·승인·대기·조치·단절·제거·소셜 중단을 검사합니다. 토벌·공부·시험 전환과 기존 세 캐스트·쿠리만쥬·모몽가·합성 Orca 임시 주민의 공존도 포함해요. 중단 분기는 단계 fixture를 사용하고, 정상 경로는 실제 물리 이동으로 확인합니다.

```sh
godot --headless --path godot --fixed-fps 60 --script res://tests/test_shisa_encounter.gd
godot --path godot --resolution 900x600 --fixed-fps 60 --script res://tests/test_shisa_encounter.gd
```

| 검사 | 결과 |
| --- | --- |
| 집중 Headless | PASS |
| 실제 Godot GUI 900×600 및 연속 캡처 | PASS, 1,817프레임 |
| 모몽가 만남·라벨·방문객, 쿠리만쥬, 주민 인사·채집, 캐스트, 행동 상호작용, 동쪽 산책길 | PASS (기존 테스트 총 9개) |
| `test_social_interaction`, `test_orca_world` | FAIL, 변경 전 별도 프로젝트 사본에서도 같은 메시지 재현 |
| `test_live_character_actions_v12` | FAIL, Live 세션을 찾지 못하며 변경 전 사본에서도 동일 |
| 실제 Live Orca Worker의 시사 직접 만남 | NOT_TESTED |

기존 소셜 테스트는 `Same Run did not start a three-actor greeting`, Orca 테스트는 `Unknown Orca activity was inferred or assigned to the wrong actor`에서 실패합니다. 기존 실패의 수정은 이번 범위에 포함하지 않았어요. 실제 Live 만남을 관측한 결과로 합성 스냅샷을 표기하지 않습니다.

[방문 전](images/captures/characters/shisa/task63-shisa-before.png) · [인사](images/captures/characters/shisa/task63-shisa-greet.png) · [화답](images/captures/characters/shisa/task63-shisa-reply.png) · [복귀 시작](images/captures/characters/shisa/task63-shisa-return.png) · [휴식 복귀](images/captures/characters/shisa/task63-shisa-resumed.png) · [종료](images/captures/characters/shisa/task63-shisa-after.png) · [연속 캡처 영상](task63-shisa-continuous.mp4)

영상은 900×600 연속 캡처 1,817장을 60fps로 인코딩한 30.28초 기록입니다. 테스트가 월드 시계를 단계별로 제어하므로 실제 Live 세션의 시간 기록은 아니에요. 실행 출력과 변경 전 실패 비교는 [검증 로그](task63-validation.log)에 보관했습니다.
