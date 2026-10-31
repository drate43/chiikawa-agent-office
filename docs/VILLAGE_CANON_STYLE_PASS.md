# 마을 그림 색·선 통일 시안 (2026-10-26)

[공식 Chiikawa Pocket 공개 키비주얼](https://gl.chiikawa-pocket.com/en/_astro/kv_pc.itHBYKJu.png)의 밝은 연녹색, 단순한 색면, 얇은 갈색 선, 드문 풀·꽃 표시를 **별도 게임의 스타일 참고**로 사용했습니다. 원작 만화의 배경 원화나 마을 지도를 검증한 결과는 아닙니다. 현재 게임의 나무·관목·바위·벤치·숲 바닥과 주거지 집 도형을 아래 게임용 후보로 교체했습니다. 공식 그림을 그대로 자른 에셋은 없습니다.

| 화면 요소 | 입력 | 적용 PNG | SHA-256 |
| --- | --- | --- | --- |
| 둥근 나무 | 기존 `village_tree_v1`, 공식 키비주얼 | [`tree.png`](../godot/assets/candidates/village_tree_canon_style_v1/tree.png) | `b9c828f66b3e2f403ba25cdee357b28958a192fe1ae061709478b86d6fc4d067` |
| 키 큰 나무 | 기존 `village_tree_variants_v1`, 새 둥근 나무 | [`tall.png`](../godot/assets/candidates/village_tree_canon_style_v1/tall.png) | `802eb6fc83a758d1d7db4107b90d3720b3448a55249032a3b2ab9b76b256d171` |
| 넓은 나무 | 기존 `village_tree_variants_v1`, 새 둥근 나무 | [`wide.png`](../godot/assets/candidates/village_tree_canon_style_v1/wide.png) | `ea6f80275f51cd2b274c046a69be83dffca61399a49f54523b1568d612b6dbce` |
| 관목 | 기존 `village_bush_v1`, 새 나무 | [`bush.png`](../godot/assets/candidates/village_bush_canon_style_v1/bush.png) | `688a3b737ba7e048ff2f3474a51539f2ea49fa2a13a86aeb9a1c0f7428eea4be` |
| 바위 | 기존 `village_rock_v1`, 새 나무 | [`rock.png`](../godot/assets/candidates/village_rock_canon_style_v1/rock.png) | `6e973088767f6ce82af773e1f0f680fccc70a0b672270547fdff75c163e3c98c` |
| 벤치 | 기존 `village_bench_v1`, 새 나무 | [`bench.png`](../godot/assets/candidates/village_bench_canon_style_v1/bench.png) | `74bbaa619a3b62ca595798e1462019e521e8a76618043a701396a21a329fdedf` |
| 숲 바닥 | 기존 `village_forest_floor_v1`, 새 나무 | [`forest_floor.png`](../godot/assets/candidates/village_forest_floor_canon_style_v1/forest_floor.png) | `09afab846e3adb206beec80aa937ec4d7a3b4579f714c5110b131929c51062ad` |
| 둥근 쉼터 | 기존 마을 화면의 집 배치, 공식 키비주얼의 색·선 분위기 | [`shelter.png`](../godot/assets/candidates/village_round_shelter_v1/shelter.png) | `aa2f20c3478e4f7566f2dbe270200667deccc56038e0995bd6eccdb1cb466de2` |
| 풀·꽃무리 | 사용자 제공 일상 초원·2026년 극장판 숲 장면 | [`flora.png`](../godot/assets/candidates/village_meadow_flora_anime_ref_v1/flora.png) | `cf3b3228469e39339e5074c49914aa99c5a9a3254faa579104cb2961075bd79a` |
| 숲 통나무 | 사용자 제공 2026년 극장판 숲 장면, 기존 나무의 선·색 | [`log.png`](../godot/assets/candidates/village_forest_log_film_ref_v1/log.png) | `82301d5cfc82c838c60d678c0ca445eb8a19b7e36cd80695c44aa0f4dcca20fc` |
| 꽃 수풀 | 사용자 제공 달력풍 수풀 그림, 기존 무꽃 수풀 | [`bush.png`](../godot/assets/candidates/village_flowering_bush_calendar_ref_v1/bush.png) | `0bc4d09e9a4fae39da35bd8cca768dc2acf8411eddd7b4192e0a8be3a8817b91` |
| 강변 물 표면 | 기존 물터 화면과 마을 색감 | [`water.png`](../godot/assets/candidates/village_riverside_water_v1/water.png) | `1e2c9b19372a41c49697a56b51fc8504093c5ae0c1ef668c6288fa9001d24929` |
| 공부 공간 탁자 | 기존 벤치의 목재 색·선 | [`table.png`](../godot/assets/candidates/village_study_table_v1/table.png) | `99d5e06b727e4082e9fcccc7047f700f8a54d8bb36edab2effe63c6b22fa4288` |
| 시험 책상·종이 | 기존 벤치의 목재 색·선 | [`exam_desk.png`](../godot/assets/candidates/village_exam_desk_v1/exam_desk.png) | `e0b9135421097473c9daacd0f9e9a9fdb67f586957fc4354eaf5971027a22895` |
| 의뢰 게시판 | 사용자 제공 애니메이션 장면의 형태, 기존 벤치의 목재 색·선 | [`board.png`](../godot/assets/candidates/village_request_board_v1/board.png) | `bdbcb7a68c383063b7d8f57b22f5fa4a0066b98f8bb80ed60901769cc8b242a9` |
| 안내 표지판 | 기존 벤치·나무 색·선 | [`sign_runtime.png`](../godot/assets/candidates/village_sign_canon_style_v1/sign_runtime.png) | `01385b34750961d4bad07501420187ebdfca691d2e5e6e00f490ef945a2b3a32` |
| 휴식 방석 | 기존 벤치의 목재 색·선 | [`cushion.png`](../godot/assets/candidates/village_rest_cushion_v1/cushion.png) | `06e7ae1ac8db5836e8f28ae2dbb135f2622c3242f681cd085298a978029944b1` |

모두 RGBA PNG이며 투명 영역과 외곽 여백을 확인했습니다. Godot에서는 원본 후보를 덮어쓰지 않고 소스 경로와 표시 영역만 바꿨습니다. 집의 둥근 형태는 **게임용 창작**으로, 원작 속 집 외관을 확정한 표현이 아닙니다. 현재 코드에서 기존 후보를 쓰는 지면·길은 유지합니다. 릴리스 승인 에셋으로 승격하지 않았습니다.

실제 Godot GUI 900×600 화면: [전체 지도](images/captures/world/concepts/village-canon-style-overview.png), [채집 숲](images/captures/world/concepts/village-canon-style-forest.png), [쉼터](images/captures/world/concepts/village-canon-style-rest.png), [주거지](images/captures/world/concepts/village-canon-style-hamlet.png). 새 [길 표면 후보](../godot/assets/candidates/village_road_stamp_canon_style_v2/REPORT.md)는 원작 형태 근거가 없어 적용을 보류했습니다. 머리 위 상태 UI와 상호작용 표시는 일부 오브젝트와 겹치므로 별도 UI 정리가 필요합니다.

검증: `test_village_tile_background.gd`, `test_organic_village.gd`, `test_world.gd`, `test_village_day_night.gd`, `test_village_explorer.gd` 통과. 테스트 중 로컬 Bridge 미연결 로그가 출력됐지만 반환 코드는 모두 0이었습니다. GUI는 위 네 지점에서 프레임을 직접 캡처했습니다.

풀·꽃무리 추가 후 `test_village_tile_background.gd`를 다시 실행했고 기본·확장 지도 모두 통과했습니다. `preview_village_canon_style.gd`로 위 네 지점의 GUI 화면을 다시 캡처해 숲의 작은 꽃무리 밀도를 확인했습니다. 이 검증은 배경 표시만 대상으로 하며 원작 고증 승인은 아닙니다.

숲 통나무 추가 후 `test_world.gd`와 `test_village_tile_background.gd`가 통과했고, 같은 GUI 미리보기로 [숲 장면](images/captures/world/concepts/village-canon-style-forest.png)을 다시 캡처했습니다. 배치는 기존 길과 채집 작업 자리 밖이며 내비게이션 장애물을 등록했습니다.

전체 색면 1차 조정: 일상 초원 참고의 밝은 지면과 극장판 숲 참고의 완만한 녹색 대비를 목표로, [`village_art.gd`](../godot/scripts/village_art.gd)의 길 색을 연한 크림색으로 바꾸고 숲·토벌 숲·동쪽 산책길의 큰 녹색 구역을 옅게 했습니다. [조정 전](images/captures/world/concepts/village-overall-palette-before.png)과 [조정 후](images/captures/world/concepts/village-canon-style-overview.png)를 900×600 전체 지도에서 비교할 수 있습니다. 새 꽃 수풀은 [동쪽 산책길](images/captures/world/concepts/village-canon-style-east_trail.png)에서 검수했습니다. 지도 좌표와 이동 경로는 유지했습니다.

이후 배경도 **원작 장면 조사 → 전체 지도 색·구역 콘셉트 → 요소별 후보 제작 → 기존 이미지와 실제 배율 비교 → 배치·실행** 순서로 진행합니다. 섬 축제 장면은 극장판의 특수 장소로 구분하며 기본 마을 스타일에 섞지 않습니다. 둥근 쉼터·표지판·시험장 등 원작 외형을 확인하지 못한 구조는 여전히 게임용 재구성입니다.

강변의 기존 파란 사각형 물 표면은 [물 이미지 후보](../godot/assets/candidates/village_riverside_water_v1/REPORT.md)로 교체했습니다. [실제 900×600 화면](images/captures/world/riverside/riverside-water-art-v1-900x600.png)에서 기존 물터와 주변 초원 사이의 색·위치를 확인했습니다. 물터의 형태와 위치는 게임용 재구성이며 원작 고증 완료로 보지 않습니다.

물 앞의 직선 발판은 새 그림을 생성하지 않고 기존 벤치 후보의 목재 판자 부분을 사용했습니다. [강변 실제 화면](images/captures/world/riverside/riverside-water-step-v1-900x600.png)에서 물 표면과 함께 확인했고, `test_riverside.gd`의 7,285개 Fixture 검사가 통과했습니다.

공부 공간의 다각형 탁자는 [빈 목재 탁자 후보](../godot/assets/candidates/village_study_table_v1/REPORT.md)로 바꿨습니다. 별도로 표시되는 기존 공부 책은 유지합니다. 시험장 배경 탁자와 실제 시험 오브젝트는 같은 [종이 포함 책상 후보](../godot/assets/candidates/village_exam_desk_v1/REPORT.md)를 서로 다른 크기로 사용합니다. [공부 공간](images/captures/world/concepts/village-study-furniture-v1-900x600.png)과 [시험장](images/captures/world/concepts/village-exam-furniture-v1-900x600.png)의 실제 Godot GUI를 확인했습니다. 두 가구는 게임용 재구성이며 원작 건축·가구 고증을 확정한 결과가 아닙니다.

중앙 보수 탁자는 공부 탁자 후보를 재사용하고, 채집 상호작용 수풀과 바닥의 작은 수풀은 기존 관목 후보를 재사용합니다. 새 [의뢰 게시판 후보](../godot/assets/candidates/village_request_board_v1/REPORT.md)는 기존 게시판 위치에 적용하고 글·메모를 Godot에서 계속 그립니다. 안내 표지판과 휴식 지점의 원형 도형도 각각 [표지판 후보](../godot/assets/candidates/village_sign_canon_style_v1/REPORT.md)와 [방석 후보](../godot/assets/candidates/village_rest_cushion_v1/REPORT.md)로 교체했습니다. 이 소품들은 게임용 재구성이며 원작 외형이 확정된 것은 아닙니다.

추가 검증: `test_organic_village.gd`의 전체 구역 경로·장애물·작업 자리 검사 통과. 꽃 장식 레이어가 낮·밤 조명 대상에 포함되도록 기존 `test_village_day_night.gd`의 레이어 수 기대값을 갱신했고 전체 낮·밤 검사가 통과했습니다.

안내 표지판과 휴식 방석 교체 후 [중앙 광장 GUI](images/captures/world/concepts/village-central-remaining-v4-900x600.png), [휴식 공간 GUI](images/captures/world/concepts/village-rest-remaining-v4-900x600.png)를 캡처했습니다. 전체 지도 맞춤의 [1280×720 GUI](images/captures/world/concepts/village-full-map-fit-v1-1280x720.png)에서는 현재 2560×960 지도가 16:9 화면보다 가로로 길어 위아래 여백이 크고 캐릭터가 작아집니다. 구역·길 재배치는 별도 지도 설계 결정이 필요합니다.
