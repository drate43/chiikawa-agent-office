# shisa-agent v0.3.3 임시 이미지 참고

이 폴더에는 [cheo0y/shisa-agent](https://github.com/cheo0y/shisa-agent)의 `v0.3.3` 태그(`8513c430667eac3f1de54386a606d60dcc36c07f`)에 있던 캐릭터 PNG 52개를 바이트 변경 없이 복사했습니다. 현재 `main`의 v0.4.0에는 이 그림이 들어 있지 않습니다. 원본 `assets/characters/hachi`와 `kuri`는 후보 폴더에서 각각 `hachiware`, `kurimanju`로 표기했고, 원본 `assets/character`는 `shisa`로 표기했습니다.

각 파일의 원본 경로·SHA-256과 후보 경로·SHA-256은 [manifest.json](manifest.json)에 있습니다. 눈 뜬·감은 모습과 준비된 행동 PNG만 포함하며 영상은 포함하지 않습니다. 이 원본 PNG는 편집하지 않았습니다.

투명 배경의 이미지 27개는 [normalized/](normalized/README.md)에 별도 128×128 후보로 만들었습니다. 발 기준점을 `(64,114)`에 맞추고 몸통 높이 77px을 목표로 했습니다. 배경이 있는 장면 25개는 원본 참고로만 남겼습니다. 각 파일의 변환 여부·제외 사유·결과 해시는 [정규화 매니페스트](normalized/manifest.json)에 있습니다.

원본 [LICENSE](https://github.com/cheo0y/shisa-agent/blob/v0.3.3/LICENSE)는 코드의 MIT 라이선스와 캐릭터 그림의 사용 범위를 구분합니다. 이 그림은 **원작 공식 이미지나 승인 에셋이 아니며**, 비상업 로컬 PoC의 참고 후보로만 둡니다. 앱 릴리스의 `godot/assets/generated/`로 반입하지 않고, 현재 런타임에서도 로드하지 않습니다.
