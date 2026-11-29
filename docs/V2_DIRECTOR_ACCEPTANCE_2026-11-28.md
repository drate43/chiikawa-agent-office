# 치이카와 오피스 V2 총괄 검수

2026-11-28 로컬 Godot 4.7.2, macOS OpenGL/Metal. 주거·시장·라멘·노동·외곽 토벌 동선과 주민 생활, AI 세션 표시를 같은 작업 트리에 통합했다. 시작 시 작업 중이던 X28–X30, 모몽가 로더와 맵 설계 초안을 보존하고 구현 과정에서 필요한 부분을 확장했다. 아래 에셋은 로컬 PoC에서 검수한 후보이며 릴리스 승인 기록은 없다.

## 담당과 변경 파일

| 담당과 실제 모델 | 작업과 파일 | 선택 근거 |
| --- | --- | --- |
| 맵·배경 · GPT-6.2-Sol | `idle_v2_layout.gd`, `idle_event_map_extension.gd`, `idle_expanded_map_labels.gd`, `village.json`, `test_idle_v2_district_routes.gd`, `test_idle_expanded_map_labels.gd`. [지도와 고증](V2_MAP_REDESIGN.md) | Godot 길 그래프의 독립 구현과 반복 검증 |
| 일감·갑옷·토벌 · GPT-6.2-Sol | `idle_venue_staff.gd`, `idle_event_staff.gd`, `idle_world_event_adapter.gd`, `expanded_world_events.json`, `test_idle_labor_ticket_variety.gd`, `test_idle_expanded_world_events.gd`, `test_idle_ticket_equipment_world.gd`. [창구](</private/tmp/idle-armor-integrated/report.md>) · [장비](</private/tmp/idle-ticket-equipment/report.md>) | 기존 사건의 제한된 상태 변경과 회귀 |
| 캐릭터 · GPT-6.2-Sol, 독립 화면 검수 · GPT-6.1-Terra | `cast_art.gd`, `idle_resident.gd`, `test_idle_hachiware_existing_walk.gd`, `test_idle_wake_after_nap.gd`, `test_momonga_ground_walk.gd`. [수면·보행](</tmp/chiikawa-cast-qa/sleep/report.md>) · [정측면 비교](</tmp/chiikawa-cast-qa/profile-ab/report.md>) · [독립 시각 평가](</tmp/chiikawa-cast-qa/independent-review.md>) | 프레임 등록과 GDScript 연결에 Sol, 외형·가림·전환의 독립 시각 판정에 Terra |
| 독자 모브 · GPT-6.2-Sol | `idle_v2_neighborhood_actor.gd`, `idle_background_mob.gd`, `draw_v2_neighborhood_atlases.py`, `v2_neighborhood_mobs/*.png`, `test_idle_background_mob.gd`, `test_idle_v2_neighborhood.gd`, `test_idle_v2_mob_reverse_crossing.gd`. [에셋과 해시](../godot/assets/candidates/v2_neighborhood_mobs/REPORT.md) · [자연 발생 재검수](</private/tmp/chi-v2-natural-mob-qa/REPORT.md>) | 독자 2D 후보와 실제 주민 교행의 반복 수정 |
| 관계·조건부 사건 · GPT-6.2-Astra | `idle_resident_rules.gd`, `idle_exploration_choice_rules.gd`, `idle_world_event_rules.gd`, `resident_relationships.json`, `relationship_world_events.json`, `test_idle_resident_relationships.gd`, `test_idle_relationship_bridge.py`. [관계별 공식 근거와 화면](evidence/idle_relationships_20261128/REPORT.md) | 활동, 최근 동행, 예약, AI 제어권이 함께 작동하는 경계 검증 |
| 생활 습관·쿠리만쥬 · GPT-6.2-Sol | `idle_resident_habits.gd`, `idle_resident_habit_catalog.gd`, `idle_resident_habit_rules.gd`, `idle_kurimanju_poses.gd`, `poses.png`, `one_hand.png`, `test_idle_resident_habits_world.gd`, `test_idle_kurimanju_pose.gd`. [습관](evidence/idle_resident_habits_20261128/REPORT.md) · [한 손·표정 전후](evidence/idle_kurimanju_pose_20261128/REPORT.md) | 기존 포즈 재사용, 후보 등록, 전환 회귀 |
| 실내 UI·라멘집 · GPT-6.2-Astra | `idle_interior_view.gd`, `idle_ramen_room.gd`, `ramen_counter_room_20261128/room.png`, `test_idle_interior_view.gd`, `test_idle_interior_zoom.gd`, `test_idle_ramen_room.gd`. [작은 창과 일반 창](evidence/idle_interiors_20261128/README.md) · [두 직원과 손님](evidence/ramen_counter_room_20261128/REPORT.md) | 화면 크기, 카메라, 입력, 직원 방문 상태와 가구 좌표를 함께 검증 |
| 통합 · GPT-6.2-Sol, 독립 동선·상태 QA · GPT-6.2-Astra | `idle_village.gd`, `idle_armor_hub.gd`, `tools/build_local_app.mjs`의 관계 데이터 목록과 관련 Live·사건 검사. [독립 동선·이전 저장·실제 세션 QA](</private/tmp/chiikawa-director-hwA4vw/QA.md>) | 공유 월드 단일 소유와 통합 회귀. Astra는 복합 동선·이전 저장·실제 Provider 선점의 독립 재현 |

## 참고와 화면 판정

- 지도 76→85점. TV의 집·상점·노동·출정 및 귀환 장면과 공식 포켓의 토벌 기능을 확인했다. 길과 시설의 방위·거리, 전용 진입과 귀환 경유점, 보상 보고 순서는 V2 구성이다. [지도 근거·갈림길](V2_MAP_REDESIGN.md) · [전체 화면](</tmp/chi-v2-map-full.png>)
- 노동 창구 77→89점. 접수·현장·보고·보상 자세를 분리하고 시설 표지와 주민 이름의 겹침을 줄였다. 기존 토벌 여섯 종과 새 결말 여섯 가지를 확인했다. 치이카와·하치와레·라코·우사기는 확인 범위 안의 장비를 연결했다. 우사기의 양끝 빛은 55화의 막대와 나가노 원작의 분출을 참고한 게임용 효과다. 소유권 및 검증 수준은 장비별 보고에 남겼다. [접수 화면](</private/tmp/idle-armor-integrated/relocated/01-receipt.png>) · [55화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/055.jpg) · [나가노 공식 원작](https://x.com/ngnchiikawa/status/1363424740673687553)
- 수면 87점, 공간 축척 81점, 보행 연결 85점. 하치와레가 동굴 바닥에서 눕는 공식 컷을 대조했다. 확인되지 않은 나머지 잠자리와 방향은 V2 연출로 기록했다. 하치와레·우사기 정측면은 89·84점으로 수정했다. 모몽가의 정후면 전환은 86점이며 정측면은 72점이다. 다섯 주민은 별도 대각 원화가 없어 승인 후보가 생길 때까지 현재 포즈를 유지한다. [동굴 공식 컷](https://mezamashi.media/articles/-/4762?page=2) · [실제 수면 화면](</tmp/chiikawa-cast-qa/sleep/integrated-night-hachiware.png>) · [연속 보행](</tmp/chiikawa-cast-qa/sleep/resident-strides.avi>)
- 쿠리만쥬 정지 89점, 찡그림 88점, 한 손 연출 91점. 캔을 한 손에 유지하며 들어 마시고 내린 뒤 실제 얼굴이 바뀐다. 두 발 접지와 기존 걷기 32프레임을 확인했다. [전후](evidence/idle_kurimanju_pose_20261128/one-hand-before-after.png) · [연속 화면](evidence/idle_kurimanju_pose_20261128/one-hand-sip.webp)
- 독자 모브 낮·밤 86점, 가까운 교행 87점. 도토리·조개·책·갈대가 서로 다른 실루엣과 동선을 갖는다. 기본 사건 배역은 유지했다. 좁은 교차에서는 작은 외곽 겹침이 남는다. [낮](</private/tmp/chi-v2-natural-mob-qa/day.png>) · [밤](</private/tmp/chi-v2-natural-mob-qa/night.png>) · [정지 모브 교행](</private/tmp/chi-v2-natural-mob-qa/parked-after.png>)
- 실내 전체 표시 4/4, 라멘 네이티브 기능·화면 검사 48/48. 두 창에서 방·주민·가구를 같은 비율로 1~3배 확대하고 드래그와 전체 보기, 닫기 및 업무 표식 고정을 확인했다. 공식 42·125·166화에서 좌석·카운터·직원 관계를 확인하고 새 실내 구도는 독자적으로 구성했다. 두 직원과 손님이 동시에 보인다. 300%에서는 팬 위치에 따라 하체와 안내가 잘린다. [125화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/125.jpg) · [작은 창](evidence/ramen_counter_room_20261128/room_800x500_150.png) · [일반 창](evidence/ramen_counter_room_20261128/room_1440x810_150.png)
- AI 실제 배정은 이동 전부터 파란 업무, 주황 승인, 보라 입력 배지로 보인다. 종료·해제·단절 유예 만료 후 배지가 사라지고 생활이 복귀한다. [실행](</tmp/chiikawa-v2-live-badges/working.png>) · [승인](</tmp/chiikawa-v2-live-badges/approval.png>) · [입력](</tmp/chiikawa-v2-live-badges/input.png>) · [해제](</tmp/chiikawa-v2-live-badges/released.png>)

설치된 Godot·Sprite Forge 스킬에서 고정 128/160px 프레임, 공통 발 피벗, 보행 위상, 루프, 실제 게임 크기와 확대 후 실루엣 대조를 적용했다. 모브 원화는 로컬 생성 스크립트, 라멘 배경은 텍스트 기반 내장 이미지 생성, 나머지는 기존 스프라이트와 독자 V2 포즈·효과를 사용했다. 유료 외부 API 호출은 없었다.

## 통합에서 발견해 보완한 결함

- 확장 전용 노드의 이동으로 X12·13·14·22가 멈췄다. 기존 좌표를 복원하고 남서 순환로를 일반 갈림길로 옮겨 임시 배역 진입점 두 연결을 복구했다. 서쪽 교행 간격은 0.83→55.8px였고, 양쪽 모두 목적지에 도착했다. 외곽 활동이 진행 중이면 지도 축소를 늦추어 기존 활동이 사라지는 오류를 막았다. [교행 실화면](</tmp/chiikawa-v2-live-badges/cross-passing.png>)
- 주민에게 집 수면 행동 키를 전달해 낮에 서고 밤에 눕도록 했고, 체류 중 낮밤이 바뀌면 갱신한다. 외곽 지명이 주민 얼굴을 가리면 지나갈 때만 지명을 숨긴다.
- 모브가 정차해 필수 경유점을 막던 문제를 정차점 이동과 우회 대기로 보완했다. 좁은 길에서 4초 이후에도 발 간격 24px를 사용한다. 이름표 겹침, 쿠리만쥬 한쪽 발과 양손·캬아 모양, 실내 잘림도 각각 분리해 수정했다.
- 관계 카탈로그가 추가됐는데 확장 검사가 이전 합계를 사용하던 문제와, X12 시험에서 앞서 발생한 자동 일감이 참여 조건을 막던 문제를 검사 경계에서 수정했다.

## 최신 공유 작업 트리의 실행 결과

Godot 헤드리스 19/19. 구역 경로 61/61, 일감 190/190, Live 생활 복귀 199/199, 기존 사건 50/50, 확장 사건 507/507, 관계 74/74, 습관 86/86, 쿠리만쥬 109/109, 혼잡 15/15, 토벌 장비 292/292 및 X12 훈련, 저장 복구, 실내 확대·팬, 단절·재연결을 통과했다. 가속 30분 자연 발생은 20건·15종·주민 8명, 첫 장면 55.2초, 최대 공백 200초였다.

네이티브 검사는 모브 낮·밤 49/49, 반대 교행 10/10, 토벌 장비 305/305, 라멘 48/48, 쿠리만쥬 122/122, 실내 확대·팬을 통과했다. Claude 훅·Bridge 관계 검사 75/75와 작업·승인·입력·작업 네 방문 연속 WebSocket 검사도 최신 공유 트리에서 통과했다. 도토리 모브가 정체돼 38번 경유점을 막으면 승인 배역을 반환하지 못하는 문제를 계측으로 재현했고 정차점 세 곳을 작업대 옆 여백으로 옮겼다. [Bridge 원인·수정 전후](</private/tmp/chi-v2-bridge-lease/REPORT.md>) · [최신 검사 로그](</tmp/chiikawa-v2-director-regression>)

## 남은 검수 범위

모몽가 정측면 및 다섯 주민의 고유 대각 이미지, 일부 보행과 토벌의 공식 연속 프레임 및 타임코드, 치이카와·하치와레 외 집의 잠자리 근거, 1배속 장시간 무입력 관람과 관계 사건 자연 빈도는 추가 자료가 필요하다. 일반 모드·특정 고배율에서 HUD와 주민이 겹치는 구도, 작업대 가림과 일부 토벌 표지의 텍스트 밀도가 남는다. 실내 라멘 동작은 좌석과 직원 역할을 표시하며 실내 보행은 검사 범위 밖이다.

실제 Codex 세션 한 개는 격리 Bridge에서 포셰트 방문 선점부터 작업 지점과 복귀까지 확인했다. Claude 훅·WebSocket, 승인·입력, 분리·재접속은 격리 입력으로 검증했다. 실제 다중 Provider 동시 운행과 운영 계정 승인·입력, 이미 열려 있는 사용자 앱 갱신, 릴리스 패키지와 권리 승인은 미검수다.
