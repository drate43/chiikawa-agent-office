# v1 임시 행동 클립 출처

치이카와·하치와레·우사기의 행동 클립과 노동 갑옷 스탠딩 이미지는 이전 프로젝트(`agent-office-next`)의 그림을 **임시로** 변환한 것입니다. 새 그림이 나오면 같은 경로의 파일(`sheet.png`, `action.json`)만 교체하면 됩니다. 변환 도구는 `godot/tests/build_v1_temp_clips.gd`입니다.

## 라이선스와 사용 범위

- v1 그림은 치이카와 팬아트에서 파생되었고 **비상업 용도에만** 쓸 수 있습니다(`agent-office-next/public/assets/shisa/NOTICE.md`). 공식 원화가 아니며 승인된 에셋이 아닙니다.
- 로컬 마을 PoC 전용입니다. `godot/assets/generated/`로 옮기거나 앱 릴리스에 포함하지 않습니다. 각 `action.json`에는 `distribution_allowed: false`를 적어 두었습니다.

## 원본 위치(읽기 전용)

| 항목 | 경로 |
| --- | --- |
| 클립 정의(시트·행·프레임·유지 시간) | `agent-office-next/src/character-actions.json` |
| 시트 이미지 | `agent-office-next/public/assets/character-actions/*.png` |
| 프레임 영역·발 기준점 | `agent-office-next/public/assets/character-actions/frame-layout.json` |
| 노동 갑옷 | `agent-office-next/public/assets/world/armor-staff-v2.png`(왼쪽 회색 갑옷) |

## 매핑

v1 캐릭터 id `hachi`는 `hachiware`로 옮겼습니다. 모든 클립은 정면 한 방향(S)입니다.

| 캐릭터 | 카탈로그 behavior | v1 클립(시트 행) | 비고 |
| --- | --- | --- | --- |
| chiikawa | grass_pull | pull-grass (chiikawa-weeding) | 풀이 분리되기 전 시트를 사용했습니다(분리본에는 풀이 없음). 기존 `chiikawa_grass_pull_v1` 후보보다 이 클립이 먼저 재생됩니다. |
| chiikawa | gathering | field-work (field-friends 0) | 풀을 바구니에 모으는 동작으로 채집에 가까운 근사입니다. |
| chiikawa | studying | study (friends 1) | |
| chiikawa | qualification_exam | study-writing (daily 0) | 연필로 문제 풀이 |
| chiikawa | eating | ramen (ramen 0) | 42화 라멘 식사 |
| chiikawa | receive_reward | grass-inspection (counter-actions 0) | 풀 자루 검수. v1에서도 앱용 확장입니다. |
| chiikawa | celebrating | signature-reaction (personality-friends 0) | 두 팔을 들어 힘냄 |
| hachiware | grass_pull | field-work (field-friends 2) | 풀을 뿌리째 뽑기 |
| hachiware | studying | study (friends 4) | |
| hachiware | eating | ramen (ramen 1) | |
| hachiware | resting | guitar (daily 1) | 기타 연주 휴식 |
| hachiware | receive_reward | grass-inspection (counter-actions 1) | |
| chiikawa | resting | rice-ball (friends 2) | v1에서 휴식 전용 클립 |
| usagi | grass_pull | field-work (field-playful 0) | |
| usagi | resting | rice-ball (playful 1) | v1에서 휴식 전용 클립 |
| usagi | eating | ramen (ramen 2) | |
| usagi | receive_reward | grass-inspection (counter-actions 2) | |
| usagi | celebrating | signature-reaction (personality-friends 2) | 두 팔 번쩍 |

## 대표 그림(임시)

의미가 맞는 v1 클립이 없는 behavior는 비워 두지 않고 가장 가까운 v1 클립의 프레임을 넣었습니다. 눈으로 구분하기 위한 임시 그림이며 의미가 맞다는 뜻이 아닙니다. 각 `action.json`에 `representative_picture: true`가 있고, 시트 프레임은 `pick`(해당 v1 클립의 프레임 위치)으로 고릅니다.

| behavior | chiikawa | hachiware | usagi |
| --- | --- | --- | --- |
| idle | signature-reaction [0] 서 있는 자세 | 같음 | 같음 |
| waiting | look-around 전체 | look-around [0,1] | look-around 전체 |
| surprised | signature-reaction [1,2] | 같음 | 같음 |
| disappointed | signature-reaction [0,1] | signature-reaction [0,4] | 같음([0,4]) |
| gathering | (실제 매핑) | look-around 전체 | field-work [2,3] |
| studying | (실제 매핑) | (실제 매핑) | look-around [0,1] |
| qualification_exam | (실제 매핑) | study [1,2] | look-around [1,2] |
| celebrating | (실제 매핑) | signature-reaction [1,2,3] | (실제 매핑) |
| hunting | look-around [2,3] | look-around [2,3] | pole [1,2] |

hunting은 정면 그림을 E 방향 한 행으로 넣고 W는 `mirrored_from`(E 반전)으로 처리했습니다. 우사기의 `pole`은 토벌봉 준비 자세라 셋 중 가장 가깝습니다.

## 변환 규칙

- 프레임은 v1 영역으로 잘라 128x128 투명 캔버스에 놓고 v1 발 기준점을 계약 피벗(64,114)에 맞췄습니다.
- 배율은 클립마다 하나입니다(클립 안 모든 프레임에 같은 값). 첫 프레임의 몸 높이(`FrameGeometry.body_height`)를 그 캐릭터 현재 걷기 `idle_S`의 몸 높이에 맞춥니다. v1 시트마다 그림 해상도가 달라 캐릭터 전체에 배율 하나를 쓰면 풀 뽑기·우사기 만세 클립이 캔버스를 넘어 잘렸습니다.
- v1은 프레임마다 유지 시간이 다르지만 계약은 fps 하나라서 `fps = 프레임 수 / 총 시간`으로 두고 원래 시간은 `frame_durations_ms`에 남겼습니다.
- 치이카와 `grass_pull` 좌측 풀 끝이 캔버스를 최대 6px 넘어 잘립니다.

## 노동 갑옷

`labor_armor_v1_temp/labor_armor.png`(높이 104px)를 `godot/world/village_layout.tres`의 `labor_armor` staff `texture`에 연결했습니다. 되돌리려면 그 `texture` 항목만 지우면 도형 플레이스홀더로 돌아갑니다.

## 테스트

`test_character_actions`, `test_character_actions_v12`, `test_grass_pull`은 Godot 소품·Tween 연출과 기존 후보 매니페스트를 검사하므로, 시작할 때 `ActionClips.set_roots(["res://assets/generated/"])`로 임시 클립을 찾지 않게 했습니다. 계약 클립 재생은 `test_action_clips`가 픽스처로 검사합니다.
