# kani 행동 크기 측정

정면 Live idle의 밝은 얼굴 면 중앙값을 기준으로 원본에 균일 배율을 적용합니다. 목표 폭은 57.75px, display_scale은 0.91667입니다. 원본 이미지는 수정하지 않았습니다. 수면은 눕는 자세를 보존하며 얼굴 영역만 측정한 균일 배율을 사용합니다. 후보 이미지는 미승인입니다.

밝은 픽셀(alpha > 128, R > 210, G > 175, B > 145, 채널 최대차 < 90)의 한 행 내 좌우 범위를 측정했습니다. 일반 ROI는 x=5..122, y=20..84입니다. 카니 토벌은 무기 제외를 위해 x=5..94, y=35..79입니다. 행의 최댓값을 각 프레임에서 구하고 클립의 중앙값으로 배율을 정합니다. 밝은 소품이 머리와 겹치거나 누운 수면에서는 이 근사치가 머리 폭이 아닐 수 있습니다.

[보정 전](before.png) · [보정 후](after.png)

| 클립 | 원본과 SHA-256 | 프레임별 측정(px) | 이전 body_height | 환산 참고치 | 적용 배율 |
| --- | --- | --- | --- | --- | --- |
| context_hunting/action.json | `godot/assets/candidates/kani_hunt_context_v1/hunting_S_0.png` `181b2042f7e8966b919d4ddaa032ee1bc2ff52a1e66bb56468e9c908eabe42ba` | [77] | 84 | 102.67 | 0.7500 |
| context_sleeping/action.json | `godot/assets/candidates/kani_sleep_context_v1/sleeping_S_0.png` `69d5948c73140e057d8f87479f6be213af29b81af01c2719c11f9be27e9be117` | [74] | 없음 | 얼굴 ROI | 0.9167 |
| codex_surprised/action.json | `godot/assets/candidates/codex_minipet_pack/kani/failed.png` `86f3ccd7417453deb4cf0a4c48168b236d0ea6b907574c39469386224d990fd2` | [61, 62, 62, 62, 62, 62, 62, 62] | 없음 | 82.67 | 0.9314 |
| codex_disappointed/action.json | `godot/assets/candidates/codex_minipet_pack/kani/failed.png` `86f3ccd7417453deb4cf0a4c48168b236d0ea6b907574c39469386224d990fd2` | [61, 62, 62, 62, 62, 62, 62, 62] | 없음 | 82.67 | 0.9314 |
| codex_idle/action.json | `godot/assets/candidates/codex_minipet_pack/kani/idle.png` `a2d4be2f5fe62a6d89375c731743c43acffe4e98a43832ccd7b5409bb99f0ee1` | [63, 63, 63, 63, 63, 63] | 없음 | 84.0 | 0.9167 |
| kani_v1_ramen/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_ramen/sheet.png` `18b129a27881ee170e2407867c89a73fc1f00f0e012a9d265a53e89e1bf54e73` | [64, 65, 65, 65, 64, 64] | 없음 | 86.0 | 0.8953 |
| kani_v1_book/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_book/sheet.png` `6ce2a66f29bb893bb5e5b283203809e7828935d3e0d555f7a010a5f53b84f8ba` | [63, 63, 61, 64] | 없음 | 84.0 | 0.9167 |
| kani_v1_gift/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_gift/sheet.png` `8e96f1d8b5f5e633a3fb4cdeb4e4df6571fd79db23a6da732c955e1be59b3422` | [62, 63, 63, 60] | 없음 | 83.33 | 0.9240 |
| kani_v1_rice_ball/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_rice_ball/sheet.png` `4701848e16e81d347dcd2243eac059034c3d2ee9ef040876c424f30e9214d569` | [66, 65, 68, 66] | 없음 | 88.0 | 0.8750 |
| kani_v1_field_work/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_field_work/sheet.png` `5886b4e367e794e80759fa44945668755c8adb8155bc3844c03d5b5b0b08bb28` | [63, 67, 65, 66] | 없음 | 87.33 | 0.8817 |
| kani_v1_look_around/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_look_around/sheet.png` `5818a59b1c81e5b7fcb5e76688a3e231e37cb24699ce64ca5accf0ebf0d7a7ea` | [61, 65, 66, 69] | 없음 | 87.33 | 0.8817 |
| kani_v1_sort_books/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_sort_books/sheet.png` `42afde89f8718f8427f76f0d46f510890a1242d1ccbf83221e0caece0c5e6b5c` | [65, 65, 66, 69, 65] | 없음 | 86.67 | 0.8884 |
| kani_v1_job_ticket/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_job_ticket/sheet.png` `051e548bd559fa51764004e0af05523adcb6b6ec2573a42fd7cbbf04df2e1c27` | [63, 61, 61, 63] | 없음 | 82.67 | 0.9314 |
| kani_v1_grass_inspection/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_grass_inspection/sheet.png` `1d3590e14bd473397b678d359d407e32e6dd6563a1239eed31cbe9e12e0601ac` | [61, 61, 61, 61] | 없음 | 81.33 | 0.9468 |
| kani_v1_signature_reaction/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_signature_reaction/sheet.png` `9236c9b5d6d3e42c629334d9c0dc57defee0dbfeb0d052adfc86f0a2b8a5c376` | [65, 64, 64, 64, 64, 64, 65] | 없음 | 85.33 | 0.9024 |
| idle/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_rice_ball/sheet.png` `4701848e16e81d347dcd2243eac059034c3d2ee9ef040876c424f30e9214d569` | [66, 65, 68, 66] | 없음 | 88.0 | 0.8750 |
| gathering/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_field_work/sheet.png` `5886b4e367e794e80759fa44945668755c8adb8155bc3844c03d5b5b0b08bb28` | [63, 67, 65, 66] | 없음 | 87.33 | 0.8817 |
| qualification_exam/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_book/sheet.png` `6ce2a66f29bb893bb5e5b283203809e7828935d3e0d555f7a010a5f53b84f8ba` | [63, 63, 61, 64] | 없음 | 84.0 | 0.9167 |
| hunting/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_field_work/sheet.png` `5886b4e367e794e80759fa44945668755c8adb8155bc3844c03d5b5b0b08bb28` | [63, 67, 65, 66] | 없음 | 87.33 | 0.8817 |
| surprised/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_signature_reaction/sheet.png` `9236c9b5d6d3e42c629334d9c0dc57defee0dbfeb0d052adfc86f0a2b8a5c376` | [65, 64, 64, 64, 64, 64, 65] | 없음 | 85.33 | 0.9024 |
| disappointed/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_look_around/sheet.png` `5818a59b1c81e5b7fcb5e76688a3e231e37cb24699ce64ca5accf0ebf0d7a7ea` | [61, 65, 66, 69] | 없음 | 87.33 | 0.8817 |
| sticker_work/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_book/sheet.png` `6ce2a66f29bb893bb5e5b283203809e7828935d3e0d555f7a010a5f53b84f8ba` | [63, 63, 61, 64] | 없음 | 84.0 | 0.9167 |
| grass_pull_hard/action.json | `godot/assets/candidates/kani_action_clips/kani_v1_field_work/sheet.png` `5886b4e367e794e80759fa44945668755c8adb8155bc3844c03d5b5b0b08bb28` | [63, 67, 65, 66] | 없음 | 87.33 | 0.8817 |

표의 환산 참고치는 배율 산출용 중간 수치이며 JSON의 `body_height`가 아닙니다. 행동별 `display_scale`을 저장하고 기존 몸 높이 측정값은 유지했습니다.

비교 이미지는 각 원본 첫 프레임을 Live 정면 고정 배율 기준으로 합성한 정적 비교이며 실제 엔진 화면이 아닙니다.

수면 얼굴 ROI는 x=30..94, y=55..85입니다. 얼굴 면 최대 폭 63px × 배율 0.916667 = 57.75px로 정면 얼굴 폭에 맞췄습니다. 기존 표의 수면 행 측정값은 몸이 포함된 일반 ROI의 참고값입니다.
