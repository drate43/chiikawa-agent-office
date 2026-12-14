# V2 마을과 주민의 원작 자료 및 적용 기록

[게임 제작 자료집](V2_GAME_REFERENCE.md)에 원작·극장판과 TV 회차, 영상에서 본 시간, 주민 반응과 장면별 기획안을 모았습니다.

## 2026-12-13 마을에서 확인하는 법

[전용 실행기](../tools/run_idle_mvp.command)로 열고 **앨범 보기**를 누릅니다. **주민 몸짓**에는 주민별로 발견할 수 있는 행동이, **괴물·이웃**에는 만날 수 있는 곳과 토벌 표가, **마을·갑옷**에는 시설과 직원의 역할이 나옵니다. [마을 안내](../godot/scripts/idle_game/idle_village_guide.gd)를 읽어도 관찰 일기, 발견 수, 재료는 늘지 않습니다.

[방송사 회차 목록](https://mezamashi.media/subcategory/new_episode)의 382화와 [12월 공개된 128화 재방송](https://www.youtube.com/watch?v=g7hpXwAe3FY), [극장판 인물 소개](https://chiikawa.toho-movie.jp/atm/characters.html), [치이카와 포켓의 토벌 소개](https://www.youtube.com/watch?v=2t_VltmC3uM)를 용도별로 확인했습니다. 장소가 보이지 않는 근접 장면은 인물 확인에만 썼습니다. 영화의 섬과 평행 세계는 마을 지도에 섞지 않았습니다. 아래의 이동 시간과 위치, 대사, 보상은 이 게임에서 정했습니다.

**앨범 보기 → 주민 몸짓 → 우사기 → 우사기 춤**에서 바로 재생합니다. 산책길과 초원에서 치이카와나 하치와레와 함께 멈출 때도 볼 수 있습니다. [일반 창](evidence/v2_village_20261213/album.png)과 [작은 창](evidence/v2_village_20261213/album-small.png) 모두 오른쪽 위의 **닫기**로 앨범을 닫을 수 있습니다. [우사기 춤 재생 화면](evidence/v2_usagi_20261214.png)과 [주민별 참고 장면](IDLE_MVP_TEMP_ASSETS.md#여덟-주민의-동작-근거)을 연결했습니다.

### 마을과 주민의 동선

[18화의 일감표를 내미는 창구](https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp)와 [127화의 야외 노점](https://www.anime-chiikawa.jp/images/episodes/127.jpg)을 참고했습니다. V2에서는 [포셰트 노점 앞](evidence/v2_craft_20261213/shops.png)에 손님이 옷을 바라보는 자리를 두고, 헌책방에 가는 주민은 그 앞길을 지나게 했습니다. 집에서 일감을 받으러 가는 길과 가게 사이의 거리는 [생활 동선 실측](V2_MAP_REDESIGN.md#생활-동선-실측)에 정리했습니다.

[현재 마을](evidence/v2_gray_passers_20261214.png)에서는 헌책방과 포셰트 노점 사이에 고정 손님을 두지 않습니다. [공식 소개](https://www.chiikawaofficial.com/characters)와 [338화](https://mezamashi.media/articles/-/287705)에서 카니의 헌책방 일을 확인했습니다. V2에서 구현한 [판매 장면](V2_WORLD_AND_STORIES.md)과 방송에 나온 감정을 구분합니다. [337화](https://mezamashi.media/articles/-/286999)에서 카니가 만든 볶음밥을 모몽가가 먹습니다. 누가 누구에게 무엇을 하는지는 [주민별 관계 근거](V2_RELATIONSHIP_SOURCES.md)에, 동굴과 노점의 위치를 정한 이유는 [마을 동선](V2_VILLAGE_ROUTES.md)에 정리했습니다.

[풀 제출대와 일감표](evidence/v2_work_20261214.png)는 같은 마당에서 접근하고, 작업 책상은 왼쪽에 따로 있습니다. [작업 자리 화면](evidence/v2_resident_dialogue/workstation.png)처럼 두 정차점은 상판 위쪽 바깥에 두며 [전신 가림 검사](../godot/tests/test_idle_world_visual_scale.gd)와 [진입선 검사](../godot/tests/test_idle_plaza_access_world.gd)에서 확인합니다. [쿠리만쥬 방문 검사](../godot/tests/test_idle_visitor_world.gd)는 방문객의 귀갓길과 식사 자리에서 집·가구·정면 교행을 확인합니다. 야간 돗자리와 방석은 [휴식 공간 검사](../godot/tests/test_idle_quiet_spaces.gd), 미니맵과 본 화면의 연결은 [구역별 동선 검사](../godot/tests/test_idle_v2_district_routes.gd)를 따릅니다.

### 큰 토벌에 실패하면

[원작 연재분](https://x.com/ngnchiikawa/status/1390390328809512964)과 [129화 이동 장면](https://www.anime-chiikawa.jp/images/episodes/129.jpg)에서 공중 운반 장치를, [131화 해설](https://times.abema.tv/articles/-/10171546?page=1)에서 우사기가 철수 신호를 보내는 상황을 확인했습니다. [원작 장면을 설명한 기사](https://www.appbank.net/2022/11/01/entertainment/2323635.php)에도 집게가 일행을 데리러 옵니다. ‘집게 귀환’은 이 게임의 안내 문구입니다. 장치의 공식 이름과 착지 장소는 확정하지 않았습니다.

**전체 지도에서 앨범 보기 → 괴물·이웃 → 아노코 토벌 의뢰**를 누릅니다. [귀환을 직접 보면 앨범에 기록](evidence/v2_village_20261213/recall-album.png)되고, 재료는 창구에 보고할 때 받습니다. 카메라가 따라가는 주민이 참여할 수 있으면 그 주민을 우선합니다. 바쁘거나 해당 의뢰에 참여하지 않는 주민은 건너뜁니다. 접수 뒤에는 해당 주민과 집게가 잘 보이도록 카메라가 가까이 따라갑니다. 이미 더 가까이 보고 있으면 그 배율을 유지합니다. 의뢰 도중 같은 버튼을 누르면 해당 주민을 다시 따라갑니다. **마을 중심 보기**로 돌아가면 접수대 뒤 여덟 자리까지 보입니다.

| 단계 | 마을에서 일어나는 일 |
| --- | --- |
| 접수와 이동 | 창구 옆에서 나무 표를 받고 흙길을 따라갑니다. 전용 의뢰는 앞선 사건의 진행과 재등장 대기가 끝날 때까지 기다립니다. |
| 조우와 철수 | 아노코가 물러난 뒤 주민에 따라 다른 반응이 나옵니다. 연기 신호가 퍼지고 회전 날개가 달린 집게가 한 명을 들어 올립니다. 우사기의 귀처럼 높이가 다른 부분에 맞춰 집게의 폭과 길이를 바꿉니다. |
| 착지와 보고 | 귀환판 앞에서 집게가 열립니다. 주민은 거기서부터 창구까지 걸어가 현장 보고를 마칩니다. 집게를 타거나 괴물이 사라지는 순간에는 재료를 주지 않습니다. 보고를 접수한 직원이 기존 의뢰 보상을 한 번만 지급합니다. |
| 중단 | 들어 올리는 도중 취소하면 마지막 안전한 자리로 복귀합니다. 집게와 겹쳐 그린 자세를 지우고 조우 완료 기록과 보상을 남기지 않습니다. |

일반 토벌 표에는 이끼바위 두 장면(X25·X28), 벌레 두 장면(X26·X29), 아노코 두 장면(X27·X30)이 있습니다. [의뢰별 장면과 두 결말](../godot/data/idle_game/expanded_world_events.json) 중 X27의 두 결말에서만 [집게](../godot/scripts/idle_game/idle_recall_lift.gd)를 씁니다. X30에서는 길을 확인한 뒤 걸어갑니다. 세 친구가 함께 떠나는 원작에서 착안해 V2의 한 사람 단위 의뢰에 맞췄습니다. 랏코·모몽가의 참여와 장치 색, 착지 순서는 게임용 각색입니다.

랏코가 이끼바위와 벌레를 만날 때에도 [V2 주민 동작](../godot/assets/candidates/rakko_toon_v2/SOURCE.md)을 사용합니다. 집게로 돌아오는 장면과 일반 조우를 구분합니다.

[의뢰 접수 화면](evidence/v2_village_20261213/guide.png)에서 버튼을 누른 뒤 [아노코를 만나는 순간](evidence/v2_village_20261213/anoko.png)과 [집게로 돌아오는 모습](evidence/v2_village_20261213/recall.png), [노동 창구에서 보고하는 모습](evidence/v2_village_20261213/report.png)을 같은 플레이에서 확인했습니다. 이 장면을 찍을 때는 별도 저장 파일을 사용하고 실제 세션 연결을 껐습니다.

### 마을에서 만나는 괴물과 이웃

[야외 조우 목록](../godot/data/idle_game/wildlife_world_events.json)의 W01~W17은 기존 생물·이웃 12종을 일곱 구역에서 만나도록 만든 V2 장면입니다. 토벌장 여섯 장면과 그 밖의 열한 장면은 시간대와 날씨, 동행 조건이 맞아야 시작됩니다. 같은 사건은 하루 한 번까지 일어나며 생물이 보이는 시간은 약 5~11초입니다. 이 조우에는 집게 귀환과 의뢰 보상이 없습니다. 각 항목의 `source_ref`는 참고한 장면을 가리킵니다. [조우 검사](../godot/tests/test_idle_wildlife_world_events.gd)에서 등장과 퇴장, 중단 후 남은 그림과 보상 여부를 확인합니다. [조우 모델](../godot/assets/candidates/v2_encounter_models/SOURCE.json)의 보이지 않는 부분과 동작은 게임용으로 구성했습니다. `practice_only` 사건은 토벌장 표지에서 연습을 요청해야 후보에 들어갑니다.

| 이름 | 원작·방송에서 구분할 점 | 게임에서 보이는 곳 |
| --- | --- | --- |
| 아노코(あのこ) | [130화](https://www.anime-chiikawa.jp/images/episodes/130.jpg), [178화](https://www.anime-chiikawa.jp/images/episodes/178.jpg), [322화](https://mezamashi.media/articles/-/263183)의 큰 흰 몸, 소용돌이 눈, 청록색 꼬리를 참고했습니다. | 토벌 공터에서 관찰하거나 토벌 표를 받고 만납니다. |
| 기치기치 벌레 | [51화](https://www.tvguide.or.jp/db/anime/chiikawa/season1/episode51/)에서 소리와 마디진 모양을 참고했습니다. | 공터에서 보거나 의뢰 중에 흔적을 살핍니다. |
| 데카츠요(でかつよ) | [330화](https://mezamashi.media/articles/-/275257)에서 아노코와 마주치는 별개의 인물입니다. | 저녁 숲을 지나갑니다. |
| 가면 키메라 | [16화 배역 소개](https://anime.eiga.com/news/116500/)에서 키메라와 가면 키메라가 따로 나옵니다. | 낮의 숲 공터에는 붉은 가면을 쓴 쪽이 나옵니다. |
| 카부토무시와 산할머니 | [86화](https://www.anime-chiikawa.jp/images/episodes/086.jpg)·[88화](https://www.anime-chiikawa.jp/images/episodes/088.jpg)의 작은 카부토무시와 [307화](https://www.anime-chiikawa.jp/images/episodes/307.jpg)·[310화](https://www.anime-chiikawa.jp/images/episodes/310.jpg)의 산할머니를 구분합니다. | 각각 아침 숲 바위 근처와 저녁 숲 안쪽에 나타납니다. |
| 오데와 고블린 | [189화](https://mezamashi.media/articles/-/4041)·[196화](https://mezamashi.media/articles/-/3474)의 버섯과 감옥 이야기에서 만납니다. | 초원에 온 오데는 버섯을 찾습니다. [189화 줄거리](https://times.abema.tv/articles/-/10290684?page=1)의 버섯을 살피며 수군거리는 행동을 참고했습니다. [숲의 버섯 곁에 모인 네 마리](evidence/v2_goblin_20261214.png)를 하치와레와 치이카와가 보고 물러나는 결말은 V2에서 구성했습니다. |
| 노란 별 셋과 검은 유성 | [75화](https://abema.tv/video/episode/19-181_s1_p75)와 [222화](https://mezamashi.media/articles/-/1363)의 별을 구분합니다. | 별 셋은 저녁 초원에, 검은 유성은 밤에 치이카와 집의 자명종에 등장합니다. 맑은 밤의 강변에는 일반 별똥별이 지나갑니다. |
| 켄다마 아저씨와 코끼리 | [84화](https://www.anime-chiikawa.jp/images/episodes/084.jpg)와 아래 숲·초원 조우 기록을 참조합니다. | 낮의 초원 공연, 밤의 숲길과 꿈에서 만납니다. |
| 이끼바위와 들짐승 | V2용으로 만든 생물입니다. | 공터와 숲 가장자리에 등장합니다. [이끼바위](../godot/assets/candidates/moss_pebble_v2/SOURCE.json)는 기존 마을 그림을 바탕으로 8장을 새로 그렸습니다. 몸의 높낮이와 잎 끝이 움직이는 시점을 달리하고 눈을 깜박이게 했습니다. |

### 자료로 확인하고 도감 글에만 넣은 존재들

- [16화 키메라](https://www.anime-chiikawa.jp/images/episodes/016.jpg), [22화 마녀](https://www.youtube.com/watch?v=jZe6SUfmo2o), 가위바위보 의태형과 두 발·여섯 발·뿔 달린 벌레는 [포켓 소개 영상 보도](https://www.inside-games.jp/article/2025/03/13/165244.html)에서도 각각 다르게 움직입니다. 의태형은 여러 모습에 붙는 분류입니다.
- [147화의 큰 새](https://mezamashi.media/articles/-/7798)는 파자마 파티즈와 엮이고, [171화의 개미귀신](https://mezamashi.media/articles/-/5866)은 모래 구덩이에 등장합니다. [73화의 별 셋 레스토랑](https://www.tvguide.or.jp/db/anime/chiikawa/season1/episode73/)에 나오는 요리사와 손님, 노란 별 셋은 서로 다른 역할입니다.
- [극장판 공식 소개](https://chiikawa.toho-movie.jp/atm/characters.html)에는 노래를 잘하는 세이렌, 함께 다니는 인어, 섬 주민들이 나옵니다. 섬에서 벌어지는 일을 반복 토벌 의뢰로 확정하지 않았습니다.
- [단행본 등장 명칭을 모은 비공식 색인](https://chiikawa.geo.jp/character/characterlist/)과 [연재 조우 정리](https://www.appbank.net/2023/01/23/chiikawa/2382969.php)에는 스핑크스, 중지 안내를 하는 개체, 애벌레, 그물지방 모양의 개체, 가위바위보·두부·생크림을 연상시키는 큰 개체도 나옵니다. 외형에서 따온 설명과 팬이 붙인 통칭은 정식 한국어 이름으로 확정하지 않았습니다.

### 배경과 오브젝트

| 장소 | 대조한 자료와 반영한 모습 | 게임에서 정한 부분 |
| --- | --- | --- |
| 치이카와의 집 | [24화 방송 장면 재게시](https://anna-movies.com/chiikawa/assets/images/anime-episode-024-abema-1.webp)를 참고해 두꺼운 나무 문틀과 격자창을 덜어내고 아이보리 반구형 벽에 얇은 청록색 아치문을 달았습니다. | 문 옆에는 작은 새싹 표지를 그렸습니다. |
| 하치와레의 동굴 | [17화](https://www.anime-chiikawa.jp/images/episodes/017.jpg)를 참고해 갈색 문틀을 회색 바위 굴곡과 가는 균열로 바꾸고 문턱을 낮췄습니다. | 동굴의 폭과 입구 방향, 마당의 잔디는 이동 경로에 맞췄습니다. |
| 나무 그늘과 마당 | [278화](https://www.anime-chiikawa.jp/images/episodes/278.jpg)의 드문 풀과 [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg)의 수관을 참고해 그늘의 잎과 뿌리, 들꽃과 그루터기를 구분했습니다. | 우사기의 나무 그늘은 쉬는 자리입니다. 우사기의 집 위치는 공개 자료로 확인하지 못했습니다. |
| 노동 창구 | [18화 방송 장면 재게시](https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp)와 [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg)를 보고 밝은 처마와 자루 입구로 삐져나온 풀을 반영했습니다. [확대 화면](evidence/v2_craft_20261213/labor_1x.png)에서 창구 안의 서류와 도장도 보입니다. | 한 창구에서 일감 배정·보고·수령을 처리합니다. 원작에서 모든 업무 담당자가 같은지는 확인하지 못했습니다. |
| 포셰트 노점 | [127화](https://www.anime-chiikawa.jp/images/episodes/127.jpg)의 천막과 바닥천, [128화](https://www.anime-chiikawa.jp/images/episodes/128.jpg)의 잠옷을 참고했습니다. 분홍 후드의 둥근 귀와 파란 후드의 뾰족한 귀를 구분했습니다. | 접은 옷과 펼친 잠옷을 양쪽에 놓아 가운데 앉은 직원의 손이 보이게 했습니다. |
| 로우 | [41화 방송 장면 재게시](https://anna-movies.com/chiikawa/assets/images/anime-episode-041-abema-1.webp)와 [125화](https://www.anime-chiikawa.jp/images/episodes/125.jpg)에서 하늘색 유리, 타일과 조리대를 참고했습니다. | 제공된 한국어판의 노란 간판과 안내문 두 장을 유지하고 미닫이문을 열어 점주가 보이게 했습니다. [야외 식탁](evidence/v2_craft_20261213/noodles.png)에는 찻잔과 젓가락 통을 두었습니다. |
| 헌책방 | [162화](https://www.anime-chiikawa.jp/images/episodes/162.jpg)의 인물 근접 화면만으로 가게 외관은 알 수 없습니다. | 반복되던 차양을 없애고 나무 책장, 옆으로 쌓은 책과 펼친 책을 넣었습니다. |
| 토벌장 | [129화](https://www.anime-chiikawa.jp/images/episodes/129.jpg)에서는 공중 이동 장치가 보입니다. | 기와문을 걷어내고 귀환판·깃발·서류함과 흙길을 두었습니다. 귀환 중에는 나무 표지와 지도 안내선을 숨깁니다. |

[343화](https://mezamashi.media/articles/-/311745)와 [344화](https://mezamashi.media/articles/-/311746)에서 하치와레와 랏코가 함께 토벌하러 갑니다. [X12](../godot/data/idle_game/expanded_world_events.json)는 둘이 현장에 도착해 서로를 보고 돌아오는 동행입니다. [하치와레의 토벌 망토](evidence/v2_cape_20261214.png)는 동행이 끝나면 벗습니다. 지도 안의 위치와 말풍선, 치이카와·우사기가 동행하는 경우는 V2에서 구성했습니다. [367화](https://mezamashi.media/articles/-/332065)에서 모몽가가 말을 거는 상대는 카니입니다. 방석과 수풀, 친구의 재회 도장은 플레이 중에 발견하는 마을 고유 장면입니다.

[치이카와 집](https://www.anime-chiikawa.jp/images/episodes/349.jpg)의 창·분홍 탁자·공부 도구와 [하치와레 동굴](https://mezamashi.media/articles/-/6724)의 꽃병을 [방 모델](../art/environment/interiors/rooms.py)에 반영했습니다. 원탁에는 펼친 책 두 권과 연필을 놓았고, 동굴에는 리본을 맨 꽃병과 카메라, 기타를 배치했습니다. 침구와 생활 소품은 세가의 [집](https://www.segatoys.co.jp/brand/chiikawahouse/chiikawaouchi/)과 [동굴](https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/) 제품도 참고했습니다. 다른 여섯 주민의 공간은 각자의 생활을 볼 수 있는 V2 쉼터입니다.

[토벌장 진입로](evidence/v2_river_20261214.png)는 게시판에 그려져 있던 길을 지우고 [길과 지형](../godot/scripts/idle_game/idle_open_ground.gd)에서 그립니다. [동쪽 연결점](../godot/scripts/idle_game/idle_event_map_extension.gd)을 통해 숲의 관찰 자리와 강변을 오갈 수 있습니다. 동행이 같은 길로 돌아올 때는 앞사람이 합류점을 지난 뒤 뒷사람이 따라갑니다. 세부 지형과 시설 사이 거리는 게임용으로 정했습니다.

[64화의 풀 자루](https://www.anime-chiikawa.jp/images/episodes/064.jpg)에서 접힌 입구와 파란 덧댐을, [126화의 작업 장면](https://www.anime-chiikawa.jp/images/episodes/126.jpg)에서 레몬과 청록색 타원 스티커를 참고했습니다. [88화](https://www.anime-chiikawa.jp/images/episodes/088.jpg)와 [128화](https://www.anime-chiikawa.jp/images/episodes/128.jpg)의 나무와 풀, [238화](https://www.anime-chiikawa.jp/images/episodes/238.jpg)의 동굴 입구도 참고했습니다. 야외 작업대와 게시판 의뢰지는 V2에서 구성했습니다.

Blender로 작업한 [시설과 개인 자리 13종](../godot/assets/candidates/v2_building_models/SOURCE.json), [생활 소품 25종](../godot/assets/candidates/v2_object_models/SOURCE.json), [풀과 나무 등 18종](../godot/assets/candidates/v2_nature_models/SOURCE.json)을 사용합니다. [작업할 풀](../godot/assets/candidates/v2_nature_models/work_weed.png)과 [제출할 자루](../godot/assets/candidates/v2_object_models/work_sack.png)도 교체했습니다. [여덟 주민의 동작과 참고 영상](IDLE_MVP_TEMP_ASSETS.md)에는 걷기·식사·몸짓을 기록했습니다.

[고단샤의 치이카와 파크 취재 사진](https://cocreco.kodansha.co.jp/anehime/news/mFFM3?page=2)에서 삼각귀 모브의 정면과 둥근귀 모브의 등·꼬리를 확인했습니다. [AppBank의 모브 소개](https://www.appbank.net/2022/11/26/chiikawa/2341136.php/2)에서는 얼굴을 비워 둔 회색 몸과 귀 모양의 차이를, [스티커 작업 장면에 대한 해설](https://asobigokoro.work/Anime-Manga/%E3%81%A1%E3%81%84%E3%81%8B%E3%82%8F%E3%81%A8%E3%81%AF%EF%BC%9F%E7%99%BB%E5%A0%B4%E3%82%AD%E3%83%A3%E3%83%A9%E3%82%AF%E3%82%BF%E3%83%BC%E3%83%BB%E4%B8%96%E7%95%8C%E8%A6%B3%E3%83%BB%E3%82%A2%E3%83%8B/)에서는 긴 귀에 관한 설명을 참고했습니다. 긴귀는 특정 인물로 설정하지 않았습니다.

[세 모브의 정면](evidence/v2_gray_passers_20261214.png)과 [걸어가는 뒷모습](evidence/v2_gray_walk_20261214.png)은 임시 저장에서 세 명을 가까운 교차로에 놓고 촬영했습니다. 인원과 체격, 보폭, [행선지 선택](../godot/scripts/idle_game/idle_market_neighbor.gd)은 V2에서 정했습니다.

[장터](evidence/v2_craft_20261213/shops.png)와 [강변 숲](evidence/v2_village_20261213/forest.png)의 [시설 배치](../godot/scripts/idle_game/idle_v2_layout.gd)와 [지면 표시](../godot/scripts/idle_game/idle_open_ground.gd)를 함께 조정했습니다. 주민은 작업하는 친구와 막힌 모퉁이를 피해 목적지에 다가갑니다. 길을 양보할 때는 발이 닿은 위치에서 기다립니다. [교차로 진행 검사](../godot/tests/test_idle_route_progress.gd), [바구니 앞 합류 검사](../godot/tests/test_idle_basket_merge.gd), [구역별 동선 검사](../godot/tests/test_idle_v2_district_routes.gd)에서 실제로 통과할 수 있는지 확인합니다.

[가구와 실내 소품](../art/environment/interiors/rooms.py)은 실내 배율에서도 읽히도록 탁자의 장부와 다리, 선반 받침, 찻잔 손잡이, 나무결과 침구의 박음질을 입체로 만들었습니다. 공동 식탁 왼쪽 자리는 [라멘집 검사](../godot/tests/test_idle_armor_hub.gd)에서 모몽가의 꼬리까지 고려해 조정했습니다.

### 장소를 눌러 확대하면

- **치이카와 집**의 [아침](evidence/v2_craft_20261213/chiikawa_morning.png)에는 원탁에 창빛이 듭니다. [밤](evidence/v2_craft_20261213/chiikawa_night.png)이 되면 창밖에 달이 뜨고 집에 있는 주민은 이불 위에서 잡니다.
- **하치와레 동굴**의 [아침](evidence/v2_craft_20261213/hachiware_morning.png)에는 입구 너머에 구름이 보입니다. [밤](evidence/v2_craft_20261213/hachiware_night.png)에는 돗자리 위에 눕습니다. 두 집의 가구 위치, 달빛과 잠들 때의 짧은 소리는 V2에서 정했습니다.
- **여섯 쉼터** 중 우사기의 나무 그늘, 쿠리만쥬의 툇마루, 모몽가의 나무 구멍에서는 달과 별이 보입니다. 시사·카니·랏코의 쉼터에는 창밖의 달과 실내 등불이 보입니다. 잠자리와 조명은 [V2에서 구성했습니다](../art/environment/interiors/rooms.py).
- **노동 창구와 포셰트 노점**에서는 마을의 담당자가 일감표·서류·보상 주머니를 건네거나 잠옷을 펼칩니다. 야외 행사를 맡아 자리를 비우면 창구에도 나타나지 않습니다. 일감표를 받거나 제출할 때만 손님이 창구 앞에 보입니다. [노점을 확대해도](evidence/v2_craft_20261213/customer.png) 손님은 마을에서 구경하던 옷 쪽에 서 있습니다.
- **헌책방과 검정 공부 자리**에서는 손님이 현장에 도착하면 마을과 같은 책장과 손동작이 보입니다. 공부 자리는 치이카와의 집 앞에 둔 낮은 책상입니다. 연필과 책갈피, 진열용 책 더미, 나무와 산책로의 구도는 게임용입니다.
- [장소 그림 생성기](../tools/asset_pipeline/build_v2_shop_views.mjs)가 [Blender 장면](../art/environment/interiors/rooms.py)에서 실내 13장과 여덟 주민의 야간 장면을 만듭니다. [모몽가의 잠자리](evidence/v2_director_20261213/momonga_sleep.png)와 선반, 식기, 나뭇결 등 세부 장식은 V2에서 구성했습니다. 노동 창구와 노점은 마을과 같은 외관 모델을 씁니다. [확대 그림의 출처와 해시](../godot/assets/candidates/v2_interior_models/SOURCE.json), [직원 자세](../godot/assets/candidates/v2_labor_desk/SOURCE.json), [주민 동작](IDLE_MVP_TEMP_ASSETS.md)을 따로 관리합니다. 접수 중인 직원과 독서 중인 주민은 배경에 그려 넣지 않습니다.

### 갑옷 씨와 매니저 업무

[공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)와 위의 창구·노점·라멘집 장면을 대조했습니다. 기존 그림의 자세를 기준으로 [직원 모델](../art/characters/armor_staff/staff.blend)을 만들고, 투구와 턱 가리개·장갑·어깨와 무릎의 이음새를 구분했습니다. 정면에서 보이지 않는 깊이와 두께는 추정했습니다. [14개 자세와 파일 해시](../godot/assets/candidates/v2_labor_desk/SOURCE.json), [방문 단계별 자세 선택](../godot/scripts/idle_game/idle_venue_staff.gd)을 확인할 수 있습니다.

[작품 속 노동 접수 장면 정리](https://asobigokoro.work/Anime-Manga/chiikawa-jobs-rewards/)에서는 일의 종류가 적힌 패를 고릅니다. [V2의 접수처](evidence/v2_labor_counter_20261214.png)에서 게시판과 제출 창구를 함께 배치한 것은 게임 연출입니다. 하위 세션을 표시하던 ‘일감표 1·2’는 작품 근거가 없어 제거했습니다.

- **노동 담당**은 회갈색 갑옷을 입습니다. 대기, 나무 일감표, 보고서 확인, 주머니 지급을 구분합니다. 매니저가 실제 세션을 접수할 때만 파란 서류철을 들고 가리킵니다. 이 동작은 V2 업무 표시이며 실제 작업 결과가 가상 보상으로 바뀌지 않습니다.
- **포셰트 담당**은 은회색 갑옷에 분홍 얼굴 가방을 멥니다. 천막 아래 다리를 포개고 있다가 손을 들어 맞이하고 두 손으로 잠옷을 펼칩니다. 야외 행사에 쓸 자세도 따로 있습니다. 안내문은 천막 위로 옮겼습니다.
- **라멘 담당**은 노란 갑옷과 흰 머릿수건을 착용합니다. 팔짱을 끼고 대기하다 손님에게 그릇을 냅니다. 조수 시사가 혼자 일할 때는 대기합니다. 야외에 나가면 조리대에서 사라지고 돌아오면 다시 보입니다. 손을 올리는 쪽을 바꿔 모몽가의 식사 자리와 분리했습니다.

현재 작업물은 제공된 V2 자료를 바탕으로 만든 로컬 검수 후보입니다. 아래에는 예전 배치 및 당시 후보 파일의 검토 기록을 남깁니다.

## 2026-10-26 첫 마을 조사


### 확인한 자료

| 자료 | 직접 확인한 사실 | 그림에 쓸 범위와 한계 |
| --- | --- | --- |
| [공식 애니메이션 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html) | 치이카와의 정면 외형과 잡초 뽑기·토벌을 하며 산다는 설명 | 캐릭터 실루엣과 노동 행동 기준. 마을 지형·집 모양의 근거는 아닙니다. |
| [치이카와 공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) | 노동 갑옷이 일을 배정하는 역할로 소개됩니다. | 노동 접수 역할의 근거입니다. 작업표를 직접 건네는 손짓·모든 작업의 절차·현재 마을 좌표까지 확정하지 않습니다. |
| [원작 2권 출판사 소개](https://cstation.kodansha.co.jp/mangaip/database/0000354016) | 치이카와의 집에서 하치와레가 잡초 뽑기 검정 5급 대비 책을 발견하며, 일상 노동과 무서운 존재가 함께 등장 | 집 안 공부·노동·위험이 한 생활권에 있다는 내용 근거. 정확한 집 외관·공간 사이 거리는 확인되지 않습니다. |
| [공식 상품 ‘치이카와의 집’](https://chiikawamarket.jp/products/4979750817519) | 공개 상품 사진에는 둥근 흰 실내형 구조와 침구·탁자·노트 등이 보임 | 실내 소품의 보조 참고. 완구로 재해석된 형태라 원작 집의 외관이나 모든 주민의 집 모양으로 일반화하지 않습니다. |
| [공식 게임 Chiikawa Pocket](https://gl.chiikawa-pocket.com/en/) | 공개 홍보 그림에는 넓은 연녹색 바탕, 작은 캐릭터와 둥근 자연물, 옅은 길·꽃·나무가 함께 보임 | 원작을 바탕으로 한 **별도 게임의** 화면 밀도·색·가독성 비교용. 그 게임의 지도 배치를 원작의 공식 지리로 취급하지 않습니다. |
| [공식 달력 참고 목록](../references/chiikawa_reference_catalog.md#달력-그림-참고-후보) | 2025·2026·2027 달력의 공개 표지와 자료 한계가 이미 기록됨 | 표정·포즈·상대 비율의 보조 참고. 개별 월 그림이나 전신이 보이지 않으면 배경·방향별 자세의 확정 근거로 쓰지 않습니다. |
| 사용자가 제공한 일상 초원 장면·2026년 극장판 숲과 섬 장면 | 초원에는 드문 갈색 풀 선과 작은 꽃, 극장판 숲에는 밀도 높은 여러 겹의 나무가 보입니다. 섬 축제 장면은 별도 장소입니다. | 초원은 지면 장식, 숲은 색·깊이 비교에 사용합니다. 섬 축제의 상점과 야자수는 기본 마을에 옮기지 않습니다. 첨부 이미지의 정확한 원본 출처는 별도로 검증하지 않았습니다. |
| [2026년 극장판 공식 사이트](https://chiikawa.toho-movie.jp/) | 극장판은 별도 작품으로 공개됨 | 극장판의 화면 밀도를 일상 마을의 확정 지형이나 모든 나무의 모양으로 일반화하지 않습니다. |

## 현재 그림과 비교한 결론

- 노동 접수 흐름을 재사용할 때는 [V1 작업 경유 계약](D4_ACTIVITY_MAPPING.md)과 새 마을의 [`live_manager`](../godot/data/idle_game/village.json)를 먼저 확인합니다. V1의 1회 경유·손짓은 공식 역할에서 착안한 게임 연출입니다. 실제 AI 세션의 성공·보수를 가상 재료로 환산하지 않습니다.

- [`village_concept_v1`](../godot/assets/candidates/village_concept_v1/REPORT.md)의 지붕집·촘촘한 울타리·계단·절벽·정형화된 마을 구획은 위 공식 자료에서 확인되지 않았습니다. 원작의 일상과 위험, 작고 느슨한 생활 공간보다 일반 판타지 마을처럼 보인다는 사용자 피드백과도 일치해 **불합격**으로 분류합니다.
- [`village_cottage_v1`](../godot/assets/candidates/village_cottage_v1/REPORT.md)의 뾰족 지붕 집은 기존 게임 도형을 따라 그린 것이지 원작 건축을 검증한 결과가 아닙니다. 런타임 연결을 해제하고 후보로만 보존합니다. 현재 화면의 둥근 쉼터 역시 [색·선 통일 시안](VILLAGE_CANON_STYLE_PASS.md)의 게임용 창작입니다.
- 하나로 이어진 공식 마을 지도를 찾았다고 주장할 근거는 없습니다. 현재 마을의 주거지·공부 공간·시험장·토벌 구역·강변 물터와 이들 사이의 길은 **게임용 재구성**으로 표시합니다. 강변 물터처럼 공식 장면을 아직 대조하지 못한 장소는 고증 완료로 표시하지 않습니다.
- 이번 공개 웹 조사에서는 원작 만화의 해당 장면 원본이나 애니메이션 배경 원화를 직접 비교할 수 있는 자료를 확보하지 못했습니다. 집 외관·길·숲의 **확정 스타일 보드가 아직 없으므로** 원작 고증을 통과한 배경 에셋과 확정 콘셉트 판정은 보류합니다. 현재 지면·길·숲 바닥 등의 그림 조각은 게임 화면용 후보이며, 저채도 러프 시안은 배치 비교용입니다.
- 2026-10-26 표지판·길 재확인: [애니메이션 공식 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)는 잡초 뽑기·토벌의 생활 행동을 확인해 주지만 길·마을 표지판의 외형을 보여주지는 않습니다. [공식 Chiikawa Pocket](https://gl.chiikawa-pocket.com/en/)은 별도 게임의 화면 분위기 참고이며 원작 표지판·길 형태의 증거가 아닙니다. 공식 자료에서 해당 형태를 확인하지 못했으므로 새 [표지판 시안](../godot/assets/candidates/village_sign_canon_style_v1/REPORT.md)과 [길 표면 시안](../godot/assets/candidates/village_road_stamp_canon_style_v2/REPORT.md)은 런타임에 적용하지 않습니다.
- 공부 책은 작가 공식 게시물 [`status/1299008797373956097`](https://x.com/ngnchiikawa/status/1299008797373956097)의 원작 장면을 [출처별 정리 페이지](https://anna-movies.com/chiikawa/anime/episode-57/)에서 시각적으로 확인한 후 한 권만 제작했습니다. 흰 종이·검은 글줄·초록 풀 표시를 [후보 보고서](../godot/assets/candidates/chiikawa_study_book_original_ref_v2/REPORT.md)에 기록했고 책 이미지만 기존 `StudyBook`에 연결했습니다. 공부 장소 전체의 배치와 건축 형태를 이 장면 하나로 확정하지 않습니다.
- 사용자가 제공한 새 일상 초원·극장판 숲 참고를 반영해 [작은 풀·꽃무리 후보](../godot/assets/candidates/village_meadow_flora_anime_ref_v1/REPORT.md)를 만들었습니다. 앞서 만든 [공식 엽서풍 나무 후보](../godot/assets/candidates/village_tree_original_postcard_v1/tree.png)는 화면의 기존 나무보다 평면적이고 짙은 외곽선 때문에 런타임에 연결하지 않았습니다.
- 같은 극장판 숲 장면에서 확인되는 [베어 놓은 통나무 후보](../godot/assets/candidates/village_forest_log_film_ref_v1/REPORT.md)를 채집 숲의 장식 오브젝트로 한 개 배치했습니다. 원작 속 정확한 좌표를 재현한 것은 아니며, 기존 게임 길 밖 위치를 선택했습니다.
- 사용자가 제공한 달력풍 그림의 꽃이 붙은 수풀을 참고해 [꽃 수풀 후보](../godot/assets/candidates/village_flowering_bush_calendar_ref_v1/REPORT.md)를 만들었습니다. 첨부 그림의 출처·연도는 확인되지 않았으므로 공식 달력 원화로 단정하지 않습니다. 새 단일 수관 나무 시안은 기존 둥근 나무와 형태 차이가 부족해 적용하지 않았습니다.
- 전체 지도에서 먼저 큰 색면을 비교했습니다. 제공받은 일상 초원 장면의 밝은 바탕과 극장판 숲 장면의 녹색 깊이를 참고해 기존 지도의 길·숲·산책길 색 대비를 낮췄습니다. [전후 화면과 적용 범위](VILLAGE_CANON_STYLE_PASS.md)를 기록했으며, 건축물이나 지형 배치의 원작 고증을 완료한 것으로 보지 않습니다.
- 2026-10-30 채집 지점에 [열매 수풀 후보](../godot/assets/candidates/village_berry_bush_20261030/REPORT.md)를 낮은 열매나무의 수관으로 연결했습니다(2026-10-31에 줄기를 없앤 땅 위 수풀로 변경). 이 소품은 손이 닿는 아래쪽 열매를 따는 게임용 창작이며 원작 특정 장면의 형태를 재현한 것이 아닙니다. 열매가 있는 상태와 소모된 상태를 별도 그림으로 표시합니다.

## 단계별 그림 제작 절차 — 캐릭터와 마을 공통

① **고증 조사:** 원작에 확인된 캐릭터·행동·장소·소품과 게임용 창작 요소를 출처별로 구분합니다. 정면·측면·전신·배경 등 필요한 각도를 직접 확인하지 못했다면 미확인으로 기록합니다. 달력 표지는 비율·표정 참고이며, 완구나 별도 게임의 지형을 원작의 확정 지도로 확대하지 않습니다.

② **러프 시안:** 캐릭터는 실루엣·신체 비율·발 위치, 마을은 구역의 상대 위치·생활 동선·위험 구역을 낮은 완성도의 그림으로 확인합니다. 이 단계에서는 세부 소품이나 장식보다 구조를 먼저 비교합니다. 현재 지도 좌표와 다른 곳은 표시합니다.

③ **콘셉트 그림:** 선택한 러프를 실제 캐릭터 표시 크기와 나란히 놓고 색·선 굵기·화면 밀도·분위기를 맞춥니다. 캐릭터는 기존 정상 에셋과 얼굴·귀·몸통·팔다리 수를 비교합니다. 근거가 없는 색과 형태는 `invented`로 표시합니다.

④ **요소별 제작:** 마을은 지면·길·장소·건물·소품을 분리해 한 종류씩, 캐릭터는 한 명의 한 동작씩 제작합니다. 기존 정상 그림을 우선 재사용합니다. 후보마다 원본 경로·입력 참고·이미지 해시를 기록하고 검수용 원본은 덮어쓰지 않습니다.

⑤ **그림 간 비교:** 새 요소를 기존 캐릭터·배경과 같은 화면, 실제 게임 배율에서 비교합니다. 캐릭터의 신체 구조·발 Pivot·크기와 배경의 색·선·원근·가독성을 따로 점검합니다. 한 시안의 문제가 반복되면 생성을 멈추고 근거·구성을 수정합니다. 자동 이미지 검사만으로 원작 고증을 통과시키지 않습니다.

⑥ **배치와 실행 검증:** 검수를 통과한 요소만 기존 Godot 지도 좌표·Navigation·카메라·미니맵과 맞춰 배치합니다. 캐릭터의 실제 이동·행동 지점·UI 가림·Headless 및 가능한 GUI 화면을 확인합니다. 후보와 릴리스 에셋의 경계는 [`ASSET_ARCHITECTURE.md`](ASSET_ARCHITECTURE.md)를 따릅니다.

현재 단계는 **③ 실제 배율에서 색·선 콘셉트를 비교하는 중**입니다. [GPT 비교 시안](../godot/assets/candidates/village_muted_concept_v1/REPORT.md)은 색·밀도 검토용이며 길 좌표가 달라 런타임에 적용하지 않았습니다. 지면과 [길 표면](../godot/assets/candidates/village_road_stamp_v1/REPORT.md)은 이전 후보를 사용하며, 나무·관목·바위·벤치·숲 바닥·둥근 쉼터는 [색·선 통일 시안](VILLAGE_CANON_STYLE_PASS.md)을 화면에 적용했습니다. 새 [길 표면 후보](../godot/assets/candidates/village_road_stamp_canon_style_v2/REPORT.md)와 표지판 후보는 사용자의 기존 도형 교체 요청에 따라 게임용 재구성으로 런타임에 적용했으며, 원작 구조의 고증 승인은 보류합니다. [배경 배치 방식](VILLAGE_TILE_LAYERS.md)은 기존 지도에 시각적 조각을 배치하는 구현 방식이며, 원작 고증 승인 또는 릴리스 에셋 승격을 의미하지 않습니다. [`village_rough_v1`](../godot/assets/candidates/village_rough_v1/REPORT.md)은 비교용으로 보존합니다.


## 갑옷 씨가 맡는 일

[공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)에서 노동의 갑옷 씨는 주민에게 일감을 배정하고, 포셰트의 갑옷 씨는 직접 만든 잠옷을 판매합니다. 라멘의 갑옷 씨는 가게 「郎」의 점주이고 시사는 그곳에서 일하는 조수입니다. [공식 애니메이션 제18화 등장 안내](https://www.anime-chiikawa.jp/info.html?k=%2Fentry%2F20220728)에서도 노동의 갑옷 씨가 일의 접수를 맡는다고 명시했습니다.

이 구분에 따라 마을에서 노동 의뢰를 받는 일, 노점에 손님으로 들르는 일, 라멘집에서 식사하는 일을 각각 다르게 표현합니다. 창구와 일터 사이의 거리, 발생 빈도와 게임 속 대사는 마을 시뮬레이션을 위한 각색입니다.

실제 AI 업무 인사는 마을 일감을 접수하는 같은 노동 갑옷 씨에게 연결합니다. 가상의 일감 접수·보수와 실제 세션 상태는 별도로 유지합니다. 포셰트는 잠옷 진열로, 헌책방은 중고책 진열로 역할을 드러냅니다. 라멘 갑옷 씨는 공식 소개의 노란 투구를 바탕으로 한 후보 세 자세를 사용하며, 시사는 손님과 다른 가게 접근점으로 들어갑니다. 집 외관은 치이카와와 하치와레에게만 표시합니다. 거처가 알려지지 않은 우사기는 동쪽 풀밭으로 돌아갑니다. 색감, 상점 시설의 배치, 직원의 응대 동작은 로컬 게임용 재구성입니다.


## 마을 지도와 크기 시안

[마을 지도 시안](../art/canon-village-location-study.png)은 동굴 입구, 노동 창구, 옷을 펼친 노점, 라멘집 좌석, 헌책 진열대를 한 화면에서 비교하기 위해 그렸습니다. 그림의 건축 양식과 거리, 방위는 게임용입니다. 장소별 원작 근거와 실제 게임에서 재구성한 부분은 [장소 데이터](../godot/data/idle_game/canon_places.json)에 있습니다. 카니의 직업은 [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters), 치이카와의 집에 놓인 풀 뽑기 검정 5급 대비책은 [고단샤 원작 2권 소개](https://cstation.kodansha.co.jp/mangaip/database/0000354016)에서 확인했습니다.

## V2 길과 구역의 구성

[공식 방송사 159화 소개](https://mezamashi.media/articles/-/6724)의 하치와레 집은 갑옷 씨 일행이 비를 피한 장소입니다. 집과 입구는 미니맵에서 독립적으로 찾을 수 있도록 구성했습니다. 동굴집을 중심 통과로에서 떨어진 북서쪽 공터로 옮기고 전용 접근로를 연결했습니다. 치이카와의 검정 공부 자리는 책방 마당에서 집 앞 공터로 옮겼습니다. [고단샤 2권 소개](https://cstation.kodansha.co.jp/mangaip/database/0000354016)는 집 안에 검정 대비 책이 놓인 장면의 근거이고 야외 책상의 근거는 아닙니다. 집·상점·숲 사이의 정확한 방위와 거리는 확인되지 않았습니다. 시설 입구 앞과 자주 지나는 짧은 흙길은 게임용이며, 긴 외곽 순환선과 AI 작업 지선은 표시에서 빼고 도보 탐색과 업무에는 [V2 지도 데이터](../godot/data/idle_game/village.json)의 통행 경계를 사용합니다.

## 2026-11-27 마을 전경 재조사

- **치이카와의 집 주변.** [작가의 집 공개 컷](https://x.com/ngnchiikawa/status/1283434790272688129)은 직접 접근이 403이어서 [같은 게시물을 인용한 재게시 이미지](https://chiikawa-biyori.com/chiikawa-house)를 열어 확인했습니다. 첫 칸에 비슷한 흰 반구형 집 여러 채가 작은 풀 무늬 사이에 놓입니다. 한 채의 세부 컷에 얼굴 표지와 둥근 출입구가 보입니다. 이 칸은 집 주변의 모습으로 사용할 수 있으며 주거지 전체의 도로망과 지도는 확인되지 않습니다. [공식 배급 24화 목록](https://abema.tv/video/title/19-181).
- **하치와레의 집 주변.** [작가의 2020-06-15 게시물](https://x.com/ngnchiikawa/status/1272537957543538688) 대응 [재게시 이미지](https://anna-movies.com/chiikawa/assets/images/manga-post-1272537957543538688-image-1.webp)와 [동굴 외관·바깥 시야 인용 컷](https://indoor-holiday.com/hachiware-house/)을 직접 봤습니다. 동굴 입구는 양옆으로 이어지는 바위 면에 뚫려 있고, 위는 풀이 덮여 있으며, 바깥을 향한 밤 장면에는 나무 실루엣이 보입니다. 지형의 높이 차이는 정확히 측정할 수 없습니다. [공식 182화](https://mezamashi.media/articles/-/4762)는 하치와레 집에서 밖을 바라보는 상황을 확인하는 근거입니다.
- **V2의 남은 차이.** 현재 오른쪽 숲과 개울은 원작에서 연결 관계가 확인된 배치가 아닙니다. 강한 사진 참조를 찾은 범위는 주거 구역의 흰 반구형 집 무리와 동굴의 바위 면·바깥 나무입니다. 현재 V2에 보이는 홀로 놓인 동굴 아치와 단독 돔 주택은 그 구도까지 반영하지 못했습니다. 이번 조사에서는 런타임을 수정하지 않았습니다.

### 애니메이션 공개 스틸 대조

공개 배포 스틸과 회차별 소개를 나란히 열어 아래 시각 단서를 확인했습니다. 스틸은 고증 자료로만 보았습니다.

| 장소 | 스틸에서 직접 확인 | 현재 V2에 반영할 단서 |
| --- | --- | --- |
| 치이카와 집 앞, 24화 | [ABEMA 스틸 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-024-abema-1.webp)에 아이보리색 둥근 벽, 옅은 청록색 아치형 문, 문 옆 얼굴 표지, 옆집으로 보이는 둥근 벽 일부가 함께 나옵니다. 앞마당 바닥은 풀 몇 포기가 난 밝은 흙입니다. | 원작 컷의 둥근 주택 무리와 한 구역으로 구성하고 문·표지·바닥색을 좁은 범위에서 대조합니다. |
| 하치와레 동굴, 159·238화 | [159화](https://mezamashi.media/articles/-/6724)·[238화](https://mezamashi.media/articles/-/30357)의 대표 스틸에는 옅은 회색 바위 면, 짙고 가는 균열선이 보입니다. | 원작 외관 컷의 잔디 윗면과 양옆 바위가 이어지는 구도를 기준으로 하고, 동굴 색은 현재 갈색보다 회색에 가깝게 검토합니다. |
| 노동 접수, 18화 | [ABEMA 스틸 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp)에서 갑옷 씨는 처마 아래 창구 뒤에 있습니다. 옆으로 바깥 관목이 보입니다. | 창구 안의 상반신과 앞쪽 방문 위치를 화면에서 구분할 수 있습니다. 일터까지의 방위·거리는 이 스틸에 나오지 않습니다. |
| 라멘집 「郎」 앞, 41화 | [ABEMA 스틸 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-041-abema-1.webp)에서 연한 청색 유리와 밝은 외벽, 풀이 드문 밝은 흙바닥이 보입니다. | 라멘집 바로 앞의 바닥색과 문 색을 대조합니다. 옆 상점이나 마을 전체 배치까지 확장하지 않습니다. |
| 비 오는 날의 포셰트 장면, 142화 | [방송사 대표 스틸](https://mezamashi.media/articles/-/9447)은 빗속의 두 주민과 성긴 바닥 선을 보여 줍니다. | 야외 상황과 화면 밀도의 참고입니다. 노점의 고정 외형과 위치는 이 이미지에서 확인되지 않습니다. |

치이카와 집과 라멘집 바깥 스틸의 공통점은 **넓은 밝은 흙 면과 드물게 놓인 풀 몇 포기**입니다. 서로 다른 장소가 하나의 도로로 연결돼 있다는 근거는 아닙니다. 방위가 필요한 구성은 여전히 게임용입니다.


## V2 반영

주민이 노동 갑옷 씨 창구에서 생활 의뢰를 받은 뒤 다른 주민과 겹치지 않게 배정된 풀밭으로 걸어갑니다. 재료 지급은 작업 완료 시점에 이루어집니다. 실제 AI 임무가 시작되면 생활 의뢰를 내려놓고 기존 AI 작업 흐름으로 전환합니다. [18화 창구 스틸](https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp)

서쪽 주거지의 아이보리 돔과 하치와레의 회색 바위 둔덕은 위에서 확인한 시각 단서로 새로 그린 로컬 후보입니다. 주택의 수와 위치, 창구와 일터의 거리는 게임용 배치입니다. 극장판은 일상 광장에서 초대장을 받은 뒤 배를 타고 섬에 상륙하는 순서를 명시합니다. 섬의 선착장과 해안은 일상 광장에 섞지 않았습니다. TV 381·382화 공개 스틸에는 평행세계 인물이 근접 촬영되어 마을의 구조를 읽을 수 없습니다. [극장판 공식 줄거리](https://chiikawa.toho-movie.jp/atm/index.html) · [381화](https://mezamashi.media/articles/gallery/350285) · [382화](https://mezamashi.media/articles/gallery/351941?image=0)

- `chiikawa_dome_20261127/dome.png` SHA-256 `e8c0b42e37d89e997f8a42b3b3bfd8ec2e4f6731b81551bd5724c9c5b4d11598`
- `hachiware_bank_20261127/bank.png` SHA-256 `244a279d6233eaae134dd15a55206faa82f23d07eebbb7c489499674f8aaeede`


## 생활권 확장과 배경 재대조

| 장소와 이동 | 확인 근거 | V2 적용 |
| --- | --- | --- |
| 동굴집에서 바깥으로 | [원작 외관·시야 인용 컷](https://indoor-holiday.com/hachiware-house/)의 바위 면, 넓고 높은 열린 입구, 잔디 윗면. [159화](https://mezamashi.media/articles/-/6724)는 비를 피해 들르는 용도를 뒷받침합니다. | 낮은 둔덕을 큰 입구와 살림이 보이는 절벽 그림으로 교체했습니다. 문턱과 귀가 경로는 같은 발 위치에 맞춥니다. 조명과 선반 배치는 후보 그림의 해석입니다. |
| 돔 주택과 라멘집 앞 | [24화 스틸 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-024-abema-1.webp)과 [41화 스틸 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-041-abema-1.webp)의 밝은 흙과 성긴 풀 | 작은 흙색 덩어리를 완만하게 이어지는 넓은 앞마당으로 바꿨습니다. |
| 광장과 여행 | [극장판 작품 정보](https://chiikawa.toho-movie.jp/atm/index.html)와 [특보 소개](https://mezamashi.media/articles/-/270949)의 광장 휴식, 이후 배로 섬을 향하는 흐름 | 일상 만남 광장만 넓혔습니다. 항구의 위치는 이 마을에 고정하지 않습니다. |
| 숲·야외 | [170화 피크닉](https://mezamashi.media/articles/-/5867)의 나무 그늘에서 등장하는 존재 | 숲 가장자리에 나무를 보강하고 초원은 잔디 색, 강변은 밝은 바닥과 돌로 구분했습니다. 개울 위치와 각 구역 사이 거리는 게임용 각색입니다. |
| 토벌 뒤 방문 | [344화](https://mezamashi.media/articles/-/311746)는 하치와레와 랏코가 토벌을 마치고 돌아오는 길에 서서 먹는 소바집을 발견한다고 설명합니다. [249화](https://mezamashi.media/articles/-/125505)는 랏코가 하치와레를 찻집에 데려갑니다. | 두 장면은 마을의 가게 방문 근거입니다. 기존 라멘집 「郎」과 다른 장소이므로 새 소바집이나 찻집의 위치·동선을 확정하지 않습니다. |
| 주거지와 시장 | 공개 장면에 두 장소 사이의 도로와 방위가 나오지 않습니다. | 서쪽 주거지와 시장에 중앙 본선 외의 골목을 연결했습니다. 길가 쉼터의 점유가 본선을 막지 않도록 별도 가지로 두었습니다. |

새 동굴 후보 `hachiware_cliff_home_20261127/cliff.png` SHA-256 `fb26b817df3aacab8f722702e4e2c5ef293e150872e16048416b370dca8d9020`. 원본 캡처는 게임에 포함하지 않았습니다.


## 남서 일터와 중앙 상권 재배치

V1 풀밭의 10개 자리에 비해 V2에 있던 2개 작업점을 8개로 넓혔습니다. 풀밭은 약 600×310px이며 중앙 마을 범위 안에 있습니다. [239화](https://mezamashi.media/articles/-/30207)의 풀뽑기와 [64화 공식 스틸 인용](https://www.pashplus.jp/anime/283762/)의 풀 제출은 접수·작업·복귀 연출의 근거입니다. 노동 접수처의 갑옷 씨 앞까지 자루를 가져가면 활동이 완료되고 마을 재료를 한 번 지급합니다. 이 창구는 게임에서 접수와 제출을 함께 맡습니다.

[162화](https://mezamashi.media/articles/-/6644)의 시장 방문을 참고해 포셰트와 헌책방을 중앙 생활권에 배치했습니다. 라멘 식사 자리는 통과로에서 갈라집니다. [343화](https://mezamashi.media/articles/-/311745)·[344화](https://mezamashi.media/articles/-/311746)의 토벌 출정과 귀환을 생활권과 구분할 수 있도록 기존 동쪽 토벌 가지를 분리해서 검증했습니다. 풀밭의 면적과 좌석 수, 시설별 방위와 연결은 게임용 설계입니다.


### 풀의 크기와 휴식 자리

[2020년 6월 6일 작가 게시물](https://x.com/ngnchiikawa/status/1268956330552786944)의 [공개 만화 이미지](https://pbs.twimg.com/media/EZw9DbfU4AAvpAc?format=jpg&name=large)에서 노동 중인 치이카와의 발치에 가늘고 낮은 풀잎이 밝은 바닥 사이에 모여 있습니다. V2의 키 큰 작업용 풀 그림을 폭 17–28px, 높이 약 7–12px인 작은 풀 포기로 교체했습니다. 일반 휴식 지점과 남동쪽 풀밭에서 항상 표시되던 장식용 돗자리는 제거했습니다.

교체한 투명 후보 `idle_work_tuft_20261127/tuft.png` SHA-256 `3d6c023e9090726745ec2387777601bf1a5a0f222a4c1589924256f29080f781`.

### TV 애니메이션 기준

풀밭의 색, 비율, 풀 제출 모습은 TV 애니메이션을 우선 기준으로 봅니다. [18화 작업 스틸](https://image.tmdb.org/t/p/original/tIGcw7RhLrehHU6iBmPnjS1aVic.jpg)에서 크림색 맨땅 사이로 밝은 연두색 풀이 나뉘고, 짙은 선의 휘어진 잎은 앉은 치이카와의 키보다 훨씬 낮습니다. [64화 제출 스틸](https://anigala-rew.jp/wp-content/uploads/Fvkyca6aQAAImrO.jpeg)에서는 주민이 뽑은 풀을 자루에 담아 창구로 가져옵니다. 게임 화면의 일터 바닥과 제출 소지물이 이 두 장면의 단서를 따릅니다.

### 최신 TV 자료와 공간별 적용 기준

2026-11-27 기준 [후지TV의 제108화 영상](https://www.youtube.com/watch?v=UrNfOd_3fkU)은 리바이벌 공개분입니다. 대표 화면은 치이카와·하치와레 주변의 밝은 크림색 지면과 드문 잔흙 선을 보여줍니다. [방송사의 신규 회차 목록](https://mezamashi.media/subcategory/new_episode)에서 제382화가 최신 신규 회차입니다. [제382화 스틸](https://mezamashi.media/articles/gallery/351941)은 인물 근접 장면이어서 마을 전체 배치 비교에 쓰기 어렵습니다.

- 광장과 주거권의 배경에서 복잡한 페인트 질감을 줄일 때는 [제108화](https://www.youtube.com/watch?v=UrNfOd_3fkU)와 [제371화 공개 스틸](https://mezamashi.media/articles/gallery/336538)을 봅니다. 가게의 유리와 주택 문은 위의 제24·41화 실제 외관을 우선합니다.
- [제369화 숲길 스틸](https://mezamashi.media/articles/gallery/334627)은 야간의 창백한 흙길 양옆으로 관목과 굵은 나무가 이어지는 장면입니다. V2는 숲길 표현을 넓히고 가장자리 관목을 더했습니다. 같은 회차의 광장 영화는 줄거리로 확인되지만 이 스틸로 광장의 시설 배치를 확정할 수 없습니다.
- [제349화 공부 장면](https://mezamashi.media/articles/gallery/311752)의 낮은 원형 분홍 탁자, 초록 연필과 풀·꽃 문제책은 실내 자료입니다. 야외에 같은 탁자를 추가할 근거로 쓰지 않습니다. [제343화 토벌 스틸](https://mezamashi.media/articles/gallery/311745)의 배경은 집중선이므로 토벌장의 지형 근거에서 제외합니다.


TV 화면에서 확인하기 어려운 소품은 공식 상품·전시로 보완할 수 있습니다. [세가 페이브의 동굴 제품](https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/)에서 골판지 탁자와 기타를, [치이카와 파크](https://chiikawapark-tokyo.jp/about/)에서 실내 전시 정보를 확인할 수 있습니다. 이 자료의 배치는 전시와 상품을 위한 구성입니다. TV 우선과 자료 공백에서의 창작 기준은 [프로젝트 스킬](../skills/chiikawa-anime-world/SKILL.md)에 정리했습니다.

| V2 후보 그림 | SHA-256 |
| --- | --- |
| `tv_village_ground_20261127/terrain.png` | `a160454647c4c05c6c4966161b9efd128608f4783cf929c0abb88aa220857b43` |
| `tv_chiikawa_house_20261127/house.png` | `b941088a82d4e9a3e066f45f251228e6a1832575660ff03a8fa7a57af567f8d9` |
| `idle_work_sack_20261127/sack.png` | `23ab981cc8f77ea9f283ae71f89c576036470e7ce2e533d655302413aa1d4946` |

TV 18화처럼 작업 포기와 배경 풀을 들판 전체에 섞어 배치했습니다. 작업자가 예약하는 발 위치는 화면에 표시하지 않으며, 뽑은 포기만 잠시 사라집니다. 다른 풀 포기는 그대로 보입니다.

### 생물 조우와 밤의 별

- 토벌 공터의 아노코는 [TV 130화 스틸](https://www.anime-chiikawa.jp/images/episodes/130.jpg), [178화 스틸](https://www.anime-chiikawa.jp/images/episodes/178.jpg)과 [322화](https://mezamashi.media/articles/-/263183)의 모습을 참고했습니다. 숲에서 암습하거나 실제 전투하는 대신, 주민이 떨어져 관찰하고 돌아오는 V2 사건입니다.
- 저녁 숲의 데카츠요와 낮 숲 공터의 가면 키메라는 각각 [330화](https://mezamashi.media/articles/-/275257)와 [16화](https://tv.apple.com/jp/episode/umc.cmc.1lkw9vkxsmn6q2t115txespxf)를 참고했습니다. 출현 시간과 위치, 주민의 대사는 게임용입니다.
- [48화](https://www.hulu.jp/watch/100172363)의 일반 별똥별은 전체 지도에서 맑은 밤에 강변 상공을 지나갑니다. [222화](https://mezamashi.media/articles/-/1363)의 알람시계와 검은 별은 별도 장면으로, 밤에 치이카와 집 안을 열면 잠깐 나타납니다. 촬영 원본은 참고용으로만 사용했습니다.


- 오데는 낮 동쪽 초원에서 버섯을 찾는 손님, 고블린은 아침 숲길과 [강변 샛길](evidence/v2_goblin_river_20261214.png), 낮의 숲에서 네 마리가 함께 나타나는 이웃입니다. [189화](https://mezamashi.media/articles/-/4041) · [190화 공식 스틸](https://x.com/anime_chiikawa/status/1819297086694621522) · [196화](https://mezamashi.media/articles/-/3474)
- 노란 별 셋은 저녁 동쪽 초원에 함께 들릅니다. [75화 배급 페이지](https://abema.tv/video/episode/19-181_s1_p75)에서 회차를 확인하고, 애니메이션 인용 프레임에서 둥근 노란 몸과 눈·입을 대조했습니다. [인용 프레임](https://stat.ameba.jp/user_images/20230620/16/kobato00/a4/de/j/o1080060715301939849.jpg)
- 소용돌이 눈과 청록색 꼬리, 줄무늬 뿔, 붉은 가면의 입과 파란 꼬리 등 고유 특징은 TV 스틸을 이미지 참조로 직접 사용해 재제작했습니다. 검은 별의 얼굴과 비대칭 외곽은 [222화 공식 스틸](https://x.com/anime_chiikawa/status/1859884536135651426)을 사용했습니다. 위치·빈도와 화면에 가린 소소한 외곽은 V2 연출입니다.

| V2 스프라이트 | SHA-256 |
| --- | --- |
| `tv_encounter_anoko_v2/sprite.png` | `847df3e4487f0cc24b72827733b57049371efeed694b897b1fba2b2d1867e78d` |
| `tv_encounter_black_star_v2/sprite.png` | `8cc7b491f702699807a3810b359f231cf41bce51d6b37666f83a380bf69b032f` |
| `tv_encounter_dekatsuyo_v2/sprite.png` | `ac8c2d21e8fa8ae396f17a0824118f60e59bde7252915d3ed6f4665046f525f1` |
| `tv_encounter_goblin_v2/sprite.png` | `545c601971528b779bc4e63775e5ab5cc00a09734f063b96e9b155c3dc7a3c6c` |
| `tv_encounter_mask_v2/sprite.png` | `7227e36135d5b0073b2997792e56a9792f638f648301996983224b4cdcb919b9` |
| `tv_encounter_ode_v2/sprite.png` | `9d4783d57cf30e3f0fea5f89ae4438d02c61dc2cf831de2330383838bac96498` |
| `tv_encounter_star_trio_v2/sprite.png` | `39c0136bb3b1eb16bb8cab20d59c814a90b620f3ab180ffaad9283e3e1a3141c` |

### 숲과 초원의 추가 조우

| 인물 | V2 사건 | 애니메이션 참조 |
| --- | --- | --- |
| 카부토 | 아침 숲 바위 근처의 작은 모습 | [86화](https://www.anime-chiikawa.jp/images/episodes/086.jpg) |
| 산할머니 | 저녁 외곽 숲의 짧은 마주침 | [307화](https://www.anime-chiikawa.jp/images/episodes/307.jpg) |
| 토벌 벌레 | 낮 동쪽 토벌장 진입로의 관찰 | [51화](https://www.youtube.com/watch?v=h0vBWdZf2l0) · [본체 인용 프레임](https://anna-movies.com/chiikawa/assets/images/anime-episode-051-abema-1.webp) |
| 켄다마 아저씨 | 낮 초원 공연을 주민들이 관람 | [84화](https://www.hulu.jp/watch/100173376) · [본체 인용 프레임](https://anna-movies.com/chiikawa/assets/images/anime-episode-084-abema-3.webp) |
| 코끼리 | 야간 숲 조우와 늦은 밤 치이카와 집의 꿈 장면 | [350화](https://www.anime-chiikawa.jp/images/episodes/350.jpg) · [TVer 스틸](https://statics.tver.jp/images/content/thumbnail/episode/large/epqlbn1fbd.jpg?v=5) |

등장 좌표, 시간 조건과 주민 대사는 V2의 연출입니다. 다섯 캐릭터 이미지는 애니메이션을 참조한 런타임 후보이며 스틸 원본은 배포 에셋에 포함하지 않습니다.

| V2 스프라이트 | SHA-256 |
| --- | --- |
| `tv_encounter_kabuto_v2/sprite.png` | `02ed511ba1dca4dd4f8a939f5fe87b54553789972b5889976f5934a62f9ee21b` |
| `tv_encounter_yamanba_v2/sprite.png` | `8f359580ec50898de5f49873554673025f537d08e2da0aeeae4a8ca289a184ad` |
| `tv_encounter_bug_v2/sprite.png` | `cd2781079262d151b36a806b79ed7c6e59c9b5ee20f5df1313789f5e5279ff0a` |
| `tv_encounter_kendama_v2/sprite.png` | `b92004631da463cdd74bbba1c3881746b919d8c5d2adfa04ac758cc55a5dafd4` |
| `tv_encounter_elephant_v2/sprite.png` | `c7645d22a0e65889b1838572962cb213b90d48be54fc7493775f118ac1f760f6` |

### 포셰트 노점과 동굴 마당

[159화](https://mezamashi.media/articles/-/6724)는 하치와레 집을, [127화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/127.jpg)은 나무 기둥과 밝은 천이 있는 야외 잠옷 노점을 보여 줍니다. 두 장소를 서로 이웃으로 볼 단서는 확인되지 않았습니다. V2는 동굴 귀가길을 북서쪽에 두고 노점을 장터 동쪽에 배치합니다. 장터 통과로에서 일반 손님과 사건 손님이 각자 다른 가지 길로 들어옵니다.

헌책방과 포셰트 노점은 장터 마당의 짧은 보행면을 공유합니다. 서쪽 돔 주거는 현관에서 이웃 마당으로 흙길이 이어지고, 노동 창구 앞에서 풀밭으로 가는 짧은 입구도 보입니다. 이 연결과 거리는 V2의 배치입니다.

### 마을 배경 에셋 배치

주거지·장터·광장·노동 들판의 지면을 기존 Gemini 후보 지면으로 연결했습니다. 동굴 뒤는 숲 지면으로 전환하며, 수목·관목·돌은 동굴 바깥과 주거지 경계, 장터 뒤편에 모아 배치했습니다. 줄기와 돌의 바닥은 [지형 코드](../godot/scripts/idle_game/idle_open_ground.gd)에서 보행·소품 배치에 사용하고, 마당과 장터 사이는 열어 뒀습니다.

### Gemini 웹 시안 반영

Gemini 웹의 이미지 모드에서 실게임 캡처를 참고해 중앙 마을 공통 지면을 만들었습니다. 127화 공식 스틸을 단독으로 첨부한 두 번째 요청에서는 목조 지지대와 밝은 천 지붕을 반영한 잠옷 노점을 만들었습니다. 스틸에 보이지 않는 카운터와 접힌 잠옷의 구성은 V2 각색입니다. Gemini 화면에는 Nano Banana 계열과 대화 모드 Neon이 표시됐으며 정확한 이미지 백엔드 버전은 확인할 수 없었습니다.

| 적용 파일 | SHA-256 |
| --- | --- |
| `village_ground_gemini_web_20261127/ground.png` | `572147af09c86d616a8aa13d96a3a38034414a36cb3a9b96c2cb79a16134cea6` |
| `pochette_stall_gemini_web_20261127/stall.png` | `14488813f7a3197966c333e5db9372ce2e6cc49930817d2a2858dfa3a136a5cb` |

### 라멘집 앞 마당과 남쪽 연결로

라멘 앞 통과로를 광장 남쪽부터 이어 붙이고, 손님은 테이블 왼쪽으로 접근합니다. 조수는 오른쪽에서 들어갑니다. 장터·동굴·노동 창구의 배경 흙길도 각 방문점으로 닿으며, 라멘 앞 흙길에서 노동 창구로 갈라진 길은 풀밭 입구와 이어집니다. 배경과 미니맵은 같은 접근선을 사용합니다.

### 시설별 갑옷 씨 확인

[공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)의 전신 그림을 현재 월드의 대기 그림과 나란히 대조했습니다.

| 시설 | 공식 자료에서 확인한 역할·모습 | 게임 배치와 남은 차이 |
| --- | --- | --- |
| 풀뽑기 일감 창구 | 노동 갑옷 씨는 일감을 배정합니다. 회갈색 갑옷을 입습니다. [64화 제출 장면](https://www.pashplus.jp/anime/283762/)에는 풀 담당 갑옷 씨가 자루에서 나온 풀을 확인합니다. | V2는 일감 배정과 풀 제출을 한 창구에서 처리합니다. 원작의 두 담당자 관계를 확정한 배치는 아닙니다. |
| 잠옷 노점 | 포셰트 갑옷 씨는 손수 만든 잠옷을 팔며, 은회색 갑옷과 분홍 포셰트를 착용합니다. [127화 스틸](https://www.anime-chiikawa.jp/images/episodes/127.jpg)에서 천 지붕과 나무 기둥을 확인했습니다. | 포셰트 갑옷 씨는 평소 지붕 아래 바닥 천에 앉아 판매합니다. 시설 상세 화면도 월드에 쓰는 같은 노점 그림을 표시합니다. |
| 라멘 가게 ‘郎’ | 라멘 갑옷 씨는 점주이며 시사는 조수입니다. 공식 전신 그림은 선명한 노란색 갑옷이며 투구 위쪽에 선이 있습니다. | Gemini 웹에 공식 전신 설정화를 첨부해 밝은 노란색 갑옷과 투구 위쪽 선을 대기·인사·그릇을 드는 자세에 적용했습니다. 평소에는 실내 조리대 뒤에서 응대하며, 가게 앞 이벤트가 있을 때만 입구로 나오는 모습으로 바꿨습니다. |
| 동굴집·헌책방·토벌장 | 동굴의 갑옷 씨 일행은 [159화](https://mezamashi.media/articles/-/6724)에서 비를 피하는 방문객입니다. 헌책은 카니가, 토벌 교육은 랏코가 맡습니다. | 이 시설에 상시 갑옷 씨를 배치하지 않습니다. |

이전 라멘 갑옷 후보의 해시입니다. 현재 적용한 자세는 [V2 직원 목록](../godot/assets/candidates/v2_labor_desk/SOURCE.json)을 참조합니다.

| 후보 | SHA-256 |
| --- | --- |
| `ramen_armor_gemini_web_20261127/idle.png` | `964106b03ae996249e11eecd917ce13af9cd966ecc318424f9ee755fa68441de` |
| `ramen_armor_gemini_web_20261127/welcome.png` | `93a0da6800908393775d3ad7a822e08b34b31da4a901e6e8c7498aab843eb82a` |
| `ramen_armor_gemini_web_20261127/work.png` | `ad47199b72a04b5fcabe04f37b00fafa0ab4db0d02eaade806abfcc1c7424f11` |

사용자가 제공한 한국어판 라멘집 장면을 기준으로 넓은 노란 간판에는 ‘로우’를 적고, 밝은 외벽과 하늘색 미닫이문, 왼쪽 유리의 안내문 두 장을 배치했습니다. 최신 외관에서는 문을 열었습니다. 시설 상세에는 원문 표기인 ‘郎’를 함께 표시합니다.

[125화 방영 장면 인용](https://anna-movies.com/chiikawa/assets/images/anime-episode-125-abema-2.webp)에서 라멘 갑옷 씨와 시사가 카운터 뒤에 서는 구도를 대조했습니다. 노동 갑옷 씨도 창구 창 안에서 보이도록 배치했습니다. 포셰트 노점은 사용자가 제공한 잠옷 판매 장면을 기준으로 밝은 천막과 나무 기둥, 바닥 천과 잠옷으로 구성했습니다. 점주는 평소 천막 안에서 앉아 응대하고, 야외 이벤트 중에는 밖으로 나옵니다.

### 갑옷 씨의 응대와 출입 동선

127화의 잠옷 판매, 125화의 라멘 제공, 64화의 풀 확인을 각각 참고했습니다. 방문객이 도착하면 포셰트 갑옷 씨는 앉아서 옷을 펼쳐 보이고, 라멘 갑옷 씨는 실내 조리대에서 응대합니다. 노동 창구는 일감 안내와 풀 확인, 보상 자세를 구분합니다. 자세와 응대 시간은 V2 연출입니다. [주거·장터 검사](../godot/tests/test_idle_residential_market_loop.gd)는 기본·동쪽·전체 지도에서 주민 집 출입점과 고정 배경 오브젝트가 겹치지 않는지 확인합니다.

[풀밭과 생활 소품](../godot/assets/candidates/village_field_details_v2/SOURCE.md)은 마을의 특징과 주민의 습관을 담아 그렸습니다. 같은 집 모양이 반복되던 자리는 풀밭으로 비웠습니다. [들판의 바람과 저녁 물결](../godot/scripts/idle_game/idle_field_breeze.gd)이 풀밭과 물가에 나타납니다.

### 일감 표와 풀 제출 창구

[나가노의 2020년 6월 6일 원작 컷](https://x.com/ngnchiikawa/status/1268956330552786944)에서 치이카와가 노동 창구 옆에 걸린 나무 표 사이에서 풀뽑기 표를 고릅니다. 게임에서도 일감 표를 고르는 접근점 두 곳을 창구 옆에 두었습니다. 일을 마치면 자루를 갑옷 씨가 있는 창구에 제출합니다. 실제 AI 업무의 접수 위치는 기존 창구 접근점을 사용합니다.

일감 표에서 숲 채집, 스티커 붙이기, 토벌 의뢰도 고를 수 있습니다. [126화](https://tv.apple.com/jp/episode/%E3%81%8A%E3%81%8B%E3%81%97%E8%B2%B7%E3%81%88%E3%81%9F%E3%82%88/umc.cmc.14n0oyk0jibi84p6nhmr223c7?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)에 나오는 스티커 작업을 기존 작업대에 적용했습니다. 채집과 토벌은 전체 지도에서 열립니다. 현장에 도착한 이후의 분기는 [큰 토벌과 귀환](#큰-토벌에-실패하면)에서 설명합니다. 창구에 귀환해 보고하면 보상을 받습니다. 조우와 결과 분기는 V2 규칙입니다.

자율 선택에서 치이카와는 스티커, 하치와레와 모몽가는 채집, 우사기와 랏코는 토벌 표를 후보로 둡니다. 시사는 라멘 가게, 카니는 헌책방, 쿠리만쥬는 기존 식사와 휴식 행동을 이어갑니다. 자동 선택 우선순위는 게임 설계입니다.

새 외관과 앉은 판매자는 Gemini에서 생성한 로컬 후보입니다. 참고 자료는 사용자 제공 장면 두 컷과 18화의 노동 창구 장면입니다.

| 후보 | SHA-256 |
| --- | --- |
| `ramen_facade_tv_gemini_20261127/facade.png` | `2e408cb4ee683a808f315398e3a401dbee2283d3538886b6e6610b8f30555739` |
| `labor_facade_tv_gemini_20261127/facade.png` | `460d7a40323f3892d00d4a0a0e522d9bf259029b8b242a8a9fe0c16daceb872c` |
| `pochette_facade_tv_gemini_20261127/facade.png` | `8adb8d851ee8351c18e603e85eae4f3f7257417c8e42e39cdc30804bcdf50141` |
| `pochette_facade_tv_gemini_20261127/seated.png` | `35728f73330ab46b9d20f659ecd3544331ba72698320183db9b6818faf32997d` |

## 2026-12-12 V2의 들판과 시설 외관

[방송사 신작 목록](https://mezamashi.media/subcategory/new_episode)에서 확인한 최신 신규 회차는 2026년 9월 29일의 382화입니다. [애니메이션 공식 사이트](https://www.anime-chiikawa.jp/)는 10월 2일부터 재방송한다고 안내하며 12월 7일에는 126화를 게시했습니다. 평행 세계가 등장하는 382화와 인물에 집중한 126화 스틸을 평소 마을의 배치 근거로 쓰지 않았습니다.

| 실제로 대조한 장면 | V2에서 그린 부분 |
| --- | --- |
| [8화](https://www.anime-chiikawa.jp/images/episodes/008.jpg)와 [171화](https://www.anime-chiikawa.jp/images/episodes/171.jpg)의 옅은 줄기, 갈라진 가지와 둥글게 굴곡진 잎 가장자리, [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg)의 겹친 수관과 멀리 보이는 진녹색 숲 | 나무에 연한 나뭇결과 매듭을 넣고 앞뒤 수관이 겹치게 배치했습니다. |
| [58화](https://www.anime-chiikawa.jp/images/episodes/058.jpg)의 드문 세 갈래 풀과 작은 꽃, [278화](https://www.anime-chiikawa.jp/images/episodes/278.jpg)의 수풀과 옅은 맨땅 | 지면 위에 적갈색 풀 선과 분홍 꽃을 그렸습니다. 길 양끝이 풀밭으로 스며들고 굽은 길에서도 진하기가 바뀝니다. |
| [17화](https://www.anime-chiikawa.jp/images/episodes/017.jpg)의 바위와 낮은 상, [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg)의 풀 자루, [127화](https://www.anime-chiikawa.jp/images/episodes/127.jpg)의 천막과 기둥 | 동굴, 노동 접수대와 포셰트 노점의 소재로 삼았습니다. 로우의 노란 간판과 하늘색 문, 안내문 두 장은 위에서 기록한 사용자 제공 한국어판 장면을 따랐습니다. |

강변의 모래 띠, 물결과 조약돌, 나무 헌책 진열대, 집의 표지와 문 크기, 우사기의 나무 그늘과 시설 위치는 V2의 창작입니다. 기존 지면의 질감을 밑색으로 쓰고 [지형 코드](../godot/scripts/idle_game/idle_open_ground.gd)에서 식생과 강변을 덧그립니다. 방위·거리나 개울의 모양은 공식 지리로 확인되지 않았습니다.

지면만 표시한 Godot 전체·확대 화면으로 나무와 수풀, 물가를 대조했습니다. 지형 검사에서 세 지도 모드와 입구로 향하는 접근로, 개울과 길의 분리, 장애물 발판을 확인했습니다. 이 검사에 주민 이동과 건물 내부는 포함되지 않습니다.

| 직접 그린 로컬 후보 | SHA-256 |
| --- | --- |
| [woodland_v2/bush.svg](../godot/assets/candidates/woodland_v2/bush.svg) | `8b1160c34cbb0d86a40ecdca4cc3e9c33c3841b68c99d64d441b98f298273694` |
| [woodland_v2/flower.svg](../godot/assets/candidates/woodland_v2/flower.svg) | `b4f09e38a1faaa6fb243dc4054f932541f757317086cdf87a768a23a26a96320` |
| [woodland_v2/rock.svg](../godot/assets/candidates/woodland_v2/rock.svg) | `b6d5eef454062511b78fe3032be9cd8a65cfcdbc0f30a96f278afec37890ad65` |
| [woodland_v2/tree.svg](../godot/assets/candidates/woodland_v2/tree.svg) | `03ae7ae32ec7ebdecbd499a7f00ad5a1190667f7132bab905e985f0ff663880c` |
