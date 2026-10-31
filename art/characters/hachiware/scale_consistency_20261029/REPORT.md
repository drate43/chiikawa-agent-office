# hachiware 동작 크기 검수

초기 정면 런타임 머리 폭을 기준(77px)으로 각 클립 전체에 하나의 균일 배율을 적용했습니다. 128px 원본 시트는 변경하지 않았습니다. 머리 폭은 귀와 소품을 제외한 y=35~70 불투명 윤곽 폭의 프레임 중앙값입니다. 보수 치이카와는 자루가 겹쳐 y=35~60을 사용합니다. display_scale = 목표 폭 / 원본 머리 폭입니다. 수면은 웅크린 자세를 유지하며 별도 배율을 적용하지 않았습니다.

[원본 전체 프레임](source_contact.png) · [이전 표시](before.png) · [보정 표시](after.png). 이 이미지는 정적 합성이며 실제 GUI 재생 검수를 대체하지 않습니다. 초기 이전 배율 1.0000을 기준으로 비교했습니다.

| 클립 | 머리 폭(px) | 전 배율 | 후 배율 | 원본 SHA-256 |
| --- | ---: | ---: | ---: | --- |
| context_sleeping | 79 | 1.0000 | 1.0000 (수면 유지) | `7e687c000b3311d6a0a1175617345cf4f6f4424655083e888186a616f607c3ce` |
| codex_surprised | 83 | 1.0000 | 0.9277 | `87e2dd9f8383b2fe03e9562dd46d215bbf83be2712513e2864f6fd64e0f02261` |
| codex_disappointed | 83 | 1.0000 | 0.9277 | `87e2dd9f8383b2fe03e9562dd46d215bbf83be2712513e2864f6fd64e0f02261` |
| codex_idle | 83 | 1.0000 | 0.9277 | `e65c4b86b14584d9b9329563ec52b2546ca234ad85e64956d9d756ed21b0a85d` |
| grass_pull | 78 | 1.0000 | 0.9872 | `6def299d0918c352444d5d54ca04208e9261280752ba9e7850ae700b72ed0b6c` |
| studying | 76 | 1.0000 | 1.0132 | `d7875c9398b6fd15e605090edf0d8bb91ebc1916a9790e3a1a67f9ca45bcd870` |
| eating | 74 | 1.0000 | 1.0405 | `3d10efced4e2ef2ddc596dd18783b1cfbc7b5fe154849b2a1c0b12defe91a2d2` |
| resting | 76 | 1.0000 | 1.0132 | `44dfecc596fb1863e45a2a6feb3a4489e78a6bf2e8fb085d3698b0a20671d5f9` |
| receive_reward | 70.5 | 1.0000 | 1.0922 | `8a84f7e32621c3a07da329787b72401bcc0ae8d18a064d388598d827ed6cdbe4` |
| idle | 81 | 1.0000 | 0.9506 | `ce6c035e1c7c81133f641e006dacad8863541e92b1cb4d0d7a2a666b301f1f6d` |
| gathering | 77 | 1.0000 | 1.0000 | `3c418d53ea3915c2bfc9bc98651d750d6244d87bc34d14a8b8db69b544bd6fe1` |
| qualification_exam | 78 | 1.0000 | 0.9872 | `f3d91e20e09ab9c02ed226d0450a4c44e6b922d8be7a20f41166a6085d0286b8` |
| waiting | 78 | 1.0000 | 0.9872 | `75febe22fb2a5a460b67d47db191255daa318177bb6475ef352ff4d469450f06` |
| celebrating | 79 | 1.0000 | 0.9747 | `4cf8be60f5bc02ca9c6626717e19a8d06b577491ca034978c82ea242340f347d` |
| surprised | 79 | 1.0000 | 0.9747 | `36798e092dc58e910442f340bb8b7dca66b3b673bdfad51f2b5bf070b7e21de6` |
| disappointed | 80.5 | 1.0000 | 0.9565 | `64a10c91fa27b54ce0ebc87edcb6218ad7ca5d8c039a829b07b820b37805415e` |
| hunting | 73.5 | 1.0000 | 1.0476 | `8c87648c430a03592a3aef8dd037ff35297a17e6b7a7ada320a234db8b5301ea` |
| hachiware_unique_02 | 80 | 1.0000 | 0.9625 | `6b89b7cd84c7229d442d32fe73e32498108ddc881e21f0552f030733ebab85f9` |
| hachiware_unique_03 | 79 | 1.0000 | 0.9747 | `4cf8be60f5bc02ca9c6626717e19a8d06b577491ca034978c82ea242340f347d` |
| sticker_work | 76 | 1.0000 | 1.0132 | `d7875c9398b6fd15e605090edf0d8bb91ebc1916a9790e3a1a67f9ca45bcd870` |
| grass_pull_hard | 78 | 1.0000 | 0.9872 | `6def299d0918c352444d5d54ca04208e9261280752ba9e7850ae700b72ed0b6c` |
| hachiware_unique_01 | 78 | 1.0000 | 0.9872 | `6def299d0918c352444d5d54ca04208e9261280752ba9e7850ae700b72ed0b6c` |

각 클립의 시트 경로와 해시는 action.json에 있으며 동일 원본을 사용하는 별칭도 각각 표시했습니다. 활동 그림의 자세·소품·애니메이션 자체의 차이는 크기 보정으로 수정하지 않습니다.
