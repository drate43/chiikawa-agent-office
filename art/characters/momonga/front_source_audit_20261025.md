# 모몽가 정면 출처 및 로컬 후보 점검

- 정면 픽셀 출처: [치이카와 애니메이션 공식 캐릭터 페이지](https://www.anime-chiikawa.jp/chara.html)의 [공식 아틀라스](https://www.anime-chiikawa.jp/images/characters/img_charapage.png). 보존한 원본은 `references/local/chiikawa/source_charapage.png`이고 SHA-256은 `856b8b0e181c4a1c2a826816ed0b19eaad271fb580e76c5b21273885ec0ff07e`입니다.
- 귀 전체 형태 확인: [마루다이 치이카와 공식 라이선스 제품 페이지](https://www.marudai.jp/user/products/special/chiikawa/)의 [모몽가 그림](https://www.marudai.jp/user/products/special/chiikawa/images/chara_img04.png). 로컬 참고 파일은 `references/local/momonga/marudai_chara_img04.png`, SHA-256 `25ad5103567badb0c07876015a55b2b57f5ad3483c85a984ddf982b81b4dc699`입니다. 선색과 표현이 애니메이션 원본과 달라 게임 픽셀의 출처로 섞지 않았습니다.
- 아틀라스의 `(1012,0,1450,400)` 영역을 `references/local/momonga/front_anime_atlas.png`로 잘랐습니다. 크기 438×400, SHA-256 `c04dc33ef3bd056916e4436eed5fc944545420536fc835d3a5d0ed6e0accabb9`입니다. 원본은 수정하지 않았습니다.
- 이 crop의 픽셀만 비례 축소하여 투명 128×128 `godot/assets/candidates/momonga_front_poc/front_reference_S.png`를 만들었습니다. SHA-256 `ad68e53a6ec839668c6f033c9531fdd5d607b55679d2eac5492322ab6acc3a3e`입니다. 합성이나 Gemini 재그림은 하지 않았습니다.
- Godot 검사에서 RGBA8, 128×128, 투명 모서리, 가시 영역 86×82, 발 기준 y=114를 확인했습니다. 기존 세 캐릭터와 1:1로 렌더한 화면은 `docs/images/captures/characters/momonga/momonga-front-compare.png`입니다. 육안으로 얼굴·몸통·두 발·꼬리 구조는 보이며, 몸통이 치이카와보다 작게 보이는 것은 원본 정면 비율과 함께 검토할 필요가 있습니다.
- **미승인 후보입니다.** 아틀라스에서 귀 윗선이 이미지 경계 y=0에 닿으므로 미세한 상단 선의 완전성은 아직 확인할 수 없습니다. 게임 정면 PoC 비교와 별도 방문객 PoC의 그림으로만 사용하며, Live/Orca 캐스트 걷기·대기 그림은 [Codex 미니펫 임시 후보](../../../godot/assets/candidates/codex_minipet_pack/SOURCE.md)를 사용합니다. 걷기 방향·행동 시트나 승인된 릴리스 에셋으로 간주하지 않습니다. Gemini는 공식 원본에 없는 포즈가 필요할 때 별도 후보로 생성·비교하며, 공식 픽셀을 생성 이미지로 대체하지 않습니다.

## Gemini Pro 귀 상단 보정 비교

- [Gemini 웹 대화](https://gemini.google.com/app/2952970a43599b9f)에 공식 애니메이션 crop, 공식 라이선스 그림, 128×128 게임 후보를 첨부하고 귀 상단만 보정하도록 **한 번** 요청했습니다. 웹 화면에 표시된 결과를 PNG로 저장했습니다. `art/characters/momonga/gemini_ear_trial_20261025.png`는 1024×1024 RGBA, SHA-256 `e166275f72b67f4ec54e6f481bd509c4eee0b0f77012f801351661d344e89fef`입니다. Gemini 웹은 Pro 모드였으나 실제 이미지 생성 백엔드의 모델 ID는 확인되지 않았습니다.
- **사용하지 않습니다.** 실제 모서리 알파가 255인 흰 배경이며, 귀 상단 이외에도 외곽선 굵기·눈·입·꼬리 형태가 다시 그려졌습니다. 요청한 국소 픽셀 보정이 아니므로 Godot 후보나 승인 에셋으로 이동하지 않았습니다. 같은 입력으로 자동 재생성하지 않습니다.
