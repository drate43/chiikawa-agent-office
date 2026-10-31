# 훈련용 밀짚 표적 로컬 후보

2026-10-30에 내장 GPT `image_gen`으로 둥근 밀짚 몸체와 짧은 나무 받침이 있는 훈련 표적 한 종류를 생성했습니다. **게임용 창작(invented) 소품**이며 원작의 특정 괴물이나 세계관 속 생명체를 재현한 것이 아닙니다. 수동 승인·배포 권한·`generated/` 승격을 받지 않은 로컬 PoC 후보입니다.

## 입력과 보존

`interaction_object.gd`의 `TrainingMonster` 분기는 현재 황갈색 원·점눈·웃는 입을 그리고 흔들림과 피격 반동을 적용합니다. 새 그림은 같은 훈련 대상 역할을 담당하도록 점눈과 작은 둥근 입을 갖춘 밀짚 표적으로 만들었습니다. 캐릭터·날카로운 무기·배경은 없습니다. 공식 원작 참고 이미지를 생성 입력으로 사용하지 않았습니다. 스타일은 앞서 검수한 낮은 목재 작업대와 같은 따뜻한 갈색 외곽선·파스텔 색면을 기준으로 삼았습니다.

생성 파일 `/Users/ymkim/.codex/generated_images/01a18a29-e44e-7a82-a294-18a44d18364b/exec-b1915830-33c9-40e4-848b-d6a04855534d.png`를 [source.png](source.png)로 그대로 복사했습니다. [build_preview.gd](build_preview.gd)는 Godot Image의 영역 추출과 Lanczos 축소만 수행하며 원본은 수정하지 않습니다.

| 파일 | 형식·크기 | SHA-256 |
| --- | --- | --- |
| [source.png](source.png) | RGBA 1283×1226 원본 | `65ada5f5ce08125998039c313100a9a26e5f6e4181c02ba5b4b4adb372250a16` |
| [training_target.png](training_target.png) | RGBA 165×197 여백 정리 후보 | `ea6e69031f98f081676367cc66eafa5138d038d233297d039875e3d22078f141` |
| [scale_review.png](scale_review.png) | RGBA 240×120 배율 검수 화면 | `1edcbbeb4ecbbcc584e2877284f43a08ff26a0743963d1d3ecfc03a610607b41` |

## 검수와 인계

원본 알파 범위는 0~255입니다. 알파>0 경계는 `(169,23)–(1077,1154)`이며 옅은 주변 픽셀이 있습니다. 알파>10 실물 경계는 `(236,129)–(1048,1103)`입니다. 6px 여백을 포함한 **source Rect2는 `Rect2(230,123,824,986)`**입니다. 파생 후보는 전체 **`Rect2(0,0,165,197)`**로 사용할 수 있습니다.

추천 표시 크기는 **40×48px**입니다. 요청한 약 46×48px 범위에서 원본 비율을 유지하도록 폭을 정했습니다. 폭 46px가 필요하면 높이 55px로 유지할 수 있습니다. [검수 화면](scale_review.png)은 왼쪽이 40×48px 실제 표시 크기이고 오른쪽이 최근접 2배 확대입니다. 작은 검은 점눈 두 개와 둥근 입이 구별되고, 짧은 나무 받침이 보여 훈련용 물체로 읽힙니다. 원본의 밀짚 획은 다소 많으나 실제 배율에서는 밝은 황갈색 덩어리로 정리됩니다. 외곽선·받침이 잘리지 않았고 배경은 투명합니다.

`godot --headless --path godot --script res://assets/candidates/village_training_target_20261030/build_preview.gd`가 종료 코드 0으로 후보와 비교 화면을 저장했습니다. 환경의 로그 쓰기·macOS 인증서 경고는 있었지만 저장 assert는 통과했습니다. 런타임 연결·피격·숨김·재등장 주기의 게임 내 검증은 후속 구현 범위입니다. 공유 문서와 런타임 코드는 수정하지 않았습니다.

## 생성 프롬프트

```text
Use case: stylized-concept. Asset type: ONE isolated 2D Godot village training target prop, transparent PNG, displayed at just 46 by 48 pixels. A round squat pale ochre straw practice dummy mounted on a VERY SHORT wooden post and small rounded rectangular wooden foot. It is an inanimate training object, not an animal or monster. Body is one softly irregular round bale of straw, compact and nearly circular. On the front only two tiny black dot eyes and one tiny circular black open mouth painted on the straw surface, no nose, no cheeks. A few sparse short curved ochre strokes suggest straw; use very low texture density. Slight high front view shows a little top of the small wooden foot, no dramatic perspective. Warm muted brown thin simple hand-drawn outlines, large flat pale golden tan pastel color surfaces, restrained minimal cel shading, soft friendly Japanese storybook anime game prop. No limbs, ears, hair, horns, teeth, weapons, spikes, loose flying straw, readable text, signage, characters or additional props. The short wooden mount makes it visibly an inert practice target rather than a living creature. Single centered complete silhouette with generous clear margin. Entire object about as wide as tall. Genuine transparent background, no background color, no ground, no cast ground shadow, no environment, no border, no watermark. Invented local game-use practice object, not a recreation of any canonical creature or scene.
```
