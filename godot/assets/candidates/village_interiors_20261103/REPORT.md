# 집 실내 배경 후보 3장 (2026-11-03)

미승인 로컬 후보이고 배포하지 않습니다(`distribution_allowed: false`). 실내 구조는 게임 재구성(`inspired`)이며 원작 평면도 근거가 없습니다. 그림에는 캐릭터와 글자가 없고, 런타임이 `context_sleeping` 클립을 침대 위에 얹습니다. 기존 `village_chiikawa_interior_v1/room_shell.png`는 수정·삭제하지 않았습니다.

## 파일

| 파일 | 용도 | SHA-256 | 대화 |
| --- | --- | --- | --- |
| `chiikawa_bedroom.png` | 치이카와 집(흰 반구 방, 아치문, 파란 네 칸 창, 침대) | `b7e9abc5134a5dae6239d6a590bf3f34799cdc65606b5dd11acdb166526b7cc1` | https://gemini.google.com/app/80baa5910770fe95 |
| `hachiware_cave_interior.png` | 하치와레 동굴(바위벽, 이끼, 크림색 커튼, 짚 매트, 촛불, 기타, 짚 침대) | `40e815894ff98038994fe07dc60881f64083dce81397602ef02fc365bc34e1dd` | https://gemini.google.com/app/8046e312d1735110 |
| `hut_interior.png` | 그림이 없는 나머지 캐릭터가 공용으로 쓰는 나무 오두막(침대 있는 방) | `bdb0fb5d068330fde0bfd6da077195eda55c0c540d3ee1de08bc7b0b5b808d56` | https://gemini.google.com/app/369bc4081b7352fc |

1672×941(기존 `room_shell.png`와 같은 크기)입니다. Gemini 결과가 1024×572라서 좌우 4px씩 잘라 1016×572로 맞춘 뒤 Lanczos로 확대했습니다. 그래서 원본보다 조금 부드럽습니다.

## 생성

- 도구: gemini.google.com 웹, 모드 `3.1 Pro`, ego-browser 작업공간 `house interiors 1103`. 세 장 모두 첫 시도에 채택했습니다.
- 생성 원본(`raw/*_gemini_try1.png`): `399d968b…`(치이카와), `0f1cda88…`(하치와레), `ed51958b…`(오두막)
- 입력 합성(원본 무수정): `raw/ref_chiikawa.png`(`f5d8464c…`: 치이카와 집 외관 `51e51115…` + `room_shell.png` `a4de917a…`), `raw/ref_hachiware.png`(`07c5cb7e…`: 동굴 외관 `2e09e42c…` + room_shell), `raw/ref_hut.png`(`3e51e2bc…`: 셋 모두)
- 프롬프트: `PROMPT.txt`(그림마다 한 단락)

## 검수 (배경 후보 체크리스트)

글자·로고·캐릭터 없음, 외관과 화풍·색 일관(치이카와 침실은 room_shell의 반구 벽·아치문·창 유지, 동굴은 외관의 바위·이끼·커튼·짚 매트와 연결), 침대 위치가 분명함, 900×600에서 읽힘. 세 장 모두 통과.

감점: 치이카와 침실은 거의 흰색이라 대비가 낮습니다. 우하단 Gemini 워터마크를 지운 자리를 2배로 확대하면 선이 조금 번져 보입니다.

## 침대 좌표 (1672×941 기준, 자는 클립의 발 기준점 (64,114)이 놓이는 자리)

| 집 | 좌표 | sleeper_scale | 반전 |
| --- | --- | --- | --- |
| `chiikawa_home` | (612,700) | 2.5 | 없음 |
| `hachiware_cave` | (1030,652) | 2.7 | 좌우 |
| `hut` | (849,660) | 2.8 | 좌우 |

데이터는 `godot/data/house_interiors.json`입니다. 눈으로 매트리스·베개 위치를 잡고 `contact.png`(침대 위에 자는 프레임을 게임 규칙대로 얹어 900×600으로 줄인 합성, `raw/preview.py`)로 두 번 조정했습니다.

## 후처리

`raw/postprocess.py`. 우하단 워터마크를 밝기 차 마스크와 행 보간·확산으로 지웠습니다(동굴 1419px, 오두막 999px, 치이카와 0px). 기록은 `raw/postprocess_*.json`에 있습니다.

## 확인하지 못한 것

실제 GUI 창에서 클릭, 낮잠 표식 위치, 캡션 대비는 보지 않았습니다.
