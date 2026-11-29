# 주거 문턱 확대 후보

내장 ImageGen에서 독자적인 집과 동굴 외관이 담긴 `source.png`를 생성했다. 원본은 1536×1024이며 기존 시설 시안의 문·동굴 입구가 주민 표시 폭보다 좁았던 문제를 보완했다. 원본의 SHA-256은 `7f297360f4ed79dc5eda2781053aa27108d426c703281e2048e55501ae30b1a0`이다.

| 파일 | 원본 자르기 | 표시 크기 | 문턱 피벗 | SHA-256 |
| --- | --- | --- | --- | --- |
| `home.png` | (6,158)–(729,864) | 152×148 | (76,145) | `da7faac7559f3f420e60f830b302313f2624cb3f6577fd59cbf0d4cb74ffc09a` |
| `cave_home.png` | (761,174)–(1524,864) | 156×141 | (78,138) | `d0da6f7cc4cf4093103effb01d878f80f7d27c02a199c34bd7069efdabf86e41` |

분할 후 알파 24 미만의 가장자리 잔여색을 투명화하고 Lanczos로 한 번 축소했다. 원본은 그대로 보존한다. 두 파일은 로컬 미승인 후보다.

## 생성 입력

A TWO-ASSET sprite strip for an ORIGINAL cozy overhead-oblique village game, plain genuine transparent around the art. Two isolated building facades in a single row equally separated, all complete with generous gaps; no labels. The art direction is warm gouache and crisp fine dark toasted brown outlines. Left: pale plaster rounded cottage with warm terracotta low curved roof, one huge teal wooden arched double door, no windows on either side, roofing above and very narrow side walls. The DECISIVELY OVERSIZED TEAL DOOR occupies at least 60% of the total width and 65% of the total height, measured from floor to arch tip. Right: low slate-blue and gray rough stone cave home with an extremely wide and tall amber-brown lit opening, at least 63% of total width and 70% of full height; warm shaded ground visible inside and a narrow natural rock rim. BOTH have wide entryways nearly as large as whole buildings, a fully visible front threshold and tightly packed wall decoration. Buildings only. Neither backdrop nor scenery. No characters, no footprints, no grass, no props on ground, no type, no existing visual IP. Game asset 3:2 landscape.
