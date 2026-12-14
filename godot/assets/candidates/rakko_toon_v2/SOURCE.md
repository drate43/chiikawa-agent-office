# 랏코 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/rakko/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/rakko/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[랏코 전용 조형과 손목 동작](../../../../art/characters/turns/rakko_profile.py)에서 발을 망토 아래로 드러내고 뒷매듭을 옷깃 안쪽에 붙였습니다. 파르페를 먹을 때는 한 손으로 잔을 받치고 다른 손은 숟가락을 따라갑니다. 일반 식사와 파르페 동작에서 팔이 망토 앞쪽으로 이어지게 했습니다. 케이크를 먹을 때는 접시를 받친 손을 고정하고 포크는 입 아래에서 멈춥니다. [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html)와 [디저트 장면을 다룬 기사](https://dengekionline.com/article/202608/85456)는 표정 확인에 참고했습니다. 풀을 뽑을 때는 손과 발끝이 닿지 않게 줄기 쪽을 쥡니다. 길을 알려 줄 때는 손을 올려 가리킨 뒤 내립니다. 이 동작과 아래의 방향별 시트는 사용자가 제공한 자료에 맞춰 구성한 게임 연출입니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

사용자가 제공한 랏코의 옆모습을 참고해 [망토 등판](../../../../art/characters/turns/rakko_profile.py)을 따라 비스듬히 걸린 갈색 칼집과 흰 띠를 그렸습니다. [마을에서 걸을 때](../../../../docs/evidence/v2_routines_20261214/rakko.mp4)는 옆과 뒤에서 보이고, [토벌 장면](../../../../docs/evidence/v2_routines_20261214/scout.mp4)에서는 손에 든 그림만 보입니다.

사용자 제공 옆모습에서 [머리 외곽의 짧은 털, 귀와 눈](../../../../art/characters/turns/portrait.py)을 확인했습니다. [멈춘 자세](../../../../art/characters/turns/additional.py)에서는 검은 앞발을 목도리 앞쪽에 모읍니다. 걸을 때는 같은 자리에 고정하지 않고 보행 주기에 맞춰 움직입니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| 사용자 제공 codex-clipboard-rFQNHm.png | `e72f68bb4f4a22519fab1c97f30f18be99020360e1eb370bc541975216d37d14` |
| 사용자 제공 codex-clipboard-x9fKSQ.png | `6ea4b615271b76ac703987afacc3eaa9c66a93cb1f1a4fb9334993a52ab4f0e5` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| [249화](https://www.anime-chiikawa.jp/images/episodes/249.jpg) | `aed25de3e71286b4b59ff8231593f0f966cd6060b6f50fd2e387dc853f7af10f` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/rakko/solo_3d_v2/motions.blend | `69f421b7d4eb86e922c08b65d7cd87c301a125869f9e43ea8aac0ebebb0a34cb` |
| godot/assets/candidates/rakko_toon_v2/walk.res | `c3f6255c1f6024d06c344e1e8f539ade262985130fd8340f70e16cb964d38eb5` |
| godot/assets/candidates/rakko_toon_v2/index.json | `9e118b3fdedbeec0a66b2b0b9c050b97ba4deb18e0fdca37d66a416f6c4385d0` |
| art/characters/turns/additional.py | `fb08efa139666ec5abd880bd33cc5ac9f12c4db997da84f50693f6fe0a65f851` |
| art/characters/turns/rakko_profile.py | `3cafd14e2d31eabc3ca40fde760d1c347eb20b20277263a57956249b9657a75a` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 라코 | `ddb239b86259e8074d7bd3acf92e73b15fb647ffc18edb2f46d0c9c371cfa280` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_rakko.webp | `e5006820ada6af4305c6d9ca6945b0b66389290043c7371225f1b2019609b8f2` |
| [TV 365](https://www.anime-chiikawa.jp/images/episodes/365.jpg) | `0577732df904b61d8d8e3fc238aab9e1df36b04a7cef7fe9ba14578a18905a42` |
| [TV 373](https://www.anime-chiikawa.jp/images/episodes/373.jpg) | `7107261fd7885d73ee658838bcf2315e3878c05cd05a7bbfd6ac5b5857f7f1dc` |
| [TV 측면 비교판과 시간대](../../../../docs/evidence/cast-broadcast-profiles/REFERENCE.md) | `eabb0d885cc9c47783589716bda9041825b8774b6d459fdb3b8557859830ed21` |
