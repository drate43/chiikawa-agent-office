# V2 보행·Codex·정식 내보내기 최종 검수

보행 5방향의 80점 초과 기준을 재검수했다. 라코와 쿠리만쥬의 대각 3종에 접지 중심과 진행 방향 보정을 적용했다. 실제 Codex 승인·질문·취소를 확인하고, Bridge가 대기 해제를 놓치는 결함을 수정했다. 정식 내보내기는 승인 자료와 후보 에셋 참조 때문에 차단된다.

## 담당과 변경 파일

| 담당 | 변경 및 검수 |
| --- | --- |
| 보행 · GPT-6.2-Sol | `godot/scripts/idle_game/idle_resident.gd`, `godot/tests/test_idle_village_diagonal_walk.gd`. 기존 접지 정렬을 재사용하고 라코 SE 및 쿠리만쥬 SE/SW에 얕은 방향 기울기를 적용했다. [전문 검수 기록](</tmp/chi-v2-walk-targets.m5yQfR/REPORT.md>) |
| Provider · GPT-6.2-Astra | 격리된 실기동 두 차례에서 외부 macOS 쓰기 제한 때문에 초기화가 실패했다. 주입 회귀 62개 단언 통과. [전문 검수 기록](</tmp/chi-codex-live.jEpcLh/REPORT.md>) |
| 정식 내보내기 · GPT-6.2-Astra | `tools/build_standalone_app.mjs`, `tools/test_build_standalone_app.mjs`. 추가 주민 5명의 의존성과 Inspector의 걷기 시트·참고 양쪽 해시를 게이트에 연결했다. [전문 검수 기록](</tmp/chi-v2-export-gate.h1rm3lmw/REPORT.md>) |
| 총괄 · GPT-6.2-Sol | `bridge/activity.ts`, `bridge/adapters.ts`, `bridge/registry.ts`, `bridge/server.ts`, `bridge/test_bridge.ts`. 실제 Codex 경로를 재시도하고, 대기 상태와 해제 신호의 전파를 수정한 뒤 실제 이벤트를 Godot에 재생했다. |

## 보행 전후 화면

| 방향 | 전 → 후 | 직접 확인한 결과 |
| --- | ---: | --- |
| 모몽가 E/W | 72 → 72 | 양 눈과 귀가 보이는 3/4 자세다. 꼬리와 몸통의 정측면 겹침, 좌우 지지발 교대를 표현할 별도 원화가 필요하다. |
| 라코 SE | 80 → 80 | 접지 평균 X를 −2.283→0.000px로 맞췄다. E와 같은 원화라 목도리와 두 발의 남동 방향 깊이는 확인하기 어렵다. |
| 쿠리만쥬 SE/SW | 78 → 79 | 접지 평균 X를 각 −0.432→0.000px로 맞췄다. 진행 방향은 조금 더 읽히며 정면 시선과 컵의 각도는 두 대각이 같다. |

총괄이 네이티브 전후 화면에서 정면 시선, 목도리·컵·꼬리의 방향 구분, 전환 직전 발 위치를 다시 확인했다. **80점 초과는 0/5방향**이다. 30fps, 14.5초짜리 비교 영상의 왼쪽이 전, 오른쪽이 후다. 이동·속도·위상 표본 161개와 원본 후보 20개 해시가 전후 일치했다. 접지 값은 알파 하단의 평균이며 개별 지지발의 미끄러짐은 남았다. [전후 영상](evidence/v2_director_followup_20261129/walk-before-after.mp4) · [대표 프레임](evidence/v2_director_followup_20261129/walk-before-after.png) · [정지 프레임](evidence/v2_director_followup_20261129/walk-stop-before-after.png) · [측정값](evidence/v2_director_followup_20261129/walk-metrics.json) · [원본 해시](evidence/v2_director_followup_20261129/walk-asset-sha256.txt)

공식 TV 2차 PV에서 모몽가의 공중 회전 40.6–42.8초, 라코의 얼굴 전환 21.2–22.0초와 뒤돌기 44.9–47.1초, 쿠리만쥬의 식사 21.9–23.6초를 연속 프레임으로 살폈다. 꼬리·귀, 별·목도리, 컵·얼굴 형태를 대조했다. 같은 방향의 평지 보행과 지지발은 이 구간에서 확인할 수 없었다. 방송사 271화 소개의 걷기 단서는 확보했으며 삽입 영상은 비공개 응답이었다. 공식 영상 프레임은 비교에만 사용했다. [공식 TV 2차 PV](https://www.youtube.com/watch?v=TET5lDDhetM) · [방송사 271화 소개](https://mezamashi.media/articles/-/191534)

## 실제 Codex 응답과 Godot 재생

설치된 Codex CLI 0.172.0의 app-server를 별도 작업 경로, 임시 DB·로그, read-only ephemeral 스레드에서 실행했다. 기존 인증은 앱 자체가 처리했다. 무해한 명령 승인 요청을 **거부**한 턴과 질문에 응답한 턴은 completed, 질문 대기 중 인터럽트를 보낸 턴은 interrupted였다. 승인 수락 후 명령 실행은 여기서 확인하지 않았다. [실기동 결과](evidence/v2_director_followup_20261129/codex-live.log) · [본문과 ID를 제거한 실제 이벤트](evidence/v2_director_followup_20261129/codex-events.jsonl)

| 경로 | 수정 전 | 수정 후 |
| --- | --- | --- |
| App Server 어댑터 | 대기 플래그 중 승인만 읽었고 활성 상태 복귀를 무시했다. 도구 요청을 받으면 질문 대기 표시는 가능했다. | 질문 대기 플래그와 대기 플래그가 모두 비워진 상태를 전파한다. |
| Bridge 레지스트리와 Godot | 답변·거부를 받은 뒤 다음 도구 또는 종료가 올 때까지 대기가 남을 수 있었다. | 직전 상태가 승인·입력 대기인 세션만 즉시 실행 중으로 돌아간다. 일반 활성 알림으로 빈 세션을 만들지 않는다. |

실제 관측 이벤트의 순서를 격리 Bridge와 실제 Godot 씬에 재생해 **30/30** 검사에 통과했다. 승인 배지 #643600, 입력 배지 #55255e, 응답 뒤 배지 해제, 완료·취소 뒤 주민 배정 반환과 가상 보상 미발생을 확인했다. 실클라이언트 요청과 Godot 씬은 단계별로 검증했다. 별도 테스트 클라이언트에서 on-request를 사용했다. 제품의 관리형 클라이언트는 기존 read-only·approvalPolicy=never 설정이다. [Godot 결과](evidence/v2_director_followup_20261129/codex-godot-replay.json)

## 정식 내보내기와 회귀

정식 V2 검사는 종료 코드 1, 차단 226건이다. 주민 8명의 승인된 보행·행동 의존성과 후보 경로 167개가 포함된다. 합성 테스트 3/3에서 추가 주민의 누락과 잘못된 형식·참고 해시의 승인을 거절했다. 공식 Godot 4.7.2 템플릿, arm64 유니버설 시험 앱, 저장소 밖 PoC 실행은 선행 검증 자료를 재사용했다. 출시에는 실제 권리 및 에셋 승인, 승인 결과 참조로의 교체, 제품 빌드와 공증이 남았다. [현재 게이트](evidence/v2_director_followup_20261129/release-check.log) · [선행 템플릿·로컬 검증](V2_WALK_PROVIDER_EXPORT_2026-11-29.md)

보행 관련 10개 Godot 검사가 통과했다. 새 보행 검사를 변경 전 사본에서 실행하면 접지·각도 6개 단언이 실패했다. Bridge 타입 검사와 전체 npm 테스트, Live Bridge·Provider 수신·관계 Bridge 종단간 검사 3개도 통과했다. [보행 변경 전](evidence/v2_director_followup_20261129/walk-regression-before.log) · [보행 변경 후](evidence/v2_director_followup_20261129/walk-regression-after.log)

Godot 전체 러너는 328/332였다. 전용 실행이 필요한 Provider 수신 테스트는 Node 래퍼에서 통과했다. 확장 구역과 교차로 두 검사는 같은 트리에서 다시 실행해 통과했다. 사건 성능의 V35 보행자 도착 오차는 기준 사본과 수정 후에 12.2px로 재현됐다. [전체 결과](evidence/v2_director_followup_20261129/godot-full.log) · [재시도](evidence/v2_director_followup_20261129/godot-failure-retry.log) · [V35 전후](evidence/v2_director_followup_20261129/godot-event-failure-comparison.log)

Godot과 Sprite Forge(generate2dsprite·video2dsprite)는 동일 에셋의 해시, 공통 발 기준, 고정 표시 크기, 반복 주기와 전환 위상, 실제 엔진 렌더의 검수에 적용했다. Orca orchestration으로 분야별 작업을 병렬 배정했다. Karpathy 가이드라인과 diff-review를 실측 상태 전환 수정과 게이트 코드 검수에 사용했고, 설치 CLI가 생성한 App Server 프로토콜을 확인했다. 에셋 생성 모델은 사용하지 않았다.
