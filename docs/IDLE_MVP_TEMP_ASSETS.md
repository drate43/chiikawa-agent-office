# 새 방치형 MVP 임시 에셋 기록

기능 개발 브랜치 `feat/idle-mvp-functions-v1-placeholders`에서 우사기를 세 번째 주민으로 연결했습니다. 이 표의 그림은 V1 후보를 임시로 재사용한 것이며 출시 승인 에셋이 아닙니다. 경로의 원본은 [`village.json`](../godot/data/idle_game/village.json)과 캐릭터별 행동 클립 인덱스입니다.

| 용도 | 현재 임시 연결 | 나중에 필요한 것 |
| --- | --- | --- |
| 우사기 이동 | V1 `usagi_walk_runtime/walk.res`, 좌우는 `codex_minipet_pack/usagi/running_*.png` | 새 씬의 실제 크기에서 방향·접지 확인 후 승인 여부 결정 |
| 우사기 생활 행동 | V1 `usagi_action_clips/index.json`의 일·식사·휴식·수집·반응 | 전용 그늘막 앉기·수풀 살피기 클립이 없음. 현재 `resting`·`gathering`으로 대체 |
| 우사기 집 | V1 `village_life_generated_v1/vine_cottage.png`를 `home_visual.region`으로 잘라 표시 | 새 씬 크기에 맞는 우사기 집 승인 그림 |
| 치이카와·하치와레 걷기 | 기존 V1 런타임 걷기와 코덱스펫 측면 줄 | 기존 관람·출시 승인 게이트 유지 |

V1 월드의 코드와 에셋 원본은 수정하지 않았습니다. 새 씬의 `home_visual`과 클립 목록만 교체하면 임시 그림을 바꿀 수 있습니다.
우사기 속도 103은 새 마을의 시작값이며 관람 후 조정 대상입니다.
