# 2026-10-28 검증 기록

후속 구역 식별성 작업은 `chiikawa-game-review`의 맵 디자이너·플레이어 관점으로 진행했습니다. 서가·시험 안내판·스티커 재료대·토벌장 마모 지면을 추가하고 시험 좌석 배치를 달리했습니다. `village_tile_background`, `village_action_space`, `daily_living_route`, `behavior_interactions` 검사가 통과했으며 `preview_district_identity`에서 UI를 가린 1280×720 전체·구역별 화면을 렌더링했습니다. 우사기 전용 크기 검사는 `test_usagi_scale_consistency`를 사용합니다.

추가 작업으로 `momonga_ground_walk`, `character_cast`, `daily_living_route`, `village_action_space`, `village_tile_background`, `usagi_study_context`, `shisa_study_context`, `embedded_furniture` 검사가 통과했습니다. 모몽가 쓰기 3개 행동 선택은 임시 headless fixture로 검사했습니다. `preview_village_tile_background.gd`에서 전체·숲·쉼터 화면을 실제 렌더링하고 확인했습니다. 모든 신규 포즈의 장소별 GUI 재생을 전수 확인한 결과는 아닙니다.

마지막 토벌 후보 5종 통합 후 `hunt_context_art`, `action_clips`, `sleep_context_art`, `character_phase_poses`가 통과했습니다. 토벌 몸 높이와 발 피벗, 이미지 내 무기의 중복 표시 정책, 걷기 배율 복귀를 검사했습니다.

headless 100개 전체 실행은 97개 통과, 3개 실패였습니다. `idle_rest`는 다른 액터가 fixture 경로를 막는 문제를 격리했고, `v1_extra_cast_clips`와 `v1_placeholder_manifests`는 새 Codex 후보와 수면 대체 정책을 반영했습니다. 세 항목은 수정 후 개별 재실행에서 모두 통과했습니다. 동일한 전체 실행에서 100개가 통과한 기록은 아닙니다.

이후 8명 수면 후보에 대해 `character_phase_poses`, `sleep_context_art`, `action_clips`, `v1_placeholder_manifests`, `character_cast` 검사가 통과했습니다. Bridge 테스트·타입 검사와 실제 토큰 경로 인증 검사도 통과했습니다. 실제 제공자 세션의 모든 행동과 GUI 품질을 전체 자동 검증한 결과는 아닙니다.
