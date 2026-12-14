# 하치와레 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/hachiware/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/hachiware/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[비행 자세](../../../../art/characters/hachiware/solo_3d_v2/flight.blend)는 [토벌 의뢰를 받은 직후](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#토벌-의뢰를-받은-직후)에만 사용합니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/render_flight.py | `936e050fc0de00f506ef2dbeab99705e7f9838985c72c3029d68a24645ba16d7` |
| godot/assets/candidates/v2_ticket_flight/hachiware.png | `cd520f50e9147883d20883c41fc6580a3446db940fcb341a1dae3bff94bc9b7b` |
| godot/scripts/idle_game/idle_flight_portrait.gd | `7b40401dda561a01659c0211112e7ef53fe0107cc260425f30c2a15921929fa1` |
| 사용자 제공 codex-clipboard-tI4tl6.png | `cd48cf5656fc9ce49bc770fdf30b5f4e8d88660e93eef7d89ff08eb74ef04fe7` |
| [291화](https://www.anime-chiikawa.jp/images/episodes/291.jpg) | `1c1594ec523aaf74f0e235bcb0a38ae60da91cc335533f6ad77a6f1c8fba46cc` |
| [343화](https://www.anime-chiikawa.jp/images/episodes/343.jpg) | `00ba80e5f6ef3889afbb179d4b7b49c82db3009b999622283ea366fc440cc5c6` |
| art/characters/hachiware/solo_3d_v2/hachiware.blend | `b642cc00d7044087e85966183ece0e0da0203fb61acafb7c84e11d86788675c8` |
| art/characters/hachiware/solo_3d_v2/motions.blend | `81b5f8f265f6e46a043032ecc12a8fe011f80f100a71ec04d0d10ae9fea3c5da` |
| godot/assets/candidates/hachiware_toon_v2/walk.res | `984b1f55985c8d4cd2a876f754f155c7d4d121460195537b22dcd82db1eba2aa` |
| godot/assets/candidates/hachiware_toon_v2/index.json | `80549918c47328312af904d2ee4b16a6738b47bea45a55673a3334b5b3566590` |
| art/characters/turns/toon.png | `c5043a63a4984b600c6c5f55d6da8e2db184a8fd0d954d088af3d334d0318a5e` |
| art/characters/turns/toon.py | `77d5bca3238c7520dec25f6f706c1deb0933bf50c85f28adbae2dbab62b8bc13` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [11화](https://www.anime-chiikawa.jp/images/episodes/011.jpg) | `454453386f27b1cf8f402dcb6422d035598f54dca7e532f880757578d2f3b456` |
| [45화](https://www.anime-chiikawa.jp/images/episodes/045.jpg) | `cfe6e6739494d66eb346cb0c75de66ece4ec783a5d8f0239fd539944fe883954` |
| [57화](https://www.anime-chiikawa.jp/images/episodes/057.jpg) | `e0cf8aa80d9418c314ae32039bcb8cd0807a556a54c6e551fbb79f976577439b` |
| [64화](https://www.anime-chiikawa.jp/images/episodes/064.jpg) | `661d3f33db59641e90bd5920b9bb77692bdd47d34bce6f98c179104133d79d22` |
| [239화](https://www.anime-chiikawa.jp/images/episodes/239.jpg) | `fff847347e626a1182072e8e406a98dc1cd481104fe8ba1d82f4ab9ed2c7e1ff` |
| [58화](https://www.anime-chiikawa.jp/images/episodes/058.jpg) | `1ebc4dad529fb27219660e32b8b62884ce706b731d08b9973211bd237b355051` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 하치와레 | `5a1d27318ddf37f8fe31a3d1ddaca895375383566a40977fe0e49ad153699cb4` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_hachi.webp | `fcddc580e00015711eca4f2d9b1c3a53fdff05187dc7fb10f54ca76528ea79be` |
| [영화 공개 스틸 5](https://mezamashi.media/articles/gallery/386535?image=5) | `3b2a4981807fd39fb33e1c01d7cc6b1f513630d41132f74befdec45c08e5f10d` |
| [TV 128](https://www.anime-chiikawa.jp/images/episodes/128.jpg) | `e020ac580d017f0e7198a4e46c09ee008897ff25fd9e7e95e5cef750f95271e9` |
| [TV 344](https://www.anime-chiikawa.jp/images/episodes/344.jpg) | `59488d6692a4918d51a8118881cdd4aae71b615c72401c3bcf627e07c13cfab2` |
| [TV 366](https://www.anime-chiikawa.jp/images/episodes/366.jpg) | `bdc544b99b30e9ce8f5572af9bd528e343b0578e826ecfa8f46a829f5493a985` |
| [TV 378](https://www.anime-chiikawa.jp/images/episodes/378.jpg) | `05c20ab4af2be8bb12b13e426081b4bee74fb31c49df71e6b33bdaf016e4a6ea` |
