# V2 시설 외관 보완 검수

2026-11-29 · 로컬 마을 PoC용 미승인 창작 후보. 내장 ImageGen 생성본을 별도 파일로 보존했다. 투명 경계를 트림하고 종횡비를 유지해 네이티브 캔버스 하단에 정렬했다. [생성 프롬프트](PROMPT_V2.txt)

포셰트는 공식 소개의 수제 잠옷 판매 역할을 바탕으로 의류와 어깨 가방을 진열한다. 기존 `market`은 일반 시장용이다. 하치와레 집은 바위에 열린 입구라는 단서만 취하고 석재 형상과 조명을 창작했다. 우사기 거처는 공식 소개에서 알려져 있지 않으므로 `hut_home`은 게임용 쉼터다. 헌책방은 중고책 판매 역할과 기존 후보의 낮은 지붕·양쪽 책 진열·중앙 입구를 참고했다. [공식 캐릭터 소개](https://www.chiikawaofficial.com/characters) · [방송사 제159화 소개](https://mezamashi.media/articles/-/6724) · [프로젝트 고증 기록](../../../../docs/VILLAGE_CANON_RESEARCH.md)

| ID | 용도 | 네이티브 PNG 및 SHA-256 | 생성 원본 및 SHA-256 | 크기 px | 문턱 피벗 px |
| --- | --- | --- | --- | --- | --- |
| `pochette` | 포셰트 의류·가방 노점 | [pochette.png](pochette.png) · `a12bc477c4689ee31b934e24efcef27320e933f1902074ac9e3359a7a88859c6` | [source_pochette.png](source_pochette.png) · `8a84328bfce0b0b72a7fa78b01742633148371e43bc8ba306873458ee032ddf9` | 162 × 111 | (75, 108) |
| `cave_home` | 하치와레 동굴집 | [cave_home.png](cave_home.png) · `4d8fcd8622ebb9138f2bfd9aa5bcf15d1d88d8a92e26978088859514074afdce` | [source_cave_home.png](source_cave_home.png) · `c3a6ef93620d43042a588cc98d3186bac60764aae00e16abaf43cf2a7062f9d0` | 144 × 100 | (72, 97) |
| `hut_home` | 우사기 쉼터 | [hut_home.png](hut_home.png) · `f0bee3fe89a6a8f5478502434bd21f905adb58d27eacfdc3a4e9cea39350b50c` | [source_hut_home.png](source_hut_home.png) · `59293146c46dc10a071afcd2d4369589ff72601b698bbbba56ea5a4375ab8f49` | 144 × 111 | (67, 108) |
| `bookshop_v2` | 헌책방 개선안 | [bookshop_v2.png](bookshop_v2.png) · `9207533b368a1b587b7d427a772d90af1f7bf130272b6e01316785d1510f49e8` | [source_bookshop_v2.png](source_bookshop_v2.png) · `b8e124e3120e276af45829338f668ebcd96d94ba144507ddd0dc8db3716b8173` | 86 × 70 | (41, 67) |

`draw_facade()`에는 월드 문턱 좌표를 전달한다. `visual_rect()`의 좌상단은 월드 문턱에서 피벗을 뺀 값이며 크기는 PNG와 같다. 기존 여섯 키의 경로·크기·피벗과 기존 PNG 해시를 재검증했다.

## 헌책방 재평가

Godot 4.7.2 Compatibility 격리 창에서 기존 후보와 새 후보를 같은 바닥색, 같은 네이티브 86 × 70px로 나란히 렌더했다. 이전 검수와 동일하게 용도 식별, 공통 화풍, 문턱 가독성을 종합한 자체평가이며 `bookshop` 80점(4.0/5), `bookshop_v2` **90점(4.5/5)**으로 평가했다. 색별로 분리한 큰 책등과 표지가 한눈에 읽히고, 어두운 입구 앞 밝은 목재 문턱으로 방문 위치가 선명해졌다. 기존 지붕의 책 표식이 사라졌고 새 지붕은 약 15px 낮다. [Godot 1:1 렌더](review_godot_v2.png)

Godot headless와 창 실행에서 10개 텍스처의 리소스 경로, 네이티브 크기, 문턱 정렬을 검사했다. 월드에서의 실제 배치, 보행·충돌 검수와 릴리스 승인은 후속 통합 단계다.
