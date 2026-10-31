# 회색 주민 GPT Walk S 4프레임 후보

## 결과

- Sprite Studio 배치: `gray_mob_walk_s_f2f75bdecb70`
- 기술 검증: `validated` (오류 0건, 경고 0건). `art/sprite_studio/reports/gray_mob_walk_s_f2f75bdecb70.json` 참조.
- 55px 확인 자료: [`qa/walk_s_55px_contact.png`](qa/walk_s_55px_contact.png), [`qa/walk_s_55px.gif`](qa/walk_s_55px.gif). 발의 좌우 교대는 보이지만, 실제 Godot 재생과 외형 검수는 남아 있습니다.
- 승인 상태: 미승인 후보. Sprite Studio의 `approve`·`build`·`export-godot`은 실행하지 않았습니다. 로컬 확인을 위해 환경 변수 `CHIIKAWA_GRAY_MOB_PREVIEW=1`일 때 첫 번째 임시 주민에만 연결했습니다.

## 생성 원본

아래 파일은 image_gen 출력 원본을 바이트 변경 없이 보관한 것입니다. SHA-256은 각 파일에 대응합니다.

| 프레임 | 파일 | SHA-256 |
| --- | --- | --- |
| 00 | `raw/walk_s_00_source.png` | `0f7e93d214925e52c12465dfadce4fd49131f716607e257c4462573db1ed0531` |
| 01 | `raw/walk_s_01_source.png` | `4ab9152372098c513880a871c8192ccccd83c20ded4bbaee5e3b902893ecb4a0` |
| 02 | `raw/walk_s_02_source.png` | `86d379262450471c2d83c013a90c0ff1fd44139fc346acb46bff2efc6311ec58` |
| 03 | `raw/walk_s_03_source.png` | `68c8482b6c9af6a9b7a20e5a6e35a57698084c9b0944af057c16d6ce2699bb20` |

## 동작 참고 자료

- 프레임 00은 프로젝트의 `godot/assets/candidates/chiikawa_walk_v2_pilot/walk_S_2.png`에서 발 부분을 추린 `references/chiikawa_walk_foot_pose_reference.png`를 참고했습니다. 크롭 SHA-256: `b1939b993fdcd4971d5fbb1c2d933dfe27945b64c0b0a08a9585d121194cb588`. 원본 SHA-256: `753808dbd6ab19429986daf7b98958bc09a4af22a8fb148d25f1e54db24fc9b8`.
- 프레임 01–03은 사용자가 내려받은 `chiikawa-dots-pets-all.zip` 안의 `chiikawa/spritesheet.png` 1번 행에서 걷는 발의 교대 리듬을 참고했습니다. 보관 크롭은 `references/chiikawa_pet_foot_cadence_strip.png`이며 SHA-256은 `3156b57e5305bb4a7d663a28926b7c2d2a0a1803ffcd126957730e282a59e430`입니다. ZIP SHA-256: `e7d47a0b2224e53312a404f31382f7eb6840fe4eb5e42ae075c0cef2ffe632d2`.
- 펫 시트와 프로젝트 파일은 동작 참고 자료입니다. 공식 원작 자료 또는 최종 승인 근거로 분류하지 않습니다.

## 다음 검수

`tools/sprite_studio/build_gray_mob_village_preview.py`는 검증된 원본 4장을 공통 배율로 정렬한 뒤, 높이 55px·발 기준선 y=112인 128×128 미리보기 프레임을 `godot/assets/candidates/gray_mob_gpt_v2_runtime/`에 만듭니다. `temporary_resident.gd`는 위 환경 변수에서만 화면 아래쪽(S)으로 이동할 때 4fps로 재생하고, 정지하거나 다른 방향으로 이동할 때 첫 프레임으로 돌아갑니다. `godot/tests/preview_gray_mob_village.gd`는 합성 Orca Worker를 마을에 배치해 실제 Godot GUI에서 아래쪽으로 반복 이동시킵니다. 최초 가로 이동 미리보기는 정면 그림이 옆걸음처럼 보이는 원인이어서 수정했습니다. Headless 실행에서는 4프레임 로딩, S 이동 중 프레임 진행, 가로 이동 중 정면 걷기 억제를 확인했습니다.

프로젝트 루트에서 `CHIIKAWA_GRAY_MOB_PREVIEW=1 godot --path godot --script res://tests/preview_gray_mob_village.gd`를 실행하면 마을 미리보기 창이 열립니다.

실루엣·발 교대·프레임 흔들림을 실제 창에서 확인한 뒤, 사람의 외형·출처 검수를 거쳐 후보 승인 여부를 결정합니다. 이 검수 전에는 Sprite Studio의 `approve`, `build`, `export-godot`을 실행하지 않습니다.
