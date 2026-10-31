# Live 세션과 이동식 패널 검증 (2026-10-26)

기존 인증 Bridge(`127.0.0.1:8765`)를 중단하지 않고 `CHIIKAWA_CODEX_LOGS=1 tools/launch_local.command`로 Godot을 실행했습니다. Bridge의 Orca 연결은 `connected`, 조회된 Run은 10개이며 **현재 진행 중인 Orca Worker는 0명**이었습니다. 인증 `/status`에는 Claude 세션 3개(그중 완료 1개)와 현재 Codex 세션 `01a175fa-4cd5-75e1-85b9-2b7f3fd74c92`가 나타났습니다. Codex 기록 전달은 공식 실시간 세션 API가 아닌 읽기 전용 로그 관찰이므로 활동·완료 상태가 이벤트 사이에서 바뀔 수 있습니다. 확인되지 않은 Orca Worker ID와 Codex 세션 ID를 동일시하지 않았습니다.

현재 Codex 세션은 Godot 캐릭터 슬롯 2번(우사기)과 모니터 상세에 배정됐습니다. [실제 Live GUI 캡처](images/captures/agents/live/current-codex-claude-village.png)에는 Claude 세션과 Codex 세션이 각각 목록에 표시됩니다. 이 화면은 실제 Bridge 스냅샷을 사용했으며 새 유료 Worker를 실행하지 않았습니다. 실제 Orca Worker의 이번 실행 중 등장은 진행 중인 Worker가 없어 **NOT_TESTED**입니다.

조작·모니터·작업 현황·조치 알림·미니맵·F1 안내·F2 디버그의 제목 표시줄을 드래그해 이동하고 오른쪽 버튼으로 각각 접거나 펼칩니다. 미니맵의 지도와 범례는 제목 표시줄 아래에 전부 보이도록 배치했습니다. 기존 카메라 드래그, 미니맵 클릭 이동, `H` 관람 모드는 유지했습니다. [조작 패널과 미니맵](images/captures/ui/floating-controls-900x600.png), [모니터](images/captures/ui/floating-monitor-900x600.png)에서 900×600 실제 표시를 볼 수 있습니다.

검증: `test_floating_panels.gd`, `test_startup_camera_controls.gd`, `test_agent_attention_notice.gd`, `test_village_view_mode.gd`, `test_orca_world.gd`, `test_debug_overlay.gd`, `tools/test_launch_local.mjs`, Bridge TypeScript `check`, 900×600 Godot GUI 및 실제 Codex 세션 GUI가 통과했습니다. 창 이동 위치는 **현재 실행 중에만** 보존하며 다음 실행에서 저장 복원하지 않습니다.
