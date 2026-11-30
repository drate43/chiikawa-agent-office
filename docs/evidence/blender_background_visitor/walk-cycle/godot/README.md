# 포셰트 노점 후드 주민의 왕복 검증

기본 마을의 기존 정지 기준점 (974, 201)에서 오른쪽으로 10.1142px 움직여 3초 쉬고, 같은 구간으로 돌아옵니다. 출발점에서는 4초 쉽니다. 정지할 때는 정면 프레임을 쓰고, 이동할 때는 각 방향에서 독립 렌더한 네 프레임을 6FPS로 재생합니다. 소재가 덜 준비된 경우에는 기존 정지 그림을 사용합니다.

[아트 지지발 계측](../art/support-feet.json)의 프레임당 평균 9.365 원본 px에 월드 축척 0.27을 적용했습니다. 초당 월드 이동량은 15.1713px이고 프레임 간 이동량은 2.52855px입니다. 계측된 지지발 보정량과의 차이는 0.01px 미만입니다. 양쪽 보행 이미지의 알파 하단과 각 프레임 피벗 사이 차이는 월드 1px 이내입니다.

각 편도의 처음과 끝, 구간 내 10개 지점에서 노점 바깥이고 입구까지 100px 이상인지 검사했습니다. 기존 통행 그래프와의 최소 거리는 82.2px입니다. 포셰트 입구를 포함하는 시설 검사, 지면 검사, 기존 접은 책 주민을 포함하는 마을 검사도 확인했습니다.

- [출발 전 정지](world-idle.png)과 [오른쪽 도착 뒤 정지](world-rest-after-right.png)
- [오른쪽 첫 프레임](world-walk-right-01.png)과 [왼쪽 첫 프레임](world-walk-left-01.png). 같은 폴더의 각 방향 PNG에는 네 프레임이 있습니다.

[재현 스크립트](check_and_capture.gd)는 일반 마을 씬을 1440×810 서브뷰포트에 로드하고 격리 저장 경로와 비활성화한 Live 설정을 사용합니다. PNG를 찍을 때는 기존 주민과 시설의 안내 문구를 접어 보행 실루엣을 확인할 수 있게 했습니다. 복제본의 `override.cfg`에서 투명·무포커스·테두리 없음과 픽셀 투명도를 켜고 부트 스플래시와 기본 배경을 투명하게 설정한 뒤, `godot --path <격리 프로젝트> --script <절대 스크립트 경로> -- <출력 폴더>`로 캡처할 수 있습니다. 같은 명령에 `--headless`를 추가하면 PNG 생성 없이 위치·시간·프레임·해시·접지만 검사합니다.

원본 V2와 격리 사본의 경로를 각각 `source_root`, `qa_root`에 지정합니다. 아트가 갱신되면 최신 프레임과 계측값을 격리 사본으로 복사하고 다시 임포트한 뒤 위 캡처 명령을 실행합니다.

```sh
art=godot/assets/candidates/blender_background_visitor/walk_cycle
evidence=docs/evidence/blender_background_visitor/walk-cycle
cp -R "$source_root/$art/." "$qa_root/$art/"
cp "$source_root/$evidence/art/support-feet.json" "$qa_root/$evidence/art/"
godot --headless --path "$qa_root/godot" --editor --import
godot --audio-driver Dummy --path "$qa_root/godot" \
  --script "$qa_root/$evidence/godot/check_and_capture.gd" -- "$qa_root/$evidence/godot"
```
