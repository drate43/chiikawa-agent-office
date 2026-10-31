# 하치와레 정면 손 흔들기 키포즈 후보

- 생성일: 2026-10-26
- 도구: GPT 내장 이미지 생성, 2회(초안 1회, 손 높이 수정 1회)
- 용도: 중앙 광장 인사 동작의 **로컬 PoC 후보**. 공식 손 흔들기 포즈 재현 또는 릴리스 승인이 아닙니다.

## 입력과 고증 범위

| 역할 | 자료 | SHA-256 |
| --- | --- | --- |
| 공식 정면 외형 | [공식 애니메이션 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)의 하치와레 그림에서 만든 로컬 검수 사본 `references/local/hachiware/front_official.png` | `33f1d048e98dc6538522468aec8f07985f35a9408ba41bff9e9f6581e8ec25c6` |
| 현재 게임 정면 | `godot/assets/candidates/hachiware_actions_v2/raw/front_idle.png` | `f8846606360fcbf0a044206caac9df38537afabc3a057e5eab0110dc7fd7a246` |
| 비교용 실제 게임 프레임 | `godot/assets/candidates/hachiware_actions_v2/frame_S.png` | `a50cd87a64eacc5cffd4f1507f1ee6dcafe68ff2c47a59d622e2343e0e3b91bc` |

공식 정면 자료에서 파란 두 귀와 이마의 V형 경계, 흰 둥근 몸통, 초콜릿색 외곽선, 얼굴 배치를 확인했습니다. 손 흔들기 동작의 독립된 공식 전신 자료는 이번 검색에서 확인하지 못했습니다. 따라서 팔 위치는 게임용 재구성입니다.

## 결과

| 파일 | 용도 | 크기·형식 | SHA-256 |
| --- | --- | --- | --- |
| `hachiware_wave_S_raw.png` | 첫 생성 원본, 선택하지 않음 | 1222×1287 RGBA PNG | `26eaa04a85b169a677991266d266c76f8b343cc4b158d20325fde8b2291f04f9` |
| `hachiware_wave_S_raw_v2.png` | 선택한 고해상도 원본 | 1222×1287 RGBA PNG | `8a8b01f808513653ad06ac09084ad502c333fdaa677dee29240a5d4b6583a945` |
| `../../../../../godot/assets/candidates/hachiware_wave_gpt_v1/hachiware_wave_S_00.png` | 게임 크기 후보 | 128×128 RGBA PNG | `2a691f67db0d2842ca3a0baabce029c8f0f35ab7545547252947dfbb42136529` |

최종 프레임은 선택한 원본의 불투명 경계를 잘라 Lanczos로 높이 85px에 맞춰 축소했습니다. 프레임 내부 불투명 경계는 `(24, 29)–(102, 113)`이며 발 기준선은 y=114입니다. 원본과 공식 참고 파일은 수정하지 않았습니다.

## 검수

- 기술 검사: PNG 디코딩, 128×128 크기, 실제 알파 0~255, 상하좌우 여백, 발 기준선, Godot 4.7.2 `Image.load_from_file()` 로딩을 확인했습니다.
- 육안 검사: 동일한 두 귀·이마 무늬·얼굴·몸통 비율, 팔 2개·다리 2개, 단독 캐릭터, 배경·글자·검은 배경 아티팩트 없음. 게임 정면 프레임과 실제 128px 크기로 비교했습니다.
- 제한: 한 장의 키포즈입니다. 반복 손 흔들기 애니메이션의 타이밍과 원작의 동작 일치, 게임 GUI 배치는 검증하지 않았습니다. Canon Inspector와 배포 권한 검수를 통과하기 전에는 `godot/assets/generated/`로 승격할 수 없습니다.

## 사용한 최종 생성 지시

첫 생성은 공식 정면과 게임 정면의 외형·색·선을 유지하며 한 팔만 작은 인사 동작으로 올리는 투명 전신 그림을 요청했습니다. 두 번째 생성은 초안의 얼굴·몸통·다른 팔·발·투명도를 유지하고 올린 손을 볼 위쪽으로 조금 더 올리도록 요청했습니다.
