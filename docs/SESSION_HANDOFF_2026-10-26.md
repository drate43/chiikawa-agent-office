# 새 세션 인수인계 — 2026-10-26

이 문서는 이번 대화의 **작업 시점 기록**입니다. 장기 목표와 우선순위는 [ROADMAP.md](ROADMAP.md), 원 기획과 추가 요구는 [PROJECT_BRIEF.md](PROJECT_BRIEF.md)·[BRIEF_GAP_REVIEW.md](BRIEF_GAP_REVIEW.md)를 읽어 주세요. 실제 최신 상태는 파일과 테스트로 다시 확인해야 합니다.

## 저장소 보호

- 프로젝트: `/Users/ymkim/Desktop/playground/chiikawa_agent_office`. 확인 당시 `main`의 HEAD는 `6a13e1d`입니다.
- Git 작업 트리에 기존 작업과 이번 작업이 섞여 있습니다. 2026-10-26 확인 당시 `git status --porcelain`은 수정 112건, 삭제 237건, 미추적 129건입니다. 삭제 목록에는 이전 `docs/*.png` 캡처가 다수 포함돼 있으며, 이 세션에서 원복·정리·커밋하지 않았습니다. **새 세션에서 일괄 `git add`, `git clean`, reset, 자동 병합을 하지 마세요.** 먼저 관련 변경의 소유와 의도를 확인하세요.
- `references/local/`의 원작 참고 원본, 기존 정상 캐릭터 이미지, 승인된 에셋을 덮어쓰지 마세요. `godot/assets/candidates/`는 로컬 후보, `godot/assets/generated/`는 별도 검수·배포 권한 게이트를 통과한 결과라는 경계는 [ASSET_ARCHITECTURE.md](ASSET_ARCHITECTURE.md)에 있습니다.

## 이번 세션에서 한 일

① **병렬 Codex 에이전트 연결 원인 및 수정.** 협업 에이전트는 Orca Worker가 아니며, 이전 Bridge는 Codex rollout의 `session_meta`에 있는 자식 ID·부모 스레드 ID를 읽지 않았습니다. 오래 이어진 메인 세션의 로그 파일은 생성일이 이틀보다 오래돼 검색에서도 빠졌습니다. [codex_logs.ts](../bridge/codex_logs.ts)는 첫 줄 신원 메타데이터를 큰 로그의 tail과 별도로 읽고, 최근 갱신된 오래된 파일을 주기적으로 발견하며, 내부 `guardian` 세션을 제외합니다. [Bridge 테스트](../bridge/test_bridge.ts)에 큰 로그·guardian·오래된 메인 세션 사례를 추가했습니다. 실제 Bridge에서 메인 Codex 세션 `01a16b76-3e94-7343-97de-f81994651ea8`과 자식 세션의 같은 `parentAgentId` 수신을 확인했습니다. 이는 **Bridge 수신 확인**이며, GUI에서 캐릭터별 배정 화면을 직접 본 결과는 아닙니다. Orca Worker ID와 Codex 세션 ID를 임의로 합치지 않습니다.

② **범용 GPT PNG → Godot SpriteFrames 후보 파이프라인.** [Sprite Studio CLI와 사용법](../tools/sprite_studio/README.md), [세 JSON 스키마](../contracts/schemas/sprite_studio/), [Godot 내보내기](../godot/scripts/sprite_studio/export_sprite_frames.gd), [재생 어댑터](../godot/scripts/sprite_studio/sprite_playback.gd)를 추가했습니다. 캐릭터·동작별 정의, PNG 반입과 해시, 검증 JSON·HTML, 128px 정렬, GIF·Contact Sheet, 승인 상태, 시트, Godot 전달 Manifest, 명시한 새 `.tres` 경로 내보내기를 구현했습니다. 기존 게임 런타임에 자동 등록하거나 배포 에셋으로 승격하지 않았습니다. GPT 이미지 생성 도구 호출과 CLI 사이에는 이 대화의 Codex가 실제 파일 경로를 넘기는 방식으로 연결합니다. 독립적인 상시 이미지 생성 서비스나 Orca Run은 이번 세션에서 만들거나 실행하지 않았습니다.

③ **실제 GPT PNG 반입 시험.** 이전에 GPT로 만든 회색 주민 정면 Idle 1장과 Walk 첫 프레임 1장을 원본을 보존한 채 [작업 폴더](../art/sprite_studio/)로 반입했습니다. `gray_mob_idle_s_3a8b0e6689a6`은 `review_required`(경계 경고 1건), `gray_mob_walk_s_75421004e07d`는 4프레임 계약에서 1~3번이 빠져 `failed`입니다. 새 Walk S 4프레임 배치 `gray_mob_walk_s_f2f75bdecb70`은 오류·경고 없이 기술 검증을 통과했습니다. Sprite Studio 승인·빌드는 하지 않았고, 게임에서 움직임을 보도록 `CHIIKAWA_GRAY_MOB_PREVIEW=1`일 때 첫 번째 임시 주민에 55px 미리보기 프레임을 연결했습니다. [v2 후보 기록](../art/characters/residents/gray_mob_gpt_v2/REPORT.md)에 원본·참고 자료 해시와 실행 경로가 있습니다. 공식 회색 모브의 정면·측면·후면을 같은 개체로 확인한 Canon 자료도 아직 부족합니다.

④ **다른 GPT Wave 후보.** 치이카와 `godot/assets/candidates/chiikawa_wave_gpt_v1/`과 우사기 `usagi_wave_gpt_v1/`은 128px 손동작 판독성이 부족해 적용 보류입니다. 하치와레 `hachiware_wave_gpt_v1/`은 기술 검사를 통과했지만 원작 고증 및 GUI 적용은 미승인입니다. 원본과 각 캐릭터별 보고서를 확인한 뒤 다음 프레임을 진행하세요. 이번 세션에서 이 후보들을 마을에 연결하지 않았습니다.

## 실행한 검증

- `npm run check` (`bridge/`) 통과.
- `npm test` (`bridge/`) 통과. 로컬 테스트 포트가 필요해 샌드박스 밖에서 실행했습니다.
- `PYTHONPYCACHEPREFIX=/private/tmp/chiikawa_sprite_pycache python3 -m unittest discover -s tools/sprite_studio/tests -v` 통과: 9개. 이 중 1개는 **합성 테스트 이미지**의 마스터 1장 + Idle 2·Walk 4·Run 4·Sleep 4프레임을 실제 Godot headless exporter까지 전달합니다. 실제 GPT 14프레임 완성을 뜻하지 않습니다.
- `godot --headless --path godot --script res://tests/test_sprite_studio_export.gd -- res://assets/candidates/sprite_studio_export_smoke/sprite_frames.tres` 통과: 저장한 합성 후보의 재로드와 `AnimatedSprite2D` 단발 재생 후 Idle 복귀 확인. GUI 육안 검증은 `NOT_TESTED`입니다.
- `git diff --check` 통과. Godot 전체 회귀 테스트는 이번 작업에서 실행하지 않았습니다.

## 다음 세션의 시작 순서

① `docs/HANDOFF.md` → `docs/ROADMAP.md` → 이 문서를 읽고 `git status --short`로 다른 곳의 후속 변경 여부를 확인합니다.

② 현재 GUI에서 메인 Codex 세션과 병렬 자식 세션이 실제로 어떤 캐릭터·주민 슬롯에 배정되는지 확인합니다. Bridge에서 부모 관계가 확인된 것과 화면 배정은 구분해 기록합니다. 앱과 로그 전달기가 꺼졌다면 `CHIIKAWA_CODEX_LOGS=1 tools/launch_local.command`로 다시 실행합니다. Bridge 인증 토큰은 출력하거나 문서에 복사하지 않습니다.

③ Sprite Studio는 [사용법](../tools/sprite_studio/README.md)대로 다음 **단일 GPT 프레임**을 생성해 경로를 CLI에 넘깁니다. 생성에는 확정 마스터와 공식 참고 근거를 입력하고, 한 프레임씩 고증·팔다리·크기·투명도·움직임을 확인합니다. 승인되지 않은 Gray Mob 후보를 실제 게임 캐릭터로 등록하지 않습니다. 품질이 확인된 완전한 행동 배치부터 후보 `.tres`로 내보내고 실제 GUI 재생을 확인합니다.

④ 마을 동선·배경·전체 캐릭터 목표는 위 로드맵과 기획 검토 문서를 기준으로 이어갑니다. 현 맵이 완성됐다고 가정하지 마세요. 길·구역 구분·집·갑옷 매니저 등 이전 요청의 상태는 관련 변경과 화면을 확인한 뒤 순서대로 진행합니다.

## 실행 중 서비스는 세션 간 보장되지 않음

이 문서를 작성할 때 로컬 Bridge가 `127.0.0.1:8765`에서 듣고 Godot이 WebSocket으로 연결돼 있었으며, 수정된 Codex 로그 전달기도 실행 중이었습니다. 프로세스 상태는 재시작 후 달라질 수 있으므로 위 실행 명령으로 다시 확인하세요. 이미지 생성은 자동으로 계속되지 않으며, 이번 세션의 병렬 작업자는 모두 종료됐습니다.
