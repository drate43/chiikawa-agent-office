# Codex 미니펫 전체 캐릭터 임시 후보

원본은 `/Users/ymkim/Desktop/chiikawa-dots-pets-all/`의 `spriteVersionNumber=2` 캐릭터별 `spritesheet.png`와 `pet.json`입니다. 이 폴더에 원본 복사본과 SHA-256, 셀 크기, 추출 행, 변환 프레임 해시를 보존했습니다. 입력 원본은 수정하지 않았습니다.

`build_codex_minipet_all_candidates.gd`가 192×208 셀을 128×128 후보 프레임으로 옮깁니다. 캐릭터별 좌우 달리기 16프레임에서 귀 같은 가는 상단을 제외한 몸 높이 중앙값을 측정합니다. 판정 방식은 `frame_geometry.gd`의 `body_height()`와 같습니다. 치이카와의 몸 높이 중앙값에 맞춘 배율을 `manifest.json`의 `visual_scale`에 기록하고, 그 배율로 모든 동작 행의 프레임 픽셀을 실제 리사이즈해 같은 128×128 캔버스에 저장합니다. 변환은 발 피벗을 중심으로 하며 귀를 포함한 나머지 실루엣은 그대로 남깁니다. 런타임에서는 동·서·대각에 이 후보를 쓰고, 해당 캐릭터의 실제 정면 대기 몸 높이에 맞춰 8방향 걷기 프레임을 정규화합니다. 따라서 걷기와 정지의 화면상 몸 높이를 맞추면서 우사기 귀 등 고유 실루엣은 유지합니다. 새 그림을 그리거나 원작 승인 에셋으로 판정하지 않으며 모든 결과는 `distribution_allowed: false`인 로컬 후보입니다.

| 대상 | 원본 폴더 | 사용 범위 |
| --- | --- | --- |
| 치이카와·하치와레·우사기·모몽가·쿠리만쥬·랏코·시사 | 같은 이름 | Live/Orca 캐스트의 정면 대기와 옆·대각 걷기 임시 그림 |
| 카니(후루혼야) | `furuhonya/` | 현재 캐스트 ID `kani`의 정면 대기와 옆·대각 걷기 임시 그림 |
| 아노코·데카츠요·시렌 | 같은 이름 | 후보만 보관하며 현재 캐스트에는 등록하지 않음 |

캐스트 연결은 `godot/scripts/cast_director.gd`의 `apply_codex_pet_walk_art()`입니다. 실제 세션에 배정될 때만 해당 캐릭터의 `idle_S`, `walk_E/W`, 사선 걷기 프레임을 덮어씁니다. 앞·뒤 방향과 행동 클립은 기존 후보를 유지합니다. 전체 파일·출처 매핑은 이 폴더의 `manifest.json`을 확인하세요.

재생성:

```sh
godot --headless --path godot --script res://tests/build_codex_minipet_all_candidates.gd -- /Users/ymkim/Desktop/chiikawa-dots-pets-all
```
