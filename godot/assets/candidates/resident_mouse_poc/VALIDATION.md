# 임시 주민 외형 PoC 검증

명칭 정정: 게임에서 가리키는 역할은 회색 **모브 주민**입니다. 아래의 생쥐 표기는 당시 오리지널 이미지 생성 콘셉트의 기록이며, 원작 주민의 종을 확정한 뜻이 아닙니다. 현재 런타임은 사용자가 제공한 색깔 옷 주민 이미지 기반의 라벤더·연두·분홍·흰색 후보를 배치 번호에 따라 표시합니다. 원본·해시·검증은 [주민 외형 기록](../../../../docs/RESIDENT_MOUSE_VARIANT.md)을 따릅니다. 아래의 v1 검증 기록은 교체 전 기록입니다.

2026-10-25 Orca Run `run_a29ee1ce6c2e`, Worker `ctx_ff5afa2ea1af`에서 기술 검증을 통과한 오리지널 생쥐 후보를 연결했습니다. 치이카와 원작 캐릭터나 승인된 배포 에셋으로 취급하지 않아요. 새 이미지를 생성하지 않았으며, 입력 원본도 보존했어요.

| 파일 | SHA-256 | 판정 |
| --- | --- | --- |
| `art/characters/residents/gemini_field_mouse_trial_20261025.png` | `96ee6298ed2d9632a3f7ed2efd6a7e969bf4bc9711760d3395e28d5680cc5aa7` | 불투명 체크무늬 배경, 입력으로 사용하지 않음 |
| `art/characters/residents/gemini_field_mouse_chromakey_20261025.png` | `045d50826f2c0799b54df05b976e9934a66e6c9b2da7fe3587679fa8a8cbc876` | 불투명 마젠타 배경, 입력으로 사용하지 않음 |
| `art/characters/residents/gemini_field_mouse_alpha_candidate.png` | `c2c039c0ca1c5a5a40f265cf4baf06efb7ec842f3a9c699c8e884092f77f1898` | 제공된 수동 크로마키 RGBA 입력 |
| `resident_mouse.png` | `ced4dc1580a6442c4293ae2bf27626153804ba5975d4ba2a9371399fa6096576` | 미승인 로컬 PoC 후보 |

입력의 알파가 0보다 큰 영역 `(31,32)–(96,114)`을 잘라 Pillow LANCZOS로 44×55px로 축소한 뒤, 투명한 128×128 RGBA 캔버스의 `(42,57)`에 배치했습니다. 발 바닥 다음 좌표 `(64,112)`가 런타임 원점이며, 실제 그리기 위치는 `temporary_resident.gd`가 원본입니다. 원본의 마젠타 조건 `R > 1.5G && B > 1.5G`에 해당하는 47px은 모두 알파 32/255 이하였고, 출력에서도 알파 32/255 초과 마젠타 픽셀은 0개입니다.

입력 확대본과 실제 마을 GUI를 육안으로 확인했어요. 두 귀·두 팔·두 발이 구분되고, 캔버스 가장자리에 닿거나 잘린 부위와 추가 팔다리는 보이지 않았습니다. 정면 한 장을 재사용하므로 걷는 방향별 외형·걷기 프레임은 없고, 축소된 윤곽이 다소 부드러워요. 기존 상태 라벨과 귀 위쪽 간격은 좁지만 읽을 수 있으며, 라벨 배치는 변경하지 않았어요.

`.gdignore`로 이 폴더의 후보·검증 이미지를 Godot 리소스 가져오기 대상에서 제외합니다. 런타임은 로컬 PNG를 읽고, 파일이 없으면 기존 원·사각형 주민을 그립니다. `generated/`로 승격하지 않았고, 실제 릴리스 내보내기는 **NOT_TESTED**예요. 사용자 정의 내보내기 필터에서도 후보 폴더 제외를 유지해야 합니다.

Godot `4.7.2.stable.official.ed1daf0bf`에서 다음 명령이 모두 종료 코드 0으로 통과했습니다.

```sh
godot --headless --path godot --script res://tests/test_resident_mouse_poc.gd
godot --headless --path godot --script res://tests/test_resident_stroll.gd
godot --headless --path godot --script res://tests/test_resident_greeting.gd
godot --headless --path godot --script res://tests/test_resident_hamlet.gd
godot --path godot --script res://tests/test_resident_mouse_poc.gd -- --fixture-gui
```

집중 테스트는 후보 로드·투명 여백·55px 높이·발 기준점·마젠타 수치·파일 누락 시 fallback·기존 이동 속도·주민 클릭 상세·상태 및 인사 라벨을 확인합니다. 기존 테스트는 산책·중복 스냅샷·단절/재연결·작업 전환·인사·완료 퇴장을 검사합니다. 모두 합성 이벤트이며 실제 Live Worker 연결은 **NOT_TESTED**예요.

GUI는 Apple M4 Pro의 OpenGL Compatibility에서 900×600, 카메라 확대율 1.0으로 실행했습니다. [후보 표시](village_candidate.png)와 [기존 도형 복귀](village_fallback.png)를 확인했으며, 원래 캡처 경로는 `/private/tmp/chiikawa-resident-mouse-candidate.png`와 `/private/tmp/chiikawa-resident-mouse-fallback.png`입니다. 기존 사용자 GUI·Bridge는 종료하지 않았습니다.

변경 경로는 `godot/scripts/temporary_resident.gd`, `godot/tests/test_resident_mouse_poc.gd`, 이 폴더의 `.gdignore`·`resident_mouse.png`·`village_candidate.png`·`village_fallback.png`·`VALIDATION.md`, `docs/REAL_AGENT_INTEGRATION.md`의 기존 외형 설명 한 문장입니다. 메인 캐릭터·월드·Bridge·기존 후보 에셋은 수정하지 않았습니다.
