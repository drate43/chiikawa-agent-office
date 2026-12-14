# V2 주민 여덟 명의 말투와 표정

2026년 12월 13일에 확인했습니다. 말풍선을 고를 때는 **누가 누구를 보고 있는지, 직전에 무엇을 했는지, 상대가 반응하기 전인지 후인지**부터 봅니다. 쿠리만쥬가 컵을 들고 있을 때와 술을 마신 뒤의 표정은 특히 구분합니다.

## 자료를 읽는 기준

- **공식 설정과 제작진 설명**은 [공식 인물 소개](https://www.chiikawaofficial.com/characters), [극장판 인물 소개](https://chiikawa.toho-movie.jp/atm/characters.html), [원작자 나가노 인터뷰](https://chiikawa.toho-movie.jp/interview/nagano.html)와 아래 성우 8인의 인터뷰·코멘트에서 확인했습니다. 나가노는 눈썹 각도와 입을 벌리는 정도까지 조율했고, 치이카와가 친구 옆에서 전단에 손을 뻗는 모습이 낚아채는 동작처럼 보이지 않게 요청했다고 설명합니다.
- **TV 줄거리**는 방송사 메자마시의 회차 소개를 읽었습니다. **스틸**은 TV 공식 사이트의 대표 그림을 직접 열어 본 기록입니다. 한 회에 두 이야기가 들어 있으면 대표 그림이 다른 이야기를 보여주기도 합니다. 한 컷에서 들리는 소리나 동작 전후를 추정하지 않습니다.
- **V2 제안**은 마을에 맞춘 한국어 표현과 연출입니다. 이 문서의 한국어 예시는 게임용으로 쓴 말입니다. 공식 번역이나 녹취로 인용하지 않습니다. 사건 번호는 [기본 사건](../godot/data/world_events.json), [확장 사건](../godot/data/idle_game/expanded_world_events.json), [야외 조우](../godot/data/idle_game/wildlife_world_events.json), [친구 사이의 사건](../godot/data/idle_game/relationship_world_events.json)을 가리킵니다.

## V2에서 상황별로 바뀌는 표정

2026년 12월 14일에 공개 장면과 사용자 제공 그림을 대조했습니다. 표의 가운데 열은 장면에서 확인한 모습이고, 오른쪽 열은 V2에서 그 모습을 사용하는 상황입니다. 표정이 유지되는 길이와 전환 시점은 게임 화면에 맞춰 정했습니다.

| 주민 | 확인한 장면 | V2에서 적용한 차이 |
| --- | --- | --- |
| 치이카와 | [349화](https://www.anime-chiikawa.jp/images/episodes/349.jpg)에서 문제집을 보며 눈썹을 안쪽으로 기울입니다. | 공부와 검정시험에서 눈을 뜨고 입을 다뭅니다. 놀랄 때는 손을 올리고, 일이 실패해 속상할 때는 눈물이 맺힙니다. |
| 하치와레 | [291화](https://www.anime-chiikawa.jp/images/episodes/291.jpg)에서 짧은 물결 모양 눈썹과 열린 입이 보입니다. [343화](https://www.anime-chiikawa.jp/images/episodes/343.jpg)에서는 입이 더 크게 열립니다. | 친구와 말을 주고받을 때 입과 눈썹이 함께 움직입니다. 놀랄 때는 잠깐 입을 더 벌렸다가 다뭅니다. |
| 우사기 | [319화](https://www.anime-chiikawa.jp/images/episodes/319.jpg)와 [367화](https://www.anime-chiikawa.jp/images/episodes/367.jpg)에서 눈에 반사광이 있고 입은 작습니다. | 평소에는 혀가 보이지 않습니다. 두리번거릴 때 눈매를 유지하고, 깜짝 놀라면 입이 잠깐 열립니다. |
| 모몽가 | [304화](https://www.anime-chiikawa.jp/images/episodes/304.jpg)의 가로로 긴 눈과 다문 입, [157화](https://www.anime-chiikawa.jp/images/episodes/157.jpg)의 손짓을 참고했습니다. | 책을 읽을 때 눈을 짧게 깜박입니다. 놀라면 눈과 입을 둥글게 벌리고, 볼에 손을 붙이는 애교와 구별합니다. |
| 카니 | [341화](https://www.anime-chiikawa.jp/images/episodes/341.jpg)에서 입을 열고 반갑게 인사합니다. | 읽는 동안 입을 다뭅니다. 손님에게 책을 건네며 잠깐 웃고 다시 책을 정리합니다. |
| 랏코 | [249화](https://www.anime-chiikawa.jp/images/episodes/249.jpg)의 둥근 눈, 다문 입과 짧은 턱선을 확인했습니다. | 안내하거나 책을 볼 때는 입을 다물고 눈을 뜹니다. 깜짝 놀라면 짧게 반응하고 금방 표정을 되찾습니다. |
| 시사 | [264화](https://www.anime-chiikawa.jp/images/episodes/264.jpg)에서 눈을 가늘게 감고 음료를 따릅니다. | 라멘을 내밀 때만 짧게 눈웃음을 짓습니다. 놀라거나 풀이 죽을 때도 코와 갈기, 눈썹은 유지됩니다. |
| 쿠리만쥬 | [264화](https://www.anime-chiikawa.jp/images/episodes/264.jpg)에서 컵을 받는 동안 동그란 눈을 뜹니다. [133화 기사](https://times.abema.tv/articles/-/10205152?page=1)는 조개껍데기에 담긴 국물을 소개합니다. | 식사 중에는 작은 눈을 뜹니다. 캔을 내린 직후에만 미간 주름과 긴 날숨을 보여 줍니다. |

[주인공의 표정과 몸짓](../art/characters/turns/toon.py), [다섯 주민의 표정 선택](../art/characters/turns/expressions.py), [블렌더 타임라인 검사](../tools/check_resident_expressions.py)에서 실제 적용 조건을 확인할 수 있습니다.

## 토벌 의뢰를 받은 직후

[129화 소개](https://times.abema.tv/articles/-/10200749)와 사용자가 제공한 세 주인공의 비행 그림, 우사기 확대 그림을 참고했습니다. [비행 자세](../art/characters/turns/render_flight.py)에서 우사기는 귀를 양옆으로 늘어뜨리고 입을 다뭅니다. 하얀 양끝이 보이는 노란 막대를 수평으로 쥡니다. 치이카와와 하치와레는 아래를 바라보며 각각 분홍색과 파란색 소품을 비스듬히 듭니다. [머리띠와 양손](../godot/scripts/idle_game/idle_flight_portrait.gd)은 같은 위치를 기준으로 그리고 네 잎 회전날만 돕니다.

[세 주인공의 비행](evidence/v2_routines_20261214/flight.mp4)은 각자 의뢰를 받은 모습을 이어 붙였습니다. 다른 주민에게도 출발 장치를 쓰는 설정과 이동 시간은 게임에 맞춰 정했습니다. [랏코의 보행](evidence/v2_routines_20261214/rakko.mp4)에서는 사용자 제공 옆모습을 기준으로 갈색 칼집과 흰 띠가 망토 등에 걸치는 비율을 조정했습니다.

## 쿠리만쥬가 긴 숨을 내쉬는 순간

[극장판의 쿠리만쥬 소개](https://chiikawa.toho-movie.jp/atm/img/ch_kuri.webp)는 술기운이 몸에 퍼지는 즐거움에 긴 숨을 내쉰다고 설명합니다. [공식 영문 소개](https://www.chiikawaofficial.com/characters)는 마지막 모금을 마친 뒤의 한숨과, 평소에는 조용하고 친구에게 먹을 것을 나누는 성격을 함께 짚습니다. [담당 성우의 코멘트](https://chiikawa.toho-movie.jp/interview/cast05.html)는 영화 전체의 감상을 전합니다. 감탄사의 발음이나 길이에 관한 지시는 없습니다.

**V2에서는 술임이 장면에 명시되고 실제로 한 모금을 마친 직후에만** 미간에 주름이 잡히는 표정과 긴 감탄을 허용합니다. 마실 것이 무엇인지 불분명하거나 입을 대기 전이면 평소 얼굴을 유지합니다. ‘캬아’, ‘하아’, ‘크으’처럼 한국어로 어떤 소리를 쓸지는 V2의 선택입니다. 이 조건은 게임에서 오용을 막으려고 정한 기준입니다.

| 상황 | 직접 확인한 범위 | V2에서 고르는 반응 |
|---|---|---|
| 술과 안주 | [242화 소개](https://mezamashi.media/articles/-/118819)는 컵술과 어묵을 명시합니다. [대표 그림](https://www.anime-chiikawa.jp/images/episodes/242.jpg)에서 미간을 찡그린 두 얼굴은 치이카와와 하치와레입니다. [241화 소개](https://mezamashi.media/articles/-/30802)에는 둘이 진저에일로 쿠리만쥬의 마시는 모습을 흉내 내는 별도 상황도 있습니다. | 마시는 당사자와 흉내 내는 친구를 구분합니다. 술을 마시는 동작이 끝나면 한 번만 반응하고 평소 입으로 돌아옵니다. 따라 하는 장면을 친구들의 평상시 표정으로 옮기지 않습니다. |
| 병과 잔이 있는 식탁 | [243화 스틸](https://www.anime-chiikawa.jp/images/episodes/243.jpg)에서 쿠리만쥬는 앞에 병과 잔을 둔 채 젓가락을 들고 있습니다. 검은 눈은 둥글고 입은 작습니다. [회차 소개](https://mezamashi.media/articles/-/118735)는 가게에서의 합석을 다룹니다. | `V08`, `W10`에서 음식에 시선을 두고 씹는 동안은 작은 입을 유지합니다. 눈앞에 병이 보여도 감탄을 미리 넣지 않습니다. |
| 커피를 받아 들 때 | [264화 소개](https://mezamashi.media/articles/-/182287)는 아와모리를 마시던 쿠리만쥬에게 시사가 커피를 가져오는 일과 이후의 숙취를 구분합니다. [스틸](https://www.anime-chiikawa.jp/images/episodes/264.jpg)에서 시사가 컵에 붓는 동안 쿠리만쥬는 눈을 뜨고 입을 작게 다물고 있습니다. | `V25`에서는 커피를 건네는 부분만 다룹니다. 시사가 맛을 묻고 쿠리만쥬가 짧게 ‘음.’ 하고 답합니다. `V10`에서 랏코의 커피를 바라볼 때도 긴 숨을 내쉬지 않습니다. |
| 더위와 휴식 | [369화 소개](https://mezamashi.media/articles/-/334627)의 제목에는 맥주가 나옵니다. [스틸](https://www.anime-chiikawa.jp/images/episodes/369.jpg) 속 쿠리만쥬는 풀을 들고 땀을 흘립니다. 이 컷에서 마신 뒤의 얼굴은 확인할 수 없습니다. | `V07`, `X05`처럼 마실 것을 특정하지 않은 장면에서는 삼키는 소리까지만 씁니다. 휴식·산책은 눈을 깜빡이거나 자세를 푸는 것으로 충분합니다. |
| 인사와 공부 | [249화](https://mezamashi.media/articles/-/125505)에서는 시사가 공부하는 것을 발견하고, [336화](https://mezamashi.media/articles/-/284925)에서는 공부를 가르칩니다. [336화 대표 그림](https://www.anime-chiikawa.jp/images/episodes/336.jpg)의 연필을 든 주민은 치이카와입니다. | `E`, `R01`에서는 책 쪽을 보고 짧게 ‘음?’이나 ‘흠…’으로 답합니다. 길에서 인사를 받을 때는 상대를 향해 눈을 돌리거나 고개를 끄덕입니다. |
| 토벌 의뢰 | [공식 인물 소개](https://www.chiikawaofficial.com/characters)에서 조용한 성격을 확인했습니다. 이끼바위를 만나는 상황은 V2에서 만들었습니다. | `X25`, `X28`에서는 의문, 놀람, 놓친 뒤의 침묵을 구분합니다. 감탄을 음주 장면에서 가져오지 않습니다. |

[야외에서 한잔하는 모습](evidence/v2_routines_20261214/kurimanju-stump.mp4)은 사용자가 제공한 그루터기 그림에서 은색 캔, 빨간 포장지, 짧은 다리와 눈을 뜨고 씹는 모습을 참고했습니다. [그루터기 동작](../art/characters/turns/render_stump.py)의 발과 표정은 [쿠리만쥬 제작 기록](../godot/assets/candidates/kurimanju_toon_v2/SOURCE.md)에서 확인할 수 있습니다. 표고버섯, 곤약 꼬치, 소시지와 한 모금을 이어 보여 주는 순서는 V2의 연출입니다. [133화의 숙취 장면](https://times.abema.tv/articles/-/10154360)을 참고한 재첩국에는 술을 붙이지 않습니다.

**얼굴을 그릴 때 참고할 보조 자료**도 있습니다. [굿스마일 피규어를 소개한 방송사 기사](https://mezamashi.media/articles/-/353384)는 웃는 얼굴, 음주 후의 얼굴, 숙취 얼굴을 구별합니다. 제조사의 [먹거리를 든 사진](https://www.goodsmile.com/gsc-webrevo-sdk-storage-prd/product/image/1145554/WmepR93iUD7j2Qnrdv1uh0StM4PkBcyE.jpg)은 입이 작고, [맥주 캔을 든 사진](https://www.goodsmile.com/gsc-webrevo-sdk-storage-prd/product/image/1145554/jyiX1hYe4QPzrdAE7MpB2NL9sVc3wSbv.jpg)은 눈을 둥글게 뜬 채 미간과 콧등에 짧은 주름이 모이고 입이 세로로 열립니다. [숙취 사진](https://www.goodsmile.com/gsc-webrevo-sdk-storage-prd/product/image/1145554/tTfDu2r75H8q9YFxUdPjvK3QRyZskaBC.jpg)은 얼굴 위쪽의 낯빛이 어둡습니다. 이 차이는 입체 상품에서 관찰한 것입니다. TV의 표정 전환 순서나 지속 시간은 이 사진으로 정할 수 없습니다.

## 같은 상황에서도 달라지는 일곱 주민의 반응

### 치이카와

- **공식 근거** · [성우 인터뷰](https://chiikawa.toho-movie.jp/interview/cast01.html)에서 겁날 때는 호흡에 떨림을 넣고, 무언가 알아차릴 때는 일이 얼마나 중대한지에 따라 소리를 달리한다고 설명합니다. 시간이 지나면서 바로 울지 않고 참는 모습도 언급합니다.
- **표정** · [179화 소개](https://mezamashi.media/articles/-/5053)는 랏코가 노래하는 치이카와를 발견하는 장면입니다. [스틸](https://www.anime-chiikawa.jp/images/episodes/179.jpg)에서는 잎을 들고 눈을 감은 채 입을 아래로 길게 벌립니다. [349화](https://mezamashi.media/articles/-/311752)의 [공부하는 얼굴](https://www.anime-chiikawa.jp/images/episodes/349.jpg)은 눈을 뜨고 눈썹을 안쪽으로 기울인 채 입을 작게 다뭅니다.
- **V2 제안** · `D`에서 노래하다 들킨 순간에만 ‘앗…!’을 쓰고, 앞의 즐거운 얼굴과 뒤의 당황을 구분합니다. `W01`에서 친구가 놀랐냐고 물으면 ‘…응.’으로 답합니다. `V29`처럼 공부하다 소리를 들으면 먼저 시선을 옮깁니다. 놀라거나 집중할 때마다 눈물을 붙이지 않습니다.

### 하치와레

- **공식 근거** · [성우 인터뷰](https://chiikawa.toho-movie.jp/interview/cast02.html)에서 설명할 것이 많을 때에도 다정함을 살리고 말이 빨라지지 않도록 의식한다고 밝혔습니다. [169화](https://mezamashi.media/articles/-/5979)에서는 친구들에게 직접 노래합니다.
- **표정** · [169화 스틸](https://www.anime-chiikawa.jp/images/episodes/169.jpg)은 기타를 안고 입을 작게 연 얼굴입니다. [343화 소개](https://mezamashi.media/articles/-/311745)는 랏코와 함께 나설 때의 두근거림을, [스틸](https://www.anime-chiikawa.jp/images/episodes/343.jpg)은 땀과 크게 열린 입, 안쪽으로 모인 눈썹을 보여줍니다. [344화](https://mezamashi.media/articles/-/311746)는 그 뒤 귀환을 다룹니다.
- **V2 제안** · `W01`에서 상황을 설명하는 대신 ‘많이 놀랐어?’라고 먼저 묻습니다. `V28`에서는 노래를 들은 친구의 반응을 기다립니다. `X12`에서 랏코에게는 ‘선생님이랑 같이요?!’처럼 짧은 존댓말과 들뜬 표정을 씁니다.

### 우사기

- **공식 근거** · [공식 소개](https://www.chiikawaofficial.com/characters)는 힘찬 외침과 겁 없는 성격을 짚습니다. [성우 인터뷰](https://chiikawa.toho-movie.jp/interview/cast03.html)는 먹거나 움직일 때도 느긋한 기색을 유지하고 입이 열렸는지 닫혔는지에 맞춰 반응을 소리로 옮긴다고 설명합니다.
- **표정** · [367화 소개](https://mezamashi.media/articles/-/332065)와 [스틸](https://www.anime-chiikawa.jp/images/episodes/367.jpg)에서 양쪽 친구들은 땀을 흘리지만 가운데 우사기는 귀를 세우고 작은 입을 유지합니다. [168화](https://mezamashi.media/articles/-/5980)는 소풍 중 갑자기 달려가는 행동을 소개합니다. 이 회차의 [대표 그림](https://www.anime-chiikawa.jp/images/episodes/168.jpg)에는 두 친구만 있습니다.
- **V2 제안** · `V03`의 달리기와 `W14`의 점프에는 ‘야하!’나 ‘우라!’, `X20`의 호기심에는 ‘우나…?’, `W11`의 뜻밖의 방해에는 ‘하아?!’를 씁니다. ‘우나’는 요청에 맞춘 V2 표기입니다. 이 자료에서 해당 발음의 공식 한국어 표기는 확인하지 못했습니다.

### 모몽가

- **공식 근거** · [성우 코멘트](https://chiikawa.toho-movie.jp/interview/cast04.html)는 원하는 것을 얻으려는 거리낌 없는 행동과 카니와의 따뜻한 관계를 함께 이야기합니다. [367화](https://mezamashi.media/articles/-/332065)에서는 카니에게 자신을 옮기라고 요구합니다.
- **표정** · [157화 소개](https://mezamashi.media/articles/-/7024)와 [스틸](https://www.anime-chiikawa.jp/images/episodes/157.jpg)에서 꽃을 귀 옆에 붙이고 한 손을 얼굴 가까이 올립니다. [304화](https://mezamashi.media/articles/-/237895)의 [책 읽는 모습](https://www.anime-chiikawa.jp/images/episodes/304.jpg)에서는 두 손으로 책을 들고 눈썹을 안으로 모읍니다.
- **V2 제안** · `A`에서는 먼저 상대의 시선을 끌고, `V26`에서는 상대가 물러난 뒤 요구가 달라지게 합니다. `V12`에서는 책에 빠져 있던 모몽가가 친구에게 특정 부분을 보여 주는 순간에만 말을 붙입니다. 늘 화난 표정을 고정하지 않습니다.

#### 모몽가의 뒷모습과 꼬리

식당으로 들어가는 뒷모습에서는 꼬리가 두 발 사이 바로 위에서 시작해 등 가운데를 따라 올라갑니다. 귀와 볼털이 양쪽에 보입니다. 꼬리 끝이 몸을 돌린 쪽으로 조금 기울기도 합니다. 정면에서 귀 옆으로 솟은 꼬리를 그대로 뒤집으면 등에서 시작하는 위치까지 한쪽으로 치우칩니다.

| 확인한 장면 | 보이는 특징 |
| --- | --- |
| [나가노의 2022년 5월 23일 원작](https://x.com/ngnchiikawa/status/1528725295569588225) · [그림](https://pbs.twimg.com/media/FTcfjXrVIAA_y6t?format=jpg&name=medium) | 왼쪽 위에서는 몸을 돌려 꼬리가 옆으로 넓게 보입니다. 왼쪽 가운데 식당 앞에서는 뿌리가 엉덩이 위에 있고 끝이 오른쪽 귀 아래로 기웁니다. |
| [5월 25일 원작](https://x.com/ngnchiikawa/status/1529136561891069954) · [첫 장](https://pbs.twimg.com/media/FTiVmODUsAAKx5q?format=jpg&name=medium) | 맨 아래 가운데 식탁 장면에서는 파란 꼬리가 등 중앙에 세로로 놓이고, 둘레를 짧은 털선이 감쌉니다. |
| [TV 273화 소개](https://mezamashi.media/articles/-/193409) · [식당 앞 스틸 003](https://image.p-c2-x.abema-tv.com/image/programs/19-181_s2_p273/thumb003.png?width=1280&quality=85) | 꼬리 폭은 볼털까지 포함한 몸 너비의 절반 정도입니다. 아래는 좁고 위는 둥글며, 양쪽 귀와 발이 보입니다. |
| [TV 340화 스틸 004](https://image.p-c2-x.abema-tv.com/image/programs/19-181_s2_p340/thumb004.png?width=768&quality=85) · [공식 미니 마스코트 5번째 사진](https://chiikawamarket.jp/products/4582662917910) · [포즈 인형 2번째 사진](https://chiikawamarket.jp/products/4571609391920) | 측면에서는 꼬리가 몸 밖으로 둥글게 보입니다. 인형 뒷면에서는 등 중앙에 붙는 위치만 확인했습니다. 높이와 폭은 식당 앞 장면을 기준으로 삼았습니다. |

**V2 적용**

[모몽가 모델](../art/characters/turns/momonga.py)의 꼬리를 뒤와 뒤 대각선에서 세워 보이도록 조형했습니다. [방향별 렌더링](../art/characters/turns/additional.py)에서 같은 걸음과 발 위치를 유지하고, 세 방향이 같은 꼬리 뿌리를 공유합니다. 정후면 대기에서는 가운데에 머물고, 걸을 때만 걸음에 맞춰 끝이 조금 기웁니다. 대각선에서는 카메라 각도에 따라 진행 방향 뒤쪽으로 보입니다. 흰 등 위의 푸른 면은 짧은 털선으로 구분합니다. 정면에서 손을 드는 자세에는 제공받은 그림의 큰 꼬리를 유지합니다.

스틸에 나온 자세를 바탕으로 깊이, 기울기와 박자는 게임에서 정했습니다. [검사 코드](../skills/chiikawa-v2-motion/scripts/check_frames.gd)는 마을과 확대 화면에서 꼬리가 보이는 범위와 좌우 위치를 확인합니다. [뒤로 걷는 모습](evidence/v2_village_20261213/momonga-back.png)과 [뒤 대각선](evidence/v2_village_20261213/momonga-back-right.png)은 별도 저장에서 위치와 걷기 방향을 지정해 촬영했습니다. [확대 대기 자세](evidence/v2_village_20261213/momonga-upright.png)는 실내용 시트의 첫 프레임입니다.

### 카니

- **공식 근거** · [공식 소개](https://www.chiikawaofficial.com/characters)에서 헌책을 사고팔고 모몽가가 준 게 머리띠를 착용하는 친구라고 설명합니다. [성우 코멘트](https://chiikawa.toho-movie.jp/interview/cast08.html)는 무서워도 나서는 모습과 모몽가와 있을 때의 환한 웃음을 함께 언급합니다.
- **표정** · [341화](https://mezamashi.media/articles/-/311742)는 귀 부분을 움직여 보이는 인사에 두 친구가 기뻐한다고 소개합니다. [스틸](https://www.anime-chiikawa.jp/images/episodes/341.jpg)에서는 게 머리띠 아래로 눈을 크게 뜨고 입을 연 카니를 볼 수 있습니다. 머리띠가 움직이는 과정은 줄거리에서 확인했습니다.
- **V2 제안** · `V27`에서 인사는 짧아도 표정은 밝게 둡니다. `V26`에서 갑자기 부탁을 받으면 ‘…내가?’로 머뭇거리고, `X10`에서 비를 기다리는 친구에게는 짧게 안심시키는 말을 합니다. 말수가 적다는 한국어 연출을 모든 상황의 무표정으로 연결하지 않습니다.

### 랏코

- **공식 근거** · [극장판 소개](https://chiikawa.toho-movie.jp/atm/characters.html)와 [성우 코멘트](https://chiikawa.toho-movie.jp/interview/cast06.html)는 토벌 실력과 단것을 좋아하는 면을 함께 다룹니다. [332화](https://mezamashi.media/articles/-/278785)는 하치와레와의 훈련, [343화](https://mezamashi.media/articles/-/311745)는 토벌에 함께 가는 장면입니다.
- **표정** · [249화](https://mezamashi.media/articles/-/125505)의 [스틸](https://www.anime-chiikawa.jp/images/episodes/249.jpg)에서는 눈을 뜨고 입을 다문 랏코 뒤로 하치와레가 보입니다. [303화](https://mezamashi.media/articles/-/236428)의 [냉탕 장면](https://www.anime-chiikawa.jp/images/episodes/303.jpg)에서는 세 친구 모두 코 주변이 파랗고 입 주변에 작은 떨림 선이 보입니다.
- **V2 제안** · `X12`에서는 ‘토벌하러 가자.’처럼 목적만 짚고, `W02`에서는 동료를 멈춘 후 위험이 지나가면 안심시킵니다. `V09`는 한입 먹고 짧게 기뻐하는 장면입니다. `V06`은 [213화](https://mezamashi.media/articles/-/2066)에 등장하는 서서 먹는 소바를 V2 라멘 가게에 맞게 옮겼습니다.

### 시사

- **공식 근거** · [공식 소개](https://www.chiikawaofficial.com/characters)에서 라멘 가게의 조수이며 점주를 존경한다는 점을 확인했습니다. [성우 코멘트](https://chiikawa.toho-movie.jp/interview/cast07.html)는 평소의 느긋함과 섬 여행에서 들뜨는 모습을 구분합니다.
- **표정** · [264화 스틸](https://www.anime-chiikawa.jp/images/episodes/264.jpg)에서는 눈을 감고 웃으며 상대의 컵에 음료를 붓습니다. [255화](https://mezamashi.media/articles/-/133216)는 밤에 깨서 다시 공부하는 상황이며 [스틸](https://www.anime-chiikawa.jp/images/episodes/255.jpg)에는 이마에 흰 것을 붙이고 이불을 덮은 시사가 보입니다. 이 컷만으로는 졸음의 원인을 알 수 없습니다.
- **V2 제안** · `V25`에서는 ‘입에 맞으세요?’처럼 상대가 답할 수 있게 묻습니다. `W06`에서는 ‘저 돌 좀 보세요!’로 발견을 알리고, `X07`에서는 혼자 공부하며 졸음을 참습니다. 존댓말은 V2에서 정한 말투입니다. 가게 밖의 친구에게 주문을 받듯 말하지 않습니다.

## 대표 그림에서 앞뒤 상황을 구별하기

| 대조할 장면 | 직접 본 TV 스틸 | 적용할 때 주의할 점 |
|---|---|---|
| 쉬는 중과 들뜬 순간 | [156화](https://www.anime-chiikawa.jp/images/episodes/156.jpg)의 두 친구는 나란히 누워 눈을 뜨고 있습니다. [168화](https://www.anime-chiikawa.jp/images/episodes/168.jpg)에서는 둘 다 웃으며 한쪽 손을 들고 있습니다. | [156화 소개](https://mezamashi.media/articles/-/7040)도 두 친구가 들판에서 멍하니 있는 시간으로 설명합니다. `C`에 잠든 얼굴을 붙이지 않습니다. |
| 한 회 속 두 이야기 | [158화](https://www.anime-chiikawa.jp/images/episodes/158.jpg)는 갑옷 세 명, [213화](https://www.anime-chiikawa.jp/images/episodes/213.jpg)는 둥근 음식을 든 하치와레가 보입니다. [313화](https://www.anime-chiikawa.jp/images/episodes/313.jpg)는 하치와레와 흰 털에 둘러싸인 얼굴입니다. | [158화의 아이스크림](https://mezamashi.media/articles/-/6917), [213화의 랏코와 소바](https://mezamashi.media/articles/-/2066), [313화의 꽃다발 같은 물건](https://mezamashi.media/articles/-/251222)은 줄거리에서 확인했습니다. 세 대표 그림을 그 순간의 표정 근거로 쓰지 않습니다. |
| 먹거나 마시는 사람 | [241화](https://www.anime-chiikawa.jp/images/episodes/241.jpg)는 잔을 든 치이카와와 하치와레, [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg)는 꼬치를 든 채 앉은 쿠리만쥬와 앞쪽의 우사기입니다. | [338화 소개](https://mezamashi.media/articles/-/287705)의 헌책 감정과 우사기의 곤약 장면을 구분합니다. 꼬치를 베어 물 때는 평소 얼굴을 유지합니다. 이어서 실제로 한 모금을 마친 경우에만 표정이 바뀝니다. |
| 토벌 전후와 평소 얼굴 | [332화](https://www.anime-chiikawa.jp/images/episodes/332.jpg)에서 하치와레는 눈썹을 모으고 옆의 우사기는 둥글게 올립니다. [344화](https://www.anime-chiikawa.jp/images/episodes/344.jpg)의 치이카와는 분홍 앞치마를 들고 눈썹을 모읍니다. [370화](https://www.anime-chiikawa.jp/images/episodes/370.jpg)에서는 잎으로 두 친구의 눈이 가려져 있습니다. | 모인 눈썹만 보고 분노로 해석하지 않습니다. [370화의 수박 발견](https://mezamashi.media/articles/-/334911)은 줄거리로 확인되지만 이 스틸에 모몽가는 보이지 않습니다. |

## 극장판과 공개 영상의 확인 범위

[TV 공식 사이트](https://www.anime-chiikawa.jp/)와 [방송사 회차 목록](https://mezamashi.media/subcategory/new_episode)에서 확인한 신규 회차 목록은 2026년 9월 29일의 382화까지입니다. 10월부터의 재방송과 12월의 기간 한정 공개분은 신규 회차와 구분했습니다. 이 문서에 연결한 TV 대표 그림은 26장입니다.

[극장판 공식 줄거리](https://chiikawa.toho-movie.jp/atm/index.html)는 광장에서 쉬던 치이카와와 하치와레에게 우사기가 전단을 붙인 채 다가오고, 하치와레가 초대 내용을 확인하는 장면을 소개합니다. 랏코는 이 초대를 의심합니다. 같은 소식을 듣고도 반응이 갈리는 예로 참고합니다. 섬 여행의 흥분이나 위기감을 마을에서 늘 유지하지 않습니다.

이 절에서는 [공식 예고 영상 목록](https://chiikawa.toho-movie.jp/index.html#homeTrailer), [도호 90초 예고편](https://www.youtube.com/watch?v=7Wv26m8_y_I)의 제목과 게시 채널, [60초 특보에 관한 방송사 기사](https://mezamashi.media/articles/-/270949)를 확인했습니다. [별도로 재생한 세 영상의 시점별 기록](V2_GAME_REFERENCE.md#공식-영상을-보며-기록한-장면)에서 TV 128화와 극장판 예고편, 치이카와 포켓 소개 화면을 볼 수 있습니다. 이 절의 출처는 게시 정보와 글, 대표 그림입니다. 영화 본편과 음성 길이는 판정하지 않았습니다.
