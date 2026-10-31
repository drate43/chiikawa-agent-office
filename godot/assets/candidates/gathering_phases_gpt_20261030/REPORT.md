# 채집 4단계 원화 후보 — 2026-10-30

GPT 이미지 생성 도구로 각 캐릭터의 기존 로컬 채집 후보를 참조해 4칸 시트를 생성했습니다. 프롬프트는 같은 인물·비율·발 위치를 유지하며 손 뻗기 → 열매 따기 → 얼굴 앞 확인 → 바구니에 넣기를 그려 달라는 요청이었습니다. 투명 배경과 독립된 두 팔·두 발도 요청했습니다. 이미지들은 게임용으로 구성한 `invented` 미승인 후보이며 배포할 수 없습니다.

6개 모두 기존 그림보다 굵은 선과 얼굴·몸 비율 차이가 뚜렷하고, 일부 바구니·수풀이 프레임 사이에 나타나거나 사라집니다. 따라서 축소·발 위치 정렬 및 실제 배율 GUI 재생 검수 전에 반려했으며 런타임에 연결하지 않았습니다. 기존 원본은 수정하지 않았습니다.

| 캐릭터 | 원본 SHA-256 |
| --- | --- |
| 우사기 | `d765befe7776e325d8010099b625df90266c230b2efe21fe7d58509cf994ea71` |
| 모몽가 | `6250cad5d99cf13a3600c37e9d8585c268dfe2be3e43845073a947047ef9ca4d` |
| 쿠리만쥬 | `35a718f3f3b417c8370d58dfb35718a22f514eae6ed861df639124697ebfa0d2` |
| 랏코 | `b46d7020ad78b21626c1bb1d8c06ebf4aff6bdab9d24ab62ad2ae5b64a5d9c83` |
| 시사 | `88169fe8b6021aaef109e39d8e87a0360df4eb91238aad45d2623a26587e0254` |
| 카니 | `5a80899e0d9a173dd18c6f3938a48b1139eededf0f4ac503ab454d9bb875c02e` |

기존 채집 그림은 우사기 2개, 나머지 다섯 캐릭터는 4칸 중 고유 그림 2개입니다. 임시로 Godot이 이 그림과 별도의 열매 이동·작은 몸 기울임을 조합해 4단계 연출을 표시합니다. 이는 새 팔 원화가 아닙니다.

## 활성 클립 원화 수 감사

실제 8명 캐스트의 행동 프로필과 8방향 런타임 선택 결과를 조사하고 각 프레임의 픽셀 SHA-256으로 고유 이미지 수를 셌습니다. 클립 이름·방향별 전체 결과는 [clip_audit.json](clip_audit.json)에 있습니다. 해시가 다르다는 것은 픽셀이 다르다는 뜻이며 별개의 의미 있는 포즈를 보장하지 않습니다. 클립이 없어 Godot 대체 모션으로 처리되는 행동은 이미지 목록에 나오지 않습니다.

| 캐릭터 | 고유 원화 2개인 선택 동작 | 고유 원화 1개인 선택 동작 |
| --- | --- | --- |
| chiikawa | `chiikawa_unique_02`, `hunting` (E/W) | `sleeping` |
| hachiware | `approval_wait`, `exam`, `hachiware_unique_03`, `hunting` (E/W), `receive_reward`, `test_passed`, `waiting` | `sleeping` |
| kani | `gathering` | `hunting`, `sleeping` |
| kurimanju | `gathering`, `idle`, `receive_reward`, `startled`, `test_failed` | `hunting`, `sleeping` |
| momonga | `gathering`, `receive_reward` | `exam`, `hunting`, `sleeping`, `sticker_work`, `studying` |
| rakko | `gathering`, `idle`, `receive_reward`, `startled`, `test_failed` | `hunting`, `sleeping` |
| shisa | `gathering` | `exam`, `hunting`, `sleeping`, `sticker_work`, `studying` |
| usagi | `gathering`, `hunting` (E/W), `receive_reward` | `exam`, `sleeping`, `sticker_work`, `studying` |

우선 보완은 채집 6명, 토벌 3명(E/W), 하치와레 시험, 보수 5명입니다. 기존 원화는 유지하고 열매 이동 또는 작업 지점의 시간에 맞춘 자세 이동·기울임으로 단계를 구성했습니다. 토벌에는 준비→뒤로 힘주기→목표 방향 전진→복귀를, 시험에는 좌우 쓰기→복귀를, 보수에는 숙임→들어 올림→복귀를 추가했습니다. 시트 원화 수는 늘어나지 않았습니다. 추가로 하치와레 승인 대기, 쿠리만쥬·랏코 활동 미관측 대기에 느린 호흡·기울임을, 쿠리만쥬·랏코 놀람·실패에 움찔과 회복을, 하치와레 성공 반응에 짧은 반동을 적용했습니다. 모두 기존 원화 위 Godot 연출입니다. 치이카와 `unique_02`와 하치와레 `unique_03`은 현재 후보의 원작 장면 의미가 확인되지 않아 임의로 새로운 동작을 넣지 않았으며 미완료입니다. 1장 클립도 별도 미완료입니다.

채집 GUI는 모몽가만 실제 배율을 확대해 확인했고 나머지 캐릭터와 토벌·시험·보수의 동작 GUI는 미검수입니다. 휴식 호흡의 1배율 2.5px 변위와 ±0.025rad 회전은 엔진 상태로 확인했지만 카메라가 초기 전체 지도에 머물러 실제 1배율 화면 검수는 미완료입니다.
