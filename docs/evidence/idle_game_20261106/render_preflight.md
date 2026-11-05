# 새 마을 1배속 관람 사전 확인 · 2026-11-06

사용자 화면에 창을 띄우지 않도록 격리 저장 경로와 `godot --headless --path godot --script /private/tmp/idle_render_preflight_20261106.gd`로 새 씬을 두 프레임만 실행했습니다. `DisplayServer.get_name()`은 `headless`였지만, 더미 렌더러의 `root.get_texture().get_image()`에서 null 텍스처 오류가 나 PNG를 저장하지 못했습니다. 사용자 앱은 실행하거나 변경하지 않았습니다.

따라서 재심기 뒤 20분 1배속 시각 관람은 **NOT_TESTED**입니다. 발 접지·몸 관통·문구 가독성·반복 리듬·보상 화면은 이번 검사로 판정하지 않습니다. 별도로 `godot/tests/test_idle_*.gd` 23개를 headless로 순차 실행해 23개가 통과했습니다. 이는 기능 회귀 결과이며 시각 검수를 대신하지 않습니다.
