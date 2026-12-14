# 카니 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/kani/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/kani/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

[책과 앞발](../../../../art/characters/turns/kani_books.py)은 혼자 읽을 때, 서가를 정리할 때, 손님에게 책을 건넬 때 각각 다른 자세를 취합니다. 거래 중인 [책 한 권](kani_v1_offer/book.png)은 마을과 확대 화면에서 같은 시점에 두 손 사이를 오갑니다.

[라멘 전용 모델](../../../../art/characters/kani/solo_3d_v2/ramen.blend)에서 [일반 동작](kani_v1_ramen/action.json)과 [실내 확대 동작](../v2_venue_poses/SOURCE.json)을 함께 만들었습니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| godot/assets/candidates/kani_toon_v2/kani_v1_offer/book.png | `ae7b04448194e62bea0f84fb0d0bd0a91544097a361f5439323e189f1a458c89` |
| [341화](https://www.anime-chiikawa.jp/images/episodes/341.jpg) | `07da7dda3b457c06b050594faf91d0d944099bbec04d44e529d0b07d06061190` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/kani/solo_3d_v2/motions.blend | `8ef001e07b8952a4e6d5bb5f3f4b0332c9ce1c4325c1ab0b14e44049b39609f5` |
| godot/assets/candidates/kani_toon_v2/walk.res | `a4a50a0e832c31bef6d6ff96a818b52b79a781457ee3689cc20b21c28bd6deff` |
| godot/assets/candidates/kani_toon_v2/index.json | `37f064fe48c0a300871d75c1f0e117d9c9ae7f3e3e87d3f3e2464adef4b15e04` |
| art/characters/kani/solo_3d_v2/ramen.blend | `80f7fc677ff0c7c792fe32162543dbf9feed59ee8c86aec1a6e266d3d21c1308` |
| art/characters/turns/additional.py | `fb08efa139666ec5abd880bd33cc5ac9f12c4db997da84f50693f6fe0a65f851` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 후루혼야 | `f5d97bd19357da1bfc98fd2bd2b85b1635ce1a482dd22a18f2a5c9dcef9794ac` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_furuhon.webp | `5f7b3fba86ccadda44663dfba847bbeb9c3b8f0cd8d9eee7afc706a89031b92c` |
| [영화 캐릭터 PV 및 측면 기록](../../../../docs/evidence/cast-broadcast-profiles/FRONT_SIDE.md) | `97ca503654b80efe60c1dd1e35fc564226f166cdbd97b917e928ef1903388f12` |
| [영화 갤러리 9](https://mezamashi.media/articles/gallery/325806?image=9) | `200ca95850b7b6fc96dca806cbb0ffb763abde79c8be5804900ca368998f1355` |
| [TV 342](https://www.anime-chiikawa.jp/images/episodes/342.jpg) | `996e1b73dcad492688dc2c338c021b35a93f0023d1d0df849b92ba07a85c76be` |
