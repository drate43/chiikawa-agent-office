# Godot 크기 정규화 후보

이 폴더의 PNG는 [원본 후보](../SOURCE.md)에서 [build.gd](build.gd)로 결정적으로 변환했습니다. 52개 중 투명 배경 캐릭터 컷 27개만 만들었습니다. 출력은 128×128 RGBA8이며, 불투명 영역을 잘라 몸통 높이 약 77px로 줄이고 발끝을 `(64,114)`에 둡니다. 가로 116px·세로 110px 한계를 먼저 맞춰야 하는 우사기 컷은 몸통 높이가 62~75px입니다.

나머지 25개는 불투명한 배경·장면이 있어 스프라이트로 취급하지 않았습니다. `kani/study.png`는 네 모서리는 투명하지만 캐릭터 뒤에 회색 사각 배경이 있어 제외했습니다. 파일별 원본 해시, 출력 해시, 실제 몸통 높이와 제외 사유는 [manifest.json](manifest.json)에 있습니다.

재생성 명령은 아래와 같습니다. 스크립트는 원본 PNG가 [원본 매니페스트](../manifest.json)의 해시와 다르면 중단합니다.

```sh
godot --headless --path godot --script res://assets/candidates/shisa_agent_v033/normalized/build.gd
```

이 이미지는 비상업 로컬 PoC용 후보이며 공식·승인 에셋이 아닙니다. 현재 게임 런타임과 배포용 `generated/`에는 연결하지 않았습니다.
