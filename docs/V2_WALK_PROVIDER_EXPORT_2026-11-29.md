# V2 보행·Provider·macOS 후속 검수

[기존 기능 수용 검수](V2_FOLLOWUP_ACCEPTANCE_2026-11-29.md)의 저점 보행, 실제 Provider 대기, macOS 내보내기 항목을 같은 공유 트리에서 후속 검수했다.

| 담당과 모델 | 변경과 증거 |
| --- | --- |
| 보행 · GPT-6.2-Sol | `cast_art.gd`, `idle_resident.gd`, `test_idle_village_diagonal_walk.gd`. 기존 후보의 발 등록, 반전 후 위상, 방향 읽힘을 보완했다. [방향별 점수·해시](</tmp/chi-v2-walk-followup/REPORT.md>) · [30fps 2배 전후](</tmp/chi-v2-walk-followup/before-after-2x.mp4>) |
| 공식 자료와 시각 대조 · GPT-6.1-Terra | 공식 공개 연속 구간 기록과 기존 후보를 독립 대조했다. TV 2차 PV 22–23초의 시사 옆모습은 형태 참고 범위다. 모몽가 정측면과 다섯 주민의 전용 대각 원화는 확인되지 않았다. [독립 검수](</tmp/chiikawa-walk-independent-20261129.md>) · [공식 TV PV](https://www.youtube.com/watch?v=TET5lDDhetM) |
| Provider · GPT-6.2-Astra | `bridge/adapters.ts`, `bridge/test_bridge.ts`, `test_idle_provider_ingestion_e2e.gd`, `tools/test_idle_provider_ingestion_e2e.mjs`. 실제 Claude 승인·거부, 질문 응답·취소, 배지와 임대 반환을 확인하고 질문 훅의 상태 분류를 수정했다. [주입 회귀](</private/tmp/chi-provider-waits.21ZYXF/REPORT.md>) · [실제 클라이언트와 변경 전후](</private/tmp/chi-client-fix.o2Ux0W/REPORT.md>) |
| 내보내기와 패키징 · GPT-6.2-Astra | 공식 Godot 4.7.2 macOS 템플릿을 격리 홈에 설치했다. 유니버설 시험 앱의 arm64 실행과 저장소 밖으로 옮긴 PoC 및 Bridge, 번들 리소스 534개 해시 일치를 확인했다. [검사 기록](</private/tmp/chi-472-pack.f1Wgbums/REPORT.md>) · [Godot 공식 아카이브](https://godotengine.org/download/archive/4.7.2-stable/) |

## 80점 초과 보행 수용

기존 저점 대각 12개 중 9개를 81~83점으로 개선했다. 시사 남동·남서, 후루혼야 남동·남서, 라코 북서·남서, 쿠리만쥬 북서, 모몽가 남동·남서가 해당한다. 같은 경로의 위치·속도 표본 279개와 고유 에셋 해시가 전후 일치했다. 채택 방향의 발 평균 가로 기준 오차는 최대 6.95→0.00px, 세로 기준은 +2.00px, 루프 주기는 기존과 같다. 알파 영역의 접점 중심을 비교한 수치이며 개별 지지발이 프레임마다 정지하는지는 계측하지 않았다.

모몽가 정측면은 72점, 라코 남동은 80점, 쿠리만쥬 남동·남서는 78점으로 미달이다. 모몽가의 기존 한쪽 눈 후보는 꼬리가 몸 앞을 가리고, 둘러보기 후보는 발이 번갈아 디디는 보행을 제공하지 않는다. 해당 방향에는 기존 포즈를 유지했다. 전용 그림 제작에 필요한 기준 포즈와 검수 자료는 미확보다. [라코 방향별 자세](</tmp/chi-v2-walk-followup/final-rakko.png>) · [모몽가 후보 비교](</tmp/chi-v2-walk-followup/inventory.png>)

Godot 스킬로 실제 씬의 스프라이트·배지·번들 리소스를 확인했다. generate2dsprite의 공통 발 기준과 고정 캔버스, video2dsprite의 루프 주기와 반전 위상 검사를 기존 포즈에 적용했다. 새 맵이나 이미지가 필요하지 않은 검수에는 generate2dmap과 imagegen을 호출하지 않았다.

## 대기 상태와 외부 조건

실제 Claude에서 AskUserQuestion의 PreToolUse 뒤 PermissionRequest가 도착해 보라색 입력 대기 배지를 59ms 만에 주황색 승인 배지로 덮었다. 수정 후 두 훅을 같은 입력 대기로 분류했고, 실제 답변까지 약 2.10초 동안 보라색이 유지됐다. 일반 Read 승인의 주황색은 유지됐고 응답·거부·취소 후 주민 슬롯이 비었다. 실제 대조 실행은 같은 격리 비교 월드에서 수행했다. 최신 공유 트리에는 Bridge 패치를 적용했으며 단위와 주입 종단간 회귀를 다시 실행했다.

Codex는 기존 로그인 경로에서 격리 환경의 외부 쓰기 제한으로 app-server 초기화가 실패했다. 실제 Codex 승인·입력과 응답은 미검증이며 격리 주입 회귀만 통과했다. 공식 제품 패키징은 macOS 템플릿을 검증한 뒤에도 승인 자료 부재와 후보 에셋 참조 때문에 사전 검사에서 차단됐다. 실제 Intel 실행, 제품 공증·공개 배포, 권리 승인 표시는 검수 범위 밖이다.

## 최종 공유 트리 회귀

Godot 헤드리스 166개, Bridge 단위 1개, Live Bridge·Provider 수신·관계 Bridge 종단간 3개를 합해 **170/170** 통과했다. 가속 30분 자연 발생은 17건·14종·주민 7명이다. 최신 공유 트리에서 별도 사본으로 다시 만든 로컬 PoC를 저장소 밖에서 120프레임 실행해 Bridge와 Godot의 정상 종료를 확인했다. 같은 번들의 에셋 읽기와 ZIP 무결성 검사도 통과했다. [전체 실행 목록](</tmp/chi-v2-skills-final-20261129/summary.txt>) · [최신 로컬 실행](</tmp/chi-v2-skilled-poc.Y8F9vb/run.log>) · [번들 에셋 검사](</tmp/chi-v2-skilled-poc.Y8F9vb/assets.log>)
