# 원작 공부 장면 참고 책 후보 v2

- 최종 PNG: [book.png](book.png), 1728×910 RGBA, SHA-256 `ed411aaf067c8711fe89ab3e66efdd9a8852cc227f45a74c8374524e6e73d4e6`.
- 원작 근거: 작가 공식 게시물 [`status/1299008797373956097`](https://x.com/ngnchiikawa/status/1299008797373956097)의 「草むしり検定」 공부 장면. X 직접 열람은 403으로 막혀, [해당 게시물의 이미지가 출처별로 정리된 페이지](https://anna-movies.com/chiikawa/anime/episode-57/)에서 원작 그림을 육안으로 확인했습니다. 이 참고 그림은 검수용으로만 사용하며 앱에 포함하지 않습니다.
- 확인한 형태: 얇고 흰 책장, 검은 손그림 같은 글줄, 작은 초록 풀 표시, 열린 책의 중앙 접힘과 겹친 종이 가장자리. 원작의 책상·캐릭터·배경은 이 PNG에 포함하지 않았습니다.
- 제작: Codex 내장 이미지 생성 도구를 사용했습니다. 첫 후보인 [`v1`](../chiikawa_study_book_original_ref_v1/book.png)은 아래쪽 페이지가 캔버스에 닿아 한 번 더 편집했습니다. 최종 후보의 알파 경계 상자는 `(161, 37, 1676, 813)`이며 네 가장자리에 투명 여백이 있습니다. 두 후보 모두 원본을 보존했습니다.
- 최종 프롬프트 요지: “원작 공부 장면의 열린 흰 책, 검은 짧은 글줄, 작은 초록 풀 표시와 종이 겹침을 따르되 캐릭터·책상·배경은 제외하고 투명 PNG 게임 에셋으로 만든다. 수정 단계에서는 책의 내용은 보존하고 전체 외곽에 투명 여백을 확보한다.”
- 적용: `interaction_object.gd`의 `StudyBook` 그림만 바꿨습니다. 기존 페이지 넘김 선과 행동 상태·예약·이동은 유지했습니다. [실제 Godot 900×600 GUI 캡처](../../../../docs/images/captures/activities/study/original-reference-book.png)에서 세 공부 책이 표시됩니다.
- 검증: `test_behavior_interactions.gd` Headless 통과, 별도 GUI 책 캡처 통과. 기존 `test_resident_planning_study.gd --gui`는 `natural walking speed`, `test_study_exam_gui.gd`는 `Wrong study/exam motion`에서 실패해 **공부 행동 전체 GUI 회귀는 미통과**입니다. 이 실패를 책 이미지 검증 통과로 간주하지 않습니다.
- 상태: **로컬 게임 후보**. 원작 책의 시각 요소를 참고했으나 생성 이미지가 원작과 완전히 동일하다는 승인이나 릴리스 승격을 뜻하지 않습니다.
