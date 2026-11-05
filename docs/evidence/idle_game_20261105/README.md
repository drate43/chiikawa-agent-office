# 방치형 마을 관람 증거 · 2026-11-05

이 폴더는 Godot `--script` 하네스의 1배속 실시간 렌더와 뷰포트 입력 이벤트 주입 결과를 보존합니다. macOS 네이티브 앱 창을 사람이 클릭하거나 닫은 검증은 아닙니다. QA 격리 저장을 사용했고 기존 사용자 앱은 종료된 상태로 유지했습니다.

[실제 Claude 세션의 headless 연결 기록](claude_live_headless_report.json)은 별도 검증입니다. 대상 세션만 허용한 임시 Bridge에서 실제 CLI 로그를 받았고, 게임 시간은 약 10배로 진행했습니다. 네이티브 화면 검증이나 실제 승인·입력 대기 검증으로 해석하지 않습니다.

| 파일 | 확인 범위 |
| --- | --- |
| `old_two_branch_30min.json` | 이전 두 갈래 길의 30분 이동·활동·복원 원본 로그 |
| `new_loop_30min.json` · `new_loop_30min.png` | 새 순환 지면의 30분 로그·종료 화면. 작업자 몸 관통 수정 전 기록 |
| `work_crossing_fixture_pass.png` | 좌표 이동 뒤 짧은 fixture에서 작업자와 통행자가 분리된 화면. 다음 장시간 관람에서는 다시 겹쳐 P1로 재개됨 |
| `work_crossing_recur_39s.png` · `work_crossing_recur_43s.png` | 새 30~60분 관람 초반에 재발한 작업자 머리 위 통과 화면 |
| `shade_pair.png` | 보정 그늘막과 두 주민의 대면·머리 위 대사 |
| `garden_offline_return.png` | 별도 프로세스 복귀의 성숙한 수풀·요약 화면 |
| `garden_flower_pair.png` | 복귀 뒤 공동 꽃 관찰 장면 |
| `garden_pair_departure_fixed_0s.png` | 공동 수풀 출발 프레임 겹침 수정 뒤 두 주민·이름·문구 분리 화면 |
| `garden_43min_report.json` · `garden_30min.png` | 수풀 포함 43분26초 실시간 렌더의 주요 장면·선택·최종 상태 요약과 30분 화면. 프레임별 위치 기록은 제외했고 일터 통행 겹침 수정 전 결과입니다. |
| `flower_plant_unlocked_before_ui.png` · `berry_replant_unlocked.png` | 완료 버튼 정리 전 꽃/열매 선택의 화면 우선순위 |
| `garden_flower_observed_41min.png` | 41분36초 2인 꽃 관찰 뒤 앨범·재심기 해금 화면 |
| `work_corridor_fixed_654.png` | 654초 겹침과 같은 출발·목표·점유 조건에서 작업 자리 경유를 고친 1배속 화면 |
| `garden_look_cue_6s.png` | 기존 look 클립과 12초 머리 위 ‘수풀을 살펴요’ 문구의 1배속 화면 |
| `live_workbench_fixture.png` | fixture 세션 두 건의 중립 포즈·전경 작업대·각자 머리 위 사실 문구. 실제 Provider 이벤트 화면은 아님 |
| `shared_meal_garden_gather.png` · `shared_meal_both_eating.png` | 수풀을 함께 본 재배 회차의 공동 식탁: 수풀 양쪽 합류 뒤 같은 상과 바구니를 두고 2인 식사하는 1배속 화면 |
| `live_pair_meal_request.png` · `live_pair_after_meal_travel.png` · `live_pair_at_workstation.png` | fixture AI 요청의 1배속 화면: 식사 중 요청에도 두 주민은 자리를 지키고, 식사 종료 뒤 한 명만 걸어서 작업대로 이동해 머리 위 상태를 표시합니다. 실제 Provider 이벤트 화면은 아닙니다. |
| `meal_late_20min_report.json` · `meal_late_berry_observed.png` · `meal_late_finished.png` | 식사를 한 번 마친 저장 상태에서 열매를 재심고 실제 1배속 20분 관람: 약 16분 열매 2인 관찰, 약 17분 두 번째 공동 식사 완료. 재료는 재심기 직후 12→관찰 시 22→식탁 준비 후 14→종료 16개입니다. |
| `hachiware_walk_E_0_current.png` · `hachiware_walk_E_1_current.png` | 현재 하치와레 E방향 `walk_placeholder.res`에서 추출한 128px 두 프레임. 6fps로 실제 교체되지만 발 교대가 게임 크기에서 거의 안 보입니다. |
| `hachiware_existing_v3_walk_1x_triptych.png` | 기존 4프레임 걷기 후보를 새 마을 크기에 맞춰 재사용한 뒤, E방향 이동 중 0·100·200ms를 같은 화면 범위에서 잘라 나란히 놓은 1배속 판독 자료입니다. 위 두 장은 교체 전 리소스의 비교 자료입니다. |

옛 로그의 즉시 역주행 `98/121`에는 전체 목적지 전환이 들어가고, 새 로그의 `0/106`은 연속 **단독 이동** 전환입니다. 분모와 집계 범위가 달라 같은 지표로 직접 비교하지 않습니다. `ROADMAP.md`의 판정과 `NEXT_TASKS.md`의 미완료 게이트를 함께 확인합니다.
