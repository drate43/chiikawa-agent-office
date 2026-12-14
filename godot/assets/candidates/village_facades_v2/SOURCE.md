# V2 마을 외관

현재 마을의 외관과 개인 자리는 [Blender 모델과 렌더링 목록](../v2_building_models/SOURCE.json)을 참조합니다. 아래 기록은 외관 모델을 만들 때 사용한 이전 그림에 관한 것입니다. 실내의 일부 화면은 [별도 목록](rooms/SOURCE.json)을 따릅니다.

이 폴더의 SVG 8개는 V2용으로 그린 미승인 후보입니다. 공개 영상과 사진은 화면을 대조하는 데만 사용했습니다. [장소별 근거와 각색 범위](../../../../docs/VILLAGE_CANON_RESEARCH.md)에서 TV 장면과 V2 해석을 구분합니다.

- 집과 동굴, 나무 그늘 그림은 [마을 데이터](../../../data/idle_game/village.json)의 현재 외관을 만들 때 참조했습니다. [24화 방송 장면 재게시](https://anna-movies.com/chiikawa/assets/images/anime-episode-024-abema-1.webp)에서 문 색과 둥근 벽, [17화 공식 스틸](https://www.anime-chiikawa.jp/images/episodes/017.jpg)에서 회색 암벽과 낮은 상을 대조했습니다. 집의 새싹 표지와 우사기가 쉬는 그늘은 게임용입니다.
- [시설 기준점](../../../scripts/idle_game/idle_facility_exteriors.gd)과 [상점 표시](../../../scripts/idle_game/idle_armor_hub.gd)는 같은 외관을 사용합니다. [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg)의 풀 자루, [125화](https://www.anime-chiikawa.jp/images/episodes/125.jpg)의 조리대, [127화](https://www.anime-chiikawa.jp/images/episodes/127.jpg)의 천막과 기둥을 참고했습니다. 열린 미닫이문, 가게마다 다른 차양과 헌책 진열 방식은 게임에서 점주와 상품이 보이도록 조정했습니다.
- 토벌장 귀환판과 서류함은 2025번 지점의 진행 방향을 알려 주는 V2 소품입니다. [129화](https://www.anime-chiikawa.jp/images/episodes/129.jpg)의 공중 이동 장면으로 지상 시설을 확정하지 않습니다.

Godot에서 각 파일을 원본 배율과 1.8배로 렌더링해 투명 영역과 외곽선을 확인했습니다.

| 그림 | SHA-256 |
| --- | --- |
| [bookshop_v2.svg](bookshop_v2.svg) | `ca65a6958f0f88ccbbd60902e05fa3c92617932e109b2e783c17dc0a597122df` |
| [cave.svg](cave.svg) | `0fbeb9ac0535df6571ed3762e932e0bf854d95b53ec32b2f60a9d1e149782bb3` |
| [home.svg](home.svg) | `95be3255de0c6f2e635c4c338cc44149101b6e5a608560728dc80f7964977468` |
| [hunt.svg](hunt.svg) | `28ed2e96ea8d526b04f0c24e5665cecef710e6ee0c0fc174a44e243e911b03e2` |
| [labor.svg](labor.svg) | `651b7b122d6db422da3ae1c8b45de0cd504a5a6274059864d187f673c1d87857` |
| [pochette.svg](pochette.svg) | `cd8378783c9a7e6626cd6c1c45adbd823d49778d46f6c8492fc4303a59ec39fd` |
| [ramen.svg](ramen.svg) | `c0fcdfcfaa33b0ebe41ea9dbe93b3974e4ffcb37d3c10eb5132186464c4069df` |
| [shade.svg](shade.svg) | `3a38a888e3c3b738e2168feb752dda168158da85c5e69d53878155ad50194a25` |
