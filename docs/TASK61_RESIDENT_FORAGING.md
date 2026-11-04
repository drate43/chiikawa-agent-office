# Task61 임시 주민의 게임 채집

확인된 조사 활동의 임시 주민이 숲까지 걷고 기존 수풀을 예약해 채집하도록 연결했습니다. 주민의 작은 몸 움직임과 수풀 반응은 게임 연출이며, AI 진행률·도구 결과·성공을 만들지 않아요. 2026-11-04부터 현재 목적지는 `resident_rules.gd`의 `forest_marron`이며, 문구는 `주민 · 마롱글라세 채취 (게임)`입니다. 아래 기존 수풀·GUI 기록은 교체 전 검증이에요.

동작 조건의 원본은 [`resident_manager.gd`의 `update_orca_resident`](../godot/scripts/resident_manager.gd)에 있어요. 기존 부모 관계 검증으로 주민이 된 세션 중 연결된 실행 상태의 `researching`만 채집하며, 조치 요청이 있으면 중단합니다. `unknown`은 기존 중립 산책·인사로 돌아갑니다.

[`temporary_resident.gd`의 `set_foraging`](../godot/scripts/temporary_resident.gd)는 주민 인스턴스 ID로 기존 수풀의 `reserve/start_work/release`를 호출합니다. 주인공 슬롯이나 다른 예약을 가져오지 않으며, 게임 한 주기 뒤 3초 쉬고 빈 수풀이 없으면 1초 간격으로 다시 확인해요. 소모·재생 규칙은 [`interaction_object.gd`](../godot/scripts/interaction_object.gd)가 원본이며 변경하지 않았습니다. 중복 스냅샷은 이동·예약·트윈을 재시작하지 않아요. 이 예약 루프를 재사용하는 Orca 주민의 coding 연결은 [Task66](TASK66_RESIDENT_WEEDING.md)을 참조하세요.

활동 변경·승인 요청·Orca/Bridge 단절·실패·중단·완료·직접 제거·Mock 전환에서는 예약과 트윈을 해제합니다. 기존 구역 복귀·산책·인사 처리를 유지했어요. 채집 중 문구는 `주민 · 채집 (게임)`으로 줄이고 몸 위로 올려 인접 캐릭터와 겹치는 부분을 줄였어요.

## 검증

- `test_resident_foraging.gd`: 시작·독립 예약·스냅샷 중복·몸/수풀 반응·주기 제한·재생 재사용·전부 사용 중 대기·세 캐스트 공존·활동/승인/Orca/Bridge 취소·실패/성공/중단/직접 제거·게임 주기 전후 레지스트리 불변을 확인했습니다.
- 기존 `resident_greeting`, `resident_stroll`, `resident_hamlet`, `claude_child_resident`, `living_foraging`, `behavior_interactions`, `orca_world`, `foraging_inventory`, `character_cast`가 headless에서 통과했습니다.
- `test_resident_foraging_gui.gd`: 실제 900×600 Godot GUI에서 합성 스냅샷으로 세 캐스트와 주민의 자연 이동 → 몸/수풀 반응 → 취소 → 주거지 산책 복귀를 연속 실행했어요. 최종 화면은 미니맵을 켠 상태로 확인했습니다.

명령은 `godot --headless --path godot --script res://tests/test_resident_foraging.gd`이며, GUI는 `godot --path godot --fixed-fps 60 --script res://tests/test_resident_foraging_gui.gd`입니다. 출력은 [검증 로그](task61-validation.log)에 보관했습니다. GUI 캡처는 [이동](images/captures/activities/foraging/task61-resident-move.png), [채집](images/captures/activities/foraging/task61-resident-work.png), [복귀](images/captures/activities/foraging/task61-resident-return.png)로 보관했습니다.

이번 결과는 **Fixture** 검증입니다. 실제 중첩 Orca Worker의 **Live 채집은 NOT_TESTED**이며, 깊이 제한 변경이나 Claude Live 실행은 하지 않았습니다. 알려진 `navigation_contacts` 기존 실패는 이번 범위에서 수정하지 않았어요. PNG 원본·맵·Bridge/Orca 어댑터·캐스트·승인 상태는 변경하지 않았습니다.
