# 새 방치형 MVP 임시 에셋 기록

기능 개발 브랜치 `feat/idle-mvp-functions-v1-placeholders`에서 현재 지원하는 캐릭터 8명을 기본 주민으로 연결했습니다. 아래 그림은 기존 후보나 V1 에셋을 임시로 재사용한 것이며 출시 승인 에셋이 아닙니다. 경로·크기·상태의 원본은 [`village.json`](../godot/data/idle_game/village.json)과 캐릭터별 행동 클립 인덱스이며, 실제 파일별 SHA-256은 [런타임 감사](evidence/idle_game_20261105/asset_release_audit.md)에 있습니다.

최신 기능 연결에서는 V1 후보 모몽가·쿠리만쥬·라코·시사·카니의 걷기·행동을 임시 입주 명단에, 기존 동쪽 길과 숲·전투터·초원·강변·외곽 생활 지면 후보를 전체 사건 지도에 사용합니다. 라멘·집·포셰트 실내 및 장소 직원도 기존 후보로 표시합니다. 후보 경로와 출처는 [`roster_additions.json`](../godot/data/idle_game/roster_additions.json), [`idle_roster.gd`](../godot/scripts/idle_game/idle_roster.gd), [`idle_map_modes.gd`](../godot/scripts/idle_game/idle_map_modes.gd), [`idle_event_map_extension.gd`](../godot/scripts/idle_game/idle_event_map_extension.gd)가 원본입니다. 이 여덟 명의 화면 배율·발 접지와 추가 집 그림은 후속 일괄 검수 대상입니다.

하위 AI 세션의 임시 도우미는 여덟 주민과 겹치지 않도록 [`ambient_villagers.json`](../godot/data/ambient_villagers.json)의 V1 익명 주민 8방향 걷기를 재사용합니다. 두 슬롯은 색과 이름표로 구별하며, 실제 세션 상태 문구만 표시하고 가상 재료는 지급하지 않습니다. 전용 에셋 제작·화면 배율 검수는 기능 고정 뒤 일괄 진행합니다.

V1 생활 사건 50개의 후보 시트 참조는 [`world_events.json`](../godot/data/world_events.json)이 원본입니다. 로컬 MVP 번들에는 존재하는 사건 시트와 선택된 캐릭터 행동 클립만 포함합니다. 없는 시트·포즈·새 지도에 없는 무대는 실행기에서 완료 처리하지 않고 명시적으로 중단하며, 기능 확정 뒤 한 묶음으로 제작·검수합니다.

V05의 밤 쉼터 수면은 기존 `village_rest_mat_20261030/mat_runtime_150x90.png`와 캐릭터별 `context_sleeping` 후보 클립을 사용합니다. V41의 등불 설치 표시는 현재 Godot 원·선 도형으로만 그립니다. V1 후보에서 등불 그림을 찾지 못했으므로 기능 고정 뒤 일괄 제작 목록에 **그늘막 등불 2개와 점등 상태**를 남깁니다. 새 PNG를 만들거나 기존 원본을 수정하지 않았습니다.

라멘 V06·V14와 다른 V1 사건의 기존 후보 클립 `rakko_v1_ramen`, `shisa_v1_noodles`, `kani_v1_rice_ball`, `context_studying`(시사·모몽가)은 [`roster_additions.json`](../godot/data/idle_game/roster_additions.json)의 주민별 선택 목록에서 로드합니다. 각 시트 경로·원본 해시는 캐릭터별 `godot/assets/candidates/<id>_action_clips/<clip>/action.json` 매니페스트가 원본이며 새 그림을 생성하거나 승인하지 않았습니다.

배경 모브 2명은 [`ambient_villagers.json`](../godot/data/ambient_villagers.json)의 V1 방향 프레임을, 라멘·포셰트·노동 갑옷 직원은 [`idle_event_staff.gd`](../godot/scripts/idle_game/idle_event_staff.gd)의 정면 후보를 사용합니다. 이 프레임과 장소별 포즈는 기능 검증용이며 방향별 일관성·발 접지·출시 승인은 미검증입니다.

곤약 등 생물 사건 후보는 [`idle_event_creature_pool.gd`](../godot/scripts/idle_game/idle_event_creature_pool.gd)가 V1 사건 시트의 실제 디코드·치수를 확인한 뒤에만 준비합니다. V31에서 곤약 후보가 실제로 나타나 이동하고 사라지는 동작을 확인했지만 후보 그림의 원작 승인이나 다른 7사건의 완주를 뜻하지 않습니다.

| 화면 요소 | 필요한 표시 | 현재 연결 | 후속 |
| --- | --- | --- | --- |
| 마을 지면 | 한 화면 1440×810 | 기존 순환 지면 후보 | 출시 승인 필요 |
| 치이카와·하치와레 집 | 174×138, 180×138 | 기존 새 마을 집 후보 | 출시 승인 필요 |
| 일·쉼·식사 | 잡초 2점 90×83, 돗자리 2점 150×90, 식탁 144×65 | 기존 마을 후보. 잡초 그림은 작업 후 작은 소지물에도 재사용 | 출시 승인 필요 |
| 꾸미기·복원 | 방석·간식/정리 바구니 3종, 그늘막 3단계 | 기존 새 마을 후보 | 출시 승인 필요 |
| 공동 수풀 | 흙·싹·잎·꽃·열매 5상태 130×80 | 기존 새 마을 후보 | 출시 승인 필요 |
| 실제 세션 방문 | 작업대 170×81 표시, 노동 갑옷 대기·가리키기 | 기존 V1 후보 | 출시 승인 필요 |
| UI·앨범·복귀 요약 | Godot Control과 텍스트 | 새 그림 불필요 | 기능 상태를 그대로 확인 |

| 용도 | 현재 임시 연결 | 나중에 필요한 것 |
| --- | --- | --- |
| 우사기 이동 | V1 `usagi_walk_runtime/walk.res`, 좌우는 `codex_minipet_pack/usagi/running_*.png` | 새 씬의 실제 크기에서 방향·접지 확인 후 승인 여부 결정 |
| 우사기 생활 행동 | V1 `usagi_action_clips/index.json`의 일·식사·휴식·수집·반응 | 전용 그늘막 앉기·수풀 살피기 클립이 없음. 현재 `resting`·`gathering`으로 대체 |
| 우사기 집 | V1 `village_life_generated_v1/vine_cottage.png`를 `home_visual.region`으로 잘라 표시 | 새 씬 크기에 맞는 우사기 집 승인 그림 |
| 치이카와·하치와레 걷기 | 기존 V1 런타임 걷기와 코덱스펫 측면 줄 | 기존 관람·출시 승인 게이트 유지 |
| 실제 AI 활동 클립 | 세 주민의 V1 `grass_pull`·`gathering`·`studying`·`sticker_work`·`qualification_exam`·`hunting`·`waiting`, 미분류는 `codex_idle` | 활동별 전용 그림은 후속 검토 대상. 현재 것은 게임 안의 임시 비유이며 출시 권한·시각 승인 필요. `hunting`은 E/W만 존재 |
| 실제 세션 실패·중단 반응 | 세 주민의 V1 `codex_disappointed`·`codex_surprised` | 실제 실패·중단에만 사용. 단순 턴 완료는 중립 유지, 출시 권한·시각 승인 필요 |
| 실제 테스트 결과 반응 | 세 주민의 V1 `*_unique_03`·`codex_surprised` | 확인된 테스트 통과·실패에만 재생. 작업 전체의 성공 판정과 분리 |
| 디버깅 방문의 고유 반응 | 세 주민의 V1 `*_unique_02` | 치이카와·우사기는 짧은 토벌 반응, 하치와레는 가까운 동료가 있을 때만 응원. 실제 AI 토벌의 증거가 아님 |
| 자율 작업 변주 | 세 주민의 V1 `grass_pull_hard`와 각 `*_unique_01` | 첫 작업 방문의 고유 당김, 두 번째 방문의 강한 당김. 재료 지급과 분리 |
| 방석 기상 | 세 주민의 V1 `waking_up` | 낮잠 직후 2초 재생. 새 그림은 후속 일괄 검토 |

## 행동 에셋 일괄 제작 대기

행동 그림은 기능·발동 조건을 먼저 고정한 뒤 한 묶음으로 제작·검수합니다. 호출 입력의 행동 ID·방향·원작 근거는 [`action_catalog.json`](../contracts/action_catalog.json), 개별 결과의 필드 계약은 [`action.schema.json`](../contracts/schemas/action.schema.json)이 원본입니다. 지금은 아래 기능에 V1 후보 클립을 연결했으며 새 원화 생성은 하지 않았습니다.

| 묶음 | 현재 기능 | 후속 그림 검토 |
| --- | --- | --- |
| 생활 | 걷기, 식사·쉼·방석 수면→기상, 친구·공동 활동 | 캐릭터별 실제 화면 배율과 발 접지, 그늘막·수풀 전용 자세 |
| 자율 노동 | 일반 당김→고유 당김·강한 당김→일반 당김, 재료 1회 지급 | 세 주민의 `grass_pull`·`grass_pull_hard`·`*_unique_01` 연속성 |
| 실제 세션 | 코딩·조사·계획·검토·테스트·디버깅, 승인/입력, 확인된 테스트 결과, 실패·중단 | 활동별 임시 V1 비유의 의미·방향·소품 일치 여부 |
| 활동별 장소 | 코딩·조사·계획·검토·테스트·디버깅·대기를 기존 길의 서로 다른 접근점으로 연결 | 책상·시험·토벌 등 장소별 소품과 행동 방향을 기능 확정 뒤 한 묶음으로 제작·검수 |
| 원안의 다음 기능 | 디버깅 방문 중 `*_unique_02`를 조건부로 짧게 표시 | 실제 토벌 상호작용과 별개이며 전용 토벌 오브젝트·방향 그림은 후속 제작 묶음에서 검토 |
| 실제 AI 활동 클립 | 세 주민의 V1 `grass_pull`·`gathering`·`studying`·`sticker_work`·`qualification_exam`·`hunting`·`waiting`, 미분류는 `codex_idle` | 활동별 전용 그림은 후속 검토 대상. 현재 것은 게임 안의 임시 비유이며 출시 권한·시각 승인 필요. `hunting`은 E/W만 존재 |
| 실제 세션 실패·중단 반응 | 세 주민의 V1 `codex_disappointed`·`codex_surprised` | 실제 실패·중단에만 사용. 단순 턴 완료는 중립 유지, 출시 권한·시각 승인 필요 |

V1 월드의 코드와 에셋 원본은 수정하지 않았습니다. 새 씬의 `home_visual`, `visual_assets`, 클립 목록만 교체하면 임시 그림을 바꿀 수 있습니다.
우사기 속도 103은 새 마을의 시작값이며 관람 후 조정 대상입니다.
