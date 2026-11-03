# 집 실내 바닥 수면 후보 3장 (2026-11-03)

미승인 로컬 후보이고 배포하지 않습니다(`distribution_allowed: false`). `village_interiors_20261103/`(침대 판)을 침대 없이 다시 그린 판입니다. 앞선 폴더와 `room_shell.png`는 수정하지 않았습니다. 그림에 캐릭터·글자가 없고, 런타임이 `context_sleeping` 클립을 바닥 `sleep_spot`에 얹습니다.

## 원작 대조 (조회일 2026-11-03)

| 항목 | 결과 | 상태 |
| --- | --- | --- |
| 치이카와 오우치 완구 | 요·이불 세트, 침대 프레임 없음(segatoys.co.jp) | 확인됨 |
| 하치와레 동굴 집 | 공식 완구 "하치와레의 오우치"(inside-games.jp) | 확인됨 |
| 하치와레가 자는 곳 | 낡은 돗자리(ゴザ) 위(ciatr.jp 2차 해설) | 추정 |
| 공용 오두막 | 원작 근거 없음 | 자리표시(`inspired`) |

## 파일

| 파일 | SHA-256(앞 8자) | 대화 |
| --- | --- | --- |
| `chiikawa_room.png` | `9ce48128` | https://gemini.google.com/app/b87e08450388c095 |
| `hachiware_cave_room.png` | `d44afc5f` | https://gemini.google.com/app/6cabf2ab04f0115c |
| `hut_room.png` | `ce6ddecd` | https://gemini.google.com/app/fb88533029d596d8 |

1024×572 원본을 `../village_interiors_20261103/raw/postprocess.py`로 워터마크 제거(마스크 0/989/913px)·좌우 4px 크롭·Lanczos 확대해 1672×941로 맞췄습니다. 전체 해시는 각 `raw/postprocess_*.json`을 봅니다.

## 생성

Gemini 웹 `3.1 Pro`, 이미지 만들기 16:9, ego-browser 작업공간 `house interiors 2 1103`. 3회 모두 첫 시도에 채택했습니다(재시도·폐기 0). 입력은 `raw/ref_*.png`, 프롬프트는 `PROMPT.txt`입니다.

## 검수

글자·로고·캐릭터·침대 없음, 화풍 일관, 누울 자리 분명, 900×600에서 읽힙니다. 세 장 통과. 감점: 오두막 우하단 워터마크 자리 번짐, 치이카와 방 저대비.

## 자는 자리 (1672×941, 자는 클립 발 기준점 (64,114))

| 집 | `sleep_spot` | sleeper_scale | 반전 | 바닥 |
| --- | --- | --- | --- | --- |
| `chiikawa_home` | (573,798) | 2.5 | 없음 | 러그 |
| `hachiware_cave` | (1055,650) | 2.7 | 좌우 | 돗자리 |
| `hut` | (1017,600) | 2.8 | 좌우 | 러그 |

`contact.png`(`raw/preview.py`)로 확인했습니다.

## 확인하지 못한 것

실제 GUI 창에서의 모습. 원작 만화의 실제 수면 장면 화수.
