# V2 마을·시설 재설계 검수

Godot 4.7.2에서 전체 마을의 지면, 주거 골목과 노동 접근로, 주요 시설 외관, 판매·접수 시설의 상세 화면을 교체했다. 새로 그린 일상 주민 네 외형을 실제 경로 스폰에 적용했다. 상태·저장·업무 검사는 실제 월드 씬에서 다시 실행했다.

## 공식 자료와 게임 설계

| 시설 | 확인한 근거 | V2의 배치와 상대 크기 |
| --- | --- | --- |
| 주거 | 출판사 2권 소개에는 치이카와 집 안에서 검정 대비 책을 발견하는 장면이 나온다. 159화는 하치와레 동굴을 비를 피하는 집으로 보여 준다. 공식 완구의 기타와 생활 소품은 실내 기능을 확인하는 보조 자료로 삼았다. [원작 출판사](https://cstation.kodansha.co.jp/mangaip/database/0000354016) · [159화](https://mezamashi.media/articles/-/6724) · [세가 공식 상품](https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/) | 치이카와 집 152×148, 하치와레 동굴 156×141, 우사기 쉼터 144×111 월드 픽셀. 귀가 문턱과 기존 8개 집 ID를 유지한다. 추가 주민 5명의 임시 거처는 기존 표시를 사용한다. |
| 시장 | 127화 스틸에서 천, 두 기둥, 바깥 식생, 앉은 포셰트 갑옷 씨의 상대적 크기를 직접 비교했다. [127화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/127.jpg) · [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) | 가방과 옷 진열을 양쪽에 두고 가운데는 열린 문턱과 직원 자리로 사용한다. 162×111이며 입구에 모이는 줄과 통과로를 나눈다. 새 단독 식료품 시장 시안은 후보로 남겼다. |
| 라멘 | 방송사의 제작 발표에서 주문 방식이 특징인 라멘집과 점주 역할을 확인했다. 공식 125화 화면의 배식과 카운터 관계를 실내 배치에 참고했다. [공식 배역 발표](https://mezamashi.media/articles/-/17818) · [125화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/125.jpg) | 154×131 외관의 그릇 표식과 발이 식당을 드러낸다. 손님은 앞 좌석, 조수는 뒤, 점원은 카운터 쪽이다. 게임 방 좌표 기준 카운터 모서리 y=153, 조수 y=130, 객석 y=186~191이다. |
| 노동 | 18화는 노동 접수를, 64화는 풀 제출을 보여 준다. 기존 고증 기록에서 작가 공개 컷의 나무 표를 확인했다. [18화 공식 소개](https://www.anime-chiikawa.jp/info.html?k=%2Fentry%2F20220728) · [나가노 공개 컷](https://x.com/ngnchiikawa/status/1268956330552786944) · [마을 고증 기록](VILLAGE_CANON_RESEARCH.md) | 140×114 천막에 주민이 접근하는 창구, 표 고르기와 풀밭 접근로를 연결했다. 직원의 잘린 몸 아래에 58×42 카운터 전면을 맞췄다. |
| 헌책 | 방송사 338화가 후루혼야의 중고책 감정을 보여 준다. 57화에서 하치와레는 책을 산다. [338화 방송사 소개](https://mezamashi.media/articles/-/287705) · [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) | 86×70 노점은 장터 앞 통과로의 짧은 가지에 붙인다. 책의 색과 선반을 300% 상세에서도 확인할 수 있다. |
| 토벌장 | 343~344화에서 출정과 귀환을 확인했다. 포켓 홍보 화면은 넓은 빈 바닥, 개별 그림자, 구분되는 조우 실루엣을 사용한다. [343화](https://mezamashi.media/articles/-/311745) · [344화](https://mezamashi.media/articles/-/311746) · [포켓 공식 토벌 화면](https://gl.chiikawa-pocket.com/en/_astro/blue_mock.UI6xApmp.png) | 144×117 열린 관문을 갈림길 너머 외곽에 두었다. 준비와 조우, 회복·귀환 자리가 지면에서 분리된다. 토벌장은 야외 시설로 유지한다. |

포켓 축제 공개 화면의 열린 관람 방향, 앞쪽으로 남겨 둔 활동 공간과 상품 실루엣을 공간 가독성 참고로 삼았다. 새 전체 지면과 시설 그림은 자체 생성 후보이며 공개 자료의 배치·원화를 게임에 포함하지 않았다. 위 픽셀 수는 기초 단위가 약 77px인 주민 표시를 기준으로 잡은 게임 치수다. 집 문턱과 카운터는 캐릭터별 표시 높이와 따로 대조했다. 공식 전체 지도와 절대 축척은 확보하지 못했고, 새 골목·갈림길·시설 거리와 내부 좌석 깊이는 게임 설계다. [포켓 공식 게임 소개](https://gl.chiikawa-pocket.com/en/) · [포켓 축제 화면](https://gl.chiikawa-pocket.com/en/_astro/yellow_mock.Cu_-pgxu.png) · [지면 후보와 생성 입력](../godot/assets/candidates/v2_village_floor_20261129/SOURCE.md)

## 실제 배치와 미술 검수

전체 지도에 주거–시장 우회로 5102–5104–43과 노동 접근 85–5210을 연결했다. 17개 흙길 표시를 실제 그래프에 연결했고 base/east 저장 모드는 기존 연결을 사용한다. 그리는 순서를 지면·길·수목과 시설·배우로 바로잡아 길 색이 주민 발이나 토벌장 지붕에 덮이지 않도록 했다. 실제 전체 월드 좌표는 주거 (429,204), 새 골목 (449,354), 시장 (1080,260), 헌책 (893,215), 라멘 접근 (900,602), 노동 접근 (510,780), 토벌 (2076,250)이다.

첫 외관 후보에서 두 집의 문 폭과 높이가 서 있는 주민보다 작았다. 더 넓은 새 아트로 교체해 치이카와 102×102, 하치와레 105×96 픽셀의 문·개구부를 맞추고 기존 주민 크기 검사를 통과했다. 토벌장 귀환 표지가 강변 완충과 맞지 않아 표지 위치를 되돌렸으며 관문 그림의 위치만 길에 맞게 이동했다. [주거 문턱 생성·해시](../godot/assets/candidates/v2_wide_home_20261129/SOURCE.md)

각 화면은 1440×810 고정 카메라에서 다시 캡처했다. 전체는 0.51배, 시설은 1.60배다. 링크의 왼쪽은 변경 전, 오른쪽은 변경 후다. 총괄 점수는 기능·용도 가독성 25, 접근점·비례 25, 구역 식별과 초점 25, 그림의 통일성 25를 합산한 실제 화면 평가다.

| 검수 대상 | 전 → 후 | 확인한 화면 |
| --- | ---: | --- |
| 전체 마을 | 73 → 86 | 갈림길과 시설을 전체 화면에서 찾을 수 있다. 동쪽 초원은 배경의 질감 차이가 작다. [전체 전후](evidence/v2_village_redesign_20261129/village-before-after.jpg) |
| 주거 | 79 → 86 | 동굴·돔에서 연상되는 주거·우사기 쉼터가 구분되고 귀가점이 세 문턱과 맞는다. 집 내부는 기존 생활 소품을 사용한다. [주거 전후](evidence/v2_village_redesign_20261129/residential-before-after.jpg) |
| 시장 | 72 → 91 | 좌우 상품 진열과 앉은 직원, 방문 줄을 1.60배에서 구분했다. 3배 기본 확대에서는 상단 전체를 보려면 이동이 필요하다. [시장 전후](evidence/v2_village_redesign_20261129/market-before-after.jpg) |
| 라멘 | 77 → 87 | 그릇 표식, 중앙 입구, 외부 식사 자리와 내부 카운터가 구별된다. 실내 카운터 그림은 기존 팔레트를 쓴다. [라멘 전후](evidence/v2_village_redesign_20261129/ramen-before-after.jpg) |
| 노동 | 77 → 85 | 표 고르기, 접수·제출, 풀밭이 구별된다. 300%에서는 오른쪽 표지가 프레임 밖에 일부 놓인다. [노동 전후](evidence/v2_village_redesign_20261129/labor-before-after.jpg) |
| 헌책 | 76 → 88 | 새 책등의 색, 보라색 지붕과 밝은 문턱을 확인했다. 전체 지도에서 실외 노점은 작게 읽힌다. [헌책 전후](evidence/v2_village_redesign_20261129/books-before-after.jpg) |
| 토벌장 | 74 → 86 | 관문 지붕과 통과로가 분리되고 표지 뒤 열린 연습 바닥과 돌아가는 방향을 읽을 수 있다. [토벌장 전후](evidence/v2_village_redesign_20261129/hunt-before-after.jpg) |

상세 화면 100→150→225→300%와 역순 축소가 실제 창에서 통과했다. 시장·노동·헌책은 새 외관의 재료·소품을 상세 후보에 연결했다. 담당 평가의 후 점수는 각각 93·91·91이다. 치이카와·하치와레 집, 라멘, 시장, 노동, 헌책, 검정 공부 상세 진입·퇴장 및 확대를 검사했다. [시설 전체·3배 전후](evidence/idle_facility_facade_match_20261129/REPORT.md) · [주거·라멘 스테이지 검사](evidence/idle_facility_interiors_20261129/REPORT.md)

## 작업자와 검증

| 분야 | 전담 Dispatch | 주요 변경 |
| --- | --- | --- |
| 지도·동선 · GPT-6.2-Astra | `ctx_3b862bd2bb69` | `idle_v2_layout.gd`, `village.json`, `test_idle_v2_district_routes.gd`. 구역 88/88·배치 157/157·시설 143/143·업무 190/190·사건 507/507. 교행 최소 간격 중앙 36.91px, 라멘 18.28px. |
| 외관 · GPT-6.2-Sol | `ctx_4827510374c0`, `ctx_8ee22ddd64cf` | `v2_facility_exteriors/`, `idle_facility_exteriors.gd`. 독자 외관 10종. 헌책 초기 후보 80점은 선택하지 않고 90점 보완안을 연결했다. [외관 원본·보완 기록](../godot/assets/candidates/v2_facility_exteriors/SOURCE_V2.md) |
| 실내·확대 · GPT-6.2-Astra, GPT-6.2-Sol | `ctx_691170cdd748`, `ctx_b512a70c9440` | `idle_interior_view.gd`, `facility_details_20261129/`, 시설 상세·확대 테스트. |
| 배경 주민 · GPT-6.2-Sol | `ctx_8375cb828516` | `idle_v2_neighborhood_actor.gd`, `daily_life_v2/`, `test_idle_v2_neighborhood.gd`, 아틀라스 생성 도구 2개. [주민 전후](evidence/v2_village_redesign_20261129/neighbors-before-after.png) |
| 캐릭터 전담 · GPT-6.2-Astra | `ctx_bb5e4cc5f8e7` | `idle_resident.gd`, `roster_additions.json`, `rakko_action_clips/`, `preview_idle_cast_pose_sequence.gd`. 사용자 지적 라코 장면 재현과 기존 에셋 기반 동작 보완, 주역 8명과 배경·직원 검수. |
| 총괄 · GPT-6.2-Sol | `ctx_9547a978e9ed` | `idle_village.gd`, `idle_armor_hub.gd`, `idle_canon_places.gd`, `idle_open_ground.gd`, `idle_expanded_map_labels.gd`, `idle_event_map_extension.gd`, `idle_v2_layout.gd`, `village.json`, `test_idle_canon_places_world.gd`, `test_idle_v2_district_routes.gd`, `test_idle_world_visual_scale.gd`, `test_idle_hachiware_existing_walk.gd`. 외관·지면·상세 바인딩과 통합 검수. |

변경 전 씬에서 작성한 저장을 변경 후 씬에서 열었다. 재료 47개, 방석, full 지도, 8명 집 노드, 노동·시장·라멘·헌책 접근 ID와 토벌 2005 노드의 결과 JSON이 일치했다. 저장 복구·실내·모브·업무·AI 배정·V35를 포함한 통합 검사 23/23을 통과했다. [변경 전 저장 재실행](evidence/v2_village_redesign_20261129/old-save-reopened.json) · [통합 실행](evidence/v2_village_redesign_20261129/integration.log)

첫 전체 검사에서 새 배치로 풀린 지름길이 그늘막 선행자의 동기화 속도를 높여 뒤 주민이 3.45px를 남기고 동행이 취소되는 문제를 재현했다. 전체 지도에서 그늘막 합류 후 동행은 공용 접근로로 이동하게 바꿨다. 두 사람은 2.5초 간격으로 도착해 활동을 마쳤다. 기존 대기 상한과 간격 검사, base에서 첫 인사 5분 조건을 유지했다. [그늘막 전후](evidence/v2_village_redesign_20261129/shade-trace.log) · [그늘막·인사·배율 회귀](evidence/v2_village_redesign_20261129/shade-and-scale.log)

최종 소스로 `bash tools/run_headless_tests.sh all -j 5`를 실행해 **333/333**을 통과했다. 실제 창의 시설 상세 확대도 다시 실행해 통과했다. [전체 회귀](evidence/v2_village_redesign_20261129/full.log) · [네이티브 시설 검사](evidence/v2_village_redesign_20261129/native-interior.log)

## 주민과 라코

배달 가방, 장바구니, 책, 물뿌리개를 든 네 일상 주민을 적용했다. 발 알파 기준과 8방향 4포즈, 56~66px 높이를 확인했다. 총괄은 최종 시장·노동·책장 화면에서 소품과 역할을 직접 대조해 88점으로 판정했다. 담당 자체 평가는 67→90점이다. 주민 전용 55/55와 교행 8/8을 통과했고 V31 실제 사건, V30 사건 생물의 별도 스폰·해제 fixture를 검증했다. [배경 주민과 토벌 스폰 기록](../godot/assets/candidates/v2_neighborhood_mobs/daily_life_v2/REPORT.md)

라코 사용자 화면의 기존 남향 제초 첫 프레임을 실효 카메라 약 1.85배로 재현했다. DIR-05 기존 제초 후보의 발 기준을 쓰고 자세의 추가 회전을 껐다. 양 눈 기울기는 약 −20°에서 +7°, 머리 대비 비율은 0.74에서 0.65로 바뀌며 풀과 발이 분리됐다. 통합 검사에서 머리 표시 폭 허용 범위에 맞추도록 균일 배율을 0.98로 조정했다. 최종 화면에서도 기존 걷기의 검은 선과 제초의 갈색 선 차이, 두 자세 사이 당김 누락을 확인해 **64→79점 미달**을 유지했다. 원본 캡처 한 장에서는 같은 시트를 썼던 당시 업무 상태와 OS 표시 배율을 구분할 수 없다. [최종 들판 전후](evidence/v2_village_redesign_20261129/rakko-final-field.png) · [계측과 원본 해시](evidence/cast_pose_20261129/README.md)

주역 8명의 40초 연속 재생, 토벌 참가 4명, 배경 주민 4명과 시설 직원 3명을 별도로 검수했다. 주역 점수는 치이카와 79, 하치와레 78, 우사기 84, 시사 80, 후루혼야 79, 라코 79, 쿠리만쥬 80, 모몽가 76이다. 기준은 80점 초과라 우사기만 통과다. 치이카와·하치와레의 토벌 도구 얼굴 겹침, 라코의 제초 당김, 모몽가의 정측면·대각 발 교대와 쿠리만쥬·라코의 고유 대각 원화가 남았다. 배경과 직원의 모든 동작·전환 및 장시간 자연 발생은 이 캐릭터 검수에서 관찰하지 않았다. [연속 화면](evidence/cast_pose_20261129/cast_sequence.webp) · [인물별 평가와 미관찰](evidence/cast_pose_20261129/README.md)

Godot·Scenario 2D/UI·Animation 및 generate2dmap·Sprite Forge는 경로 그래프와 표시 레이어, 카메라 고정 비교, 발 기준과 클립 전환 검사에 적용했다. 프로젝트 고증 스킬로 공식 장면 단서와 자체 설계를 기록했다. 내장 ImageGen으로 지면과 시설 원본을 제작했고 모델 버전은 도구 출력에서 확인할 수 없었다. Orca orchestration으로 영역별 소유권과 회귀를 분리했다.

정식 내보내기 사전 검사는 종료 코드 1, 차단 239건이다. 새 지면·실내·건물·주민·제초 클립을 포함해 정식 출시에는 권리 확인과 승인 산출물, 참조 전환 및 제품 빌드 검증이 필요하다. 실제 Provider를 붙인 새 지도의 장시간 관람은 이번 검수에 포함하지 않았다. [정식 내보내기 로그](evidence/v2_village_redesign_20261129/release-check.log)
