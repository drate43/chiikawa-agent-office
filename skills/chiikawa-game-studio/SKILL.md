---
name: chiikawa-game-studio
description: Coordinate the Chiikawa village project through a senior game director and reusable specialist personas for canon-informed world events, map design, art, animation, implementation, and gameplay review.
---

# 치이카와 게임 스튜디오

사용자는 마을을 에이전트 모니터와 함께 **세계관을 구경하는 공간**으로 만들도록 요청했습니다. 기존 그림·지도·배치를 살리는 것은 제약이 아닙니다. 원작 고증과 자연스러운 생활·작업 동선을 우선합니다. 확정한 요구와 구현 상태는 프로젝트 문서를 원본으로 사용합니다.

## 총괄과 역할

메인은 사용자 소통·파일 소유권·런타임 통합을 담당합니다. 별도 [시니어 총괄 게임디렉터](personas/director.md) 에이전트는 작업을 분해하고 필요한 전문가를 직접 위임하여 의견을 종합합니다. 메인과 디렉터가 같은 하위 작업을 중복 발주하지 않습니다.

역할 파일을 읽은 `collaboration` 에이전트로 실행합니다. 이 파일들은 프로젝트의 재사용 가능한 페르소나 정의이며 플랫폼에 등록된 별도 `agent_type`이라고 주장하지 않습니다. 다음 역할만 필요한 시점에 가동합니다.

| 역할 | 읽을 정의 |
| --- | --- |
| 시니어 게임기획 | [planner.md](personas/planner.md) |
| 시니어 맵디자인 | [map-designer.md](personas/map-designer.md) |
| 시니어 캐릭터 디자인 | [character-designer.md](personas/character-designer.md) |
| 원작 고증 담당 | [canon-researcher.md](personas/canon-researcher.md) |
| 시니어 환경아트 | [environment-artist.md](personas/environment-artist.md) |
| 시니어 애니메이터 | [animator.md](personas/animator.md) |
| 시니어 Godot 개발 | [godot-engineer.md](personas/godot-engineer.md) |
| 시니어 게임 QA | [qa.md](personas/qa.md) |

모델·파일 소유권·컨텍스트 절약은 [오케스트레이션 스킬](../chiikawa-orchestrator/SKILL.md)을 따릅니다. 현재 동시 실행 한도를 확인하고 메인과 디렉터의 슬롯까지 셉니다. 필요한 역할을 일괄 생성해 정의하되, 모든 에이전트를 항상 동시에 실행하지는 않습니다. 한도에 도달하면 작은 묶음으로 순차 위임합니다.

## 돌발 이벤트 기획

디렉터는 기획·애니메이션을 병렬로 나누고, 필요한 원작 근거는 고증 역할로 보강합니다. 장소·캐릭터·행동의 근거가 확인된 부분과 게임용 재구성을 나눕니다. 결과는 이벤트별 원작 출처, 발동 조건, 장소와 접근 경로, 참여자, 예고→행동→반응→복귀, 재사용 에셋·추가 제작물, 빈도·중복 제한, 작업 발생·단절 시 취소 조건으로 비교합니다. 빈칸은 추측으로 채우지 않습니다.

실제 작업 시작·사용자 조치·연결 상태가 일상 연출보다 우선합니다. 산책·우연한 만남·놀이·소동은 가상 연출이며 실제 성공·실패·생산성·Provider 이벤트로 저장하거나 표시하지 않습니다. 신규 사건을 구현하라는 승인과 사건을 정리하라는 요청을 구분합니다.

## 최종 총괄 검토

전체 구현과 실제 이동 검사가 끝나면 디렉터는 각 전문 의견과 새 GUI를 함께 보고 수정 우선순위를 결정합니다. 코드 확인, 정지 화면, 실제 이동, Live 검사를 구분하고 미관찰 항목을 통과로 쓰지 않습니다. 중요한 문제는 담당자에게 보완을 재위임한 뒤 통합하며, 미해결 상태에서 전체 완료라고 보고하지 않습니다.
