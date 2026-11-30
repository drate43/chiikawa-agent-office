# 배경 주민 정적 후보 독립 검수

**판정은 보류입니다.** 새 후보에서 옆으로 돌렸을 때 후드 뒤쪽의 부피가 커지고 먼쪽 발이 가까운 발과 겹칩니다. 정면에서 기존 후보에 보이던 단추 두 개가 읽히지 않고, 양 측면에서는 가까운 팔도 몸통과 구분하기 어렵습니다. 후면에 한쪽 팔만 돌출되어 보여 시점에 따른 가림이 자연스럽게 이어지는지 판단하기 어렵습니다.

## 참조에서 확인한 형태

- 144화 공식 스틸에서 화면 왼쪽 무라사키는 둥근 귀 두 개, 넓고 어두운 얼굴판을 둘러싼 라벤더색 후드, 몸통 중앙의 단추 두 개, 짧은 발을 갖고 있습니다. 정면에 가까운 한 컷에서 후드의 앞뒤 깊이와 팔의 앞뒤 위치까지 읽기는 어려워요.
- 공식 치이카와마켓 사진에서 무라사키 봉제 상품의 작은 팔 끝은 양옆에 보이며, 후면 사진(`merch6.jpg`)에서도 몸통 아래에 두 발과 양옆의 작은 돌출이 보입니다. 후드가 뒤쪽에서 둥글게 닫힌다는 근거로 참고했습니다. 봉제 솔기, 머리와 몸통의 깊이 비율, 팔 끝의 각도는 상품의 제작 형태를 포함합니다.
- 127화 노점 스틸에는 작은 둥근 귀와 둥근 뒤통수를 가진 주민이 보입니다. 무라사키와 같은 개체인지는 확인할 수 없어 일반 배경 주민의 후면 실루엣을 보는 데만 참고했습니다.
- [사용자 편집본](../../../../art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png)과 [arms-profile 정면](../arms-profile/front/background_visitor_0001.png)에서는 팔 끝이 얼굴판 하단 양옆과 맞닿고, 두 단추와 두 발이 따로 읽힙니다. 편집본의 얼굴판 테두리가 더 굵고, 눈높이의 사선 표시가 안쪽에 있습니다. 높이를 맞춰 보면 전체 폭은 편집본이 83.8%, 기존 렌더가 83.4%로 비슷합니다. 수치는 알파 50% 경계에서 구했습니다.

## 후보 렌더

기존 정면과 경계 상자 크기는 166×199px로 같고, 두 귀와 양팔, 두 발이 구분됩니다. 단추 자리에는 작은 점 하나만 보여 두 단추를 읽기 어렵습니다. [정면](after/front/background_visitor_0001.png)

후드 뒤쪽 면이 드러나고, 얼굴판이 좁아지며 먼쪽 팔의 돌출이 줄어듭니다. 가까운 팔은 짧은 선으로만 읽히고, 두 발은 하나의 둥근 윤곽으로 겹쳐 보여요. 이 각도에서 두 발이 겹치는 정도와 가까운 팔의 위치는 모델에서 정한 값입니다. [45도](after/quarter/background_visitor_0001.png)

양쪽 측면의 폭은 122px로, 기존 우측면 105px보다 17px 넓습니다. 얼굴판은 앞쪽에 좁게 드러나며, 발은 넓은 윤곽 하나로 보입니다. 가까운 팔도 몸통 윤곽에서 분리되지 않아 의도한 가림인지 판별하기 어렵습니다. [우측면](after/right/background_visitor_0001.png) · [좌측면](after/left/background_visitor_0001.png)

후면에서는 얼굴판과 단추가 가려지고 귀 두 개와 분리된 두 발이 남습니다. 후드 뒷면과 발 분리는 상품 사진에서 보이는 큰 형태와 양립해요. 화면 오른쪽에만 보이는 팔 돌출은 현재 자세나 가림을 보여주는 추가 근거가 필요합니다. [후면](after/rear/background_visitor_0001.png)

단추가 사라진 원인과 팔·발의 실제 앞뒤 배치는 정적 이미지에서 확인할 수 없습니다. 보행과 Godot 적용은 보류 상태입니다.

<details>
<summary>검수 이미지 SHA-256</summary>

```text
8f63576d2f7a3bdee269308b5e04fc1643ba2b366c648b994d3cbf2ccd209e0e  art/characters/residents/pajama_resident_lavender_reference_edit_20261026.png
ce188162959c332fcdfa9860f104ea4a4f3c795fed3a3d2112cbc8c3da796287  docs/evidence/blender_background_visitor/arms-profile/front/background_visitor_0001.png
e7bc3d14d7044a7ff38b4901b973530fb4883e39fd6bf428b57820ebcb01264a  docs/evidence/blender_background_visitor/arms-profile/right/background_visitor_0001.png
d3d75acfa685abfec256a0ea4ef260be2380b174ab5eafebf4ae73f091407f77  /tmp/visitor-primary.6IZPAG/144.jpg
3b521515eb589488a7ea286175e73db16486f308815d4ffb9c97b2687d433b9d  /tmp/visitor-primary.6IZPAG/merch1.jpg
a9640d153c034449084357bb9d0f262331fe4d93694d39593b8e598742965206  /tmp/visitor-primary.6IZPAG/merch2.jpg
3cd8a6a5e02b31ed370d8c8898159b9ca167b1fa22b30053428a2ecfd6d154c1  /tmp/visitor-primary.6IZPAG/merch3.jpg
dfae8676fd6b8297639c1bb283af0e2ed4ed882ecb3d7556253cbd542f30d5e5  /tmp/visitor-primary.6IZPAG/merch4.jpg
a9640d153c034449084357bb9d0f262331fe4d93694d39593b8e598742965206  /tmp/visitor-primary.6IZPAG/merch5.jpg
abbddac3947a37cb07cdb0740c27bf9bd130e01e02dbf9ae7041b18b14bd0f82  /tmp/visitor-primary.6IZPAG/merch6.jpg
2a3048aef61d198e0b789657d3a54bbae8bbd66fc126494a29bdc08e0bf0980a  /tmp/v2-ref-stills.upQnq0/1.webp
f77e2be01561fb077e4a0e1448e54b90bcd81403b4ec352ec970da2e41f0bd5e  docs/evidence/blender_background_visitor/static-depth/after/front/background_visitor_0001.png
a44636800a72924a2c3d91c1789572fe89784e4837f7972b23fe5a730604a2a0  docs/evidence/blender_background_visitor/static-depth/after/left/background_visitor_0001.png
866f6c3e3e730b7b4d99f2c9088cd7be98e3a12bd8bb52326df83a65e3c3f1a4  docs/evidence/blender_background_visitor/static-depth/after/quarter/background_visitor_0001.png
5370d3113641ae7980dab43844e7bb9eac88605a7adc56a390d3e284aedd7ca9  docs/evidence/blender_background_visitor/static-depth/after/rear/background_visitor_0001.png
006b06443d8d22c5fdcb3bfc2950d2bb30e95b6e5b1284b16a8b9e47ce07e3d1  docs/evidence/blender_background_visitor/static-depth/after/right/background_visitor_0001.png
```

</details>

## 수정 렌더 최종 판정

**배경 주민의 정적 후보로 통과입니다.** 정면에서 두 단추가 다시 구분되고, 두 귀와 양팔·두 발의 실루엣도 유지됩니다. 사용자 편집본과 비교하면 얼굴판 테두리는 여전히 더 얇고 사선 표시는 바깥쪽에 있습니다. [비교판](comparison.png) · [정면](after/front/background_visitor_0001.png)

45도에서는 단추 두 개와 발 사이의 얕은 홈이 보입니다. 발의 분리는 회복됐지만 홈은 정면보다 얕아요. 가까운 팔은 몸통 안쪽에 닫힌 타원으로, 반대편 팔은 얼굴판 아래 외곽의 돌출로 보입니다. 우측면에서도 가까운 팔의 닫힌 타원선이 남고, 좌측면에서는 팔이 얼굴판 아래 외곽에 걸칩니다. 양 측면에서 팔을 구분할 수 있으나 타원선이 있는 쪽은 팔이 몸통에 붙은 별도 조각처럼 읽힙니다. 측면 발은 겹친 윤곽 아래 얕은 경계만 남습니다. [45도](after/quarter/background_visitor_0001.png) · [우측면](after/right/background_visitor_0001.png) · [좌측면](after/left/background_visitor_0001.png)

후면의 한쪽 돌출은 127화 노점에 나온 유사 주민에게도 보입니다. 동일 개체 여부는 확인되지 않았으며, 후드의 앞뒤 깊이와 팔·발의 구체적인 배치는 후보의 설계 추정으로 남습니다. 이번 판정은 정적 렌더에 한정되며 보행과 Godot 적용은 보류 상태입니다. [후면](after/rear/background_visitor_0001.png)

<details>
<summary>최종 재검수 이미지 SHA-256</summary>

```text
55bcc7eed81ca90eb58a0f28b23ef63cb341a4c7acc25c4cca992e9b26d70894  comparison.png
bfc5670cb526a4154c67a68969a0f28d2ebdde997bb4a1ce7ca6c9a6eb4a6288  after/front/background_visitor_0001.png
56a1164936fa6d97c79131a29460e25f8b69bba843e0e13dc5198dfdd6aaa618  after/left/background_visitor_0001.png
ea377e3d83fa383f52be9cf9e277275b2c853c346dd9fa3ba9d8af4be018ad2b  after/quarter/background_visitor_0001.png
2135970e3da48ffa70c50f8cebd8c89e95bbc213ff91c6b232c0620fe56ad37e  after/rear/background_visitor_0001.png
97f7cbf9c9d7d171c9f3dd033884601ed1ab775c58511214392dac9b9ce5e4a6  after/right/background_visitor_0001.png
```

</details>
