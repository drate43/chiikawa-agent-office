# 「郎」 라멘집 실내 후보와 Godot 검수

새 배경과 전용 배치 모듈을 격리 복사본의 실제 장소 선택 화면에 연결했다. 시사가 도움 자리에 도착하면 오른쪽에서 기존 그릇 서빙 클립을 쓰고, 점주는 왼쪽에서 방문 단계에 맞추어 인사하거나 흰 그릇을 든다. 가운데 스툴에는 실제 예약 손님이 앉는다. 상점에 없는 주민을 상시 직원으로 복제하지 않는다.

## TV에서 확인한 범위

2026-11-28 확인 당시 공식 사이트의 최근 공개는 107~110화 재방송 묶음이었고 회차 목록 끝은 382화였다. 아래 회차의 공식 대표 스틸을 열어 비교했다. 초 단위 영상 재생시간은 측정하지 않았다. [공식 방영 안내](https://www.anime-chiikawa.jp/) · [공식 회차 목록](https://www.anime-chiikawa.jp/episode.html)

| 회차와 구간 | 화면에서 확인 | 게임에서 정한 부분 |
| --- | --- | --- |
| 42화 「ニンニクカラメ！」 주문 장면 | 치이카와와 하치와레가 붉은 상판 한쪽에 나란히 있고 각자 앞에 작은 물건이 보인다. 스툴의 다리와 바닥 접점은 화면 밖이다. [공식 대표 스틸](https://www.anime-chiikawa.jp/images/episodes/042.jpg) | 스툴 3개, 좌판의 색과 높이, 가운데 좌석 우선 배정 |
| 125화 전반 「郎の掲示板」 배식 장면 | 연한 청록색 벽 앞에서 흰 두건을 쓴 시사와 점주가 붉은 카운터 뒤에 있다. 뒤쪽에 긴 손잡이와 큰 통이 있고, 손님 쪽 상판에 김이 나는 면 그릇이 놓여 있다. 두 직원의 손이 직접 면을 삶는 동작이나 주방 평면은 이 스틸로 확정할 수 없다. [공식 대표 스틸](https://www.anime-chiikawa.jp/images/episodes/125.jpg) | 두 직원의 좌우를 바꾸고, 좌측 출입구·냄비, 우측 선반, 중앙 배식대와 전면 객석을 한 방에 담았다. |
| 166화 전반 「助手なんだ」 | 방송사는 두 손님이 「郎」의 조수를 알아보는 장면이라고 설명한다. 대표 스틸은 두 손님의 근접 화면이다. [방송사 소개](https://mezamashi.media/articles/-/6172) · [공식 대표 스틸](https://www.anime-chiikawa.jp/images/episodes/166.jpg) | 실제 도움 방문에만 시사를 표시하고 손님 도착 때 돌아본 뒤 기존 서빙 자세로 복귀한다. |

제작 전에는 125화 [ABEMA 화면 재인용본](https://anna-movies.com/chiikawa/assets/images/anime-episode-125-abema-2.webp)을 먼저 열었고, 이후 공식 125화 스틸에서 같은 화면 요소를 대조했다. 원본 사진·스틸을 생성 입력이나 게임 파일에 넣지 않았다. 참고 이미지 SHA-256은 공식 42화 `e46c7c73fb4004fcade2216c8d5bcd7e9ad2546adc8632ab2ef36c92504fe0ab`, 125화 `6043d7f44f6d568e62412314efd2bebfb06c692e774d335a34b48054443329a7`, 166화 `9a1f7f9ca0794bd659e115ac3de30d1921d1fcaff3f3bdb36f201e7227cd71ab`이다.

## 후보 파일과 검수 범위

배경은 내장 이미지 생성 도구의 텍스트 생성 결과(`host_image`, 1625×968)다. 요청한 요소는 인물 없는 수채 라멘집, 민트색 타일, 붉은 상판, 왼쪽 냄비와 빈 출입로, 오른쪽 그릇 선반 및 세 개의 스툴이다. 레퍼런스를 첨부하거나 별도 유료 API를 호출하지 않았다. 검수 대상은 로컬 PoC 후보이며 배포 권한은 미승인이다.

| 대상 | 후보 경로 (`godot/assets/candidates/` 기준) | SHA-256 |
| --- | --- | --- |
| 실내 | `ramen_counter_room_20261128/room.png` | `32eb821c3b132d927c0bfc129a11a83b866ef6967ca4a39e42a510cac2855cd4` |
| 시사 | `shisa_action_clips/shisa_v1_serve/sheet.png` | `cf8d58b0555648c4c0aac98fd653ba9cf1540e86c84d1f84c6d92f27102410fb` |
| 라멘 갑옷 점주 대기 | `ramen_armor_gemini_web_20261127/idle.png` | `964106b03ae996249e11eecd917ce13af9cd966ecc318424f9ee755fa68441de` |
| 라멘 갑옷 점주 환영 | `ramen_armor_gemini_web_20261127/welcome.png` | `93a0da6800908393775d3ad7a822e08b34b31da4a901e6e8c7498aab843eb82a` |
| 라멘 갑옷 점주 작업 | `ramen_armor_gemini_web_20261127/work.png` | `ad47199b72a04b5fcabe04f37b00fafa0ab4db0d02eaade806abfcc1c7424f11` |

## 화면과 검사 점수

Godot 4.7.2, macOS OpenGL 네이티브 창에서 격리 저장으로 검사했다. 새 라멘 검사 **48/48**은 실제 요청과 도착, 배경 경로, 직원 자세, 좌석, 얼굴 중심의 뷰포트 포함 여부, 화면 저장, 개별 퇴장, 출입 교행, AI 선점을 센 값이다. 300%에서는 손님 하체와 상단 시사 안내 문구가 화면 밖까지 이어진다. 100~225%와 300% 모두 세 인물 얼굴과 시사 그릇을 볼 수 있다. 기존 시사 그림은 두건 없는 자세이고 점주는 그릇을 든 자세이며, 면을 젓는 전용 동작은 없다.

| 창 | 전체 | 150% | 225% | 300% |
| --- | --- | --- | --- | --- |
| 800×500 | [화면](room_800x500_100.png) | [화면](room_800x500_150.png) | [화면](room_800x500_225.png) | [화면](room_800x500_300.png) |
| 1440×810 | [화면](room_1440x810_100.png) | [화면](room_1440x810_150.png) | [화면](room_1440x810_225.png) | [화면](room_1440x810_300.png) |

- 가게 앞 두 접근 노드에서 각각 손님과 조수 요청을 보내 동시에 들어갔다. 보이는 동안 최소 발 간격은 222.76px이었다. 손님이 출구에서 나와 걷는 중에 조수가 직원 문으로 들어가는 별도 시나리오는 두 사람이 동시에 걷는 63프레임, 최소 224.13px이었다. 실내 장면은 착석과 응대를 표현하며 실내 보행을 시뮬레이션하지 않는다.
- 시사가 실제 방문 중일 때 격리 Bridge 세션 시작 레코드를 넣었다. 직원 자리·실내 그림이 해제되고 실외 주민이 실제 업무 단계로 전환되었으며 재료는 증가하지 않았다. 운영 계정이나 실사용 세션에는 연결하지 않았다.
- 기존 `test_idle_venue_world.gd`, `test_idle_interior_zoom.gd` 통과. `test_idle_ramen_traffic_world.gd` 6/6, 최소 18.28px이었다.
- 이전 교행 변경이 들어 있던 격리 복사본의 광역 `test_idle_live_life_intent_world.gd`는 라멘 패치를 뺀 상태와 넣은 상태 모두 **50/62**였다. 12개 오류 메시지도 동일했다. 식사·조수 사례는 집부터 출발할 때 가게까지 도착하지 못했고 다른 10개 사례는 실제 작업대 도착에서 실패했다. 집부터 두 주민을 동시에 보낸 별도 탐색에서도 (636,570) 부근에서 90초 동안 양보 대기가 반복됐다. 총괄이 이전 교행 변경을 되돌린 뒤 라멘 실내를 통합한 공유 월드에서 같은 광역 검사를 다시 실행해 **199/199** 통과했다.

## 공유 월드 통합 검증

[통합 패치](integration.patch)의 기준 파일 해시는 `6bf032fbf9f7b68fd072b33f687cec71027e96007b582d685e3f0283354c67b4`다. 총괄 반영 후 공유 `idle_village.gd`의 SHA-256은 `6faeee8ea4c62ac86a8ed79981cc4a77f60dd502eff613a1b31074ab83b1f059`이며 패치 역방향 검사에 성공했다. 공유 월드에서 라멘 GUI 48/48과 실내 확대·팬·고정 업무표시 회귀를 다시 통과했고, 위 화면 8장을 그 실행 결과로 갱신했다.

```sh
git apply --reverse --check docs/evidence/ramen_counter_room_20261128/integration.patch
godot --headless --path godot -s res://tests/test_idle_live_life_intent_world.gd
godot --headless --path godot -s res://tests/test_idle_interior_zoom.gd
godot --path godot -s res://tests/test_idle_ramen_room.gd -- "$PWD/docs/evidence/ramen_counter_room_20261128"
```
