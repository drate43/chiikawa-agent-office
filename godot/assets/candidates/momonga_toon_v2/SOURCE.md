# 모몽가 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/momonga/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 사용자가 제공한 정면 그림을 기준으로 [몸과 볼, 귀, 꼬리](../../../../art/characters/turns/momonga.py)를 새로 조형했습니다. [확대용 시트](../v2_venue_poses/SOURCE.json)는 생활 사건에서 손짓과 꼬리 동작을 재생할 때도 사용합니다. 공개 그림은 외형 비교용입니다. 푸른 코와 귀 안쪽에 옅은 색을 채우고, 가까운 귀의 접힌 선과 꼬리가 뺨 뒤로 겹치는 경계를 구분했습니다. [뒷모습과 꼬리](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#모몽가의-뒷모습과-꼬리)의 위치는 원작과 TV에서 확인했습니다. 깊이와 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[TV 340화의 옆모습](https://image.p-c2-x.abema-tv.com/image/programs/19-181_s2_p340/thumb004.png?width=768&quality=85)을 참고해 꼬리 앞쪽이 볼을 가리지 않게 했습니다. 이전 모델에서 측정한 옆모습 메시의 삼각형 수는 157,112개에서 263,896개로 늘었습니다. 게임은 미리 렌더링한 시트를 재생합니다. 당시 [왼쪽](../../../../docs/evidence/v2_turns_20261214/momonga-left.png)과 [오른쪽](../../../../docs/evidence/v2_turns_20261214/momonga-right.png) 대기 자세에서 흰 볼이 가장 넓게 보이는 부분은 512픽셀 프레임 기준 양쪽 모두 164픽셀입니다.

[개인 동작 원본](../../../../art/characters/momonga/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| [304화](https://www.anime-chiikawa.jp/images/episodes/304.jpg) | `4f993bbb4dac53f18db4a5420cc5ea0b581a36bc1464f2c4a322e58d58b7a0c1` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/momonga/solo_3d_v2/motions.blend | `b0bfee3f0307823cda09cd037f1c056805159f47ff45d166bee196faf1a8bb91` |
| godot/assets/candidates/momonga_toon_v2/walk.res | `8ca9547c624d3a6922ba566418c1118ff6d67cacbd35eddb9d432e70c301481d` |
| godot/assets/candidates/momonga_toon_v2/index.json | `1efbb4eaf2c9d8a866008dab002d9c4a1b5b4016ea4f474b9a295f92749e8e08` |
| art/characters/turns/additional.py | `fb08efa139666ec5abd880bd33cc5ac9f12c4db997da84f50693f6fe0a65f851` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 모몽가 | `73fb300b23d536b2db773f1dc1eec2ed8a45d1d20da4d35ccad5fc095b4354ec` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_momo.webp | `66ca58249d1a14b5182485f0552fdc9e61e23afa7e5a26d934a862a71e0f3792` |
| [TV 342](https://www.anime-chiikawa.jp/images/episodes/342.jpg) | `996e1b73dcad492688dc2c338c021b35a93f0023d1d0df849b92ba07a85c76be` |
| [TV 340](https://abema.tv/video/episode/19-181_s2_p340) | `8ce3a47500cf710ad0ba4da776677a88e02ff81a683cc6a398722cb54a7f6b81` |
| [TV 371](https://www.anime-chiikawa.jp/images/episodes/371.jpg) | `59f2f3e97b17c0d65de6d6c36b16eb4a58eeb7a2dba609760f8258107eb407d7` |
| art/characters/turns/details.py | `31be6d5d4543276f92d205d8bb465be6516abc508032a63550bd8f2dd76d8bfa` |
| 사용자 제공 정면 그림 (codex-clipboard-0zXTAY.png) | `f5cd51af54494ba4bf28e84d8b0b8fb3960e421900f5240f0a277e417d70065a` |
| [TV 157](https://www.anime-chiikawa.jp/images/episodes/157.jpg) | `8e73afbc91f41e081a16b08b3ce761d6426ab023be616b41687cdd6e79c4f455` |
| [TV 272](https://www.anime-chiikawa.jp/images/episodes/272.jpg) | `bf20184f10c5256557b265ea1a4e74451bce371a7a400db749778e3b6caf043e` |
| [TV 273](https://www.anime-chiikawa.jp/images/episodes/273.jpg) | `1c8432ac435f671a9eb323df2cfc09ed62e9a3ee71ab221efa4e439b3bb80787` |
| art/characters/turns/momonga.py | `f2a4178b3e71f545bddc7916fc5a50721de075adfa66084477969881bdde3ab6` |
| [원작 2022-05-23 식당 앞](https://pbs.twimg.com/media/FTcfjXrVIAA_y6t?format=jpg&name=medium) | `6757981cf1127bc302e08894e1ce5448640ba8fc6c9a56d745d0334d2ecc2908` |
| [원작 2022-05-25 식탁](https://pbs.twimg.com/media/FTiVmODUsAAKx5q?format=jpg&name=medium) | `f10e3293dbdaada31cb828204b814753bcb1a45047f8d3fad3c70a6341f8b313` |
| [TV 273 식당 앞 스틸 003](https://image.p-c2-x.abema-tv.com/image/programs/19-181_s2_p273/thumb003.png?width=1280&quality=85) | `3e3c7cdb87e5a41c8a495799f52bbb6780d92ce422cd838a1047c323d946951e` |
| [미니 마스코트 뒷면](https://chiikawamarket.jp/cdn/shop/products/4582662917910_5.jpg?v=1665977598&width=480) | `08449e92a89deb4fac4cbc5343557fe5cc55e48a84117c1aad6ca208937bf88f` |
| [포즈 인형 뒷면](https://chiikawamarket.jp/cdn/shop/files/4571609391920_2.jpg?v=1775043523&width=480) | `4f7ba0ba8dfb3f5745b8b8eb1e3992efee1cdc067bcb8508bebdf03d834f1bc1` |
| art/characters/momonga/solo_3d_v2/personal.blend | `6995127a5ca86b3746d182c9bb87222ed363b4dfbd4a93502be2d75e277ad3ea` |
| godot/assets/candidates/v2_personal_motion/momonga.png | `f29dbcaa6633d4935e93024e590c8f1ca717c254a2c4ec1ec2e000b49596d494` |
