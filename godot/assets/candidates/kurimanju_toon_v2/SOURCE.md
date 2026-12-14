# 쿠리만쥬 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/kurimanju/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/kurimanju/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

정면의 작은 귀와 밤색 무늬는 사용자가 제공한 쿠리만쥬 그림을 기준으로 조정했습니다. [머리와 앞발](../../../../art/characters/turns/chestnut.py)의 위치는 몸을 기준으로 고정해, 얼굴을 옆으로 돌리면 가까운 귀만 보이고 무늬가 이마에서 뒤통수로 이어집니다. 옆과 뒤 대각선의 윤곽, 볼과 입의 위치, 보폭에 맞춘 손의 이동은 게임용으로 재구성했습니다.

[곤약 꼬치](https://mezamashi.media/articles/-/287705)를 쥔 앞발은 [손잡이 중심](../../../../art/characters/turns/chestnut.py)을 따라갑니다. 마을의 [곤약 꼬치](kurimanju_v1_snack/action.json), [표고버섯 구이](eating/action.json), [재첩국](kurimanju_v1_shell/action.json)은 각자 다른 손과 음식 동작을 사용합니다. [식사 동작](../../../../art/characters/turns/chestnut_meals.py)과 [캔을 내린 뒤의 표정](kurimanju_v1_sip/action.json)을 구별합니다.

[그루터기에 앉아 한잔하는 장면](../../../../docs/evidence/v2_routines_20261214/kurimanju-stump.mp4)은 사용자가 제공한 그림 중 은색 캔과 포장 안주를 함께 든 세 번째 그림을 [별도 모델](../../../../art/characters/kurimanju/solo_3d_v2/stump.blend)로 옮겼습니다. 두 발의 위치를 그루터기 윗면에 고정하고 발끝이 앞쪽으로 내려오도록 그렸습니다. 목을 기울여도 발은 움직이지 않습니다. [굿스마일컴퍼니의 앉은 자세와 표정](https://www.goodsmile.com/ja/product/1145554/%E3%81%AD%E3%82%93%E3%81%A9%E3%82%8D%E3%81%84%E3%81%A9%2B%E3%81%8F%E3%82%8A%E3%81%BE%E3%82%93%E3%81%98%E3%82%85%E3%81%86)에서 눈의 흰 점과 미간의 주름, 입 안의 형태를 확인했습니다. 안주를 씹다가 캔을 내린 뒤 잠시 숨을 내쉬는 시점은 [쿠리만쥬의 동작 정의](../../../scripts/idle_game/resident_habits/kurimanju.gd)에서 정합니다.

[라멘 전용 모델](../../../../art/characters/kurimanju/solo_3d_v2/ramen.blend)에서 [일반 동작](kurimanju_v1_ramen/action.json)과 [실내 확대 동작](../v2_venue_poses/SOURCE.json)을 함께 만들었습니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[측면 귀와 밤색 무늬](../../../../art/characters/turns/portrait.py)는 사용자가 추가로 제공한 야외 장면을 기준으로 맞췄습니다. 무늬 아래 작은 귀가 보이며, 멈췄을 때는 [앞발](../../../../art/characters/turns/additional.py)을 가슴 쪽으로 올립니다. 엉덩이 곡선을 공통 몸통에 반영했습니다. 옆모습에서 하체만 따로 부풀리던 보정을 없애고 뒤쪽 곡면은 제공된 옆모습을 바탕으로 추정했습니다. Blender에서 기본 메시의 삼각형은 222,956개에서 347,808개로, 측면은 223,928개에서 349,012개로 늘었습니다. 두 메시는 바라보는 방향에 따라 하나씩 그립니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| art/characters/kurimanju/solo_3d_v2/stump.blend | `8c2b10e2e195b4a550ed43d26cb47f17e7995ebd7cac476e70e192ff2e7ac7ab` |
| art/characters/turns/render_stump.py | `7647b85906984a6e4f70a4be4b2efa91e641400e98bbccf068908b087a8068a6` |
| godot/assets/candidates/v2_personal_motion/kurimanju_stump.png | `5decf223ec86e42a84d07c6d374483529534f9932983b528b7719d8943363400` |
| godot/scripts/idle_game/idle_kurimanju_outing.gd | `c13b9cffdb7abfde646e4b9e71169724727504270fdd99c73556a52a69da9022` |
| 사용자 제공 codex-clipboard-BJypct.png | `3219ce7529c371e0c71e78776da73d17bbf5b4a2b6d1a94b4bbb78360db7147e` |
| 사용자 제공 codex-clipboard-gUWj3W.png | `4a54adc98c55f70563bc6be590f863bafddb65d5d6f55b659d5f12d4f700b607` |
| 사용자 제공 codex-clipboard-044HWW.png | `ff9b7140fe38c64c19194d1797884c176472d49e3ceeaa2602a49f9b4c3197f8` |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| 사용자 제공 codex-clipboard-rFQNHm.png | `e72f68bb4f4a22519fab1c97f30f18be99020360e1eb370bc541975216d37d14` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| [264화](https://www.anime-chiikawa.jp/images/episodes/264.jpg) | `150e9687d2001bc154002a9ea7db37523215a12bbc7047c1a16f371fdf31b77c` |
| [338화](https://www.anime-chiikawa.jp/images/episodes/338.jpg) | `d939e4860b8738130b09377228cc4d52e5b3fca66f6e2f629aa909a5031a0f22` |
| godot/assets/candidates/v2_personal_motion/kurimanju.png | `ca29e36fb3e19d2c1aa0b32bf5aff577052ec1057f36ecc02f1e28cf4130e3d4` |
| art/characters/kurimanju/solo_3d_v2/personal.blend | `bd77213d2e487b8d5ea5f9f01743d149eabae988fa93b3709b090afbee2c712e` |
| art/characters/turns/chestnut.py | `5a1fbfdc350838ffad4aef6c493713e1d632b954f4af649f7ed5489bfb50d48a` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/kurimanju/solo_3d_v2/motions.blend | `b1002b6b45aabb9b9fbece6c0ef2b005489f2314a2ffaed531c2c8f0feabf12c` |
| godot/assets/candidates/kurimanju_toon_v2/walk.res | `640750718a75a8ee596c7ebf16dbaba4922b653b7479d597cbbb4883b6dab4f5` |
| godot/assets/candidates/kurimanju_toon_v2/index.json | `9b24c66c3a175806984eee1d3bf446df59384c04b5df02b4f521a23101e441d5` |
| art/characters/kurimanju/solo_3d_v2/ramen.blend | `ff0db227ed261d79ae6c437f54f99434d9231ba61495b1f8c8eb73955f7ec691` |
| art/characters/turns/additional.py | `eb94644b4b2746e2f0f899c67dc2fb03172121d51c73802cd2c882e6bdcec712` |
| art/characters/turns/portrait.py | `5782aa3ee87439ba47402edb3d66e8b207d79f4003ca5b9b940958dfe90f97db` |
| art/characters/turns/gait.py | `34134ef85c66af79e85e46b1c8bcc3c816291a50fec8501787df9fb155a55c48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [굿스마일컴퍼니의 쿠리만쥬 표정](https://www.goodsmile.com/ja/product/1145554/%E3%81%AD%E3%82%93%E3%81%A9%E3%82%8D%E3%81%84%E3%81%A9%2B%E3%81%8F%E3%82%8A%E3%81%BE%E3%82%93%E3%81%98%E3%82%85%E3%81%86) | `80c65355a6bfef2f7442b49e550358a9e6124b24f0a96e516315cb866d00ae36` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 쿠리만쥬 | `3e42b671864115c68c470bbb355ed1fe32c9532f4261a6f3fded54cd644f3ab6` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_kuri.webp | `ea425b9edb70ccfdbd082f9535b0c98b2a11bc228f5886bb791b0a82d3cea20f` |
| [TV 369](https://www.anime-chiikawa.jp/images/episodes/369.jpg) | `fceec9ade8a8090d24a5892595603d698f008897e3f1746ea377fc192d933fc3` |
| [TV 338](https://abema.tv/video/episode/19-181_s2_p338) | `42e0ed084b5d9cf5e6b77c09cab4ee7ff810ebc830b50d870e646e12bf51b045` |
