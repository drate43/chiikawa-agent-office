# 시사 카툰 렌더 후보

[Blender 동작 파일](../../../../art/characters/shisa/solo_3d_v2/motions.blend)의 타임라인에서 동작별 마커를 확인할 수 있습니다. [클립 목록](index.json)에서 각 시트의 해시와 재생 속도를 추적합니다. [제작 근거](../../../../docs/IDLE_MVP_TEMP_ASSETS.md)에 따라 제공된 모델을 수정했습니다. 공개 그림은 외형 비교용입니다. 옆·뒷면과 박자, 손짓은 게임용으로 재구성했으며 배포 미승인 상태입니다.

[개인 동작 원본](../../../../art/characters/shisa/solo_3d_v2/personal.blend)과 [개인 동작 시트](../v2_personal_motion/SOURCE.json)를 연결했습니다. 재생 순서와 노출 시간은 [주민 몸짓 목록](../../../scripts/idle_game/idle_resident_habit_catalog.gd)에서 관리합니다.

사용자가 제공한 정면 그림에서 눈썹 안쪽이 짧게 말리고 바깥쪽이 뾰족하게 뻗는 모양을 확인했습니다. [눈썹 모델](../../../../art/characters/turns/shisa_profile.py)의 아래쪽 곡선이 눈 위에 닿게 했습니다. [얼굴을 그리는 코드](../../../../art/characters/turns/portrait.py)는 정면과 측면에 같은 곡선을 사용합니다. [정면 확대](../../../../docs/evidence/v2_turns_20261214/shisa-brows.png)에서 모양을 확인할 수 있습니다.

[원작의 뒷모습](https://x.com/ngnchiikawa/status/1539887508976050176), [앉은 모습](https://x.com/ngnchiikawa/status/1542775065673998336), [비스듬히 돌아선 모습](https://x.com/ngnchiikawa/status/1548603831423971329)을 기준으로 머리에서 등까지 이어지는 윤곽과 꼬리 위치를 잡았습니다. [공식 인형의 네 번째 사진](https://chiikawamarket.jp/products/4582662919914)과 [마루푸와 인형의 두 번째 사진](https://chiikawamarket.jp/collections/marupuwa-series/products/4571609380405)에서도 귀와 갈기의 위치를 대조했습니다. [뒤에서 본 모델](../../../../docs/evidence/v2_turns_20261214/shisa-back.png)은 양쪽 귀 아래로 갈기가 세 갈래씩 보이고 등 아래 가운데에 짧은 주황색 꼬리가 남습니다.

[TV 예고편 22초의 옆모습](../../../../docs/evidence/cast-broadcast-profiles/REFERENCE.md)을 참고해 가까운 귀의 접힌 선을 살렸습니다. 걸을 때 팔을 내미는 거리와 잠들 때 어깨를 돌려 앞발을 모으는 자세는 게임용으로 정했습니다. 옆을 보는 토벌 자세에도 보행과 같은 눈과 입을 사용하고, 손을 들 때 손목이 뒤집히지 않도록 팔이 향하는 방향을 앞쪽으로 고정했습니다. 책장을 넘길 때에는 손목이 표지 끝에 닿도록 손끝의 이동 거리를 줄였습니다.

[표정과 상황별 참고 장면](../../../../docs/V2_RESIDENT_EXPRESSION_REFERENCES.md#v2에서-상황별로-바뀌는-표정)에서 관찰한 특징과 게임 연출을 구분했습니다.

[여덟 주민의 옆모습](../../../../docs/ROADMAP.md#여덟-주민의-옆모습)에서 사용자가 제공한 그림의 적용 범위와 마을 보행을 확인할 수 있습니다.

| 파일 또는 검수 자료 | SHA-256 |
| --- | --- |
| 사용자 제공 codex-clipboard-7bqneE.png | `675ec594ee311944f7286f1a03b6dcd09b85012a2a548f688d5214c24bc34148` |
| art/characters/turns/expressions.py | `31d7ffabdc639a4b7e04c522298944d9b15a835e8b10a11df1f2ba2bcc158a9f` |
| [264화](https://www.anime-chiikawa.jp/images/episodes/264.jpg) | `150e9687d2001bc154002a9ea7db37523215a12bbc7047c1a16f371fdf31b77c` |
| art/source/cast-broadcast-front-side.blend | `85b0ca2ce331059ea5790a5d4939cd794304d7ce646151d92b9f155e3ceec53e` |
| art/characters/shisa/solo_3d_v2/motions.blend | `ba4a84f82d86b05c7dff9ab8ce6583047c0f043195eea6d5bbb2f147ab4f6f28` |
| godot/assets/candidates/shisa_toon_v2/walk.res | `3bacb758bbecab19fe9182a40278aa2fa27de6d92118a9983d108a9f9dd83dc6` |
| godot/assets/candidates/shisa_toon_v2/index.json | `748e4bdfcb98bb3de5b88e66c77629720291dcbafcc7b4edfd7b6dd70d1ed2f5` |
| art/characters/turns/additional.py | `fb08efa139666ec5abd880bd33cc5ac9f12c4db997da84f50693f6fe0a65f851` |
| art/characters/turns/portrait.py | `33e50cb77af326aadfeddb3b8bac5dad9dde9540a92676e1fde467c9b5ebab2b` |
| art/characters/turns/gait.py | `827a8f693ce60dca148d47aa9113eef6f3cdc9bfe1ac9c53f8782e48db79cc48` |
| art/characters/turns/paws.py | `c8d796db21172ffd28ca24835d009ff6984496b16b7949aa4f5f73c7f45f07b8` |
| art/characters/turns/pack_toon.gd | `9e445808b94b785790123d76e5429837dfd21586682308f93ea35f29ee28e5b6` |
| [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) 시사 | `bc403544680e380dcd474cdca92a6f1577e0b10ab2cab08645fb169c49ce6226` |
| [극장판 캐릭터 소개](https://chiikawa.toho-movie.jp/atm/characters.html) ch_shisa.webp | `5675ce7ca789f8fe1ded9a32bc3bbe895612fa49d38266d23936a7c514b30d30` |
| [TV 측면 비교판과 시간대](../../../../docs/evidence/cast-broadcast-profiles/REFERENCE.md) | `eabb0d885cc9c47783589716bda9041825b8774b6d459fdb3b8557859830ed21` |
| art/characters/turns/shisa_profile.py | `029ef19f3e8aabd1a088aa6bc2f98e437e9de9050aafa70b3ce6cf20bdeb8d67` |
| 사용자 제공 정면 참고 그림 `codex-clipboard-4XshUF.png` | `2e0dcaa914340cd83d87a4fe00db463aec3918e2f8ca3dab988917b2b95a5354` |
| 사용자 제공 기본 눈썹 그림 `codex-clipboard-lcPcPV.png` | `1f5436320e53506cc0e91d70c8e9289ab8de6fe13926786d4533de9ad575543f` |
| art/characters/shisa/solo_3d_v2/personal.blend | `cd30cbbc65b4e75264c7412f5895d292c74c4b23ab5e784a811c2c85a9510491` |
| godot/assets/candidates/v2_personal_motion/shisa.png | `78006db89ed46801bff966f920cd38b8feccaac0da7d88cb4c979bcd0829232e` |
| art/characters/turns/details.py | `31be6d5d4543276f92d205d8bb465be6516abc508032a63550bd8f2dd76d8bfa` |
