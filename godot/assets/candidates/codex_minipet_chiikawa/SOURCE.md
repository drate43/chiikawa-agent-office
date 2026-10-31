# Codex 미니펫 치이카와 임시 후보

원본은 사용자의 로컬 `~/.codex/pets/chiikawa/spritesheet.png`와 `pet.json`입니다. 원본 PNG의 SHA-256은 `811dc97aaef56ed7bb8685800ca2194aed85ea80ae001208e428d1b3e4d3f870`입니다. 원본 바이트는 `source_spritesheet.png`에 보존하고 편집하지 않았습니다. 원작 공식 이미지나 승인 에셋으로 취급하지 않으며, 배포에는 사용하지 않습니다.

원본 시트는 192×208 셀, 8열×11행인 v2 미니펫입니다. `build_codex_minipet_candidates.gd`는 셀을 공통 배율로 128×128 게임 후보 시트에 옮기며 새 선·표정·소품을 그리지 않습니다. idle·좌우 이동·손 흔들기·점프·실패·대기·작업·리뷰·시선 방향의 11행을 모두 보관합니다. 각 행의 프레임 수와 결과 해시는 [`manifest.json`](manifest.json)에 있습니다.

현재 게임 행동에 연결한 것은 치이카와의 `sticker_work` 하나입니다. 리뷰 행은 살펴보는 표정만 있고 스티커나 붙이는 손동작은 없으므로 [`sticker_work/action.json`](../chiikawa_action_clips/sticker_work/action.json)에 `representative_picture: true`를 표시했습니다. 다른 행은 해당 행동의 의미·기존 v1 클립과의 우선순위를 임의로 바꾸지 않도록 참고 후보로만 둡니다. 기존 치이카와 클립 15개의 이미지와 매니페스트는 그대로 유지합니다.

재생성 명령:

```sh
godot --headless --path godot --script res://tests/build_codex_minipet_candidates.gd -- /absolute/path/to/spritesheet.png
```
