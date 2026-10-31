# Astra E 걷기 첫 프레임 단일 시험

2026-10-27. **77점으로 반려했습니다.** 한 장만 제작했으며 다음 프레임이나 루프를 만들지 않았습니다. 런타임·승인 에셋·ROADMAP은 수정하지 않았습니다.

## 입력과 방법

판단 모델은 `gpt-6-astra`입니다. 이미지 생성 모델을 호출하지 않고, 사용자가 허용한 픽셀 변형 경로로 Pillow 11.3.0을 사용했습니다. 이는 Astra가 픽셀 생성 모델로 직접 그린 결과가 아니라, Astra가 설계한 결정적 이미지 변환 결과입니다.

기준은 [86점 E 정지 컷](e_idle_v1_candidate.png) 한 장입니다. 원작 형태 근거와 원본 출처는 [기존 보고서](REPORT.md)를 따릅니다. 새 동작은 공식 보행 장면을 복제한 것이 아니며 `game_reconstruction`입니다. [기존 76점 반려 컷](e_walk_f1_source_preserved_v1.png)은 비교 대상으로만 사용했습니다.

정지 컷의 좌표와 캔버스를 유지했습니다. `y < 1135`는 원본 픽셀을 그대로 복원했습니다. 하단에는 140px 구간의 smoothstep 변위장을 적용하고, 뒷발 영역은 왼쪽 90px·위쪽 65px, 앞발 영역은 오른쪽 100px로 옮겼습니다. 발 자체의 중앙부에서는 이동량이 일정하고 주변 몸통으로 갈수록 이동량이 부드럽게 줄어듭니다. 8px 역변환 메시와 premultiplied alpha bicubic 보간을 사용했습니다. 생성 이미지의 하단을 직사각형으로 합성한 이전 방법과는 다릅니다.

## 결과와 60px 검수

- [후보 원본](e_walk_f1_astra_v1_candidate.png)은 1123×1400 RGBA PNG입니다.
- [60px 비교](e_walk_f1_astra_v1_60px_comparison.png)는 왼쪽부터 정지 컷, 이전 반려 컷, 이번 후보입니다. 위쪽은 원본 alpha 경계 높이를 60px로 맞춘 실제 축소본이며, 아래쪽은 그 축소본의 2배 최근접 확대입니다. 세 컷에 같은 배율·캔버스·배치를 적용해 후보만 커지거나 접지 위치가 달라 보이는 것을 방지했습니다. alpha 128 이상 실체 높이는 약 58.6px입니다.
- [하단 연결 비교](e_walk_f1_astra_v1_lower_comparison.png)는 왼쪽이 정지 컷, 오른쪽이 후보입니다. 원본 좌표 `y=1070..1399`를 비교합니다.

두 귀·한쪽 눈·작은 팔·꼬리는 원본 픽셀이 유지됩니다. 앞발의 불투명 최하단은 원본과 동일한 `y=1318`이고, 뒷발은 `y=1253`으로 65px, 축소 화면에서는 약 3.15px 올라갑니다. 양발 중심의 의도한 수평 간격은 원본보다 190px, 축소 화면에서는 약 9.19px 넓어졌습니다. 따라서 정지 컷과 다른 발 배치는 보입니다.

그러나 뒷발을 뒤로 이동시키는 과정에서 배 아래 선이 길고 비스듬해졌고, 뒷발과 몸통의 연결이 눌린 듯합니다. 확대 비교에서는 이 변화가 더욱 뚜렷합니다. 앞발은 같은 높이에 닿지만, 앞발 자체가 앞으로 뻗는 자세보다는 아래로 매달린 모양을 유지합니다. 팔은 원본 정지 자세여서 반대팔 동작도 없습니다. 발이 떨어져 있다는 사실만으로 자연스러운 걷기라고 평가할 수 없습니다.

| 기존 루브릭 항목 | 점수 | 관찰과 감점 이유 |
| --- | ---: | --- |
| 캐릭터 동일성 | 17/20 | 귀·눈·볼·팔·꼬리 원본 픽셀을 보존했습니다. 정지 기준 컷 자체의 공식 형태 차이까지 해결한 것은 아니므로 기존 17점을 유지했습니다. |
| 신체 연결 | 24/30 | 두 발은 몸에 붙어 있고 앞발 접지 높이도 유지됩니다. 다만 뒷발 연결부가 눌리고 배 밑 윤곽이 늘어났습니다. |
| 방향·포즈 | 20/25 | 오른쪽 방향과 뒷발 들림은 읽히지만 반대팔 자세가 없고, 앞발의 전진 각도와 체중 이동이 부족합니다. |
| 선·색 | 9/15 | 정지 컷의 색과 상체 선을 유지했습니다. 기존의 굵은 선과 하단 변형에 따른 선 밀도 변화가 남습니다. |
| 게임 크기 가독성 | 7/10 | 60px에서도 뒷발과 앞발의 높이 차이는 보입니다. 그러나 보행보다 아래 몸통을 벌린 자세로 읽힐 여지가 있습니다. |
| **합계** | **77/100** | **기존 85점 기준에 미달했습니다.** |

한 컷이므로 발의 시간적 교대와 루프 품질은 평가하지 않았습니다. 정지 컷과의 차이만 검증했으며, 이를 발 교대가 검증된 애니메이션이라고 부르지 않습니다. 추가 후보를 생성하지 않고 단일 시험을 종료했습니다.

## 실행 검증

- 위쪽 1,135행의 모든 RGBA 값이 원본과 일치했습니다. 귀·눈·볼·팔·꼬리는 이 범위 안에 있습니다.
- 전체 1,572,200픽셀 중 89,129픽셀(약 5.67%)이 달라졌습니다. 입력 파일과 기존 반려 컷의 SHA-256은 기존 보고서와 동일합니다.
- alpha 128 이상 경계는 두 컷 모두 `(78, 107, 1075, 1319)`입니다. 뒷발 최하단만 65px 올라가고 앞발의 최하단은 유지됩니다.
- 변위장의 4px 간격 표본에서 Jacobian 최솟값은 약 0.01269로 양수였습니다. 표본에서 뒤집힘은 없었지만, 0에 가까운 값은 일부 구간이 강하게 눌렸음을 나타내므로 형태 품질을 보증하지 않습니다.
- 아래 재현 코드를 실제 실행했고 PNG 세 장을 직접 열어 검수했습니다. 게임 코드와 에셋 등록을 바꾸지 않았으므로 Godot 테스트는 실행하지 않았습니다.

| 파일 | SHA-256 |
| --- | --- |
| `e_idle_v1_candidate.png` | `4965f50593d1b98841438f4a7998cfd2320f7a43dcc66c7c1dad33c67adaeed8` |
| `e_walk_f1_source_preserved_v1.png` | `89743e22e7ef6bf252683e33b52451dde2582410d60b46813f478a706134504e` |
| `e_walk_f1_astra_v1_candidate.png` | `a0a5abf8214e72ccb1df218cf01310d2560a7e4c8cc4b088627b3660fbe95f15` |
| `e_walk_f1_astra_v1_60px_comparison.png` | `6d5671bbdb84afcbe311ba5d114e45d6f4410759799f231129bd188d1c199b4f` |
| `e_walk_f1_astra_v1_lower_comparison.png` | `5338bdc3a55c77ec5c81516b3823220afce6378d7161704f7c0f7f0ee29db6f0` |

## 재현 코드

프로젝트 루트에서 Pillow 11.3.0이 있는 Python 3으로 실행합니다. 아래 코드는 이번 후보와 비교 이미지 세 장을 같은 이름으로 다시 만듭니다. 입력 원본에는 쓰지 않습니다.

```python
from pathlib import Path
from PIL import Image, ImageDraw
import hashlib, json

D = Path('art/characters/chiikawa/side_e_righton_20261027')
SRC = D / 'e_idle_v1_candidate.png'
im = Image.open(SRC).convert('RGBA')
w, h = im.size

def smooth(t):
    t = max(0., min(1., t))
    return t*t*(3-2*t)

def curve(x, knots):
    for (x0,v0),(x1,v1) in zip(knots,knots[1:]):
        if x <= x1:
            return v0+(v1-v0)*smooth((x-x0)/(x1-x0))
    return knots[-1][1]

X = [(0,0),(180,0),(350,-90),(490,-90),(580,100),(725,100),(1000,0),(1123,0)]
Y = [(0,0),(180,0),(350,-65),(490,-65),(580,0),(1123,0)]

def forward(x,y):
    a = smooth((y-1135)/140)
    return x+a*curve(x,X), y+a*curve(x,Y)

def inverse(tx,ty):
    x,y = tx,ty
    for _ in range(20):
        fx,fy = forward(x,y)
        ex,ey = fx-tx,fy-ty
        if abs(ex)+abs(ey)<0.00001: break
        ax,ay = forward(x+0.05,y)
        bx,by = forward(x,y+0.05)
        a,b,c,d = (ax-fx)/.05,(bx-fx)/.05,(ay-fy)/.05,(by-fy)/.05
        det=a*d-b*c
        x -= max(-60,min(60,(d*ex-b*ey)/det))
        y -= max(-60,min(60,(-c*ex+a*ey)/det))
    return x,y

mesh=[]
for top in range(1135,h,8):
    bottom=min(top+8,h)
    for left in range(0,w,8):
        right=min(left+8,w)
        points=[inverse(left,top),inverse(left,bottom),inverse(right,bottom),inverse(right,top)]
        mesh.append(((left,top,right,bottom),tuple(v for point in points for v in point)))
# Premultiplied alpha prevents transparent RGB from tinting the sampled edge.
warped=im.convert('RGBa').transform(im.size,Image.Transform.MESH,mesh,Image.Resampling.BICUBIC).convert('RGBA')
warped.paste(im.crop((0,0,w,1135)),(0,0))
out=D/'e_walk_f1_astra_v1_candidate.png'
warped.save(out)

# Same source canvas/scale and common baseline; no independent rescaling of poses.
bbox=im.getbbox()
scale=60/(bbox[3]-bbox[1])
size=(round(w*scale),round(h*scale))
comparison=Image.new('RGB',(540,235),'#e5e9e1')
draw=ImageDraw.Draw(comparison)
files=[SRC,D/'e_walk_f1_source_preserved_v1.png',out]
labels=['Idle / 86','Previous / 76','Astra / candidate']
for i,(p,label) in enumerate(zip(files,labels)):
    original=Image.open(p).convert('RGBA')
    small=original.resize(size,Image.Resampling.LANCZOS)
    x=36+i*180
    draw.text((x-15,8),label,fill='#243629')
    comparison.paste(small,(x,30),small)
    draw.line((x-8,95,x+size[0]+8,95),fill='#9ba695')
    large=small.resize((small.width*2,small.height*2),Image.Resampling.NEAREST)
    comparison.paste(large,(x-20,100),large)
comparison.save(D/'e_walk_f1_astra_v1_60px_comparison.png')
# Source-resolution contour inspection, downsampled only as a complete QA sheet.
join=Image.new('RGB',(w*2,330),'#e5e9e1')
for i,picture in enumerate((im,warped)):
    region=picture.crop((0,1070,w,1400))
    join.paste(region,(i*w,0),region)
join.save(D/'e_walk_f1_astra_v1_lower_comparison.png')
changed=sum(a!=b for a,b in zip(im.getdata(),warped.getdata()))
upper_equal=im.crop((0,0,w,1135)).tobytes()==warped.crop((0,0,w,1135)).tobytes()
metrics={'size':[w,h],'source_bbox':bbox,'candidate_bbox':warped.getbbox(),'unchanged_upper_rows':1135,'upper_pixel_equality':upper_equal,'changed_pixels':changed,'total_pixels':w*h,'qa_scale':scale,'qa_canvas_size':size,'method':'smooth displacement + inverse 8px mesh + bicubic premultiplied RGBA','pillow':Image.__version__}
for p in files+[D/'e_walk_f1_astra_v1_60px_comparison.png',D/'e_walk_f1_astra_v1_lower_comparison.png']:
    metrics[p.name]=hashlib.sha256(p.read_bytes()).hexdigest()
print(json.dumps(metrics,indent=2))
```
