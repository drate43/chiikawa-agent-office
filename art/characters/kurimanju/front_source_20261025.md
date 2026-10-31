# 쿠리만쥬 정면 후보 기록

- 공식 출처: [애니메이션 캐릭터 페이지](https://www.anime-chiikawa.jp/chara.html)의 [정면 캐릭터 아틀라스](https://www.anime-chiikawa.jp/images/characters/img_charapage.png). 기존 로컬 원본 `references/local/chiikawa/source_charapage.png`(3766×463, SHA-256 `856b8b0e181c4a1c2a826816ed0b19eaad271fb580e76c5b21273885ec0ff07e`)를 재사용했습니다.
- 원본 픽셀 추출: 아틀라스 `(1458, 0, 1765, 352)` 영역을 [컵을 든 정면 참고](../../../references/local/kurimanju/front_with_cup.png)로 저장했습니다. 307×352 RGBA, SHA-256 `cf0f80d58d41f48e032f93601b2aefce081401c10a6f717f635fb8964ac56dec`입니다.
- 로컬 게임 크기 후보: [front_reference_S.png](../../../godot/assets/candidates/kurimanju_front_poc/front_reference_S.png)는 위 원본을 비율 유지로 74×85까지 축소하고, 128×128 투명 캔버스의 발 기준 `(64, 114)`에 배치한 파생 파일입니다. SHA-256 `f4a97b2200a855eaf9047c4cd240d49f47c6d5c15c253c126921a8e2bf7a77c0`입니다. 그림이나 신체 구조를 새로 생성하지 않았습니다.
- 검증: `godot/tests/test_kurimanju_front_preview.gd`에서 RGBA8·128×128·투명 바깥쪽·발 기준을 headless로 확인했습니다. 별도 Godot GUI [기존 세 캐릭터와 1:1 비교](../../../docs/images/captures/characters/kurimanju/kurimanju-front-compare.png)도 캡처했습니다. 키와 발 정렬은 비슷하지만 컵을 든 원본 포즈이므로 **중립 Idle이나 걷기 포즈로 승인하지 않았습니다**. 캐릭터 등록과 런타임 리소스는 바꾸지 않았습니다.

## Gemini 중립 포즈 시험

- [Gemini 웹 Pro 대화](https://gemini.google.com/app/94bf1fbbb3f0236f)에 공식 컵 정면과 기존 세 캐릭터 크기 비교 이미지를 넣고, 컵과 그 팔만 고치고 나머지 픽셀을 유지하도록 한 번 요청했습니다. 실제 이미지 생성 백엔드 모델 ID는 확인되지 않았습니다.
- [생성 결과](gemini_neutral_trial_20261025.png)는 화면에 표시된 이미지를 PNG로 복사한 893×1024 파일입니다. SHA-256 `86475fd890208cb4245e46ec1f69094eb65261cc2bd5bdecfad5ec648ef5dc42`이며 알파가 255~255라 배경은 불투명합니다.
- **REJECTED**: 컵은 없어졌지만 얼굴·몸통 비율과 선 두께가 변했고, 귀 옆과 아래쪽 몸통 외곽선이 끊겼습니다. 원본 보존 편집에 실패했으므로 게임 후보나 릴리스 에셋으로 사용하지 않았습니다. 같은 전체 이미지 편집 방식을 반복하지 않습니다. 다음 시도에는 실제 영역 마스크 편집이나 다른 공식 포즈 원본이 필요합니다.
