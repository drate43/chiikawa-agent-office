# 우사기 잡초 뽑기 후보 제작 기록

- 상태: `inspired`, 미승인 후보입니다. 공식 자료에서 확인한 외형을 참고했으나 네 동작 프레임의 정확한 포즈는 원작 장면으로 검증하지 않았습니다.
- 외형 참고: [애니메이션 공식 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html), [공식 상품의 후면 사진](https://chiikawamarket.jp/products/4571609387954), 로컬 공식 소개 이미지 `references/local/chiikawa/source_charapage.png`의 우사기 정면입니다. 상품 사진의 옅은 귀 뒷면과 작은 흰 꼬리를 후면 후보에 반영했습니다.
- 제작 입력: 공식 정면 및 후면 상품 사진과 프로젝트의 기존 치이카와 잡초 뽑기 동작입니다. Codex 이미지 생성으로 후면 ready, grip, tug와 이동용 정면·측면 기준 자세를 각각 만들었습니다. 원본 이미지를 덮어쓰지 않았습니다.
- 환경 확인: Antigravity CLI `agy` 1.4.6의 이미지 도구 인터페이스 확인 질의가 응답 없이 지연되어 중단했고, 이전에 사용자가 허용한 Codex 이미지 도구로 제작했습니다. 별도 설치나 API 키 입력은 하지 않았습니다.
- 실패와 수정: 최초 후면 ready 후보의 귀 뒷면이 분홍색이고 꼬리가 큰 크림색 원이었습니다. 공식 상품의 후면 사진을 추가 입력한 뒤 옅은 귀 뒷면과 작은 흰 꼬리로 재생성했습니다. 최초 후보는 사용하지 않았습니다.
- 출력: `godot/assets/candidates/usagi_actions_v1/raw/`의 원본 5장, 같은 폴더의 `frame_0.png`부터 `frame_3.png`, `actions.res`, `walk_placeholder.res`, `action_manifest.tres`, `behavior_profile.tres`입니다. 프레임 순서는 ready → grip → tug → ready입니다.
- 입력 SHA-256: `raw/rear_ready.png` `2b997b4100fb19adec97bf3a21e34982f0160940303dfe5fa78a7623665b8805`; `raw/rear_grip.png` `fe54cc54283312d0b4919151bdb34dfd460ec587f5393e5eff021b80ad54b4c4`; `raw/rear_tug.png` `a3de73e5014097b2cadd6ec420086c2ce908e35572276800b4d5a2943d77ce12`입니다.
- 검증: 네 행동 프레임 모두 128×128 PNG RGBA, 모서리 알파 0, 발 하단 y=114입니다. 긴 귀 2개, 팔 2개, 다리 2개와 작은 흰 꼬리를 비교 화면과 Godot GUI에서 육안 확인했습니다. 2D 공식 후면 원화와 픽셀 단위 일치는 미검증입니다.
- 재생성: `godot --headless --path ./godot --script res://tests/build_character_action_candidates.gd`를 실행합니다. 빌더는 원본 PNG를 읽고 투명 캔버스와 공통 발 기준으로 정렬합니다.

## v2 꼬리·신체 구조 수정 (2026-10-23)

- 사용자가 제공한 만화 예시는 정면·측면 비율 참고이며 원작자 게시물인지는 확인하지 못했습니다. 사용자가 제공한 애니메이션 장면의 왼쪽 우사기와 [공식 우사기 후면 상품](https://chiikawamarket.jp/products/4571609387954)에서 작은 밝은 꼬리의 위치를 대조했습니다. 잡초 뽑기 후면 자세 자체는 여전히 `inspired`입니다.
- Antigravity CLI `agy` 1.4.6에서 만화 예시 한 장으로 후면을 한 번 생성했습니다. 출력 JPEG `~/.gemini/antigravity-cli/brain/f0af7ae1-48b5-44ad-80d7-7479c75e94b1/usagi_rear_standing_1792753656269.jpg`는 불투명한 분홍 배경, 끊긴 귀 연결선과 꽃 모양 꼬리 때문에 폐기했습니다. 같은 프롬프트를 반복하지 않았습니다.
- Codex 이미지 편집에서 기존 후면과 사용자가 준 꼬리 참고를 함께 입력해 `godot/assets/candidates/usagi_actions_v2/raw/`의 ready·grip을 새로 만들었습니다. 지나치게 큰 둥근 꼬리를 작고 약간 불규칙한 흰 털뭉치로 바꿨습니다. `rear_ready.png` SHA-256 `a7a3d7dafeff36360dba28b65e610a07f6526aae1a1fb0bd8071e94f78590ee9`, `rear_grip.png` SHA-256 `ff332ac004e996fc27326c6162ee4576838540147866d5f80e9ad087675512e8`입니다.
- 별도 tug 생성물에는 다리처럼 보이는 돌출부가 하나 더 생겨 폐기했습니다. 연속 생성 실패 뒤 `rear_tug.png`에는 검수한 grip 이미지를 복사하고, 기존 `mock_agent.gd`의 우사기 상승·회전 연출을 사용합니다. 신체 구조와 꼬리가 프레임마다 바뀌지 않도록 한 임시 처리입니다.
- v2의 이동용 정면·측면은 아직 v1 원본입니다. 사용자가 준 만화 예시보다 선과 얼굴이 무거우며, 정면·측면 원작 일치와 실제 후면 당기기 자세는 미완성입니다. v2도 미승인 후보입니다.

## v3 공통 화면 스타일 보정 (2026-10-23)

- Godot 세 캐릭터 동시 재생에서 v2 우사기만 선이 현저히 가늘고 흐려 보였습니다. [공식 애니메이션 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)의 짙은 갈색 선·평면 색, 치이카와·하치와레 현재 후면 후보를 함께 참고해 우사기 후면 ready와 grip을 다시 생성했습니다. 원작 만화 예시의 가는 선과 애니메이션의 선 굵기는 서로 다르므로, 이번 런타임 시트는 애니메이션 소개의 화면 스타일을 기준으로 맞췄습니다.
- 현재 런타임 입력은 `godot/assets/candidates/usagi_actions_v3/raw/`입니다. `rear_ready.png` SHA-256 `8674b53e0a064f220e0dda0aa7eb0bb41c0d71367d89bd55455d25a9261293bd`, `rear_grip.png` SHA-256 `21d070dc78036a65b89b8a3e90638a471de6f1ea4f0dc7254d987f1bf4373f5c`입니다. 구조가 깨진 tug 생성물은 계속 제외하고 grip 프레임을 Godot 이동·회전 연출에 재사용합니다.
- v1과 v2는 보존했습니다. v3의 정면·측면은 아직 v1 원본이어서 세 방향의 완전한 화풍 통일이나 실제 원작 잡초 뽑기 후면 포즈 검증은 끝나지 않았습니다. 최신 애니메이션 218화는 우사기의 높은 에너지와 점프 반응의 근거가 되지만, 현재 게임의 정확한 팔 자세 근거는 아닙니다.

## 원작·애니 후면 근거와 Gemini 재시도 (2026-10-23)

- [나가노 원작자 게시물](https://x.com/ngnchiikawa/status/1352932707366440961)의 2021년 1월 23일 만화에서 우사기의 정면과 후면을 직접 확인했습니다. [애니 66화 캡처가 실린 팬 블로그](https://ameblo.jp/kobato00/entry-12803583687.html)의 후면 장면도 대조했습니다. [애니 공식 66화 예고](https://x.com/anime_chiikawa/status/1659121654012981250)는 회차 확인용이며 해당 게시물의 미리보기 사진에는 후면이 나오지 않습니다. 원작과 애니 장면에서 꼬리는 작고 불규칙한 흰 털뭉치로 보이며, v3의 중앙에 붙은 테두리 있는 둥근 꼬리와 다릅니다. 이는 **후면 외형** 근거이며 잡초를 당기는 정확한 키포즈의 근거는 아닙니다.
- 사용자가 이미지 생성은 Gemini만 사용하도록 지정했습니다. 이후 Codex 이미지 생성 결과는 채택하지 않았습니다. Antigravity CLI 1.4.6의 Gemini 이미지 생성에 현재 v3, 위 원작 그림, 애니 66화 후면을 전달해 한 번 생성하고, 실패를 명시해 입력 우선순위와 배경 조건을 바꿔 한 번 더 요청했습니다.
- 첫 결과 `/private/tmp/chiikawa-gemini-usagi-reference/usagi_rear_gemini_edit.jpg`는 중앙의 장식 같은 꼬리와 불투명한 흰 배경 때문에 폐기했습니다. 두 번째 결과 `/private/tmp/chiikawa-gemini-usagi-reference/usagi_rear_chroma_v2.jpg`도 꼬리가 중앙의 별 모양이며 배경이 불투명한 초록색이어서 폐기했습니다. 두 파일 모두 실제 형식은 1024×1024 RGB JPEG로 알파 채널이 없습니다. 연속 두 번 실패해 자동 재생성을 중단했고, 어느 것도 프로젝트 에셋에 연결하지 않았습니다.
- 다음 후보는 원작·애니의 작은 털뭉치 꼬리와 기존 세 캐릭터의 화면 비율을 함께 충족해야 합니다. 검증 전까지 v3는 미승인 후보로 유지합니다.
