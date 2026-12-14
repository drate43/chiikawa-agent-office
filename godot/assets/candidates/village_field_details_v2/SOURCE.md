# V2 마을 소품과 풀밭

현재 마을에서는 [초목](../v2_nature_models/SOURCE.json)과 [생활 소품](../v2_object_models/SOURCE.json), [주민 자리](../v2_building_models/SOURCE.json)를 Blender로 렌더링한 그림을 씁니다. 아래는 이전 그림과 제작 근거입니다.

이 폴더에는 V2용으로 직접 그린 미승인 SVG 후보가 있습니다. [64화의 풀 자루](https://www.anime-chiikawa.jp/images/episodes/064.jpg), [278화의 초지](https://www.anime-chiikawa.jp/images/episodes/278.jpg), [338화의 나무와 그루터기](https://www.anime-chiikawa.jp/images/episodes/338.jpg)를 참고했습니다. 공식 이미지를 게임에 넣지 않았습니다.

빨랫줄, 화분과 물뿌리개, 소풍 자리, 그루터기의 구멍과 버섯, 꽃밭과 부들은 장소를 구분하기 위해 각색했습니다. 배치와 색조는 [지면 소품 모듈](../../../scripts/idle_game/idle_field_details.gd)에서 관리합니다. 이 지면 장식에는 상호작용과 충돌 판정이 없습니다.

주민의 책과 수건, 책 더미, 파르페, 찻잔, 방석은 생활 습관을 표현한 게임용 소품입니다. 이 다섯 자리는 [추가 주민 설정](../../../data/idle_game/roster_additions.json)의 위치와 크기를 따르며 소품을 놓거나 경로를 찾을 때 공간을 확보합니다.

| 그림 | SHA-256 |
| --- | --- |
| [bank.svg](bank.svg) | `0c18f68ba8af3961c429dc0f7744b872408e6e871264b3dce7d84a92906238e8` |
| [bed.svg](bed.svg) | `17eddb9e49521c1fc83ac7043b30ac0442e80eb547697c077e3de98554002abe` |
| [bundle.svg](bundle.svg) | `b4b2fed7c5f31db70b70270b9d214857f53a42ed81fc04c06aa137d1d6802d82` |
| [clover.svg](clover.svg) | `1431799bf3664318293ce87ba857b781fd5d7858539ab1b60f39c1effc148220` |
| [garden.svg](garden.svg) | `7826ec5904a095f189ebe8d24ffbdc092ca01c4b480ee3562589dbf827ad58c6` |
| [hollow.svg](hollow.svg) | `91f1ae6cc1119c38a564bd1c482a33f9326785d56ae5e2aef8fd775382dbd3f8` |
| [linen.svg](linen.svg) | `6819cd3a9a8f354b59d26f19cfda236d5531a6afd8169d5f8840aef808af8bcb` |
| [rockrose.svg](rockrose.svg) | `c4582a3ca1c7d52f32faee4b0d1d776be5bc157fdca7806130d1b1ff09a8ae76` |
| [tea.svg](tea.svg) | `74e109234b4b549c5da25b5277039b333149b59d1ae71b9f2063ad89b894a7e1` |
| [wash.svg](wash.svg) | `484b9ff68006988681c5565804aca4f5b82b72e91ea19c70f20b1beef91a9a6b` |
| [spot_kani.svg](spot_kani.svg) | `d613335324b72fd3e285a1d0bfa42e9f735a34f5e51a0fbf46ea699be561166e` |
| [spot_kurimanju.svg](spot_kurimanju.svg) | `e3dfaea71ca42caa459d9f8e7823dd88f84540cb3408150cd553dfcfe6f4d318` |
| [spot_momonga.svg](spot_momonga.svg) | `dae08831141850c550d41722c34a3dbebf910f942b292177aa301284a8f953af` |
| [spot_rakko.svg](spot_rakko.svg) | `d24c33767e5f2c526e7bb8b980994e29b1303aeece9d394e04411654860f2277` |
| [spot_shisa.svg](spot_shisa.svg) | `5b6ccb8aeefa0478a08893cfe1f9f4e888cccbe4b683a46c8c0810f89f9c4a99` |
