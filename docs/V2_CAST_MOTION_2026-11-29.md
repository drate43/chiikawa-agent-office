# V2 주역 미달 동작 재검수

라코 제초의 첫 전환을 앞당기고, 시사와 모몽가의 뒤 대각에서 발 중심을 이동 기준점에 맞췄다. 쿠리만쥬는 한 모금 뒤 컵을 정리하는 자세를 더 오래 표시한다. [직전 주역 검수](V2_CAST_FOLLOWUP_2026-11-29.md)의 다섯 항목과 **80점 초과** 기준으로 다시 채점했다.

| 우선순위 | 장면 | 전 → 후 | 총괄 화면 판정 |
| --- | --- | ---: | --- |
| 1 | 라코 풀 당김 | 80 → 80 | 실제 들판 5206에서 낮은 자세가 1.15초에서 0.90초로 줄었다. 2.70초 루프는 2.40초로 줄었다. 두 그림 사이에서 손과 뿌리가 같은 순간에 위로 도약한다. [연속 전후](evidence/v2_cast_motion_20261129/rakko-field.webp) · [주요 시점](evidence/v2_cast_motion_20261129/rakko-beats.jpg) |
| 2 | 모몽가 정측면·대각 | 78 → 78 | 북동·북서의 평균 발 중심이 수평 기준과 일치한다. 정측면에는 양쪽 눈과 귀가 보이고 앞·뒤 대각에서 꼬리가 가린 지지발의 교대는 여전히 흐리다. [6방향 연속 전후](evidence/v2_cast_motion_20261129/momonga-directions.webp) |
| 3 | 시사 뒤 대각 | 80 → 80 | 북동·북서 발 중심이 평균 1.885px 오른쪽에서 0px로 보정됐다. 갈기와 귀가 정후면처럼 읽히는 실루엣은 남았다. [뒤 대각 연속 전후](evidence/v2_cast_motion_20261129/shisa-directions.webp) |
| 3 | 쿠리만쥬 앞 대각·컵 복귀 | 80 → 80 | 앞 대각의 평균 발 중심 오차 0px를 확인했다. 한 모금 끝의 숨 내쉬기에서 0.15초를 덜고 마지막 정리에 더했다. 2.61초 전체 길이를 유지했으며 복귀 때 컵 위치와 손 윤곽이 한 번에 바뀐다. [앞 대각 연속 전후](evidence/v2_cast_motion_20261129/kurimanju-directions.webp) · [잔 정리 연속 전후](evidence/v2_cast_motion_20261129/kurimanju-sip.webp) |

모몽가 뒤 대각의 평균 수평 오차는 약 0.15px에서 0px로 줄었다. 시사와 모몽가 모두 발 높이는 이동 기준점 아래 2px이며, 기존 보행 주기와 회전 중 발 순서, 몸 배율을 유지했다. 이 수치는 셀 하단의 발 픽셀 중심과 월드 원점의 거리다. 발이 지면에 닿은 동안의 개별 발 추적은 별도다. [전체 방향 비교표](evidence/v2_cast_motion_20261129/directions.jpg) · [접지 전](evidence/v2_cast_motion_20261129/contacts-before.log) · [접지 후](evidence/v2_cast_motion_20261129/contacts-after.log)

## 자연 발생과 회귀

Godot 4.7.2 Compatibility에서 같은 확대율의 변경 전후 화면을 촬영했다. 들판과 방향 비교는 1.85배, 쿠리만쥬 쉼터는 2.5배다. 방향 비교는 제자리에서 방향을 바꾸며 재생했고, 자연 발생은 새 저장에서 사용자 선택이나 상태 주입 없이 실행했다. 동일 시드에서 시사의 북동 노동 출근, 모몽가의 동쪽 노동 출근, 쿠리만쥬의 남동 강변 이동, 라코의 들판 5207 자율 제초가 같은 시점에 발동했다. 600초 시뮬레이션에서는 쿠리만쥬의 자율 한 모금을 관찰하지 못했다. 컵 연속 화면은 기존 쉼터 일감을 선택해 실제 도착 뒤 습관이 시작되고 복귀한 장면이다. [자연 발생 화면](evidence/v2_cast_motion_20261129/natural.jpg) · [시사](evidence/v2_cast_motion_20261129/natural-shisa-walk.webp) · [모몽가](evidence/v2_cast_motion_20261129/natural-momonga-walk.webp) · [쿠리만쥬](evidence/v2_cast_motion_20261129/natural-kurimanju-walk.webp) · [라코](evidence/v2_cast_motion_20261129/natural-rakko-work.webp) · [실행 로그](evidence/v2_cast_motion_20261129/natural-target-after.log)

전체 Godot 회귀 333/333, 인접 회귀 12/12, 네이티브 습관 검사 86/86이 통과했다. 변경 전 프로젝트에서 확장된 보행 검사를 실행하면 시사·모몽가 뒤 대각 네 접지 단언이 실패하고, 변경 후 모두 통과한다. 라코는 클립 로더가 새로 선언한 네 시간값을 재생하는지 검사하고 기존 노동·독서·검 동작을 함께 확인했다. 시사·쿠리만쥬 전문가의 빈손 정지 셀 교체는 캔 위치와 원래 정지 상태 기준을 깨뜨려 되돌렸다. [전체 회귀](evidence/v2_cast_motion_20261129/full.log) · [인접 회귀](evidence/v2_cast_motion_20261129/regression.log) · [습관 검사](evidence/v2_cast_motion_20261129/sip-after.log) · [변경 전 접지 단언](evidence/v2_cast_motion_20261129/baseline-negative.log)

추가 시드 세 개를 각각 900초 동안 탐색했으며 자율 한 모금은 관찰되지 않았다. 쉼터 재현에서는 정지 발 피벗, 컵 손잡이, 업무 중단 시 자세 오버레이 해제를 검사했다. 에셋 검사는 109/109, 행동 클립 검사는 338/338이다. [추가 자율 탐색](evidence/v2_cast_motion_20261129/natural-sip-scan.log) · [자세 검사](evidence/v2_cast_motion_20261129/test_idle_kurimanju_pose.log) · [클립 검사](evidence/v2_cast_motion_20261129/test_idle_action_clip_scope.log)

화면 검사에서 저장된 PNG 822장에 검은 화면이나 빈 화면이 없었다. 프로젝트 루트에서 아래 명령으로 자연 발생 화면을 새 임시 디렉터리에 재현할 수 있다. [프레임 검사](evidence/v2_cast_motion_20261129/frame-integrity.log)

```sh
capture_dir=$(mktemp -d)
CHIIKAWA_WEATHER=clear godot --path godot --resolution 1280x800 --fixed-fps 24 \
  --script "$PWD/docs/evidence/v2_cast_motion_20261129/natural-target.gd" -- "$capture_dir"
```

## 담당과 남은 원화

- 라코 애니메이터 `ctx_cb339f468785`는 `godot/assets/candidates/rakko_action_clips/rakko_dir05_grass_pull/action.json`의 프레임 시간을 조정했다. 뿌리가 붙은 채 힘을 주는 손, 풀과 흙이 손을 따라 분리되는 순간, 다음 잡기를 준비하는 복귀와 남동 방향 전용 셀이 필요하다.
- 모몽가 보행 전문가 `ctx_3379e0818497`는 `godot/assets/candidates/momonga_ground_walk_context_v1/manifest.json`에 방향별 접지와 부족한 셀을 기록했다. 정측면 좌우 4셀씩, 앞·뒤 대각에서 꼬리 아래 근거리와 원거리 지지발이 번갈아 읽히는 접지·통과 셀이 필요하다.
- 시사·쿠리만쥬 자세 전문가 `ctx_7220427a4108`는 기존 자산 대조와 실험을 수행했다. 검수 후 해당 작업자 변경 파일은 없다. 시사는 갈기 안쪽과 반대 귀가 분리되는 뒤 3/4 보행이 필요하다. 쿠리만쥬는 앞 3/4에서 잔과 반대 손, 지지발이 구분되는 그림과 컵을 내려놓고 빈손으로 업무에 들어가는 연결이 필요하다.
- 총괄 `ctx_abac4ce12ae9`는 `idle_resident.gd`와 `idle_resident_habit_catalog.gd`를 통합하고 `test_idle_village_diagonal_walk.gd`와 `test_idle_action_clip_scope.gd`를 갱신했다. Godot·Scenario Animation·Scenario Godot Expert와 Sprite Forge의 generate2dsprite 기준으로 프레임 시간, 고정 피벗, 단계 전환과 재생 화면을 검수했다. Orca 작업자들은 Codex 에이전트로 실행했다. 대조한 기존 PNG 24개의 해시를 기록했다. [원본 해시](evidence/v2_cast_motion_20261129/source-sha256.txt)

공식 캐릭터와 게임 에셋 복제 없이 기존 후보만 사용했다. 80점 초과에 필요한 동작 원화는 위 장면에 해당하며, 정식 배포의 권리·승인 상태는 기존 릴리스 게이트를 따른다.
