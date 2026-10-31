# 치이카와 최근 애니·극장판 장면 시험

2026-10-26. GPT 이미지 생성으로 치이카와 한 명의 걷기 자세를 시험했습니다. 최종 승인·Godot 적용은 하지 않았습니다.

① **다중 장면 재작화:** 사용자 제공 극장판 장면 2장, 웹에서 찾은 [극장판 들판 장면](https://www.oricon.co.jp/news/2481797/full/), [2026년 TV 350화 장면](https://mezamashi.media/articles/-/311753), [극장판 숟가락 장면](https://www.oricon.co.jp/news/2472544/photo/2/)을 각기 선·형태·보행 근거로 지정했습니다. 결과 `../gpt_walk_v7/raw/walk_se_user_movie_multi_reference.png`(SHA-256 `3898ac277d6636e339b984ba8367575254d02546cff428f5cb0635f5374d5439`)는 눈·볼·몸이 커지고 발이 말려 반려했습니다. 웹 이미지 검색 결과에는 치이카와가 아닌 캐릭터를 치이카와로 잘못 설명한 사진도 있어, 입력 전 실제 픽셀을 확인했습니다.

② **사용자 장면에서 분리:** `references/local/chiikawa/movie_user_walk_and_face_2026.png` 한 장만 입력해 위쪽 오른편 치이카와를 분리하고 배경·무기·가방을 제거하도록 요청했습니다. 결과 원본 `raw/user_movie_scene_isolation.png`(1230×1278 RGBA, SHA-256 `ae4683a8e782e5daf3604f2f0e0edad2b234d41c01f5fb258a07ab54b7959bde`)는 기존 다중 참조 전신 재작화보다 장면의 선 질감과 표정에 가까워졌습니다. 다만 소품 제거 부위와 발 외곽은 새로 그려졌고, 웃는 표정·비대칭 귀·보행 한 순간이 중립 8방향 걷기 계약에 맞는지는 아직 검증되지 않았습니다. 128×128 후보나 런타임에는 연결하지 않았습니다.

참고 장면의 원본 해시와 출처 구분은 [Reference Catalog](../../../../references/chiikawa_reference_catalog.md)에 있습니다. 영화·TV 장면은 각 화면에서 보이는 형태만 입증하며, 가려진 방향이나 다른 캐릭터의 구조까지 검증하지 않습니다.
