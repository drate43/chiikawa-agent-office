# 우사기 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/usagi/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/usagi/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[비행 자세](../../../../art/characters/usagi/solo_3d_v2/flight.blend)는 [토벌 의뢰를 받은 직후](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#토벌-의뢰를-받은-직후)에만 사용합니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/render_flight.py | `936e050fc0de00f506ef2dbeab99705e7f9838985c72c3029d68a24645ba16d7` |
| godot/assets/candidates/v2_ticket_flight/usagi.png | `1e636e345a9df320d4346c2d8ccf31a5251070075234f59dacd9595fed705f63` |
| godot/scripts/idle_game/idle_flight_portrait.gd | `7b40401dda561a01659c0211112e7ef53fe0107cc260425f30c2a15921929fa1` |
| 사용자 제공 codex-clipboard-tI4tl6.png | `cd48cf5656fc9ce49bc770fdf30b5f4e8d88660e93eef7d89ff08eb74ef04fe7` |
| 사용자 제공 codex-clipboard-VKDS6s.png | `8dfecf5af866f81b411bb6a3279798b1d593aad510bff30ce5bd34da3c5580fd` |
| [319화](https://www.anime-chiikawa.jp/images/episodes/319.jpg) | `1d11f3c60698ccb7847275b418269748fe2bf8ed20c5efaf15417dc3fc2a2537` |
| art/characters/usagi/solo_3d_v2/usagi.blend | `adb97774ee98da677a696316f81ec953f55419a0acd2cc9ffdb43cdc7722dcac` |
| art/characters/usagi/solo_3d_v2/motions.blend | `8dd658dd7812f9fce00c3218d166f1c779665a7a8db8b16f0c2b95b5ef642cd7` |
| godot/assets/candidates/usagi_toon_v2/walk.res | `26f722159ab1d88d64159a4ec10f47cc85df98b2110a94ca7c6c9c4ebc673670` |
| godot/assets/candidates/usagi_toon_v2/index.json | `c356382e4bb1f0a54813f2cb401da61bcd7b98f8232da2d8213d52fc08a59e5c` |
| art/characters/turns/toon.png | `c5043a63a4984b600c6c5f55d6da8e2db184a8fd0d954d088af3d334d0318a5e` |
| art/characters/turns/toon.py | `77d5bca3238c7520dec25f6f706c1deb0933bf50c85f28adbae2dbab62b8bc13` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [1화](https://www.anime-chiikawa.jp/images/episodes/001.jpg) | `0aba8a1daed995b90864bd6b23157ba876391df4e9bc096e658c55eba6d34fbe` |
| [45화](https://www.anime-chiikawa.jp/images/episodes/045.jpg) | `cfe6e6739494d66eb346cb0c75de66ece4ec783a5d8f0239fd539944fe883954` |
| [218화](https://www.anime-chiikawa.jp/images/episodes/218.jpg) | `5e24b7cfea99f2073de21c6b4b21395a1b0026dc21f144054e7849624542ecac` |
| [317화](https://www.anime-chiikawa.jp/images/episodes/317.jpg) | `519543cacdc5ce493a1051cc201291d0006ce1e4a604a43580ee9c4a29cab581` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 우사기 | `0162b88f34685840eca1d4753b9097f4b0c1c4e09912b9cb8f2c24b7bcae202d` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_usagi.webp | `cb03a75a18fef9f1453af49259dc403dfe6004de6d556290f89782e3663c3cbb` |
| [영화 공개 스틸 6](https://mezamashi.media/articles/gallery/386535?image=6) | `4c15b9483f6d5e67ce3aeb6be1bd6265d1400220ae5ab7155f805da6df00cd3a` |
| [영화 오프닝 20.85초](https://www.youtube.com/watch?v=Tz7hdJ5wsyY&t=20s) | `c4955a166c347578e1d2b485b00d4a03fdd7cf71032f156135c1b5fc534ef222` |
| [TV 370](https://www.anime-chiikawa.jp/images/episodes/370.jpg) | `03f45100f99379a9f0f3aba8d90acde56ba27a1ee33e5c5780fac95320312a97` |
| [TV 367](https://www.anime-chiikawa.jp/images/episodes/367.jpg) | `17b7b06898386348ab4ac704afda55b48f3ea37e07616b3fd8c14ef407bdca4e` |
