# 책방 마당 시안 v2

## 근거와 범위

프로젝트 `docs/VILLAGE_CANON_RESEARCH.md`와 `godot/data/idle_game/canon_places.json`에 기록된 공식 소개와 회차 줄거리 기준입니다. [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters)는 후루혼야의 중고 책 거래를, [TV 57화 줄거리](https://tv.apple.com/jp/episode/%E8%8D%89%E3%82%80%E3%81%97%E3%82%8A%E6%A4%9C%E5%AE%9A%E5%8F%A4%E6%9C%AC/umc.cmc.29knjxn9lolk3hb5gprzmmph9?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)는 헌책방 구매와 풀 뽑기 검정을 다룬다고 기록돼 있습니다. [58화 줄거리](https://tv.apple.com/jp/episode/%E5%8B%89%E5%BC%B7%E4%B8%AD%E3%81%8A%E6%98%BC%E3%81%94%E3%81%AF%E3%82%93/umc.cmc.2aokfjbqj7uk918ed5wf2pgfh?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)는 공부, [246화 줄거리](https://tv.apple.com/jp/episode/%E3%82%84%E3%82%8A%E3%81%9F%E3%81%84%E3%81%93%E3%81%A8%E3%83%AA%E3%82%B9%E3%83%88%E2%91%A1/umc.cmc.2xkjla3g4szs15bxly60zsma8?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)는 시사의 야외 공부를 다룬다고 기록돼 있습니다. 고증 담당은 로컬 기록을 검토했고, 메인은 이번 턴에 57화와 246화 원문을 별도로 열어 헌책방 방문과 시사의 야외 공부를 확인했습니다. 58화와 공식 캐릭터 소개는 이번에 다시 열지 않았습니다.

열린 잔디, 높은 벽 제거, 북쪽 진입과 우상단 노점·좌하단 공부 자리, 수채화 표현은 사용자·기획의 게임 구성입니다. 공식 시설 외형이나 원작 지리를 재현한 것으로 판단하지 않습니다. 공식 게임 소개의 색과 밀도 참고는 별도 게임의 표현이며 원작 지리 근거가 아닙니다.

## 생성과 관찰

- AGY 대화 모델 `gemini-4-neon-high`에서 내장 `image-generator`를 사용해 텍스트만 전달했습니다. 이미지 생성 엔진의 모델은 공개되지 않았습니다. 원본 이미지·레포 파일·개인 데이터는 첨부하지 않았습니다.
- `attempt_1.jpg`: SHA-256 `d2ead41174a3baa221f0d36a2d1c83c0b14d14b8362c2d196a87ab6538fa5cfa`. 열린 공간과 배치는 요청에 부합하지만 노점 뒤 높은 책장 두 개가 낮은 노점 조건에 미달합니다.
- `attempt_2.jpg`: SHA-256 `c547d0465b08f944916aa734212f2905e639347c008e506f3ec764b6f4cf25d6`. 높은 책장을 없애도록 한 번 보정했습니다. 우상단 책이 놓인 낮은 상, 좌하단 공부 상, 북쪽의 흙길과 넓은 통행면이 보입니다. 높은 벽·인물·식별 가능한 글자는 보이지 않습니다. 노점이 단순한 책상처럼 읽히는 한계가 있습니다.
- 디렉터와 메인은 `attempt_2.jpg`를 직접 보고 열린 통행면, 낮은 소품, 좌우 배치가 요청에 부합해 방향성 시안으로 수용했습니다.
- 두 원본은 변경 없이 보존했습니다. 좌표 정합, 실제 게임 크기와 런타임 검수는 수행하지 않았습니다. 이 이미지는 미승인 게임용 콘셉트이며 원작자 승인이나 배포 승인 에셋이 아닙니다.
