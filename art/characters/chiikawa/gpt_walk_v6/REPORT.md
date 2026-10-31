# 치이카와 최신 TV·극장판 기준 걷기 한 장 시험

2026-10-26. 시각 기준은 [Reference Catalog](../../../../references/chiikawa_reference_catalog.md)의 2026-10-26 결정입니다. 공식 애니메이션은 2025년 7월부터 [새 시리즈](https://www.anime-chiikawa.jp/index.html)를 재개했고, 극장판의 공개 자료는 [영화 공식 사이트](https://chiikawa.toho-movie.jp/)에서 확인했습니다.

정면(S) 걷기 한 포즈를 만들면서 입력 다섯 장에 다음 역할을 지정했습니다.

| 로컬 입력 | SHA-256 | 역할·근거 한계 |
| --- | --- | --- |
| `/private/tmp/chiikawa-hachiware-walk-2025-contact.png` | `9e6c22a92799ef09d429b9a721b3d3ce3a4c3a334a051a42a0023317355e4488` | 치이카와 발 교대의 동작 참고. 원 게시처는 미확인 |
| `/private/tmp/chiikawa-2026-ep368-walk.png` | `ec3164a626cc84197bfaf169c6276fe1aa3db23f5c16d9f589c700d497c61230` | 몸·팔·발 연결 참고. 화면 캡처의 원 게시처는 미확인 |
| `/private/tmp/chiikawa-movie-gallery-01.jpg` | `13d1c0d87953f32ff6de309e5f09474f5dec16aa0b29421fab9fad5fe528c912` | 극장판 키 비주얼의 선·색·정면 비율 참고. 소품·다른 인물 제외 |
| `/private/tmp/chiikawa-movie-gallery-02.jpg` | `615f60ce9386b6e071744165e57862d798731495a8d4781cd8aa225f04e88985` | 극장판 근접 화면의 귀·손 연결과 선 처리 참고. 표정·무기 제외 |
| `/private/tmp/chiikawa-ep356-side.png` | `1902b712848cafe4eaab06a8536e50efd09ff555f40f6e312b4f45d71cbd4218` | 최근 TV 화면의 손·발 접합부 참고. 원 게시처 미확인, 풀·표정 제외 |

생성 원본 한 장 `raw/walk_s_tv_new_series_movie.png`의 SHA-256은 `8a67bd04a86313a8da701d5423919084f212c0d2430aa2a3b7840c4a1cbf8142`입니다. 원본은 보존했고 사용자에게 그대로 보여드렸습니다.

**판정: 반려.** 귀·팔·발의 선은 끊기지 않았지만, 두 발이 걷는 교대 포즈보다 둥근 정지 발에 가깝습니다. 눈·볼·몸통과 외곽선도 입력한 TV·극장판 화면보다 크게 재해석됐습니다. 따라서 128×128 후보나 Godot 런타임에 연결하지 않았습니다. 다음 시험은 같은 최신 TV 장면의 출처가 확인된 연속 프레임을 확보한 뒤, 그 외곽을 보존하는 방식으로 진행합니다.
