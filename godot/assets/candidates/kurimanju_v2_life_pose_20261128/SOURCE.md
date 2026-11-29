# 쿠리만쥬 V2 정지와 한 모금 뒤 표정

로컬 검수 후보. `distribution_allowed: false`, `canon_status: game_reconstruction`.

`poses.png`는 128×128 셀 6장으로, 앞·뒤·오른쪽·왼쪽 정지와 초기 캬아 포즈 두 장입니다. 앞의 정지 셀 네 장을 런타임에 씁니다. 피벗은 (64,114)입니다.

`one_hand.png`는 같은 고정 캔버스와 피벗으로 준비·한 모금·내림·찡그림·캬아·정리 여섯 장을 담습니다. 기존 V2 몸과 눈·입 변화에 맞춰 캔과 두 팔을 새로 그렸습니다. 비교한 첨부·GIF·방송 화면은 시트 입력에 사용하지 않았습니다.

| 시트 | SHA-256 |
| --- | --- |
| `poses.png` | `3780d3c7904848c1b402b72b39a8cee76694ae5420444554fda975dd0c9fd7e4` |
| `one_hand.png` | `7d56859dbaa470dadcfd7e468047571e79cc4e796bbd1063e93ff506b7f0bbd5` |

사용한 로컬 원본과 실제 렌더는 [검수 기록](../../../../docs/evidence/idle_kurimanju_pose_20261128/REPORT.md)에 있습니다.
