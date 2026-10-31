# 시사 열매 채집 GPT 후보

2026-10-30 사용자 지시에 따라 GPT 이미지 도구로 제작한 로컬 마을 PoC용 미승인 후보입니다. 기존 정면 `shisa_front_poc/official_front_S.png`와 `shisa_v1_field_work/sheet.png`를 참고했습니다. 원작에서 시사의 해당 열매 채집 자세를 확인하지 못했으므로 `invented` 게임 재구성입니다.

처음 생성한 `raw_full_redraw.png`는 캐릭터 비율과 외곽선이 기존 128px 그림보다 달라 기각했습니다. 기존 바구니 프레임의 풀만 붉은 열매로 바꾸는 제한 편집을 다시 요청해 `raw_limited_edit.png`를 얻었습니다. 알파 128 이상 범위를 같은 캐릭터의 기존 프레임 크기 99×86px로 축소하고 발 아래를 맞춘 `gathering_S.png`를 사용했습니다. 신체 구조를 새로 그리는 후처리는 하지 않았습니다.

| 파일 | SHA-256 | 판정 |
| --- | --- | --- |
| `raw_full_redraw.png` | `b12ad3ac13a7e2f7b919804dbf15789bab03f8ac653131d8c08d69f1352f9c21` | 비율·선 차이로 기각 |
| `raw_limited_edit.png` | `7f3b2c9fe1ae6aafdccd2c51ca0561df065101ebbbf486d6d2a864437f73f187` | 원본 보존 |
| `gathering_S.png` | `34fcb13296dc5246c6edbbcb20e8540406691fc7f77a5353b5cca3fa683cd777` | 실제 크기 후보 |
| `sheet.png` | `205cc1bc800b8ed64e75b8333d60203e213bca93ab9a78c5ff45652e7e6e75b5` | 로컬 런타임 연결 |

`comparison_3x.png`에서 기존 바구니 프레임과 열매 프레임의 몸 크기·발 위치·꼬리·귀를 비교했습니다. 기존 같은 캐릭터의 중립 복귀 프레임과 새 열매 키포즈를 4프레임 루프로 구성했습니다. 실제 Godot 비교 화면은 `docs/images/captures/characters/cast/gpt_gathering_20261030/idle_pull_berry.png`입니다. 특정 원작 장면의 공식 재현이나 앱 배포 승인은 아닙니다.
