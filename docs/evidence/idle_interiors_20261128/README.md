# 집·라멘 실내 화면 검수

## 후속 검수 · 실내 확대와 이동

실내의 **+**와 **−**는 방 전체를 1~3배로 조절한다. 그림 위에서 휠을 굴리면 가리킨 곳을 중심으로 확대되고, 확대한 그림은 마우스로 끌어 이동한다. **전체 보기** 한 번으로 배율과 중심을 복원한다. 방 선택기와 마을로 버튼, 현재 주민의 업무 표식은 그림 밖에 있어 확대 중에도 읽고 누를 수 있다.

| 창 | 집 전체 → 2.25배 | 라멘 전체 → 2.25배 | 확대 중 업무 표식 |
|---|---|---|---|
| 800×500 | [전체](zoom/fit_home_800x500.png) · [매트에서 자는 치이카와](zoom/zoom_home_800x500.png) | [전체](zoom/fit_ramen_800x500.png) · [식사 자리](zoom/zoom_ramen_800x500.png) | [격리 Codex 상태](zoom/work_800x500.png) |
| 1440×810 | [전체](zoom/fit_home_1440x810.png) · [매트에서 자는 치이카와](zoom/zoom_home_1440x810.png) | [전체](zoom/fit_ramen_1440x810.png) · [식사 자리](zoom/zoom_ramen_1440x810.png) | [격리 Codex 상태](zoom/work_1440x810.png) |

실제 Godot 창에서 + 두 번, 드래그, 포인터 중심 휠 확대·축소, −, 전체 보기, 마을로와 Esc를 입력했다. 네 가지 창·방 조합 모두 2.25배에서 주민과 그림에 동일한 변환이 적용됐고, 선택한 주민과 말풍선이 그림 영역 안에 들어왔다. 수면 접지점·가구·직원은 기존 그림 좌표를 사용한다. 마을 카메라 위치와 배율은 조작 전후에 일치했다. 세션을 할당하면 방을 비우는 기존 규칙에 따라, 활성 AI 업무는 패널 상단의 **마을 업무**에 야외 주민 이름과 함께 표시된다. 실제 사용자 세션 관측 여부는 아래 기록을 따른다.

공유 월드에 첫 실내 패치와 수면 패치가 통합된 상태를 기준으로 [후속 패치](zoom_integration.patch)를 작성했다. 공유 월드에는 후속 패치만 적용한다. 최신 복사본에서 새 확대 검사와 기존 실내·장소·기상·밤 시계·HUD·카메라·업무 회귀 등 headless 10종이 통과했고, 네이티브 확대 검사도 통과했다.

```sh
git apply --check docs/evidence/idle_interiors_20261128/zoom_integration.patch
git apply docs/evidence/idle_interiors_20261128/zoom_integration.patch
godot --headless --path godot --script res://tests/test_idle_interior_zoom.gd
godot --path godot --script res://tests/test_idle_interior_zoom.gd -- /tmp/idle-interior-zoom-png
```

## 최초 실내 패치 검수


Godot 4.7.2 호환 렌더러로 로컬 MVP 장면을 열고 창 자체를 800×500, 1440×810으로 바꾸어 촬영했다. 기존 작업본의 변경 전 4장과 통합 패치를 적용한 복사본의 변경 후 9장을 보관한다. 장소 방문은 격리 저장에서 치이카와를 도착 직전으로 옮긴 뒤 실제 도착 처리로 시작했다. 수면·습관 담당자가 별도로 작업한 동작은 각 담당 모듈의 상태를 사용했다.

| 창 | 장소 | 변경 전 그림 영역 | 변경 후 그림 영역 | 확인 점수 |
|---|---|---:|---:|---:|
| 800×500 | [집 전](before_home_800x500.png) · [후](after_home_800x500.png) | 296×176 | 606×361 | 2/4 → 4/4 |
| 800×500 | [라멘 전](before_ramen_800x500.png) · [후](after_ramen_800x500.png) | 296×176 | 606×361 | 2/4 → 4/4 |
| 1440×810 | [집 전](before_home_1440x810.png) · [후](after_home_1440x810.png) | 504×300 | 1144×681 | 1/4 → 4/4 |
| 1440×810 | [라멘 전](before_ramen_1440x810.png) · [후](after_ramen_1440x810.png) | 504×300 | 1142×680 | 1/4 → 4/4 |

점수는 그림 영역 전체가 창 안에 들어오는지, 그림 영역이 창 면적의 절반 이상인지, 도착 말풍선 전체가 보이는지, 닫기 버튼이 창 안에 있는지를 각 1점으로 합산했다. 영역은 화면 좌표의 TextureRect로 측정했고 가로세로 비율 보존에 따른 여백을 포함한다. 변경 전 1440×810에서 집의 아래 14px와 라멘의 아래 51px가 잘렸다.

## 실내와 야외에서 확인한 동작

- 치이카와는 낮 귀가 시 매트에 서고 밤 귀가 시 같은 매트에 눕는다. 실내 배경, 기존 발 접지점, 라멘 좌석, 직원과 소품이 같은 배율로 커진다. [작은 창 수면](after_night_home_800x500.png) · [일반 창 수면](after_night_home_1440x810.png)
- 지도에서 집과 라멘 입구를 클릭해 각각 진입했다. 정보·요청을 펼치고 Esc와 마을로 버튼으로 닫았다. 닫은 뒤 수동 카메라 좌표와 줌이 유지된다. 미니맵의 클릭 공간도 남아 있다.
- 세션 할당은 실내 방문을 해제한다. 격리 Codex 이벤트로 방과 말풍선이 비고, 같은 주민이 업무 지점에 도착해 AI 표식과 작업 말풍선을 함께 표시하는 것을 확인했다. 로컬 기본 Bridge 포트는 연결되지 않았고 구성된 인증 파일도 없어 실제 사용자 세션은 관측하지 못했다. [업무 표식 fixture](provider_fixture.png)
- 습관 담당자의 통합 패치와 함께 고유 동작 회귀 75/75를 확인했다. 습관 스케줄러는 보이는 야외 주민을 대상으로 하므로 집·라멘 실내 고유 습관의 실제 발생 데이터는 없다. 주민 8명의 개별 방 그림도 없고 치이카와 집·하치와레 동굴 외 주민은 오두막 후보 배경을 공유한다.
- 하치와레 얼굴이 소품 배치 관리 버튼에 겹치는 배치를 격리 재현했다. H 관람 모드에서 해당 버튼을 접고 다시 H를 누르면 복원한다. 업무·승인 접근 버튼은 계속 표시된다. [H 전](hud_fixture_before_H.png) · [H 후](hud_fixture_after_H.png)

## 통합과 재현

공유 idle_village.gd의 수정분은 [통합 패치](integration.patch)에 담았다. 같은 트리에 있는 새 실내 표시 스크립트와 테스트가 필요하다. 저장소 루트에서 확인할 수 있다.

```sh
git apply --check docs/evidence/idle_interiors_20261128/integration.patch
git apply docs/evidence/idle_interiors_20261128/integration.patch
godot --headless --path godot --script res://tests/test_idle_interior_view.gd
godot --path godot --script "$PWD/docs/evidence/idle_interiors_20261128/capture.gd" -- /tmp/idle-interior-png after
```

촬영 출력 디렉터리를 먼저 생성한다. 기존 PNG를 보존하려면 별도 출력 디렉터리를 사용한다. 변경 전 촬영은 기존 버전에서 같은 스크립트의 마지막 인수를 before로 지정한다.

15개 Godot 검사 스크립트가 통과했다. 실내 표시, 장소 진입·체류·직원, 밤 시계, 고증 장소, 입주 명단, 창 크기별 HUD, 카메라 수동 조작·리사이즈, 기상, 실제 세션 상태·상세·월드, 주민 고유 동작을 검사했다. 실내 화면은 로컬 미승인 후보 그림을 사용한다.

| 검수 대상 | 원본 경로 | SHA-256 |
|---|---|---|
| chiikawa · 집 | godot/assets/candidates/village_interiors_20261103b/chiikawa_room.png | 9ce481281b93469e735faf04c0308c7d1e10a2fed3cc5dfb7e4bbbb950caf1d7 |
| chiikawa · ramen_main | godot/assets/candidates/ramen_interior_v1_20261102/ramen-interior.png | dc7581b14ee9acf0b4cd59997a04dc69b52edbc7ba4ad6f091931d0d379eb6fe |
