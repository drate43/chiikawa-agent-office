# shisa 행동 크기 측정

정면 Live idle의 밝은 얼굴 면 중앙값을 기준으로 원본에 균일 배율을 적용합니다. 목표 폭은 65.28px, display_scale은 0.83696입니다. 원본 이미지는 수정하지 않았습니다. 수면은 웅크린 자세를 유지하고 얼굴 영역만 측정한 균일 배율을 사용합니다. 후보 이미지는 미승인입니다.

밝은 픽셀(alpha > 128, R > 210, G > 175, B > 145, 채널 최대차 < 90)의 한 행 내 좌우 범위를 측정했습니다. 일반 ROI는 x=5..122, y=20..84입니다. 카니 토벌은 무기 제외를 위해 x=5..94, y=35..79입니다. 행의 최댓값을 각 프레임에서 구하고 클립의 중앙값으로 배율을 정합니다. 밝은 소품이 머리와 겹치거나 누운 수면에서는 이 근사치가 머리 폭이 아닐 수 있습니다.

[보정 전](before.png) · [보정 후](after.png)

| 클립 | 원본과 SHA-256 | 프레임별 측정(px) | 이전 body_height | 환산 참고치 | 적용 배율 |
| --- | --- | --- | --- | --- | --- |
| context_studying/action.json | `godot/assets/candidates/shisa_study_context_v1/studying_S_0.png` `2ab3ca323e30162f4dfb3a6a7f91e9693c4a7f5902f283beeef2f9b78b52def0` | [82] | 84 | 96.72 | 0.7961 |
| context_studying/exam.json | `godot/assets/candidates/shisa_study_context_v1/studying_S_0.png` `2ab3ca323e30162f4dfb3a6a7f91e9693c4a7f5902f283beeef2f9b78b52def0` | [82] | 84 | 96.72 | 0.7961 |
| context_studying/sticker.json | `godot/assets/candidates/shisa_study_context_v1/studying_S_0.png` `2ab3ca323e30162f4dfb3a6a7f91e9693c4a7f5902f283beeef2f9b78b52def0` | [82] | 84 | 96.72 | 0.7961 |
| context_hunting/action.json | `godot/assets/candidates/shisa_hunt_context_v1/hunting.png` `74f100878b69f02f5fe7267792d6a30d16183d9361ca88e30f18c995948c0262` | [57] | 74 | 67.23 | 1.1453 |
| context_sleeping/action.json | `godot/assets/candidates/shisa_sleep_context_v1/sleeping.png` `bf8200ef44735abb8907e34a366f15aad636d090066ff1b4f98595909abf1e14` | [70] | 없음 | 얼굴 ROI | 1.3057 |
| codex_surprised/action.json | `godot/assets/candidates/codex_minipet_pack/shisa/failed.png` `914eea50f2d6b749b4d61a279980ec38c25da6fab7456e1883cf9874ab2e7e6b` | [83, 79, 82, 78, 78, 79, 78, 79] | 없음 | 93.18 | 0.8264 |
| codex_disappointed/action.json | `godot/assets/candidates/codex_minipet_pack/shisa/failed.png` `914eea50f2d6b749b4d61a279980ec38c25da6fab7456e1883cf9874ab2e7e6b` | [83, 79, 82, 78, 78, 79, 78, 79] | 없음 | 93.18 | 0.8264 |
| codex_idle/action.json | `godot/assets/candidates/codex_minipet_pack/shisa/idle.png` `5fc372567d3b528b08e709744cdac14ad9454416d7e4c5b0ba879ed311511be7` | [78, 78, 77, 78, 77, 78] | 없음 | 92.0 | 0.8370 |
| shisa_v1_ramen/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_ramen/sheet.png` `937c92608a08246f9a6a5762012659f472968391e64c4eb7343c6e4b7c1dc221` | [70, 69, 70, 70, 68, 70] | 없음 | 82.56 | 0.9327 |
| shisa_v1_study/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_study/sheet.png` `bc61b80bde4ac2dab7158b94819acc4a80292650bb32cafca1a0d54be8747c5d` | [71, 69, 70, 69, 68] | 없음 | 81.38 | 0.9462 |
| shisa_v1_serve/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_serve/sheet.png` `cf8d58b0555648c4c0aac98fd653ba9cf1540e86c84d1f84c6d92f27102410fb` | [70, 69, 66, 67] | 없음 | 80.21 | 0.9600 |
| shisa_v1_noodles/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_noodles/sheet.png` `be4e2142007519d9bd9172fe8b99e621b068abff8438cacadba07deae5834859` | [66, 66, 68, 67] | 없음 | 78.44 | 0.9816 |
| shisa_v1_field_work/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_field_work/sheet.png` `d20882f1874868c546ff801c80f9e826696545fe3854095d8ef3ef182b76ae77` | [70, 69, 69, 70] | 없음 | 81.97 | 0.9394 |
| shisa_v1_look_around/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_look_around/sheet.png` `bf8ba2884afb6cd9b29b2b1553351d0942da302c3a509ed5f395547eca6f1f28` | [66, 69, 74, 68] | 없음 | 80.79 | 0.9531 |
| shisa_v1_job_ticket/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_job_ticket/sheet.png` `41e165833cdd9a87acd18302b66bdbdafcdd6b06003ab54e864e3d11234d70d5` | [68, 63, 63, 68] | 없음 | 77.26 | 0.9966 |
| shisa_v1_grass_inspection/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_grass_inspection/sheet.png` `d726cbd2f835bdf8faccc5a06f60df3c5f1db5fd97dfb5df5eab727aa051dc4e` | [67, 67, 67, 67] | 없음 | 79.03 | 0.9743 |
| shisa_v1_signature_reaction/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_signature_reaction/sheet.png` `e7ad48268d5c7975fbf1d3e5d5fda58e8921d9907f9621e426683ded57c11012` | [70, 69, 71, 72, 70] | 없음 | 82.56 | 0.9327 |
| idle/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_look_around/sheet.png` `bf8ba2884afb6cd9b29b2b1553351d0942da302c3a509ed5f395547eca6f1f28` | [66, 69, 74, 68] | 없음 | 80.79 | 0.9531 |
| gathering/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_field_work/sheet.png` `d20882f1874868c546ff801c80f9e826696545fe3854095d8ef3ef182b76ae77` | [70, 69, 69, 70] | 없음 | 81.97 | 0.9394 |
| qualification_exam/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_study/sheet.png` `bc61b80bde4ac2dab7158b94819acc4a80292650bb32cafca1a0d54be8747c5d` | [71, 69, 70, 69, 68] | 없음 | 81.38 | 0.9462 |
| hunting/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_field_work/sheet.png` `d20882f1874868c546ff801c80f9e826696545fe3854095d8ef3ef182b76ae77` | [70, 69, 69, 70] | 없음 | 81.97 | 0.9394 |
| resting/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_look_around/sheet.png` `bf8ba2884afb6cd9b29b2b1553351d0942da302c3a509ed5f395547eca6f1f28` | [66, 69, 74, 68] | 없음 | 80.79 | 0.9531 |
| surprised/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_signature_reaction/sheet.png` `e7ad48268d5c7975fbf1d3e5d5fda58e8921d9907f9621e426683ded57c11012` | [70, 69, 71, 72, 70] | 없음 | 82.56 | 0.9327 |
| disappointed/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_look_around/sheet.png` `bf8ba2884afb6cd9b29b2b1553351d0942da302c3a509ed5f395547eca6f1f28` | [66, 69, 74, 68] | 없음 | 80.79 | 0.9531 |
| sticker_work/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_study/sheet.png` `bc61b80bde4ac2dab7158b94819acc4a80292650bb32cafca1a0d54be8747c5d` | [71, 69, 70, 69, 68] | 없음 | 81.38 | 0.9462 |
| grass_pull_hard/action.json | `godot/assets/candidates/shisa_action_clips/shisa_v1_field_work/sheet.png` `d20882f1874868c546ff801c80f9e826696545fe3854095d8ef3ef182b76ae77` | [70, 69, 69, 70] | 없음 | 81.97 | 0.9394 |

표의 환산 참고치는 배율 산출용 중간 수치이며 JSON의 `body_height`가 아닙니다. 행동별 `display_scale`을 저장하고 기존 몸 높이 측정값은 유지했습니다.

비교 이미지는 각 원본 첫 프레임을 Live 정면 고정 배율 기준으로 합성한 정적 비교이며 실제 엔진 화면이 아닙니다.

수면 얼굴 ROI는 x=20..74, y=60..84입니다. 얼굴 면 최대 폭 50px × 배율 1.305652 = 65.28px로 정면 얼굴 폭에 맞췄습니다. 기존 표의 수면 행 측정값은 몸이 포함된 일반 ROI의 참고값입니다.
