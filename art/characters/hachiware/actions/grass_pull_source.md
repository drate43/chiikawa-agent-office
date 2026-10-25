# 하치와레 잡초 뽑기 후보 제작 기록

- 상태: `inspired`, 미승인 후보입니다. 공식 자료에서 확인한 외형을 참고했으나, 네 동작 프레임의 정확한 포즈는 원작 장면으로 검증하지 않았습니다.
- 외형 참고: [애니메이션 공식 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html), [공식 상품의 후면 사진](https://chiikawamarket.jp/products/4571609371298), 로컬 공식 소개 이미지 `references/local/chiikawa/source_charapage.png`의 하치와레 정면입니다. 후면 상품 사진은 작은 파란 꼬리와 파란 머리 무늬의 보조 근거이며, 2D 원화로 취급하지 않습니다.
- 제작 입력: 공식 정면 이미지와 프로젝트의 기존 치이카와 잡초 뽑기 동작입니다. Codex 이미지 생성으로 후면 ready, grip, tug와 이동용 정면·측면 기준 자세를 각각 만들었습니다. 원본 이미지를 덮어쓰지 않았습니다.
- 환경 확인: Antigravity CLI `agy` 1.4.6의 대화형 창에서 내장 `image-generator` 서브에이전트를 실제 실행했습니다. `agy models`에는 대화용 모델만 표시되며 이미지 생성에 사용한 세부 모델명은 CLI 결과에서 확인되지 않았습니다. 별도 설치나 API 키 입력은 하지 않았습니다. 채택한 프로젝트 후보는 이전에 사용자가 허용한 Codex 이미지 도구로 제작했습니다.
- Antigravity 재시도 결과: 사용자가 전송을 승인한 공식 소개 이미지와 현재 후면 후보 PNG 두 장만 별도의 `/private/tmp/chiikawa-agy-z1lrDf/` 폴더에 복사해 입력했습니다. 첫 출력은 체크무늬가 그림에 들어가고 손 형태가 깨졌습니다. 서브에이전트가 배경·팔을 고치려고 두 번 더 자동 재생성했으나 흰 배경, 비정상적인 손·꼬리가 남았습니다. 세 파일 모두 실제로는 1024×1024 RGB JPEG였으며, 요청한 투명 PNG가 아니었습니다. 연속 실패를 확인하고 CLI 실행을 중단했으며 세 결과를 `rejected_1.jpg`부터 `rejected_3.jpg`로 임시 폴더에 보관했습니다. 프로젝트 에셋에는 반영하지 않았습니다. 다음 시도에서는 이미지 생성기의 투명 출력 지원 여부부터 확인해야 합니다.
- v2 수정: v1의 후면 ready·grip·tug에서 파란 꼬리가 빠져 있고 팔의 좌우 형태가 일관되지 않았습니다. 공식 후면 상품 사진과 기존 정면·후면 후보를 함께 참조해 세 후면 키포즈를 각각 다시 만들었습니다. v1은 보존하고 `godot/assets/candidates/hachiware_actions_v2/`만 마을 PoC에서 사용합니다. 정면·측면 키포즈는 v1에서 재사용합니다.
- 출력: v2 폴더의 `raw/` 원본 5장, `frame_0.png`부터 `frame_3.png`, `actions.res`, `walk_placeholder.res`, `action_manifest.tres`, `behavior_profile.tres`입니다. 프레임 순서는 ready → grip → tug → ready입니다.
- v2 입력 SHA-256: `raw/rear_ready.png` `65a3ef8c8349795f6563809b7dce0da299ae6d8bf546a06c20c4751bed6cb4b0`; `raw/rear_grip.png` `d3f3c8757f517c98196ff1958b88d1172c1086dcd5281c8c860857d83e507902`; `raw/rear_tug.png` `ab9223e6f854b29914d2bfef28226b023e0cadbd3e99b875b8a954555c413b83`입니다.
- 검증: v2 네 행동 프레임 모두 128×128 PNG RGBA, 모서리 알파 0, 발 하단 y=114입니다. 파란 무늬와 작은 파란 꼬리, 귀 2개, 팔 2개, 다리 2개를 프레임과 Godot GUI에서 육안 확인했습니다. 실제 공식 후면 2D 자료와의 일치는 미검증입니다.
- 재생성: `godot --headless --path ./godot --script res://tests/build_character_action_candidates.gd`를 실행합니다. 빌더는 원본 PNG를 읽고 투명 캔버스와 공통 발 기준으로 정렬합니다.
