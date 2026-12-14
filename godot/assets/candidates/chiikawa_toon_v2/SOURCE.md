# 치이카와 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/chiikawa/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/chiikawa/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[비행 자세](../../../../art/characters/chiikawa/solo_3d_v2/flight.blend)는 [토벌 의뢰를 받은 직후](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#토벌-의뢰를-받은-직후)에만 사용합니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/render_flight.py | `936e050fc0de00f506ef2dbeab99705e7f9838985c72c3029d68a24645ba16d7` |
| godot/assets/candidates/v2_ticket_flight/chiikawa.png | `b0bd7aed4e45bb42d29ce7620ad8b1663b0ef776ebf48da29c557c64df8a901b` |
| godot/scripts/idle_game/idle_flight_portrait.gd | `7b40401dda561a01659c0211112e7ef53fe0107cc260425f30c2a15921929fa1` |
| 사용자 제공 codex-clipboard-tI4tl6.png | `cd48cf5656fc9ce49bc770fdf30b5f4e8d88660e93eef7d89ff08eb74ef04fe7` |
| [291화](https://www.anime-chiikawa.jp/images/episodes/291.jpg) | `1c1594ec523aaf74f0e235bcb0a38ae60da91cc335533f6ad77a6f1c8fba46cc` |
| [349화](https://www.anime-chiikawa.jp/images/episodes/349.jpg) | `009a8a7590f08c31045aff2abb796d6b5290744cb6b61c26d1a632f6e382e74a` |
| art/characters/chiikawa/solo_3d_v2/Chiikawa.blend | `734228935537f993e35d94ffe456a0db8bc10e0139679f3eaecc984dd62393b3` |
| art/characters/chiikawa/solo_3d_v2/motions.blend | `ed448b07f1801807beb1998064ecfff24ff03bfd3db0b62c487b4b8b64359752` |
| godot/assets/candidates/chiikawa_toon_v2/walk.res | `8317c25c4afd5068c04af7dbd25410abfa6de8eb38550d6ae2b96f9ceb384640` |
| godot/assets/candidates/chiikawa_toon_v2/index.json | `f7f67f7447f26df9e64d5ae6a3127cbbe39b0c635e0eb0f628f163fe650e2ea9` |
| art/characters/turns/toon.png | `c5043a63a4984b600c6c5f55d6da8e2db184a8fd0d954d088af3d334d0318a5e` |
| art/characters/turns/toon.py | `77d5bca3238c7520dec25f6f706c1deb0933bf50c85f28adbae2dbab62b8bc13` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [1화](https://www.anime-chiikawa.jp/images/episodes/001.jpg) | `0aba8a1daed995b90864bd6b23157ba876391df4e9bc096e658c55eba6d34fbe` |
| [45화](https://www.anime-chiikawa.jp/images/episodes/045.jpg) | `cfe6e6739494d66eb346cb0c75de66ece4ec783a5d8f0239fd539944fe883954` |
| [57화](https://www.anime-chiikawa.jp/images/episodes/057.jpg) | `e0cf8aa80d9418c314ae32039bcb8cd0807a556a54c6e551fbb79f976577439b` |
| [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg) | `661d3f33db59641e90bd5920b9bb77692bdd47d34bce6f98c179104133d79d22` |
| [328화](https://www.anime-chiikawa.jp/images/episodes/328.jpg) | `bac78bcb48bb593f632efbc73cb82c9c42b5cf9cb07ac66b073e620bf304d09d` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 치이카와 | `0d408f6afbf75942a9445d6f2d706d823aff822ad3e07c3b5b3af5f361dba216` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_chii.webp | `3cc17aebbbb5703c38d54563538edd53f47cb90f85682cf4d68366f50a21a5d2` |
| [영화 공개 스틸 4](https://mezamashi.media/articles/gallery/386535?image=4) | `556c11b325a1942d4d77dcf5b569674c5ba60bdc8e5861dc66fd9f174214acec` |
| [TV 128](https://www.anime-chiikawa.jp/images/episodes/128.jpg) | `e020ac580d017f0e7198a4e46c09ee008897ff25fd9e7e95e5cef750f95271e9` |
| [TV 366](https://www.anime-chiikawa.jp/images/episodes/366.jpg) | `bdc544b99b30e9ce8f5572af9bd528e343b0578e826ecfa8f46a829f5493a985` |
| [TV 측면 비교판과 시간대](../../../../docs/evidence/cast-broadcast-profiles/REFERENCE.md) | `eabb0d885cc9c47783589716bda9041825b8774b6d459fdb3b8557859830ed21` |
| [TV 382](https://www.anime-chiikawa.jp/images/episodes/382.jpg) | `e39e68db9972dee1cd4837d82b53e817cdef34e51b02891b7210f0e7fd925b78` |
