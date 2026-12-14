# 새 방치형 MVP 임시 에셋 기록

[이번 수정과 영상 관찰 기록](V2_GAME_REFERENCE.md)에 모몽가의 귀·볼·꼬리와 쿠리만쥬의 표정 조건을 연결했습니다. 일반 동작에 반복해서 들어가던 전신 좌우 이동과 기울기를 [세 주인공](../art/characters/turns/toon.py)과 [추가 주민](../art/characters/turns/additional.py)에서 제거했습니다. 보행과 고유 동작의 방향 변화는 유지합니다.

여덟 주민의 머리 곡면과 얼굴은 [극장판 공개 스틸](https://mezamashi.media/articles/gallery/386535)과 [TV 신작 목록](https://mezamashi.media/subcategory/new_episode)을 우선 대조했습니다. [정면·측면 자료](evidence/cast-broadcast-profiles/FRONT_SIDE.md)와 [공식 소개 그림](https://www.chiikawaofficial.com/characters)으로 가려진 부분을 보완했습니다. 제공받은 모델을 수정해 만든 로컬 후보이며 공개 그림은 게임에 넣지 않았습니다. 카니의 뒤통수와 측면에서 겹치는 집게, 발은 공개 장면에서 가려진 부분을 추정해 만들었습니다. [세 주인공의 윤곽](../art/characters/turns/toon.py)은 머리와 몸의 단면을 따로 정해 만들었습니다. [옆얼굴](../art/characters/turns/portrait.py)은 90도에서 보이는 눈과 입을 별도로 그렸습니다.

[추가 주민 모델](../art/characters/turns/additional.py)에서 시사의 세 단 갈기와 접힌 귀, 카니의 집게, 랏코의 옷깃과 짧은 털선, 쿠리만쥬의 귀와 밤색 무늬, 모몽가의 볼과 꼬리를 다듬었습니다. [곡면 보정](../art/characters/turns/paws.py)은 얼굴의 선을 유지하고 귀·갈기·손발·집게에 선택적으로 서브디비전을 적용합니다. [쿠리만쥬](../art/characters/turns/chestnut.py)는 [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg)를 참고해 몸이 돌아갈 때 귀와 주름이 밤색 무늬 양쪽에 남도록 조정했습니다. [모몽가의 꼬리](../art/characters/turns/momonga.py)는 [342화](https://www.anime-chiikawa.jp/images/episodes/342.jpg)와 [371화](https://www.anime-chiikawa.jp/images/episodes/371.jpg)를 참고해 허리에 붙는 지점부터 끝까지의 굴곡과 털선 방향을 다시 잡았습니다. [대각선 보행 검사](../godot/tests/test_idle_village_diagonal_walk.gd)는 발의 높이와 함께 꼬리나 집게가 화면 가장자리에 닿는지 확인합니다. 시사의 꼬리가 등 가운데에서 벗어나거나 모몽가의 흰 볼이 한쪽에서만 가려지는지도 검사합니다.

[마을의 지면과 시설](VILLAGE_CANON_RESEARCH.md), 배경 주민과 직원을 수정했습니다. [주민 여덟 명과 시설 다섯 곳의 실내](../godot/assets/candidates/v2_interior_models/SOURCE.json)는 [Blender 실내 원본](../art/environment/interiors/rooms.blend)에서 만들었습니다. 공식 집이 확인되지 않은 주민의 실내는 V2의 휴식 공간으로 구성했습니다. 일부 사건 삽화는 기존 후보를 씁니다.

하위 AI 세션의 [임시 배역](../godot/scripts/idle_game/idle_temporary_role_view.gd)은 모몽가·시사의 V2 걸음과 행동을 씁니다. 이미 배치된 주민과 겹치면 [세션 목록과 상세 화면](MODULES.md)에서 상태를 확인합니다.

V1 생활 사건 50개의 후보 시트 참조는 [`world_events.json`](../godot/data/world_events.json)이 원본입니다. 로컬 MVP 번들에는 존재하는 사건 시트와 선택된 캐릭터 행동 클립만 포함합니다. 없는 시트·포즈·새 지도에 없는 무대는 실행기에서 완료 처리하지 않고 명시적으로 중단하며, 기능 확정 뒤 한 묶음으로 제작·검수합니다.

밤에 야외 휴식 자리까지 도착한 주민만 돗자리를 폅니다. V05의 수면 장면은 [돗자리](../godot/assets/candidates/v2_object_models/rest_mat.png)와 주민별 `context_sleeping` 클립을 사용합니다. V41에서 설치한 [등불](../godot/assets/candidates/v2_object_models/lantern.png)은 그늘막 복원 상태에 맞춰 표시합니다.

[기본 주민](../godot/data/idle_game/village.json)과 [추가 주민](../godot/data/idle_game/roster_additions.json)의 action_index에서 행동별 경로를 확인할 수 있습니다. 각 폴더의 SOURCE.md에 모델과 참고 자료의 해시를 남겼습니다.

[회색 모브](../godot/scripts/idle_game/idle_market_neighbor.gd)는 둥근귀·삼각귀·긴귀 모델을 각각 [Blender에서 렌더링](../art/characters/gray_passers/render.py)한 뒤 [시트로 묶습니다](../art/characters/gray_passers/pack.gd). 각 모델은 여덟 방향마다 정지 한 장과 보행 여덟 장을 사용합니다. [모브 검사](../godot/tests/test_idle_market_neighbors.gd)에서 총 216장의 발 위치와 여백을 확인합니다. [모델과 시트 해시](../godot/assets/candidates/v2_gray_passers/SOURCE.json)로 제작 파일을 추적할 수 있습니다.

[장소 직원](../godot/scripts/idle_game/idle_venue_staff.gd)은 접수·응대·작업에 따라 그리는 자세를 바꿉니다. [기존 도형 생성기](../tools/asset_pipeline/draw_v2_neighborhood.gd)는 직원 참고 그림을 별도 폴더에 쓰고, [Blender 생성기](../art/characters/armor_staff/build.py)가 게임에 쓰는 직원 자세를 만듭니다.

[등장 생물 관리](../godot/scripts/idle_game/idle_event_creature_pool.gd)에서 시트와 프레임을 확인한 뒤 필요한 그림을 표시합니다. V31의 곤약과 별개로 [야외 조우](VILLAGE_CANON_RESEARCH.md)에서는 장소와 시각에 맞춰 기존 생물들이 등장합니다.

[고블린 제작 기록](../godot/assets/candidates/v2_encounter_models/goblin_group.json)에는 사용자가 제공한 세 이미지의 해시와 결과물의 경로를 적었습니다. 첫 그림은 정수리와 귀의 윤곽, 볼선, 옷단과 보행 자세에, 나머지 두 그림은 눈의 반사광과 손에 든 치킨에 참고했습니다. [Blender 파일](../art/creatures/goblin_group/goblin_group.blend)은 정면 카메라 앞에 윤곽선과 채색 면을 겹친 구조입니다. [생성 스크립트](../art/creatures/goblin_group/build.py)에서 `MEMBERS`는 네 마리의 개별 대기·보행 시트를, `STRIPS`는 무리 시트와 앨범용 근접 장면을 정의합니다. 버섯은 무리와 함께 움직이지 않도록 숲에 따로 배치했습니다. 세 장의 정지 그림 사이를 잇는 동작은 V2에서 만들었습니다.

| 화면 요소 | 필요한 표시 | 현재 연결 | 후속 |
| --- | --- | --- | --- |
| 마을 지면 | 한 화면 1440×810 | [지면 그리기](../godot/scripts/idle_game/idle_open_ground.gd)에서 구역별 바탕과 풀꽃, 물길, 흙길을 겹쳐 표시 | 출시 승인 필요 |
| 치이카와·하치와레 집 | 돔과 절벽 동굴 | [시설 외관](../godot/assets/candidates/v2_building_models/SOURCE.json)과 각 집의 입구를 맞췄습니다. | 출시 승인 필요 |
| 일·쉼·식사 | 잡초, 풀 자루, 돗자리, 식탁 | [마을 설정](../godot/data/idle_game/village.json)의 visual_assets에서 가져옵니다. | 출시 승인 필요 |
| 꾸미기·복원 | 방석, 간식·정리 바구니와 그늘막 | [생활 소품과 복원 단계](../godot/assets/candidates/v2_object_models/SOURCE.json)를 따릅니다. | 출시 승인 필요 |
| 공동 수풀 | 흙·싹·잎·꽃·열매 | 소품 목록의 garden 시트를 성장 단계에 맞춰 사용합니다. | 출시 승인 필요 |
| 실제 세션 방문 | 작업대 170×81 표시, 노동 갑옷 대기·가리키기 | Blender 작업대와 [V2 직원](../godot/assets/candidates/v2_labor_desk/SOURCE.json) | 출시 승인 필요 |
| UI·앨범·복귀 요약 | Godot Control과 [마을 에셋을 조합한 그림](../godot/scripts/idle_game/idle_memory_art.gd) | 참가자와 소품을 기록에서 복원 | [장면 기록 검사](../godot/tests/test_idle_memories.gd) |

| 용도 | 현재 임시 연결 | 나중에 필요한 것 |
| --- | --- | --- |
| 여덟 주민의 대기와 보행 | [보행 주기](../art/characters/turns/gait.py)와 [주민별 설정](../godot/data/idle_game/village.json) | 출시 전에 시각 승인이 필요합니다. |
| 세 주민의 생활 행동 | [Blender 동작](../art/characters/turns/toon.py) | V2에서 확인했고 출시 승인이 남았습니다. |
| 우사기 쉼터와 주민별 자리 | 나무 그늘, [생활 소품](../godot/assets/candidates/v2_building_models/SOURCE.json)을 놓습니다. | 게임용 쉼터이며 공식 주거 설정이 아닙니다. |
| 실제 AI 활동 클립 | 세 주민의 Blender 후보 `grass_pull`·`gathering`·`studying`·`sticker_work`·`qualification_exam`·`hunting`·`waiting`, 미분류 작업 중 우사기는 기본 대기 자세, 나머지 두 주민은 `codex_idle` | 활동별 전용 그림은 후속 검토 대상. 현재 것은 게임 안의 임시 비유이며 출시 권한·시각 승인 필요. `hunting`은 E/W만 존재 |
| 실제 세션 실패·중단 반응 | 세 주민의 Blender 후보 `codex_disappointed`·`codex_surprised` | 실제 실패·중단에만 사용. 단순 턴 완료는 중립 유지, 출시 권한·시각 승인 필요 |
| 실제 테스트 결과 반응 | 세 주민의 Blender 후보 `*_unique_03`·`codex_surprised` | 확인된 테스트 통과·실패에만 재생. 작업 전체의 성공 판정과 분리 |
| 디버깅 방문의 고유 반응 | 세 주민의 Blender 후보 `*_unique_02` | 치이카와·우사기는 짧은 토벌 반응, 하치와레는 가까운 동료가 있을 때만 응원. 실제 AI 토벌의 증거가 아님 |
| 자율 작업 변주 | 세 주민의 Blender 후보 `grass_pull_hard`와 각 `*_unique_01` | 첫 작업 방문의 고유 당김, 두 번째 방문의 강한 당김. 재료 지급과 분리 |
| 방석 기상 | 세 주민의 Blender 후보 `waking_up` | 낮잠 직후 2초 재생. 새 그림은 후속 일괄 검토 |

## 주민이 잠들고 일어날 때

[주인공 세 명](../art/characters/turns/toon.py)과 [추가 주민 다섯 명](../art/characters/turns/additional.py)의 수면·기상 동작에는 같은 모델을 사용합니다. 시사와 쿠리만쥬는 갈기와 귀가 가려지지 않게 눕고, 모몽가는 꼬리를 옆에 둔 채 두 손을 모읍니다. 랏코는 손을 옷깃 아래로 내립니다. 카니는 집게 장식이 침구 안에 들어오게 눕습니다. 자세와 방향은 게임 연출입니다. [시설 검사](../godot/tests/test_idle_facility_interior.gd)는 여덟 주민의 수면 장면 전체를 확인합니다.

## 장소를 확대할 때 쓰는 주민 그림

[확대용 시트 목록](../godot/data/idle_game/room_poses.json)은 주민마다 집, 창구, 상점, 헌책방, 공부 자리와 생활 사건에서 사용하는 자세를 가리킵니다. [제작 기록](../godot/assets/candidates/v2_venue_poses/SOURCE.json)에는 모델과 시트의 해시를 남겼습니다. 512픽셀 시트는 기존 동작의 확대본이며 새 행동 수에 더하지 않습니다. [재생 코드](../godot/scripts/idle_game/idle_room_poses.gd)가 마을의 원래 프레임 길이를 읽고 발 위치를 유지합니다. [몸짓 앨범과 실내](../godot/scripts/idle_game/idle_resident_habits.gd)에서도 해당 클립에 확대본이 있으면 같은 프레임 순서로 보여 줍니다. 확대용 그림이 없는 행동에는 기존 그림을 사용합니다.

[338화 소개](https://mezamashi.media/articles/-/287705)에 나온 곤약 꼬치를 참고했습니다. 쿠리만쥬가 [손잡이를 쥐고](evidence/v2_kurimanju_grip_20261214.png) [입으로 가져가는 동안](evidence/v2_kurimanju_bite_20261214.png) 앞발이 가장 아래 알에 겹치지 않도록 [손과 꼬치의 회전 중심](../art/characters/turns/chestnut.py)을 맞췄습니다. 손목 각도와 박자는 게임용으로 정했습니다.

[쿠리만쥬 모델 기록](../godot/assets/candidates/kurimanju_toon_v2/SOURCE.md)에 측면 귀와 머리 메시, [그루터기의 자세](../art/characters/kurimanju/solo_3d_v2/stump.blend)와 사용자가 제공한 그림을 연결했습니다. [랏코의 앞발과 망토](../godot/assets/candidates/rakko_toon_v2/SOURCE.md)는 옆으로 멈춰 있을 때와 걸을 때를 구분합니다. [토벌 출발 자세](V2_RESIDENT_EXPRESSION_REFERENCES.md#토벌-의뢰를-받은-직후)에는 세 주인공의 별도 모델을 씁니다.

[표고버섯을 집는 모습](https://image.p-c2-x.abema-tv.com/image/programs/19-181_s1_p45/thumb004.png?width=512&quality=85)과 [재첩국을 마시는 장면](https://times.abema.tv/articles/-/10205152?page=1)을 참고해 [작은 팬과 조개껍데기](../art/characters/turns/chestnut_meals.py)를 만들었습니다. 쿠리만쥬가 어디에서 무엇을 먹는지는 [장소별 동작](../godot/scripts/idle_game/resident_habits/kurimanju.gd)을 따릅니다. [카니의 책](../art/characters/turns/kani_books.py)은 펼친 책, 정리할 책, 손님에게 건넬 책을 구별합니다. [식사와 헌책 판매 영상](evidence/v2_routines_20261214/meals-books.mp4)과 [주민별 표정 근거](V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)를 함께 볼 수 있습니다.

[카니](evidence/v2_kani_ramen_20261214.png)와 [쿠리만쥬](evidence/v2_kurimanju_ramen_20261214.png)의 라멘 동작은 주민별 `ramen.blend`에서 출력합니다. [제작 코드](../art/characters/turns/render_ramen.py)와 [패킹 코드](../art/characters/turns/pack_ramen.gd)를 사용합니다. [외곽선 검사](../godot/tests/test_idle_resident_ink.gd)는 같은 표시 높이에서 보행과 각 동작의 선 굵기를 비교합니다.

다시 만들 때는 프로젝트 루트에서 주민별로 기존 모델을 열어 [확대 렌더](../art/characters/turns/render_room_poses.py)를 실행합니다. 아래의 `id`는 주민 ID, `stage`는 임시 출력 경로입니다. 원본 Blender 파일은 저장하지 않습니다.

```sh
blender --factory-startup -b "art/characters/$id/solo_3d_v2/motions.blend" --python-exit-code 1 -P art/characters/turns/render_room_poses.py -- "$stage"
godot --headless --path godot --script ../art/characters/turns/pack_toon.gd -- rooms "$stage" "$PWD/godot/assets/candidates/v2_venue_poses" "$id"
```

주민별 시트를 만든 다음 `node art/characters/turns/index_room_poses.mjs`로 목록과 해시를 갱신합니다. `node tools/asset_pipeline/build_v2_shop_views.mjs`로 [야외 장소](VILLAGE_CANON_RESEARCH.md)를 다시 뽑습니다. 두 명령 모두 `--check`를 붙이면 파일을 쓰지 않고 결과만 대조합니다. Godot에서 가져온 뒤 `test_idle_facility_interior.gd`와 `test_idle_canon_places_world.gd`로 장소별 표시를 확인합니다.

## 여덟 주민의 동작 근거

[주민 몸짓 목록](../godot/scripts/idle_game/idle_resident_habit_catalog.gd)은 마을과 앨범이 함께 사용합니다. 여덟 주민이 보여 주는 33개 행동 중 아래 표의 아홉 동작은 [주민별 Blender 원본을 렌더링](../art/characters/turns/render_personal.py)해 만든 [전용 시트](../godot/assets/candidates/v2_personal_motion/SOURCE.json)를 사용합니다. 한 동작에 12개 자세를 담았습니다. 산책과 실제 세션이 시작되면 해당 행동이 우선합니다.

[시사와 모몽가의 보행 영상](evidence/v2_turns_20261214/walk.mp4)은 별도 저장에서 세션 연결을 끄고 마을 길을 지정해 촬영했습니다. [앞에서 본 모습](evidence/v2_turns_20261214/front.png)과 [시사의 등과 모몽가의 옆모습](evidence/v2_turns_20261214/back-side.png)을 마을 화면에서 확인할 수 있습니다.

[24초 플레이 영상](evidence/v2_village_20261213/resident-motions.mp4)에는 별도 저장 파일에서 자연스럽게 발생한 아홉 동작을 모았습니다. 모델을 수정하고 가져올 때는 [V2 동작 제작 스킬](../skills/chiikawa-v2-motion/SKILL.md)을 따릅니다.

| 주민과 모델 출처 | 무엇을 확인할 수 있나요? |
| --- | --- |
| [치이카와](../godot/assets/candidates/chiikawa_toon_v2/SOURCE.md) | 파란 리본을 펼쳐 쿠키 봉투를 묶고 품에 안습니다. [쿠키와 리본이 나온 장면](https://mantan-web.jp/article/20250512dog00m200015000c.html)을 참고했습니다. |
| [하치와레](../godot/assets/candidates/hachiware_toon_v2/SOURCE.md) | 친구가 가까이 있을 때 끈이 달린 사진기를 눈앞에 들어 올렸다가 내립니다. 기타를 연주할 때와 손의 높이가 다릅니다. 토벌용 흰 망토의 턱 아래 매듭은 [217화](https://www.anime-chiikawa.jp/images/episodes/217.jpg), 양쪽으로 펴지는 자락은 [343화](https://www.anime-chiikawa.jp/images/episodes/343.jpg)를 참고했습니다. [옆과 뒤의 주름](../art/characters/hachiware/hunt_cape/build.py)과 착용 시간은 V2에서 정했습니다. |
| [우사기](../godot/assets/candidates/usagi_toon_v2/SOURCE.md) | 푸딩을 숟가락으로 뜹니다. 치이카와나 하치와레와 산책길이나 초원에서 멈추면 두 발을 모으고 한쪽 팔을 두 번 뻗었다 거둡니다. |
| [시사](../godot/assets/candidates/shisa_toon_v2/SOURCE.md) | 사용자가 제공한 정면 그림을 따라 [기본 눈썹](evidence/v2_turns_20261214/shisa-brows.png) 안쪽을 둥글게 말고 바깥쪽 끝을 뾰족하게 뽑았습니다. [뒷모습](evidence/v2_turns_20261214/shisa-back.png)은 갈기 사이로 크림색 등이 이어지며 꼬리가 아래 가운데에 붙습니다. [옆모습 모델](../art/characters/turns/shisa_profile.py)에서 귀와 갈기 위치를 조정했습니다. [251화](https://www.anime-chiikawa.jp/images/episodes/251.jpg)와 [255화](https://www.anime-chiikawa.jp/images/episodes/255.jpg), [영화 인물 영상](https://www.youtube.com/watch?v=NPXPFY5irG0)을 참고해 귀 뒤로 말린 갈기를 세 단으로 나누었습니다. 로우에서 수건을 쓰고 그릇을 돌려 닦습니다. |
| [카니](../godot/assets/candidates/kani_toon_v2/SOURCE.md) | [책을 정리하는 자세](evidence/v2_village_20261213/book-sorting-room.png)도 원래 Blender 파일에서 확대용으로 렌더링했습니다. [341화](https://www.anime-chiikawa.jp/images/episodes/341.jpg)와 [선물 장면 해설](https://mantan-web.jp/article/20260430dog00m200093000a.html), [영화 인물 영상](https://www.youtube.com/watch?v=qgulJRA4Afo)을 참고했습니다. 카니의 분홍 머리띠와 집게가 귀처럼 보이도록 각도를 달리했습니다. 책에 빨간 책갈피를 꽂아 안습니다. |
| [랏코](../godot/assets/candidates/rakko_toon_v2/SOURCE.md) | [랏코 전용 모델](../art/characters/turns/rakko_profile.py)에서 망토 밑단과 매듭을 정리하고 발이 보이게 했습니다. [파르페](evidence/v2_rakko_parfait_20261214.png)와 [케이크](evidence/v2_rakko_cake_20261214.png)를 먹을 때 양팔이 망토 앞쪽으로 이어집니다. 잔이나 접시를 받치고 다른 손으로 식기를 입까지 올립니다. |
| [쿠리만쥬](../godot/assets/candidates/kurimanju_toon_v2/SOURCE.md) | [35화](https://www.anime-chiikawa.jp/images/episodes/035.jpg)와 [영화 인물 영상](https://www.youtube.com/watch?v=jMExemOYRzM)을 참고했습니다. [머리와 귀](../art/characters/turns/chestnut.py)를 함께 돌려 옆모습에서 가까운 귀가 밤색 무늬 옆에 남도록 했습니다. 소시지를 먹은 뒤 캔을 기울이고 얼굴을 찡그리며 길게 숨을 내쉽니다. |
| [모몽가](../godot/assets/candidates/momonga_toon_v2/SOURCE.md) | [왼쪽](evidence/v2_turns_20261214/momonga-left.png)과 [오른쪽](evidence/v2_turns_20261214/momonga-right.png)에서 볼이 같은 폭으로 보이도록 꼬리를 뒤로 옮겼습니다. 제공받은 정면 그림을 기준으로 [몸과 볼, 귀와 꼬리](../art/characters/turns/momonga.py)를 새로 조형했습니다. [157화의 손짓](https://www.anime-chiikawa.jp/images/episodes/157.jpg), [273화의 식사 자세](https://www.anime-chiikawa.jp/images/episodes/273.jpg), [342화의 표정](https://www.anime-chiikawa.jp/images/episodes/342.jpg)과 [극장판 인물 소개](https://chiikawa.toho-movie.jp/atm/characters.html)를 참고했습니다. [뒷모습과 꼬리](V2_RESIDENT_EXPRESSION_REFERENCES.md#모몽가의-뒷모습과-꼬리)는 식당 장면을 참고하고 깊이와 동작 박자는 게임용으로 정했습니다. [마을에서 손을 든 모습](evidence/v2_village_20261213/momonga.png)은 별도 저장에서 모몽가와 카니의 위치와 발생 사건을 지정해 촬영했습니다. |

[148화 소개](https://mezamashi.media/articles/-/7710)와 [당시 기사](https://www.pashplus.jp/anime/330012/)는 제초 장면의 맥락을 확인하는 데 썼습니다. [공유 GIF](https://tenor.com/view/%E3%81%A1%E3%81%84%E3%81%8B%E3%82%8F-%E3%81%86%E3%81%95%E3%81%8E-chiikawa-usagi-dance-gif-2872816486672461338)의 처음 0.67초를 살펴보면 화면 오른쪽 팔이 약 0.10초와 0.43초에 뻗고 두 발은 모여 있습니다. 이 파일의 출처와 재생 속도가 방송본과 일치하는지는 확인하지 못했습니다. V2에서는 [주민별 동작 설정](../godot/scripts/idle_game/resident_habits/usagi.gd)에서 한 주기를 네 번 반복합니다. 친구가 있을 때만 춤을 추는 조건과 음표는 게임 연출입니다.

공개 스틸과 예고 영상에 가려진 뒷모습, 특히 카니의 정측면에서 두 집게가 겹치는 깊이는 추정했습니다.

[동작 검사](../godot/tests/test_idle_resident_habits_world.gd)와 [의뢰 결과 검사](../godot/tests/test_idle_labor_ticket_variety.gd)는 몸짓이 도중에 잘리거나 다른 행동까지 덮지 않는지, 철수 후에는 걷는 자세로 돌아오는지 확인합니다. 집게의 신축·연기·회전 날개는 [Godot 연출](../godot/scripts/idle_game/idle_recall_lift.gd)입니다. [시설과 직원 근거](VILLAGE_CANON_RESEARCH.md)에서 게임용 장치와 방송 자료를 구분합니다.

기존 소개 영상은 이번 보행과 손동작을 수정하기 전 기록입니다. 실제 동작과 재생 속도는 주민별 walk.res와 action.json에서 확인합니다. [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)와 다음 공개 장면을 참고했습니다. 구체적인 박자와 손짓, 세션 상태의 대응은 게임 연출입니다. 원본 장면은 게임에 포함하지 않습니다.

[주민별 보행 주기](../art/characters/turns/gait.py)는 한 사람당 두 걸음으로 이루어집니다. 같은 시점의 어깨와 손, 발을 유지하고 카메라만 45도씩 돌려 8방향을 렌더합니다. [손목과 손끝](../art/characters/turns/paws.py)은 같은 기준점을 사용합니다. [Godot 패커](../art/characters/turns/pack_toon.gd)는 한 주기의 이동 폭을 기록한 walk_span.txt와 화면 배율, 주민 속도로 초당 프레임 수를 계산합니다. [방향 전환](../godot/scripts/idle_game/idle_resident.gd) 때는 디딘 발을 유지합니다.

- [애니 1화 53초](https://www.youtube.com/watch?v=pbQQAwSQUX4&t=53s)에서 치이카와는 눈을 감고 넓은 가장자리를 베어 문 뒤 천천히 씹습니다. 우사기는 조각 끝부터 먹고 고개를 듭니다. V2에서는 남은 조각의 크기와 손을 놓는 시점으로 두 동작을 구분합니다.
- [영화 캐릭터 소개 5초](https://www.youtube.com/watch?v=s6QUVX_DtXU&t=5s)와 [오프닝 20초](https://www.youtube.com/watch?v=Tz7hdJ5wsyY&t=20s)에서 가벼운 발 디딤과 하치와레의 꼬리, 우사기의 귀가 따라오는 모습을 확인했습니다. [소개 영상 154초](https://www.youtube.com/watch?v=s6QUVX_DtXU&t=154s)에서는 하치와레가 눈을 감고 표정을 유지합니다.
- [치이카와 포켓 소개 13초](https://www.youtube.com/watch?v=h2vntD0ndg0&t=13s)와 [41초](https://www.youtube.com/watch?v=h2vntD0ndg0&t=41s)에서 짧은 손짓과 좌우로 번갈아 풀을 뽑는 동작을 확인했습니다. [홈 소개 42초](https://www.youtube.com/shorts/FR7H3VkjTlc)에서는 그릇을 받친 채 상체를 크게 흔들지 않습니다. 작은 화면에서 손과 소품이 구분되는지 대조하는 용도로만 사용했습니다.

[128화](https://www.anime-chiikawa.jp/images/episodes/128.jpg)와 [382화](https://www.anime-chiikawa.jp/images/episodes/382.jpg)에서 손끝이 둥글고 팔과 몸이 만나는 곳에서 선이 끊기는 모습을 확인했습니다. 손목 쪽의 윤곽선은 열어 두고 손끝만 둥글게 감쌌습니다. 치이카와와 우사기는 양쪽 풀을 번갈아 뽑아 바닥에 내려놓습니다. 하치와레는 한 손으로 기타 목을 받치고 다른 손으로 줄을 튕깁니다. 우사기는 한입 베어 물 때 귀가 살짝 휘고, 씹을 때 머리보다 귀가 먼저 돌아옵니다. 마지막 한입을 먹으면 두 손을 내립니다. 팔의 길이와 손을 놓는 시점은 마을 화면에 맞춰 조정했습니다. 추가 주민의 [식사 동작](../art/characters/turns/additional.py)에서는 랏코의 손잡이와 숟가락 방향을 맞추고, 모몽가가 두 손으로 접시를 받치게 했습니다. [337화의 볶음밥](https://mezamashi.media/articles/-/286999)을 참고했습니다.

| 회차 | 공식 스틸에서 확인한 단서 | 게임에서의 사용 |
| --- | --- | --- |
| [1화](https://www.anime-chiikawa.jp/images/episodes/001.jpg) | 치이카와와 우사기가 핫케이크를 먹습니다. | 치이카와는 양손으로 받쳐 넓은 쪽을 베어 뭅니다. 우사기는 마지막에 손을 놓고 고개를 젖힙니다. |
| [11화](https://www.anime-chiikawa.jp/images/episodes/011.jpg) | 하치와레가 기타를 잡고 노래합니다. | 기타 목을 한 손으로 고정하고 다른 손으로 줄을 가로질러 칩니다. |
| [42화](https://www.anime-chiikawa.jp/images/episodes/042.jpg) · [125화](https://www.anime-chiikawa.jp/images/episodes/125.jpg) | 주문대 앞의 치이카와와 하치와레, 토핑을 올린 라멘을 확인했습니다. | 라멘 가게 안에서만 전용 그릇을 사용합니다. 우사기가 그릇을 드는 동작과 세 주민의 먹는 박자는 게임 연출입니다. |
| [44화](https://www.anime-chiikawa.jp/images/episodes/044.jpg) | 치이카와가 눈을 감고 음악에 맞춰 움직입니다. | 기쁨 동작에 음표와 좌우 춤을 넣었습니다. |
| [45화](https://www.anime-chiikawa.jp/images/episodes/045.jpg) | 세 친구가 간식을 들고 눈을 빛냅니다. | 간식과 기쁨 동작을 구분했습니다. |
| [63화](https://www.anime-chiikawa.jp/images/episodes/063.jpg) · [57화](https://www.anime-chiikawa.jp/images/episodes/057.jpg) · [328화](https://www.anime-chiikawa.jp/images/episodes/328.jpg) | 57화에서 하치와레가 연두색 책의 양쪽 가장자리를 잡습니다. | 책을 읽고 넘기는 자세와 문제를 푸는 자세를 분리했습니다. |
| [58화](https://www.anime-chiikawa.jp/images/episodes/058.jpg) | 하치와레가 한 손에 먹을 것을, 다른 손에 포장지를 들고 있습니다. | 포장지를 든 손은 그대로 두고 다른 손만 입 쪽으로 움직입니다. |
| [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg) · [218화](https://mezamashi.media/articles/-/1757) | 풀 자루와 우사기의 제초 실력을 참고했습니다. | 모으기와 뽑기를 나누고 우사기의 당김을 더 빠르게 했습니다. |
| [239화](https://www.anime-chiikawa.jp/images/episodes/239.jpg) | 하치와레가 누워 있습니다. | 호흡과 눈 비비기, 기지개 순서로 이어집니다. |

[기본 세 주민](../art/characters/turns/toon.py)과 [추가 다섯 주민](../art/characters/turns/additional.py)의 모델을 읽어 동작별 마커와 키프레임이 있는 편집 파일을 만들고 [Godot 패커](../art/characters/turns/pack_toon.gd)로 시트를 묶습니다. 아래 명령은 프로젝트 루트에서 실행하며 각 스크립트에 같은 임시 경로를 지정합니다.

```sh
output=$(mktemp -d)
blender -b --python-exit-code 1 -P art/characters/turns/toon.py -- "$output"
godot --headless --path godot --script ../art/characters/turns/pack_toon.gd -- "$output"
blender -b --python-exit-code 1 -P art/characters/turns/additional.py -- "$output"
godot --headless --path godot --script ../art/characters/turns/pack_toon.gd -- "$output" additional
```

## 행동 에셋 검수 범위

행동 그림은 기능·발동 조건을 먼저 고정한 뒤 한 묶음으로 제작·검수합니다. 호출 입력의 행동 ID·방향·원작 근거는 [`action_catalog.json`](../contracts/action_catalog.json), 개별 결과의 필드 계약은 [`action.schema.json`](../contracts/schemas/action.schema.json)이 원본입니다. 지금은 아래 기능에 V1 후보 클립을 연결했으며 새 원화 생성은 하지 않았습니다.

| 묶음 | 현재 기능 | 후속 그림 검토 |
| --- | --- | --- |
| 생활 | 걷기, 식사·쉼·방석 수면→기상, 친구·공동 활동 | 캐릭터별 실제 화면 배율과 발 접지, 그늘막·수풀 전용 자세 |
| 자율 노동 | 일반 당김→고유 당김·강한 당김→일반 당김, 재료 1회 지급 | 세 주민의 `grass_pull`·`grass_pull_hard`·`*_unique_01` 연속성 |
| 실제 세션 | 코딩·조사·계획·검토·테스트·디버깅, 승인/입력, 확인된 테스트 결과, 실패·중단 | 활동별 임시 V1 비유의 의미·방향·소품 일치 여부 |
| 활동별 장소 | 코딩·조사·계획·검토·테스트·디버깅·대기를 기존 길의 서로 다른 접근점으로 연결 | 책상·시험·토벌 등 장소별 소품과 행동 방향을 기능 확정 뒤 한 묶음으로 제작·검수 |
| 원안의 다음 기능 | 디버깅 방문 중 `*_unique_02`를 조건부로 짧게 표시 | 실제 토벌 상호작용과 별개이며 전용 토벌 오브젝트·방향 그림은 후속 제작 묶음에서 검토 |
| 실제 AI 활동 클립 | 세 주민의 Blender 후보 `grass_pull`·`gathering`·`studying`·`sticker_work`·`qualification_exam`·`hunting`·`waiting`, 미분류 작업 중 우사기는 기본 대기 자세, 나머지 두 주민은 `codex_idle` | 활동별 전용 그림은 후속 검토 대상. 현재 것은 게임 안의 임시 비유이며 출시 권한·시각 승인 필요. `hunting`은 E/W만 존재 |
| 실제 세션 실패·중단 반응 | 세 주민의 Blender 후보 `codex_disappointed`·`codex_surprised` | 실제 실패·중단에만 사용. 단순 턴 완료는 중립 유지, 출시 권한·시각 승인 필요 |

V1 월드의 코드와 에셋 원본은 수정하지 않았습니다. 그림 경로는 마을 데이터와 클립 목록을 따릅니다. 쉼터와 지면 장식은 마을 장면과 지면 그리기 코드에서 직접 그립니다.
우사기 속도 103은 새 마을의 시작값이며 관람 후 조정 대상입니다.
