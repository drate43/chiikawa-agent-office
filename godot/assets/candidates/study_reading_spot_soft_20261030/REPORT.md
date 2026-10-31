# 공부 공간의 낮은 독서 자리 후보

2026-10-30 GPT 이미지 도구로 만든 **게임용 창작 소품**입니다. 기존 `study_reading_station_20261030`보다 낮고 단순한 별도 후보이며, 원작의 공식 독서 시설이나 배포 승인 에셋으로 취급하지 않습니다. 기존 파일과 Godot 런타임은 수정하지 않았습니다.

- 보존 원본: `spot_original.png` (RGBA PNG, 1683×935px), SHA-256 `7a728e77997c4b91c14611fa5f69c5e31132f1a6c115b3f9b13a72d1371d704c`.
- 실제 배율 PNG: `spot_100x55.png` (RGBA PNG, 100×55px), SHA-256 `ff38783be36823cf7f99c6c23ce318a5dff3831abb62458255a266a0574ad585`.
- 생성 원본 경로: `/Users/ymkim/.codex/generated_images/01a18a6c-3fad-79a0-9de6-998f6de2747b/exec-726ba5e8-0e5c-4278-8c95-f5b2beff6330.png`. 최초 생성 결과는 `/Users/ymkim/.codex/generated_images/01a18a6c-3fad-79a0-9de6-998f6de2747b/exec-fe0d30d7-908b-4ac7-ae1f-8dc751b5e15d.png`이며, 최종 결과는 이를 구도 편집한 것입니다.
- 스타일 참고: `../village_study_table_v1/table.png`(낮은 나무 받침), `../chiikawa_study_book_original_ref_v2/book_runtime.png`(펼친 책의 간략한 페이지), `../village_bookshelf_20261030/scale_review.png`(기존 책장의 실제 배율·색). 공식 원화의 독서 자리 외형을 복제한 것은 아닙니다. 생성·편집 지시는 [PROMPT.txt](PROMPT.txt)에 기록했습니다.
- 후보 경계는 [마을 고증 조사](../../../../docs/VILLAGE_CANON_RESEARCH.md)와 [에셋 아키텍처](../../../../docs/ASSET_ARCHITECTURE.md)를 따릅니다.

## 실제 배율 검수

원본 `alpha > 16` 범위는 `(431,303)-(1312,710)`이며, 이 영역을 종횡비 유지로 100×46px까지 줄여 투명한 100×55px 캔버스 중앙에 놓았습니다. 두 받침 다리·책·천이 잘리지 않았습니다. 원본 `alpha > 0`에는 약한 잔여 픽셀이 넓게 남아 있으므로 실제 배율 PNG에서는 `alpha > 16` 범위만 사용했습니다.

[scale_comparison.png](scale_comparison.png)는 기존 책장을 118px, 새 독서 자리를 100px 너비로 같은 연녹색 바탕에 그린 실제 배율 비교입니다. 펼친 책 1권, 낮은 나무 받침, 앞쪽의 작은 천이 구별되고 책장의 연한 나무색과 이어집니다. 첫 시안보다 가로폭과 윤곽선 대비를 낮췄습니다. 소품에는 캐릭터·말풍선·상호작용 UI가 없습니다.

**로컬 배치 후보**로 판단합니다. 실제 구역에서는 `StudyBook` 동작점과 도로를 가리지 않는지, 소품이 클릭 가능한 것으로 오해되지 않는지 구현 담당자가 확인해야 합니다.
