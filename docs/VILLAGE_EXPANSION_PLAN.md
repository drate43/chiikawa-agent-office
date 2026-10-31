# 치이카와 에이전트 오피스 마을 확장 진행 현황

## 현재 구현과 원래 방향

현재 Godot 월드는 초기 1600×960에서 주거지를 포함한 2048×960, 동쪽 산책길을 포함한 2560×960을 거쳐 화면 비율에 맞춘 기본 2048×1152로 재배치했습니다. 선택형 확장 후보는 2304×1280입니다. 기존 활동 구역 7개와 주거지의 활동 매핑을 보존하고 동쪽 산책길을 연결했어요. Task70에서는 기존 경계 안에 작은 강변 공동 물터와 산책길 연결을 추가했습니다. 구역·입구·길·소품 배치는 [`village_layout.tres`](../godot/world/village_layout.tres)가 원본입니다. 현재 크기는 최종 맵 크기나 전체 배경 기획의 완성을 뜻하지 않습니다.

마을 그림 [집 후보](../godot/assets/candidates/village_cottage_v1/REPORT.md)와 [전체 지도 콘셉트](../godot/assets/candidates/village_concept_v1/REPORT.md)는 원작 배경 고증과 기존 길 좌표 검수를 통과하지 못해 런타임에서 사용하지 않습니다. [러프 시안](../godot/assets/candidates/village_rough_v1/REPORT.md)의 길·집·나무는 실제 지도와 어긋나 이중 윤곽을 만들었으므로 표시를 중단했습니다. 현재는 [지면 전용 후보](../godot/assets/candidates/village_ground_v1/REPORT.md)와 [길 표면 후보](../godot/assets/candidates/village_road_stamp_v1/REPORT.md)를 유지하고, 나무·수풀·바위·숲 바닥·벤치·둥근 쉼터는 [새 색·선 통일 시안](VILLAGE_CANON_STYLE_PASS.md)을 게임 화면에 적용했습니다. 지면·길 무늬·숲 바닥·벤치는 [배경 타일 레이어](VILLAGE_TILE_LAYERS.md)에 배치하고, 충돌과 앞뒤 가림이 필요한 나무·수풀·바위는 기존 개별 오브젝트를 사용합니다. 실제 길·구역·충돌은 `village_layout.tres`의 새 배치를 따릅니다. V1의 갑옷 매니저 작업 공간을 참고해 풀 수거대·라멘 카운터·포셰트 진열대를 배치했습니다. 집·숲 통나무·꽃 수풀·강변 물터 변형도 [생성 후보 기록](../godot/assets/candidates/village_life_generated_v1/REPORT.md)의 미승인 PNG를 로컬 PoC에 적용했습니다. 이 소품은 공식 원화가 아니며 릴리스 승인 에셋으로 취급하지 않습니다. [재배치된 기본 지도](images/captures/world/map/village-compact-base-v3-1280x720.png)와 [확장 후보](images/captures/world/map/village-compact-expanded-v3-1280x720.png)를 화면에서 비교할 수 있습니다. [이전 배치 전체 지도](images/captures/world/concepts/village-canon-style-overview.png), [채집 숲](images/captures/world/concepts/village-canon-style-forest.png), [쉼터](images/captures/world/concepts/village-canon-style-rest.png), [주거지](images/captures/world/concepts/village-canon-style-hamlet.png) 화면에서 배치를 볼 수 있습니다.

생활 동선 점검(2026-10-26)에서 기본 2560×960과 선택형 확장 3200×960 모두 주거지에서 쉼터·잡초 구역으로 가는 최단 경로가 토벌 구역 중심을 지나던 것을 확인했습니다. `village_layout.tres`에 주거지→쉼터 남쪽 생활길을 연결하고 길 위 관목을 옮겼으며, `world_builder.gd`의 토벌 중심 통과 비용을 높여 평상시 이동이 이 길을 선택하도록 했습니다. 명시적 토벌 목적지는 계속 도달합니다. 새 지도 크기에서도 카메라·미니맵과 생활 동선 계약을 검사하며, `test_daily_living_route.gd`가 두 지도에서 경로·장애물 여유·실제 도보 이동을 검사합니다. [공식 애니메이션 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)는 잡초 뽑기와 토벌을 생활 활동으로 확인하는 근거이며, **마을의 좌표·길 모양·쉼터 배치는 게임용 재구성**입니다. 현재 선택형 지도는 가로·세로를 함께 확장한 후보이며 최종 설계는 아닙니다.

전체 기획의 원문은 [PROJECT_BRIEF.md](PROJECT_BRIEF.md), 기획서 대비 점검은 [BRIEF_GAP_REVIEW.md](BRIEF_GAP_REVIEW.md)에 있습니다. 초기 대화의 방향은 중앙 광장을 반드시 거치지 않고, 자연스러운 길·지형·생활 공간이 이어지며 이후 장소를 덧붙일 수 있는 마을입니다. 초기 기술안의 2560×1536은 당시 제안된 PoC 가정값이었고 최종 맵 크기로 확정된 값은 아닙니다. 실제 배치·건물 외형·최종 크기는 아직 정하지 않았습니다.

현재 세 캐릭터는 기본 PoC 풀입니다. 원래 기획에는 고증을 거쳐 더 많은 원작 캐릭터가 등장하는 방향이 포함되어 있습니다. `village_world.gd`의 `CHARACTER_CAST`에 프로필·걷기·행동 리소스·속도를 함께 등록하며, 추가 Mock Agent는 현재 세 캐릭터를 반복 사용합니다. Live 캐릭터 슬롯은 등록된 캐릭터 수를 상한으로 사용합니다. `godot/assets/generated/`에는 승인된 캐릭터 결과가 아직 없으므로 새 원작 캐릭터를 추가하거나 기존 후보를 릴리스 승인으로 취급하지 않았습니다.

서브에이전트를 세계관 주민으로 표현하는 구성은 사용자가 추가한 아이디어입니다. Orca의 같은 Run에서 `parentDispatchId`가 실제 부모 Worker ID와 일치할 때만 주민 역할을 부여합니다. 주민은 세 캐릭터 슬롯을 점유하지 않고, 미승인 오리지널 로컬 PoC 이미지를 우선 표시합니다. 후보가 없으면 기존 Godot 도형으로 돌아갑니다. 활동이 미확인·Idle인 자유 주민은 주거지 산책과 게임 전용 물터 방문을 할 수 있고, 조치 대기·연결 끊김이면 멈추며, 확인된 작업 활동이 생기면 기존 활동 장소로 이동합니다. 물터 방문 조건과 예약·중단 정책은 [Task70 기록](TASK70_RIVERSIDE.md)을 확인해 주세요. 이미지와 도형 모두 신규 원작 캐릭터나 승인 에셋이 아닙니다. 구현 계약은 `godot/scripts/village_world.gd`와 `godot/scripts/temporary_resident.gd`를 확인해 주세요.

## 확장 순서 제안

| 순서 | 작업 | 완료 판단 |
| --- | --- | --- |
| ① 완료 | 기존 맵의 길·배경·장소를 점검하고 첫 확장 장소를 정했습니다. | 기존 7개 구역과 순환길을 유지했습니다. |
| ② 완료 | 마을 주거지를 기존 길 양쪽에 연결하고 집·길·휴식 지점을 추가했습니다. | 주거지와 기존 구역 간 Navigation 경로 및 GUI를 확인했습니다. |
| ③ 일부 완료 | 캐릭터 등록을 `CHARACTER_CAST`로 모으고, 검수된 캐릭터를 한 명씩 추가합니다. | 등록·8방향 검사 경로는 마련했습니다. 새 캐릭터의 고증 에셋이 아직 없습니다. |
| ④ 일부 완료 | 확인된 부모·자식 Worker 관계에 한해 서브에이전트를 주민 역할로 표현합니다. | 별도 임시 주민 후보 이미지·도형 fallback·주거지 이동·상세 정보가 세 주인공 슬롯과 동시에 동작합니다. 원작 고증 주민 에셋은 이후 단계입니다. |
| ⑤ 일부 완료 | 구역·주민·실제 Worker가 함께 있는 GUI에서 이동과 생활 연출을 검증합니다. | 발 Pivot 보정 후 세 캐릭터의 GUI 행동을 캡처했습니다. 실제 자식 Worker 검증이 남았습니다. |

원작 캐릭터 전체가 등장하는 기존 기획을 이어가되, 캐릭터 목록과 추가 순서는 아직 확정하지 않았습니다. 각 캐릭터는 기존 Canon Inspector와 에셋 검수 절차를 거쳐야 하며, 미승인 후보를 릴리스 에셋으로 승격하지 않습니다. 치이카와·하치와레·우사기의 몸 크기와 발 Pivot도 새 캐릭터를 추가할 때마다 같은 화면에서 확인합니다.

이 문서는 전체 기획의 진행 상태를 보존합니다. 현재 확장 크기를 최종 맵 크기로 확정하지 않으며, 추가 캐릭터 명단은 승인 가능한 원작 근거와 에셋 상태를 확인하며 채웁니다.

## 이번 단계 검증 범위

`test_resident_hamlet.gd`에서 합성 Orca 스냅샷으로 부모 ID 확인 전후의 주민 배정, 주거지 이동, 확인된 활동을 받은 뒤 기존 작업 구역 복귀, 미확인 부모의 격리를 확인했습니다. `test_organic_village.gd`, `test_orca_world.gd`, `test_agent_monitor.gd`, `test_village_life.gd`, `test_character_actions_v12.gd`도 통과했습니다. 실제 Godot GUI 캡처는 주거지·캐릭터 `/private/tmp/chiikawa-resident-hamlet.png`, 전체 맵 `/private/tmp/chiikawa-expanded-village.png`입니다. GUI의 부모·자식 Worker 입력은 합성 데이터이며, 실제 Orca 부모·자식 Worker Live E2E와 추가 캐릭터 고증 검수는 아직 수행하지 않았습니다.

Orca Run `run_eee54b22089e`에서는 메인 Worker 세 명이 주인공 슬롯을 모두 사용해도 확인된 자식 Worker가 별도 임시 주민으로 등장하도록 바꿨습니다. 같은 스냅샷 반복, 여러 자식, 클릭 상세, 확인된 활동 이동, 연결 끊김과 완료·실패·중단 구분, Mock 전용 모드 전환을 `test_resident_hamlet.gd`에서 검증했습니다. `test_orca_world.gd`, `test_organic_village.gd`, `test_mock_village_demo.gd`도 headless에서 통과했습니다. 별도 900×600 Godot GUI에서 [주거지의 주민](images/captures/characters/residents/chiikawa-resident-slots-world.png), [네 Worker 목록·주민 상세](images/captures/characters/residents/chiikawa-resident-slots-detail.png), [확정 완료 뒤 퇴장](images/captures/characters/residents/chiikawa-resident-slots-left.png)을 캡처했습니다. 모두 합성 Orca 입력이며 실제 중첩 Worker Live 검증은 위 Orca 깊이 제한 때문에 수행하지 않았습니다.

Orca Run `run_047bc24196fa`에서는 별도 주민 도형의 주거지 산책을 추가했습니다. `test_resident_stroll.gd`가 짧은 이동·휴식·주거지 경계, 중복 스냅샷, 조치 대기와 단절 시 정지, 재연결과 확인된 활동 전환, 완료 시 제거를 headless에서 검증했습니다. `test_resident_hamlet.gd`와 `test_orca_world.gd`도 통과했습니다. 별도 900×600 Godot GUI에서 [산책 중 위치 변화](images/captures/characters/residents/chiikawa-resident-slots-walking.png)를 이전 [주거지 화면](images/captures/characters/residents/chiikawa-resident-slots-world.png)과 비교했고, 세 주인공 슬롯·클릭 상세·퇴장도 같은 연속 fixture에서 통과했습니다. GUI와 headless 입력은 합성 Orca 스냅샷이며 실제 중첩 Worker Live 검증은 아직 없습니다.

Orca Run `run_be7cde396552`에서는 같은 Run의 확인된 부모 Worker와 자식 주민이 모두 중립 상태이고 작업을 방해하지 않을 때만, 주민이 부모 근처로 걸어와 짧게 인사하고 주거지로 돌아가도록 했습니다. `test_resident_greeting.gd`와 기존 주민·Orca 회귀 3개가 headless에서 통과했습니다. 별도 900×600 GUI에서 [접근](images/captures/activities/social/chiikawa-resident-greeting-approach.png), [인사·화답](images/captures/activities/social/chiikawa-resident-greeting-together.png), [주거지 복귀](images/captures/activities/social/chiikawa-resident-greeting-home.png)를 연속 재생했습니다. 인사 문구는 게임 연출로 표시하며 실제 Worker 간 협업으로 추정하지 않습니다. 실제 중첩 Worker Live 인사 검증은 남아 있습니다.

실제 Live 검증 시도 Run `run_7abdf5867360`의 Codex 부모 Worker `ctx_eac133253b18`는 자식 Worker 하나를 읽기 전용으로 시작하려 했으나 Orca가 `nested_worker_depth_exceeded`(요청 깊이 2, 현재 최대 1)로 거절했습니다. 자식 Dispatch는 생성되지 않았고 부모 Task는 실패로 보고되어 전용 세션을 해제했습니다. Orca 설정을 변경하거나 성공한 Live 검증으로 기록하지 않았습니다. 같은 대화의 초기 기획 재확인에서도 추가 캐릭터의 확정 명단·순서와 최종 맵 크기는 찾지 못했습니다.

설치된 Orca 1.4.239에서 `nestedWorkerMaxDepth=1`을 읽기 전용으로 확인했습니다. 이 버전의 CLI에는 해당 설정을 수정하는 공식 명령이 없어서 실행 중인 Orca의 내부 저장 파일은 직접 변경하지 않았습니다. 실제 자식 Worker Live 검증은 공식 설정 화면에서 최대 깊이를 2로 바꾼 뒤 다시 수행해야 합니다.

## 동쪽 산책길 PoC (Orca Task 56)

`east_trail`은 작업 활동과 상호작용 슬롯이 없는 산책 구역입니다. 주거지에서 이어지는 곡선 길 끝에 기존 Godot 도형으로 나무 군락·공터·표지판·꽃을 배치했어요. 작업 구역의 위치, 작업 활동 매핑, 캐릭터·주민·게스트 로직은 유지합니다. 설정이 없는 Live 시작 크기는 [`village_world.gd`](../godot/scripts/village_world.gd)의 `WORLD_SIZE`를 따릅니다. 명시적 지도 선택과 재시작 복원은 [Task72 기록](TASK72_LIVE_MAP_SELECTION.md)을 확인해 주세요. 지도 선택 시 `world_size`를 타일·Navigation·카메라 경계·미니맵에 함께 적용해요.

[`test_east_trail.gd`](../godot/tests/test_east_trail.gd)는 기존 구역·활동 매핑 보존, 새 경계·입구·작업 슬롯 없음, 도로와 장애물 간격, 키보드 이동과 Navigation 복귀 중 순간이동 없음, 8방향 이동, 카메라 드래그·H·미니맵 범위를 확인합니다. Headless와 실제 1280×720 Godot GUI에서 통과했으며, GUI 캡처는 [산책길](images/captures/world/map/chiikawa-east-trail-trail-1280x720.png)과 [전체 월드](images/captures/world/map/chiikawa-east-trail-overview-1280x720.png)입니다. 전체 월드 캡처의 0.48 배율은 시험 스크립트에서 설정한 값이며, H는 기존처럼 패널 표시만 전환해요.

기존 `test_world`, `test_organic_village`, `test_resident_hamlet`, `test_village_minimap`, `test_village_view_mode`, `test_village_day_night`, `test_navigation_crossing`, `test_resident_stroll`, `test_character_cast`, `test_rest_guest`도 Headless에서 통과했습니다. 기존 구역 개수·미니맵 크기를 고정한 검사 조건은 새 배치에 맞췄습니다. 실행 명령은 `godot --headless --path godot --fixed-fps 60 --script res://tests/<검사명>.gd`이며, GUI는 `--headless`를 빼고 실행했어요.

`test_navigation_contacts`는 변경 전과 후 모두 `Agent 0 missed its reserved work slot`로 실패했습니다. 이 기존 실패를 통과시키기 위한 동작 수정은 하지 않았습니다. 이번 검증은 로컬 Mock 입력을 사용했으며 새 Live Worker의 산책 입력이나 최종 맵 규모는 검증·확정하지 않았어요. 되돌릴 때는 이번 산책 구역·연결·동쪽 소품·배경 장식과 월드 폭 변경만 제거하면 됩니다.

세 후보 캐릭터의 정면 표시 폭은 76·77·80.3px이며, 우사기 확대에 따른 발 Pivot 오차 약 5px을 런타임 위치로 보정했습니다. 보정 후 `test_character_cast.gd`의 발 위치 차이는 0.2px 이내이고 `test_character_actions_v12.gd`는 Headless와 GUI에서 통과했습니다. 보정 후 GUI 캡처는 [`chiikawa-cast-pivot-gui.png`](images/captures/characters/cast/chiikawa-cast-pivot-gui.png)입니다. GUI 시험은 세 캐릭터의 공부·시험·토벌 연출과 표시 크기를 확인했으며, 실제 Orca 자식 Worker 입력은 포함하지 않습니다.

Orca Run `run_bd06790166a4`에서 기존 월드의 구역·길, 현재 등장한 캐릭터와 임시 주민, 카메라 범위를 표시하는 미니맵을 추가했습니다. `test_village_minimap.gd`가 위치 변동·퇴장·줌·900×600 배치·기존 UI와 입력 통과를 Headless와 실제 Godot GUI에서 확인했고, `test_village_view_mode.gd`도 Headless에서 통과했습니다. [900×600 GUI 캡처](images/captures/ui/navigation/chiikawa-minimap-900x600.png)는 합성 테스트 장면입니다. 새 Orca Live Worker의 실제 화면 검증을 뜻하지는 않습니다.

Orca Run `run_8260bb6bfb10`에서 기존 환경 렌더러만 `self_modulate`로 천천히 바꾸는 낮·저녁·밤 순환을 추가했습니다. 12분 주기와 대표 단계값은 `godot/scripts/village_day_night.gd`에 있습니다. [낮](images/captures/world/lighting/chiikawa-day-night-day-900x600.png)·[저녁](images/captures/world/lighting/chiikawa-day-night-evening-900x600.png)·[밤](images/captures/world/lighting/chiikawa-day-night-night-900x600.png)을 900×600 실제 Godot GUI에서 비교했고, 전용 Headless·GUI 검사와 미니맵·모니터·캐릭터·카메라 회귀가 통과했습니다. 오래된 `test_world.gd`의 고정 1500칸 기대값은 현재 월드 크기에서 계산하도록 고쳐 Headless에서 다시 통과했습니다. 12분의 실제 경과 시간과 새 Live Worker 입력은 이번에 시험하지 않았습니다.


## 강변 공동 물터 PoC (Orca Task70)

기존 동쪽 산책길에서 작은 물터까지 길을 연결했습니다. 월드 경계와 이전 구역 위치는 유지하며, 이 배치는 최종 맵 크기나 원작의 확정 장소를 뜻하지 않아요. 배치 원본은 [`village_layout.tres`](../godot/world/village_layout.tres), 게임 전용 방문·공유 예약·물통과 물결 연출은 [`riverside_life.gd`](../godot/scripts/riverside_life.gd)에서 관리합니다. 명시적 Idle 메인 캐릭터와 자유 주민의 왕복, 중단 정책, Fixture/Live 구분과 실제 900×600 GUI 캡처는 [Task70 검증 기록](TASK70_RIVERSIDE.md)에 정리했습니다.


## 외곽 주거지 개발 비교 (Orca Task71)

기존 지도 밖에 두 번째 주거지와 공동 쉼터를 연결하고, 실제 Godot 개발 GUI에서 기존 지도와 확장 후보를 선택해 비교하도록 했습니다. 추가 배치의 원본은 [`village_district_candidate.tres`](../godot/world/village_district_candidate.tres)이며, 크기·경계와 기존 좌표 보존, 예약·중단 정책, Fixture 검증과 900×600 GUI 캡처는 [Task71 기록](TASK71_EXPANDABLE_DISTRICT.md)에 정리했어요. 설정이 없는 기본 지도는 유지하며, 명시적 개발 선택은 [Task72](TASK72_LIVE_MAP_SELECTION.md)부터 재시작 후 복원합니다. 최종 지도 크기는 아직 정하지 않았어요.

Task73에서는 확인된 자식 주민을 명시적으로 선택한 확장 지도의 기존 집에 배정했습니다. 집별 예약, 기존 생활 행동 재사용, 단절·축소·퇴장 처리와 Fixture 검증은 [Task73 기록](TASK73_RESIDENT_DISTRICT_HOMES.md)을 확인해 주세요.

## 생활 공간 기준 지도 재검토 (2026-10-26)

[기본 지도](images/captures/world/map/village-compact-base-v3-1280x720.png)와 [확장 지도](images/captures/world/map/village-compact-expanded-v3-1280x720.png)를 실제 Godot GUI에서 확인했습니다. 현재 구역별 원형 공터, 방사형으로 이어지는 일정한 폭의 길, 반복 표지판 때문에 마을보다 기능 지도가 먼저 보입니다. 생성 소품 일곱 개는 배치했지만, 이 문제를 해결할 통합 배경·길 이미지는 아직 제작하지 않았습니다. 기존 길·구역 좌표는 원작의 공식 지도가 아니라 게임 동작을 위해 만든 배치입니다.

다음 배경 단계는 장면 근거부터 모읍니다. 사용자가 제공한 숲·통나무·풀밭·주민 활동 장면과 공식 애니메이션 장면에서 지면, 수목, 집·가게, 생활 동선을 각각 확인합니다. 원작에 없는 고정 지리 관계는 고증이라고 주장하지 않습니다. 먼저 [생활형 지도 러프 두 장](../godot/assets/candidates/village_map_rethink_v1/REPORT.md)을 생성했습니다. A의 과장된 집·상점은 보류하고 B를 구조 검토 후보로만 남겼습니다. 이후 화면 비율에 맞는 생활권 러프 → 전체 콘셉트 → 길·지면·건물·소품 개별 PNG → 색·선·크기 비교 → Godot 배치 순서로 진행합니다. 원형 구역 윤곽을 없애고, 집 앞마당·쉼터·작업 접수 공간이 이어지는 비정형 보행 공간으로 바꾸며, 숲·풀밭·토벌 장소는 자연 지형 안에 둡니다. 시험·공부 행동은 기존 작업 매핑을 유지하되 장소 표현과 동선은 새 배치에 맞춰 바꿉니다.

지도 교체 시 구역별 작업 슬롯과 예약은 좌표 데이터로 유지하고, 화면 이미지는 별도로 교체합니다. 새 배치에는 세 캐릭터 및 주민 동시 이동, 8방향 걷기, 장애물 회피, 미니맵, 카메라 이동·축소 확대, 기본·확장 지도 전환을 같은 GUI 화면에서 다시 확인해야 합니다. 이번 단계의 세 캐릭터 [공부·시험·토벌 화면](images/captures/activities/village_life/trio-2026-10-26.png)은 현재 배치의 동작 검증이며 새 마을 지도 검증은 아닙니다.

다음 이미지 작업에서는 [하치와레 동굴과 나무 변형](../godot/assets/candidates/village_life_generated_v2/REPORT.md)을 로컬 지도에 추가했습니다. 기존 둥근 집도 남아 있어 일반 집과 동굴형 거처를 구분해 볼 수 있습니다. 동굴의 존재는 공식 자료로 확인했으나 당시 숲 가장자리 배치는 게임 구성이었고, 우사기의 거처는 추정해 만들지 않았습니다. 불규칙 흙 공터 PNG는 [GUI 비교 화면](images/captures/world/map/village-compact-base-v4-1280x720.png)에서 기존 길과 어색하게 겹쳐 런타임에서 제외했습니다. [당시 기본 지도](images/captures/world/map/village-compact-base-v5-1280x720.png)는 동굴·나무만 남긴 상태였습니다.

## 생활형 지도 조정 (2026-10-26)

[현재 기본 지도 GUI](images/captures/world/map/village-compact-base-v6-1280x720.png)와 [확장 지도 GUI](images/captures/world/map/village-compact-expanded-v6-1280x720.png)를 실제 Godot에서 확인했습니다. 하치와레 동굴 후보를 숲 장식에서 주거지의 두 번째 집 자리로 옮기고 치이카와 집 후보 옆에 배치했습니다. 원형 공터와 장식용 구역 표지를 제거하고, 길은 집·쉼터·일터를 잇는 좁은 보행로 위주로 줄였습니다. 숲·풀밭·시험터·토벌터의 지면 톤과 식생 밀도를 달리하고, 길 그림에는 작은 굴곡을 넣었습니다. 이동 그래프의 지름길은 유지하며 지도와 미니맵에는 실제 그려진 길만 보입니다. 오른쪽 확장 후보는 2304×1280으로 줄여 외곽 주민 집과 물터를 연결했습니다. 이는 게임용 생활 동선 재구성이며 원작의 공식 지도가 아닙니다. 집 입구 상호작용과 정확한 건물 외형 고증은 아직 완료되지 않았습니다.

하치와레의 동굴 거처와 치이카와의 경품 주택은 [세가 공식 하치와레 집 설명](https://www.sega.jp/topics/detail/241024_4/)과 [세가 공식 치이카와 집 설명](https://www.sega.jp/topics/detail/240626_2/)으로 각각 확인했습니다. 길과 두 집의 상대 위치는 원작에서 확인되지 않았습니다.

[공식 제품 페이지의 외형](https://www.segatoys.co.jp/brand/chiikawahouse/chiikawaouchi/)을 대조해 주거지의 흰 둥근 집 한 곳을 [새 집 후보](../godot/assets/candidates/village_chiikawa_home_v1/REPORT.md)로 교체했습니다. 기존 후보와 생성한 첫 시안은 보존했습니다. 실제 Godot [기본 지도](images/captures/world/map/village-compact-base-v8-1280x720.png)·[확장 지도](images/captures/world/map/village-compact-expanded-v8-1280x720.png)에서 외곽선과 출입구 가독성을 확인했습니다. 완구와 원화의 차이, 집 출입 행동은 계속 검토할 항목입니다.

## 길과 구역 가독성 보완 (2026-10-26)

[GDC 레벨 디자인 전문가 토론](https://www.gamedeveloper.com/design/gdc-2018-level-design-workshop-an-expert-roundtable-q-a)에서 제시된 길 재질·랜드마크·구역별 시각 언어를 현재 게임 지도에 적용했습니다. 주거지→쉼터→광장→일터의 길을 더 선명한 주생활길로, 숲·공부·시험·토벌·강변 진입은 좁은 길로 구분했습니다. 쉼터를 동쪽으로 옮겨 ㄱ자 배치를 완화했고 공부와 시험은 책상 배치와 지면 색을 달리했습니다. 보이는 길은 실제 이동 그래프의 점을 그대로 사용하며, 그리지 않은 지름길은 경로 비용을 높여 보이는 길을 우선합니다. 주거지→토벌의 짧은 접근길도 보이게 했습니다. [기본 지도 GUI](images/captures/world/map/village-compact-base-v15-1280x720.png)와 [확장 지도 GUI](images/captures/world/map/village-compact-expanded-v15-1280x720.png)는 실제 Godot 1280×720 캡처입니다. 위치 관계는 공식 지도가 아닌 게임용 재구성입니다.

[공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)는 노동 갑옷의 의뢰 배정, 포셰트 갑옷의 수공예 판매, 라멘 갑옷의 음식점 운영을 확인해 줍니다. 기존 노동 갑옷은 PNG에도 대기·손짓 변화를 그리도록 고쳤고, [포셰트·라멘 후보](../godot/assets/candidates/village_armor_staff_v1/REPORT.md)를 각 가판에 비에이전트 NPC로 배치했습니다. 새로 확인된 작업은 노동 갑옷 앞에서 게임용 작업표를 받는 경유 연출 뒤 기존 작업 구역으로 이동합니다. 실제 Worker 성공이 확인된 경우에만 기존 보수 수령 연출을 사용하며, 실패·중단·연결 종료에는 적용하지 않습니다. 새 갑옷 후보는 확대 화면에서 기존 캐릭터와 선·색의 차이가 남아 있고 릴리스 승인은 받지 않았습니다. 이 경유 연출의 실제 Live Worker GUI와 각 집 내부의 공식 외형 고증은 아직 검증하지 않았습니다.

치이카와 집을 클릭해 [비어 있는 내부 후보](../godot/assets/candidates/village_chiikawa_interior_v1/REPORT.md)를 볼 수 있게 했습니다. 실제 거주자 입장이나 가구 배치를 추정하지 않았고 기존 외곽 주민 집의 실내 행동은 유지합니다. [GUI 내부 화면](images/captures/world/homes/chiikawa-home-interior-1280x720.png)을 확인했으며, 집 안 생활 행동은 아직 연결하지 않았습니다.
