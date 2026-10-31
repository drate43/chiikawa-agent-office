# 회색 모브 주민 정면·걷기 첫 프레임 후보

2026-10-26. GPT 내장 이미지 생성으로 한 주민의 정면 기본 포즈와 S 걷기 첫 프레임을 제작했습니다. **검수 후보이며 게임 런타임·승인 에셋에는 연결하지 않았습니다.**

## 참고와 한계

- [애니메이션 140화 방송사 공개 스틸](https://mezamashi.media/articles/gallery/14095): 회청색 군중의 둥근 몸통과 작은 귀를 확인했습니다. 주로 후면이므로 정면 얼굴이나 걷는 발 자세의 증거가 아닙니다.
- 사용자가 제공한 모브·파자마 파티즈 장면: 회색 얼굴 영역과 둥근 실루엣을 비교했습니다. 의상을 일반 모브의 고유 외형으로 옮기지 않았습니다. 해당 이미지의 원 게시처는 확인하지 못했습니다.
- 기존 게임 후보 `resident_mouse_v3.png`: 게임 표시 크기만 비교했습니다. 기존 후보의 눈·입·홍조·흰 배는 새 후보에 복사하지 않았습니다.
- 이번 검색에서는 **같은 회색 모브 한 명**의 정면·측면·후면 공식 전신 자료를 모두 확보하지 못했습니다. 따라서 작은 둥근 귀를 선택한 정면은 게임용 추정이며 원작 고증 합격으로 표시하지 않습니다.

## 파일과 검증

| 파일 | SHA-256 | 결과 |
| --- | --- | --- |
| [`master/front.png`](master/front.png) · [`animations/idle/idle_s_00.png`](animations/idle/idle_s_00.png) | `9799bb4eb3332dce77212c1a04c2e668824de54493d693c6c759796937c3440f` | 128×128 RGBA, 불투명 영역 대략 `(41,56)–(85,110)`, 알파 경계 잘림 없음. 외형은 고증 보류. |
| [`animations/walk/walk_s_00.png`](animations/walk/walk_s_00.png) | `afce37672d272eef5f1f05b962a0fdd98ed6fcc1db560057bbcb75fa97332c06` | 128×128 RGBA, 발 기준선 일치. 55px 표시에서 보폭이 거의 구별되지 않아 **보행 프레임 불합격**. |
| [`previews/idle_walk_compare.png`](previews/idle_walk_compare.png) | `605c648aa6988aeaf99370074b443e4042f9dd323d1d85d4fc6f8a6aab7bad33` | 두 프레임의 실제 게임 크기 ×4 비교. |

생성 원본은 `art/characters/residents/gray_mob_gpt_v1/`의 `mob_front_idle_source.png` (`8280e97d45f1eb7a22310e7bf447d3694e857146a972ece7910f5352ad944966`), `mob_walk_s_00_source.png` (`f08fbcfdd5756ce857df8f4420a01d091cad1904c5b5d3eed99b1ac46b775282`)에 보존했습니다. 첫 걷기 실패 시안도 `mob_walk_s_00_trial1_source.png`에 별도 보존했습니다. 원본은 수정하지 않았으며, 동일 크기·크롭 `(330,370)–(930,1100)`에서 128px 프레임으로 축소하고 알파 16/255 이하의 생성 잡음만 제거했습니다. 두 결과의 알파 경계는 `(40,55)–(87,112)`이고 발 기준선은 `y=112`입니다.

자동 검사: Godot 4.7.2의 `Image.load()`로 두 PNG 로딩·RGBA·크기·알파를 확인했습니다. 시각 검사: 팔·다리 두 개와 얼굴 무표시는 확인했지만, 걷기 포즈의 식별성과 공식 외형 일치는 통과하지 못했습니다. 같은 보폭 문제가 최초 생성과 부분 수정에서 두 번 나타나 추가 자동 생성을 중단했습니다. 나머지 프레임 1~3 및 8방향 제작은 진행하지 않았습니다. [`manifest.json`](manifest.json)은 후보 상태와 미지원 방향을 기록합니다.

[`sprite_frames.tres`](sprite_frames.tres)는 Godot에서 `idle_S`와 **불합격 검토용** `walk_S_candidate`를 각각 한 프레임으로 로드하는 후보 리소스입니다. 실제 보행 애니메이션이나 게임 NPC에는 연결하지 않았습니다. Headless 로딩과 기존 `test_resident_mouse_poc.gd`가 통과했습니다. GUI 미리보기는 실행을 시도했으나 창 프로세스가 캡처 단계까지 진행하지 않아 `NOT_TESTED`입니다.

## 2026-10-26 보행 자세 재시도

- 기존 정면 원본을 이미지 정체성 기준으로 두고, 별도로 만든 도식에서 양발이 좌우로 벌어진 자세만 참고하도록 GPT 이미지 생성을 한 번 실행했습니다. 도식은 원작 자료가 아닌 게임용 자세 안내입니다. 출력 원본은 [`mob_walk_s_poseguide_rejected_source.png`](../../../../art/characters/residents/gray_mob_gpt_v1/mob_walk_s_poseguide_rejected_source.png)에 그대로 보존했으며 SHA-256은 `6ca7def1795ae57b854166237174779252fb5edd1c3bef3aa86b51f6aca9361c`입니다.
- [55px 높이 비교](previews/poseguide_rejected_55px_compare.png)에서 발이 벌어졌지만 한쪽이 앞으로 나가는 보행 동작으로 읽히지 않았습니다. 귀와 몸통의 비율도 기준 이미지에서 달라졌습니다. **불합격**으로 두고 Sprite Studio에 반입하거나 런타임에 연결하지 않았습니다.
- `art/sprite_studio/animations/walk.json`의 완성 조건을 4프레임으로 맞췄습니다. 기존 프레임 0만 든 배치는 누락된 1~3번 프레임 때문에 기술 검사도 실패합니다. 다음 시도는 같은 전체 그림 재생성 방식 대신, 실제 발 교대가 보이는 같은 각도의 동작 자료 또는 원본 픽셀을 보존할 수 있는 편집 방식이 필요합니다.
