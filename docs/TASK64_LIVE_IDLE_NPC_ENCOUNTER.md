# Task64 · 확인된 Live Idle의 개발용 NPC 방문

실제 캐릭터 슬롯에 대응된 Codex 세션에서 명시적 `session_idle`이 수신되면, 표시 중인 개발용 모몽가 또는 시사에게 자발적으로 방문합니다. 기존 단일 만남 상태에 슬롯 인덱스와 세션 키를 보관하도록 확장했어요. 세 슬롯 중 조건을 만족하는 첫 캐릭터만 예약하며, 기존 길찾기·인사·화답·출발점 복귀·20초 쿨다운·대사 라벨을 재사용합니다.

## Idle 근거와 지원 범위

| 입력 경로 | 실제 코드에서 확인한 정보 | 이번 방문 지원 |
| --- | --- | --- |
| Codex App Server | `thread/status/changed`의 `status.type == idle`을 `session_idle`로 정규화 | 해당 세션이 슬롯 0~2에 배정되고 연결된 경우 |
| Claude hooks | `Stop`은 `turn_completed`, `SessionEnd`는 `session_end` | 명시적 Idle 이벤트가 없어 미지원 |
| Orca Worker | `workerState`·`outcome`과 최근 공식 transcript 도구에 근거한 활동 또는 `unknown` | 명시적 Idle 이벤트가 없어 미지원 |
| Mock | 명시적으로 Mock 모드를 선택한 개발용 중립 휴식 | 기존 actor 0 시연 유지 |

정규화 원본은 [adapters.ts](../bridge/adapters.ts)의 `codexAdapter`·`claudeAdapter`, [registry.ts](../bridge/registry.ts)의 `SessionRegistry.apply`, [orca_adapter.ts](../bridge/orca_adapter.ts)의 transcript 활동 투영입니다. Codex의 `session_idle`은 현재 계약에서 `lifecycle=waiting`이므로, 승인·질문 대기의 `waiting_approval`과 구분해요. Bridge와 JSON 계약은 변경하지 않았습니다.

방문 허용 조건의 원본은 [village_world.gd:960](../godot/scripts/village_world.gd#L960)의 `_confirmed_live_npc_idle`입니다. 세션 키와 실제 슬롯의 대응, 명시적 이벤트, 연결·활동·lifecycle 조건을 함께 확인해요. `unknown`, `in_progress`만 있는 Worker 상태, 완료·실패·중단·단절, 슬롯 해제 후 남은 Mock 캐릭터를 Idle로 간주하지 않습니다. Orca와 Provider 세션을 임의로 연결하지도 않아요.

## 만남과 우선순위

[guest_visitors.gd](../godot/scripts/guest_visitors.gd)의 기존 공통 상태를 사용합니다. Live에서는 두 방문객 모두 화답 뒤 출발했던 위치까지 길찾기로 복귀하며, Mock 모몽가의 기존 휴식 복귀 방식은 유지해요. 방문객은 기존 개발 버튼으로 표시한 경우에만 대상이 되고, 자동 생성하거나 Worker 슬롯에 등록하지 않습니다. 둘 다 존재하면 기존 시사 우선 선택을 유지합니다.

새 세션 활동·승인·질문·단절·세션 해제는 기존 중단 경로에서 만남을 정리합니다. 대기 중 작업, 수동 이동, 기존 소셜 또는 주민 인사, 방문객 숨김·삭제도 만남보다 우선해요. 다른 슬롯의 작업은 해당 슬롯의 만남을 취소하지 않으며, 취소 때 새 작업·경로를 보존합니다. 대사 위치 복원에도 실제 발화 슬롯을 사용합니다.

Live와 Mock은 모드로 구분합니다. 기존 개발 버튼 시연에서 `unknown` 캐릭터를 방문시키려면 Mock 모드를 선택해야 해요. Live 모드에서 NPC를 표시하는 것만으로 확인되지 않은 세션의 방문을 허용하지 않습니다. Idle 관측에 별도 시간 추정이나 무활동 타이머를 추가하지 않았으며, 다음 명시적 이벤트·스냅샷·연결 변경을 따릅니다.

## 실행 검증

```sh
godot --headless --path godot --fixed-fps 60 --script res://tests/test_live_idle_npc_encounter.gd
godot --path godot --resolution 900x600 --fixed-fps 60 --script res://tests/test_live_idle_npc_encounter.gd
```

| 실제 실행한 검사 | 결과 |
| --- | --- |
| 신규 Headless fixture | PASS, 5,431 checks |
| 신규 실제 Godot GUI 900×600 | PASS, 5,453 checks |
| 기존 `test_momonga_encounter`, `test_shisa_encounter` | PASS |
| 기존 `test_momonga_labels`, `test_character_cast` | PASS |
| Bridge `npm test` | PASS, Bridge·Orca adapter·history |
| Codex idle 정규화 및 Claude Stop 구분 Node 실행 | PASS |
| 실제 Orca Live Worker Idle로 방문 | NOT_TESTED |

신규 [테스트](../godot/tests/test_live_idle_npc_encounter.gd)는 두 방문객 × 슬롯 0~2의 정상 경로를 실제 물리 이동으로 확인합니다. 중단 검사는 접근·인사·화답·복귀 단계 fixture에서 새 작업·unknown·승인·단절·소셜·대기 중 작업·해제를 검사해요. 중복 예약 방지, 여러 Idle 중 단일 예약, 세 캐릭터의 독립 작업 유지, 방문객 미표시 거부와 Mock 시연도 포함합니다.

기존 두 만남 테스트의 공존 구간은 Orca `unknown` 거부를 독립 검사하고, 별도 Codex 명시 Idle 슬롯으로 임시 주민·쿠리만쥬·모몽가·시사 공존을 확인하도록 갱신했습니다. 다른 Worker의 작업은 진행 중인 방문을 보존하고, 방문 중인 Worker에 새 작업이 오면 즉시 취소하는 조건도 검사해요.

실제 Bridge `/status` 조회에서는 Provider 세션이 없었고, Orca 연결은 `connected`였지만 모든 Worker의 활동이 `unknown`이었습니다. 명시적 Live Idle은 관측하지 못했으므로 GUI와 Headless 결과는 모두 합성 세션 fixture 검증입니다. 원본 이미지·2560×960 지도·캐스트·대시보드·Bridge 계약은 변경하지 않았어요. 이미지 생성, 승인 승격, 릴리스 검증, 커밋은 수행하지 않았습니다.

[접근](images/captures/activities/social/task64-idle-approach.png) · [인사](images/captures/activities/social/task64-idle-greet.png) · [화답](images/captures/activities/social/task64-idle-reply.png) · [복귀 이동](images/captures/activities/social/task64-idle-return.png) · [출발점 복귀](images/captures/activities/social/task64-idle-returned.png) · [실행 로그](task64-validation.log)

캡처는 900×600 실제 Godot GUI에서 슬롯 2 우사기의 시사 방문을 기록했으며, 화면에 `Codex session_idle fixture`와 `실제 Orca Live Idle: NOT_TESTED`를 표시했습니다. 인사·화답·복귀 캡처를 직접 열어 대사와 미승인 게스트 표기를 확인했어요.
