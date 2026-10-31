# rakko 행동 크기 측정

정면 Live idle의 밝은 얼굴 면 중앙값을 기준으로 원본에 균일 배율을 적용합니다. 목표 폭은 66.54px, display_scale은 0.95062입니다. 원본 이미지는 수정하지 않았습니다. 수면은 눕는 자세를 보존하며 얼굴 영역만 측정한 균일 배율을 사용합니다. 후보 이미지는 미승인입니다.

밝은 픽셀(alpha > 128, R > 210, G > 175, B > 145, 채널 최대차 < 90)의 한 행 내 좌우 범위를 측정했습니다. 일반 ROI는 x=5..122, y=20..84입니다. 카니 토벌은 무기 제외를 위해 x=5..94, y=35..79입니다. 행의 최댓값을 각 프레임에서 구하고 클립의 중앙값으로 배율을 정합니다. 밝은 소품이 머리와 겹치거나 누운 수면에서는 이 근사치가 머리 폭이 아닐 수 있습니다.

[보정 전](before.png) · [보정 후](after.png)

| 클립 | 원본과 SHA-256 | 프레임별 측정(px) | 이전 body_height | 환산 참고치 | 적용 배율 |
| --- | --- | --- | --- | --- | --- |
| context_hunting/action.json | `godot/assets/candidates/rakko_hunt_context_v1/hunt_S_0.png` `84ef617ff4fba560ddd34dd8a4018ebf3c73c92600ed1fd1bd743f27182ebc02` | [67] | 87 | 77.53 | 0.9932 |
| context_sleeping/action.json | `godot/assets/candidates/rakko_sleep_context_v1/sleep_S_0.png` `b6a1f15fc78c97d0a813371ed86c717c114cca981ccf53fa68d458a8c54600de` | [91] | 없음 | 얼굴 ROI | 1.0397 |
| codex_surprised/action.json | `godot/assets/candidates/codex_minipet_pack/rakko/failed.png` `ca6700b7306b2d3cdc027d2ffd68beaf93b7032ab3a1bcc038f0a432d40e49e5` | [69, 69, 69, 69, 69, 69, 69, 69] | 79.84 | 79.84 | 0.9644 |
| codex_disappointed/action.json | `godot/assets/candidates/codex_minipet_pack/rakko/failed.png` `ca6700b7306b2d3cdc027d2ffd68beaf93b7032ab3a1bcc038f0a432d40e49e5` | [69, 69, 69, 69, 69, 69, 69, 69] | 79.84 | 79.84 | 0.9644 |
| codex_idle/action.json | `godot/assets/candidates/codex_minipet_pack/rakko/idle.png` `bd1de974fc6ece59d83f1e5451b1c3322e5b994717736442d123717086124622` | [70, 70, 69, 69, 70, 70] | 81.0 | 81.0 | 0.9506 |
| rakko_v1_ramen/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_ramen/sheet.png` `4ef58bbc5c7686690a093c485e9233f2ad9bb7b814864721c70a6bcf4fbd4c63` | [68, 66, 67, 67, 68, 68] | 78.11 | 78.11 | 0.9858 |
| rakko_v1_mentor/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_mentor/sheet.png` `ff7efdde03a499238e7da98e6885f292fbf28bb4b4aefbbdcd2dd15b25a22a0f` | [70, 69, 70] | 81.0 | 81.0 | 0.9506 |
| rakko_v1_dessert/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_dessert/sheet.png` `15157a92ffab1bf7d3c8c1a75f2988eb70b3022317a53c98c9ecc8141b8a685c` | [73, 68, 69, 70] | 80.42 | 80.42 | 0.9575 |
| rakko_v1_read/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_read/sheet.png` `ce78f05daf3ec16f2208406ec9f35ef874ab0b1b268498ee8ea22f1c21780fa2` | [69, 68, 68, 70] | 79.26 | 79.26 | 0.9715 |
| rakko_v1_field_work/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_field_work/sheet.png` `d261871cf01232854677f25576b422a6c8b4898a887efff87df206318d8983d0` | [76, 69, 79, 68] | 83.89 | 83.89 | 0.9179 |
| rakko_v1_look_around/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_look_around/sheet.png` `9f012badf658114c410f08debbe84fa144c2b9d68f0efb9eb050ff8969ff556c` | [73, 71, 76, 70] | 83.31 | 83.31 | 0.9243 |
| rakko_v1_job_ticket/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_job_ticket/sheet.png` `c1a31fd296af1390b844756bb133b9147e1e2621f782bf6c4821affe9efeb9c8` | [73, 69, 69, 73] | 82.16 | 82.16 | 0.9372 |
| rakko_v1_grass_inspection/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_grass_inspection/sheet.png` `34331203d3d60f6ace0736b4874094efb1b0597d934875ad95cd1f547c893bbe` | [71, 74, 74, 71] | 83.89 | 83.89 | 0.9179 |
| rakko_v1_signature_reaction/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_signature_reaction/sheet.png` `24a79b61e1ffe591e25fe6915aeeea8733ab67ed3c2c57c047fbd82349f3deb9` | [69, 71, 72, 72, 69, 69] | 81.0 | 81.0 | 0.9506 |
| idle/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_look_around/sheet.png` `9f012badf658114c410f08debbe84fa144c2b9d68f0efb9eb050ff8969ff556c` | [73, 71, 76, 70] | 없음 | 83.31 | 0.9243 |
| gathering/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_field_work/sheet.png` `d261871cf01232854677f25576b422a6c8b4898a887efff87df206318d8983d0` | [76, 69, 79, 68] | 없음 | 83.89 | 0.9179 |
| qualification_exam/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_mentor/sheet.png` `ff7efdde03a499238e7da98e6885f292fbf28bb4b4aefbbdcd2dd15b25a22a0f` | [70, 69, 70] | 없음 | 81.0 | 0.9506 |
| hunting/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_field_work/sheet.png` `d261871cf01232854677f25576b422a6c8b4898a887efff87df206318d8983d0` | [76, 69, 79, 68] | 없음 | 83.89 | 0.9179 |
| resting/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_look_around/sheet.png` `9f012badf658114c410f08debbe84fa144c2b9d68f0efb9eb050ff8969ff556c` | [73, 71, 76, 70] | 없음 | 83.31 | 0.9243 |
| surprised/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_signature_reaction/sheet.png` `24a79b61e1ffe591e25fe6915aeeea8733ab67ed3c2c57c047fbd82349f3deb9` | [69, 71, 72, 72, 69, 69] | 없음 | 81.0 | 0.9506 |
| disappointed/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_look_around/sheet.png` `9f012badf658114c410f08debbe84fa144c2b9d68f0efb9eb050ff8969ff556c` | [73, 71, 76, 70] | 없음 | 83.31 | 0.9243 |
| sticker_work/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_mentor/sheet.png` `ff7efdde03a499238e7da98e6885f292fbf28bb4b4aefbbdcd2dd15b25a22a0f` | [70, 69, 70] | 없음 | 81.0 | 0.9506 |
| grass_pull_hard/action.json | `godot/assets/candidates/rakko_action_clips/rakko_v1_field_work/sheet.png` `d261871cf01232854677f25576b422a6c8b4898a887efff87df206318d8983d0` | [76, 69, 79, 68] | 없음 | 83.89 | 0.9179 |

표의 환산 참고치는 배율 산출용 중간 수치이며 JSON의 `body_height`가 아닙니다. 행동별 `display_scale`을 저장하고 기존 몸 높이 측정값은 유지했습니다.

비교 이미지는 각 원본 첫 프레임을 Live 정면 고정 배율 기준으로 합성한 정적 비교이며 실제 엔진 화면이 아닙니다.

수면 얼굴 ROI는 x=12..78, y=47..83입니다. 얼굴 면 최대 폭 64px × 배율 1.039738 = 66.54px로 정면 얼굴 폭에 맞췄습니다. 기존 표의 수면 행 측정값은 몸이 포함된 일반 ROI의 참고값입니다.
