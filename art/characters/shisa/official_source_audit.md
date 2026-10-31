# Task62 시사 공식 정면 후보 검수

2026-10-25에 공식 아틀라스에서 시사 정면을 분리하고 Godot 4.7.2 GUI로 비교했습니다. **미승인·로컬 비교 전용**이며, 원본 크롭과 축소 후보를 구분해 보관합니다. 생성 모델이나 Gemini 결과는 사용하지 않았어요.

## 출처와 픽셀 보존 범위

- 공개 출처는 [애니메이션 공식 캐릭터 페이지](https://www.anime-chiikawa.jp/chara.html)와 [공식 아틀라스](https://www.anime-chiikawa.jp/images/characters/img_charapage.png)입니다. 페이지의 `js/main.js`에서 `code:"sisa", name:"シーサー"`와 아틀라스 참조를 확인했습니다.
- 작업 경로는 `pwd`로 `/Users/ymkim/Desktop/playground/chiikawa_agent_office`를 확인했습니다. 시작 전에 `coding-guardrails`와 `karpathy-guidelines`를 읽었습니다.
- 웹 아틀라스를 메모리로 내려받아 로컬 `references/local/chiikawa/source_charapage.png`와 SHA-256이 같음을 확인했습니다. 원본 파일은 수정하지 않았어요.
- 아틀라스는 3766×463 팔레트 PNG입니다. RGBA 변환 후 alpha>0 연결 영역 중 시사에 해당하는 반열린 좌표 `(2636,0,3034,355)`를 분리했습니다. 다음 캐릭터는 x=3038부터이므로 섞이지 않습니다.
- `official_front_source_rgba.png`는 398×355 원본 크기 크롭입니다. 모든 RGBA 바이트가 원본의 같은 영역과 일치합니다.
- `official_front_S.png`는 원본 크롭을 Pillow `Image.Resampling.NEAREST`로 96×86으로 축소하고, 투명 RGBA 128×128 캔버스의 `(16,28)`에 마스크 없이 복사한 결과입니다. 모든 후보 RGBA 값은 원본 값의 선택이며 색·알파 보간이나 새 그림은 없습니다. 축소에서 생략된 원본 픽셀까지 보존하는 파일은 별도 원본 크롭이에요.
- 128px 제한과 원본 크기 차이는 coordinator에게 질의했으며, 원본 RGBA 크롭 별도 보존과 nearest-neighbor 후보 제작을 승인받았습니다.

## 파일과 SHA-256

모든 경로는 프로젝트 루트 기준이에요.

| 파일 | SHA-256 |
| --- | --- |
| `references/local/chiikawa/source_charapage.png` | `856b8b0e181c4a1c2a826816ed0b19eaad271fb580e76c5b21273885ec0ff07e` |
| `godot/assets/candidates/shisa_front_poc/official_front_source_rgba.png` | `a29db923dcf76343a2188d559a7c4ba92f4f10fc999c8635612dfde711ab7e4c` |
| `godot/assets/candidates/shisa_front_poc/official_front_S.png` | `7f0a9306dec37def311622e666530b263ab36e475634b72c258c4860306c6bae` |
| `docs/images/captures/characters/shisa/task62-shisa-official-compare.png` | `ba3f857ca212619bc9991dac079ae397eb88c26fb04c8e6de0a5f869c582bd64` |
| `godot/tests/test_shisa_official_front_preview.gd` | `d7e2769686757a6d9b1a7ec450c1d80589df2d2181468578fb10768a3de8d3bb` |

## 구조와 alpha 검수

| 검사 | 결과 |
| --- | --- |
| 팔·발 | 좌우 팔 2개·아래 발 2개 육안 확인 |
| 귀·갈기·몸통 | 양쪽 귀와 주황 갈기, 크림색 몸통 및 얼굴 유지 |
| 후보 크기·형식 | 128×128 RGBA8 |
| 가시 영역 | alpha>0 기준 `(16,28)`부터 `(112,114)` 미만, 96×86 |
| alpha | 외부 패딩 전부 0, 부분 투명 픽셀 72개, 원본 alpha 선택값 유지 |
| 후보 가장자리 | 상28·좌16·우16·하14px 여백, 추가 잘림 없음 |
| 발 Pivot | 캔버스 기준 `(64,114)`, 발 마지막 픽셀 y=113 |
| 원본 가장자리 제한 | 원본 크롭 y=0에 alpha>0 픽셀 6개, 귀 윗선의 완전성 판정 보류 |

귀 상단은 공개 아틀라스 자체의 경계에 닿습니다. 후보 제작 중 새로 자르지는 않았지만, 경계 바깥 형태를 복원하거나 완전하다고 판정하지 않았어요. 정면 포즈만 확인했으며 방향별 걷기나 행동 시트는 검수 대상이 아닙니다.

## 실행 증거와 실제 표시 크기

실행 명령은 아래와 같아요.

```sh
godot --path godot --script res://tests/test_shisa_official_front_preview.gd
```

Godot 4.7.2 OpenGL/Metal GUI가 종료 코드 0으로 실행됐습니다. `SHISA DATA PASS`와 `SHISA GUI PASS`를 출력했고, [900×600 캡처](../../../docs/images/captures/characters/shisa/task62-shisa-official-compare.png)를 실제 viewport에서 저장했습니다. **GUI_TESTED**이며 headless 이미지를 GUI 증거로 사용하지 않았어요.

프리뷰는 현재 세 캐릭터의 `idle_S` 리소스를 사용해요. 치이카와에 해당 애니메이션이 없으면 기존 런타임과 같은 `chiikawa_user_sheet/idle_S.png`로 돌아갑니다. 우사기는 `mock_agent.gd`의 표시 배율 1.1과 세로 보정 -5를 반영했고, 나머지는 1.0입니다.

| 캐릭터 | 가시 영역 원본 | 표시 배율 | 화면 표시 크기 | 화면 발 y |
| --- | --- | --- | --- | --- |
| 치이카와 | 76×83 | 1.0 | 76×83 | 302 |
| 하치와레 | 77×85 | 1.0 | 77×85 | 302 |
| 우사기 | 73×112 | 1.1 | 80.3×123.2 | 302 |
| 시사 후보 | 96×86 | 1.0 | 96×86 | 302 |

시사 높이는 치이카와·하치와레와 가깝고 갈기 포함 폭은 각각 약 26.3%·24.7% 넓습니다. 공식 비율을 유지한 비교 후보이므로 표시 폭을 강제로 같게 만들지는 않았어요. nearest 축소로 기존 세 캐릭터보다 외곽선이 거칠게 보이며 최종 스타일 적합성도 승인 전 검토가 필요합니다.

추가 Python 검사에서 원본 크롭 RGBA 바이트 일치, 후보의 nearest 축소 바이트 일치, 후보에 원본에 없는 RGBA 값이 없음을 확인했습니다. 검수 후 원본 SHA-256도 시작 시점과 동일했습니다.

월드 캐릭터 등록과 `generated/` 승격은 수행하지 않았습니다. 비교 화면의 기존 세 캐릭터는 inspired·미승인 상태이고, 시사는 공식 픽셀 유래·미승인 상태입니다. 합성 테스트 에셋과 승인 에셋의 경계는 [ASSET_ARCHITECTURE.md](../../../docs/ASSET_ARCHITECTURE.md)를 따릅니다.
