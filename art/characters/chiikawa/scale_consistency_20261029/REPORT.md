# chiikawa 동작 크기 검수

초기 정면 런타임 머리 폭을 기준(74px)으로 각 클립 전체에 하나의 균일 배율을 적용했습니다. 128px 원본 시트는 변경하지 않았습니다. 머리 폭은 귀와 소품을 제외한 y=35~70 불투명 윤곽 폭의 프레임 중앙값입니다. 보수 치이카와는 자루가 겹쳐 y=35~60을 사용합니다. display_scale = 목표 폭 / 원본 머리 폭입니다. 치이카와 수면은 x=12~86, y=35~70의 머리 폭 68px을 정면 기준 74px에 맞춰 균일 배율을 적용했고, 웅크린 몸 비율은 유지했습니다.

[원본 전체 프레임](source_contact.png) · [이전 표시](before.png) · [보정 표시](after.png). 이 이미지는 정적 합성이며 실제 GUI 재생 검수를 대체하지 않습니다. 초기 이전 배율 0.7857을 기준으로 비교했습니다.

| 클립 | 머리 폭(px) | 전 배율 | 후 배율 | 원본 SHA-256 |
| --- | ---: | ---: | ---: | --- |
| context_sleeping | 68 | 0.7857 | 1.0882 (균일 배율) | `d9923ec4dd89fbc54a54fc7ef1cc27c0a59f6352aed8907139dbcd9ec8b7d0a2` |
| codex_surprised | 79 | 0.7857 | 0.9367 | `4df7ecdc3840c35914a8d58f7fab97daddc9c55b140fb51b0ba7d08c7fcf7901` |
| codex_disappointed | 79 | 0.7857 | 0.9367 | `4df7ecdc3840c35914a8d58f7fab97daddc9c55b140fb51b0ba7d08c7fcf7901` |
| codex_idle | 80 | 0.7857 | 0.9250 | `a742b1f4e453d8144cd34080538ab682cf24d18351aab3092b61bad7c6043baa` |
| grass_pull | 109.5 | 0.7857 | 0.6758 | `2370805f3d5f7225051e26dd2d39ff84fc4549e5d0d3b8ba07f76d5a32c4bb6f` |
| gathering | 103 | 0.7857 | 0.7184 | `a2359d09e1dcc73ef042a2c21216078be7c415a90cf52e7a9ca4cd3e9f1e7584` |
| studying | 100 | 0.7857 | 0.7400 | `cdcca9ab39790c0255e7a86ed50a989339f21a5506bb7008bc95fd8932d45ce3` |
| qualification_exam | 102 | 0.7857 | 0.7255 | `8a19dbd25357f2564388f9721853c1bac95ddf817ccc4b6de8e4b5cd9634cb9a` |
| eating | 93 | 0.7857 | 0.7957 | `17d0e5c60b846700f81c73a921797a289033819b97d6d28bc1ef61fcf26840cd` |
| receive_reward | 95 | 0.7857 | 0.7789 | `ef128657666f30ea371346025bc5ee12df5689ee756c81fcc931d23c5fe41897` |
| celebrating | 99 | 0.7857 | 0.7475 | `d08295ebd91f0f85a6ff5bb4ab7d66b292e557adcf7449207ea89f587cc50962` |
| resting | 99.5 | 0.7857 | 0.7437 | `d778b782c4f203746e70816df1a247263509003b14460876a9175fadfdfca068` |
| idle | 99 | 0.7857 | 0.7475 | `24c0f98720115a86362defbc617d2cb9062fb115d8930596a4ec0a18061fb686` |
| waiting | 96.5 | 0.7857 | 0.7668 | `edecfd995f4dadd7807f4102cb5f040774d97b10b6bd0f8649e0707235561c32` |
| surprised | 99 | 0.7857 | 0.7475 | `1d2fab74b86cb1b5d8817f3172f07c9f4a265caa5dc6246b4f83b1b35dc44ed0` |
| disappointed | 99 | 0.7857 | 0.7475 | `85fc5e60ba69d5a6e9974191e524a395013835b8c1df22cc34aff4ffeb2d4cb8` |
| hunting | 94.5 | 0.7857 | 0.7831 | `24fbe5b7fbbbfc60e3d868d14e655e8ba840074c7180278766c3ec32ebd5052b` |
| chiikawa_unique_02 | 99 | 0.7857 | 0.7475 | `85fc5e60ba69d5a6e9974191e524a395013835b8c1df22cc34aff4ffeb2d4cb8` |
| chiikawa_unique_03 | 99 | 0.7857 | 0.7475 | `21a836fa457e7a50bb9ddd8b535a16eef0975e6d455e8bf78131e9cc1fef493e` |
| sticker_work | 79.5 | 0.7857 | 0.9308 | `9ce5be96e6b66b91fa5ba640c4460932044329c8e2982b3096bf4190112d6c07` |
| grass_pull_hard | 109.5 | 0.7857 | 0.6758 | `2370805f3d5f7225051e26dd2d39ff84fc4549e5d0d3b8ba07f76d5a32c4bb6f` |
| chiikawa_unique_01 | 109.5 | 0.7857 | 0.6758 | `2370805f3d5f7225051e26dd2d39ff84fc4549e5d0d3b8ba07f76d5a32c4bb6f` |

각 클립의 시트 경로와 해시는 action.json에 있으며 동일 원본을 사용하는 별칭도 각각 표시했습니다. 활동 그림의 자세·소품·애니메이션 자체의 차이는 크기 보정으로 수정하지 않습니다.
