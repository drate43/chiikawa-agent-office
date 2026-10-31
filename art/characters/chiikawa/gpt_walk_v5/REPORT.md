# 치이카와 정면 걷기: 다중 원작 참고 한 장 시험

2026-10-26. 치이카와 한 명, 정면(S) 걷기 한 프레임만 시험했습니다. 이미지 생성 호출에서 최대 5장을 입력할 수 있어 외형 자료 2장과 움직임 화면 3장을 역할별로 지정했습니다.

| 입력 | SHA-256 | 사용 범위 |
| --- | --- | --- |
| `references/local/chiikawa/front_official.png` ([애니메이션 공식 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)) | `cf4f830525e8efe61c78d56dbcd15ec8edc3e094f206e2166897855c1fddd0d6` | 얼굴·귀·색·선의 기준 |
| `/private/tmp/chiikawa_walk_v4/fuji_front_crop.png` ([Fuji TV 공식 상품](https://eshop.fujitv.co.jp/c/g_anime/B007088/31335)에서 만든 작업용 크롭) | `fbd5d8fa04ec12f0df3e515f33dc9860489edc69bf9bcc0b74c5f9d42b4c3883` | 몸과 두 발의 상대 크기 |
| `/private/tmp/chiikawa-solo-walk-contact.png` | `3754119e384e949b43c68c0c8b9a97e0ecf1b29bc0162b3b08b9af5b871ccb9c` | 정면 발 교대 화면. 원 게시처를 확인하지 못해 공식 자료로 분류하지 않음 |
| `/private/tmp/chiikawa-rotation-frame24.png` | `feda39cacb583167ad413285c0489d969d177713b235c51a5eb319663229bd7b` | 한 발 접지 화면. 원 게시처 확인 전까지 참고용 |
| `/private/tmp/chiikawa-rotation-frame25.png` | `a6f4bbd0f0edd9e146762eef1a4a3b7d93d7fb2501c984aa764bcac62434bae1` | 반대 발 접지 화면. 원 게시처 확인 전까지 참고용 |

생성 원본 한 장은 `raw/walk_s_multi_reference.png`(1254×1254 RGBA, SHA-256 `afed0c14b1d5061a64af5d50416546e3f9946fefcf9167e7f6979a8aa6f6fd85`)입니다. 뷰어에는 이 원본을 그대로 표시했습니다. 생성 프롬프트는 첫 두 장에 캐릭터 외형과 짧은 발 비율, 뒤 세 장에 좌우 발 교대 역할을 지정하고, 정면에서 시청자 왼쪽 발로 지지하는 한 포즈를 요청했습니다.

**판정: 반려.** 두 발이 분리되어 보이는 점은 앞선 단일 정지 자료 시험보다 낫지만, 공식 정면에 비해 외곽선·눈·볼·발이 커지고 몸이 부풀었습니다. 생성 이미지 입력은 모델의 지속 학습이나 원본 픽셀 보존이 아니며, 이번 다중 참고 호출도 고증 합격을 만들지 못했습니다. 128×128 후보 프레임이나 런타임에는 연결하지 않았습니다. 이후 시도에는 출처가 확인된 정면 연속 장면과 원본 픽셀을 보존하는 편집 방법이 필요합니다.
