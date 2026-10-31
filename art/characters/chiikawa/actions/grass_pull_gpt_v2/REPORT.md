# 치이카와 정면 잡초 뽑기 GPT 재시도

2026-10-26에 정면(S) 잡초 뽑기의 손잡기 키포즈를 두 번 시도했으나 모두 반려했습니다. 기존 정상 이미지와 런타임 연결은 바꾸지 않았습니다.

| 시도 | 입력·방식 | 원본 SHA-256 | 반려 이유 |
| --- | --- | --- | --- |
| 1 | 공식 정면 `references/local/chiikawa/front_official.png`와 기존 게임 걷기 `walk_S_0.png`를 참고한 전신 재작화 | `rejected/grip_full_redraw.png`: `cf5f9f2cb05c0ee614de815112f8344415a6c54da4c4bb8a7e0fe036fca7ddba` | 얼굴·몸 비율이 기존 128px 캐릭터와 달라졌고, 두 손이 몸에서 분리된 곡선처럼 보입니다. |
| 2 | 기존 `walk_S_0.png`에서 팔과 잡초만 바꾸도록 요청한 부분 편집 | `rejected/grip_local_edit.png`: `da9db5539f5551bcc62659b721d98b7b1a0e2f0df64ff868565cc6a3e8a1f9e3` | 모델이 전신을 다시 그렸고, 손 연결과 잡초를 잡는 형태가 여전히 불명확합니다. |

두 번 모두 전체 이미지가 바뀌는 실패가 반복되어 같은 방식의 생성을 멈췄습니다. 다음 입력은 원본 픽셀을 고정할 수 있는 실제 마스크 편집 경로이거나, 기존 정상 후면 프레임에 Godot 당기기 모션을 더하는 방식이어야 합니다. 두 그림은 공식 자료·승인 후보·런타임 에셋이 아닙니다.

## 사용자 장면을 반영한 새 시안

사용자가 제공한 장면은 앉은 치이카와가 양손을 발 앞의 낮은 풀에 모은 자세입니다. 앞선 긴 줄기·서 있는 포즈와 다릅니다. 참고 파일은 `references/local/chiikawa/grass_pull_user_scene.png`에 원본을 바꾸지 않고 복사했으며 SHA-256은 `70cbfe0e126560e10d01c3e0139c049b1e09526acfe23e72d63b1486525405e0`입니다. 원 게시처는 확인하지 못했으므로 공식 자료로 분류하지 않습니다.

원작 근거는 [애니메이션 공식 캐릭터 소개](https://www.anime-chiikawa.jp/chara.html)의 풀 뽑기 활동, [공식 원작 게시물](https://x.com/ngnchiikawa/status/1268956330552786944)의 초반 풀 뽑기 이야기, [Apple TV의 애니메이션 18화 안내](https://tv.apple.com/jp/episode/%E8%8D%89%E3%82%80%E3%81%97%E3%82%8A%E3%81%8A%E3%81%9D%E3%82%8D%E3%81%84/umc.cmc.30n6ufx02fbukcvfmt386um7c?showId=umc.cmc.1k421gwoasltbn5w9wxmkno4f)로 확인했습니다. 이는 활동과 에피소드의 근거이며, 아래 생성 포즈의 원화 일치를 보증하지 않습니다.

- 첫 자세 원본 `grip_scene_reference_raw.png`: SHA-256 `1c2468c353330eb93f12019ff648ddd89c2237b144a1a126dfdc59f26874870b`.
- 당기는 자세 원본 `tug_scene_reference_raw.png`: SHA-256 `e3b03736dea86cfde925725458c1159906a5c22c4c2093e33c8023aac21935a5`.
- `tools/sprite_studio/build_chiikawa_grass_pull_scene_candidate.py`로 128×128, 발 기준선 y=114에 정렬한 두 프레임은 `godot/assets/candidates/chiikawa_grass_pull_gpt_v2/`에 있습니다. [게임 크기 비교](../../../../../godot/assets/candidates/chiikawa_grass_pull_gpt_v2/contact.png)에서 낮게 앉은 몸과 발 앞의 작은 풀이 읽힙니다.
- 다만 두 키포즈의 차이가 작고 손 연결도 128px에서 확실하지 않습니다. `inspired` 미승인 검토 후보로 남기며 Godot 행동 매니페스트에는 연결하지 않았습니다. 다음 단계는 실제 재생 속도에서 당기기 동작이 읽히는지 확인하고, 부족하면 팔 픽셀을 보존하는 마스크 편집 또는 기존 정상 프레임의 Godot 움직임을 사용합니다.

사용자 장면과 기존 게임 정면을 함께 입력해 당기기 자세를 한 번 더 편집한 결과 `rejected/pull_scene_reference_edit.png`(SHA-256 `a366ef08612ec1939ed4afec9afe5015d8b0d5297e828bea1bd04feedf1bac36`)도 반려했습니다. 몸에 비해 팔 곡선이 크고 손·풀 접점이 불명확하며, 128px에서 풀뽑기 동작이 읽히지 않습니다. 이 그림은 후보 프레임으로 정규화하거나 런타임에 적용하지 않았습니다.

사용자 제안대로 [당기기 키포즈 지시서](PROMPT_TUG.md)에 크기·손 위치·풀 높이·참고 이미지 역할·반려 조건을 수치로 고정하고, 앞 프레임도 추가 입력해 한 장을 재생성했습니다. `rejected/pull_precise_prompt.png`(SHA-256 `1d1deea01ce8354110d003659b7043ef0ebbf604f9ca325e9f0822c390775d26`)에서는 여전히 팔이 몸통 하단을 크게 가로지르고 실제 손과 풀의 접점이 불명확합니다. 프롬프트만으로 원본 픽셀이나 해부학이 고정되지 않는 것이 확인됐으므로 이 방식의 전신 재생성은 중단합니다. 다음 시도는 기존 정상 프레임의 픽셀을 실제로 보존하는 국소 편집 경로가 확보된 뒤 진행합니다.

원작 만화 화면 `references/local/chiikawa/weeding_manga_20200606.png`(SHA-256 `0a79a4f45e31a6a19e649c43ace39cc5dca84eb59941a25b5ba01ce92efb12ca`), 애니메이션 18화 화면 `references/local/chiikawa/weeding_anime_ep18.png`(SHA-256 `4b99903b2f6a58fb93e7846ebd9a1bb91725a26e2569b638b88670f2fb5a0aab`), 공식 정면 `references/local/chiikawa/front_official.png`(SHA-256 `cf4f830525e8efe61c78d56dbcd15ec8edc3e094f206e2166897855c1fddd0d6`)와 사용자 장면을 역할별로 지정해 한 번 더 입력했습니다. 결과 `rejected/pull_multi_canon_reference.png`(SHA-256 `3c852b8ac8f7cebfd58a04b16d032cde4ea0667942affc46ab7b4703f513d19f`)도 큰 팔 곡선과 불명확한 손·풀 접점이 남아 반려했습니다. 여러 참고 이미지를 입력해도 이 생성 방식은 해당 부분의 픽셀 보존이나 구조 수정을 보장하지 않았습니다. 하치와레·우사기에 같은 방법을 확장하기 전, 치이카와 한 명의 방향·동작 검증에 집중합니다.
