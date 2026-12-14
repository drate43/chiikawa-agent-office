# 쿠리만쥬 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/kurimanju/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/kurimanju/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

정면의 작은 귀와 밤색 무늬는 사용자가 제공한 쿠리만쥬 그림을 기준으로 조정했습니다. [머리와 앞발](../../../../art/characters/turns/chestnut.py)의 위치는 몸을 기준으로 고정해, 얼굴을 옆으로 돌리면 가까운 귀만 보이고 무늬가 이마에서 뒤통수로 이어집니다. 옆과 뒤 대각선의 윤곽, 볼과 입의 위치, 보폭에 맞춘 손의 이동은 게임용으로 재구성했습니다.

[곤약 꼬치](https://mezamashi.media/articles/-/287705)를 쥔 앞발은 [손잡이 중심](../../../../art/characters/turns/chestnut.py)을 따라갑니다. 마을의 [곤약 꼬치](kurimanju_v1_snack/action.json), [표고버섯 구이](eating/action.json), [재첩국](kurimanju_v1_shell/action.json)은 각자 다른 손과 음식 동작을 사용합니다. [식사 동작](../../../../art/characters/turns/chestnut_meals.py)과 [캔을 내린 뒤의 표정](kurimanju_v1_sip/action.json)을 구별합니다.

[그루터기에 앉아 한잔하는 장면](../../../../docs/evidence/v2_routines_20261214/kurimanju.mp4)은 사용자가 제공한 그림 중 은색 캔과 포장 안주를 함께 든 세 번째 그림을 [별도 모델](../../../../art/characters/kurimanju/solo_3d_v2/stump.blend)로 옮겼습니다. 첫 두 그림의 병을 따르는 동작과 세 명이 함께 앉은 배치는 재현하지 않았습니다.

[라멘 전용 모델](../../../../art/characters/kurimanju/solo_3d_v2/ramen.blend)에서 [일반 동작](kurimanju_v1_ramen/action.json)과 [실내 확대 동작](../v2_venue_poses/SOURCE.json)을 함께 만들었습니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[측면 귀와 밤색 무늬](../../../../art/characters/turns/portrait.py)는 사용자가 추가로 제공한 야외 장면을 기준으로 맞췄습니다. 무늬 아래 작은 귀가 보이며, 멈췄을 때는 [앞발](../../../../art/characters/turns/additional.py)을 가슴 쪽으로 올립니다. Blender에서 기본 머리의 삼각형은 56,188개에서 222,956개로, 옆모습의 삼각형은 56,628개에서 223,928개로 늘었습니다. 두 메시는 바라보는 방향에 따라 하나씩 그립니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| art/characters/turns/render_stump.py | `133db298e6d86db74f1850677e53f138a5b1d9a9de4b92a979d1e71330dc74e6` |
| godot/assets/candidates/v2_personal_motion/kurimanju_stump.png | `68963f799fa2581363e0c8788145877ca8aa8e63904afb38a695050e653a0c36` |
| godot/scripts/idle_game/idle_kurimanju_outing.gd | `c13b9cffdb7abfde646e4b9e71169724727504270fdd99c73556a52a69da9022` |
| 사용자 제공 codex-clipboard-BJypct.png | `3219ce7529c371e0c71e78776da73d17bbf5b4a2b6d1a94b4bbb78360db7147e` |
| 사용자 제공 codex-clipboard-gUWj3W.png | `4a54adc98c55f70563bc6be590f863bafddb65d5d6f55b659d5f12d4f700b607` |
| 사용자 제공 codex-clipboard-044HWW.png | `ff9b7140fe38c64c19194d1797884c176472d49e3ceeaa2602a49f9b4c3197f8` |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| 사용자 제공 codex-clipboard-rFQNHm.png | `e72f68bb4f4a22519fab1c97f30f18be99020360e1eb370bc541975216d37d14` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| [264화](https://www.anime-chiikawa.jp/images/episodes/264.jpg) | `150e9687d2001bc154002a9ea7db37523215a12bbc7047c1a16f371fdf31b77c` |
| [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg) | `d939e4860b8738130b09377228cc4d52e5b3fca66f6e2f629aa909a5031a0f22` |
| godot/assets/candidates/v2_personal_motion/kurimanju.png | `bad8b7cde9dd3d6e62bdb45f0e06a95803453bdcc881d4fb58248f51214cf07a` |
| art/characters/kurimanju/solo_3d_v2/personal.blend | `0302d026210bdacc9495db3d488865ad446d408c18b4b9934dfa5e2ed48d080a` |
| art/characters/turns/chestnut.py | `977585ca360f6a9218b6fc8918663fb58d8ce89ede8290804594826254adcbde` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/kurimanju/solo_3d_v2/motions.blend | `5b01b88d6f9fbdee748fc360da99d30cdeffa1f0e46b86e99e8fc87f58dbb554` |
| godot/assets/candidates/kurimanju_toon_v2/walk.res | `fe58731d9926d124c04f7ed838aa8f44b4b1bf9906de1535eae5662ba1b82e06` |
| godot/assets/candidates/kurimanju_toon_v2/index.json | `9b24c66c3a175806984eee1d3bf446df59384c04b5df02b4f521a23101e441d5` |
| art/characters/kurimanju/solo_3d_v2/ramen.blend | `85197bf9a3c263a8d8840fdaa2b746e4d1fe106b50adf9c70a8cfeb02839ec52` |
| art/characters/turns/additional.py | `fb08efa139666ec5abd880bd33cc5ac9f12c4db997da84f50693f6fe0a65f851` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 쿠리만쥬 | `3e42b671864115c68c470bbb355ed1fe32c9532f4261a6f3fded54cd644f3ab6` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_kuri.webp | `ea425b9edb70ccfdbd082f9535b0c98b2a11bc228f5886bb791b0a82d3cea20f` |
| [TV 369](https://www.anime-chiikawa.jp/images/episodes/369.jpg) | `fceec9ade8a8090d24a5892595603d698f008897e3f1746ea377fc192d933fc3` |
| [TV 338](https://abema.tv/video/episode/19-181_s2_p338) | `42e0ed084b5d9cf5e6b77c09cab4ee7ff810ebc830b50d870e646e12bf51b045` |
