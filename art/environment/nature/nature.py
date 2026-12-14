"""blender --background --factory-startup --python-exit-code 1 --python art/environment/nature/nature.py"""
from hashlib import sha256
import json
from math import cos, hypot, pi, radians, sin, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

source = Path(__file__).resolve()
folder = source.parents[3] / "godot/assets/candidates/v2_nature_models"
folder.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 8
scene.cycles.use_denoising = False
scene.cycles.transparent_max_bounces = 40
scene.render.film_transparent = True
scene.render.image_settings.color_mode = "RGBA"
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.camera_add()
camera = scene.camera = bpy.context.object
camera.data.type = "ORTHO"
camera.data.clip_end = 2000
elevation = radians(14)
camera.rotation_euler.x = pi / 2 - elevation
rng = Random(829)
sprites = []
ink = "714a43"
green = "6d604c"


def rgb(value):
    return tuple(((c / 255 + .055) / 1.055)**2.4 for c in bytes.fromhex(value)) + (1,)


def material(name, outline=False, meadow=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    graph = mat.node_tree
    graph.nodes.clear()
    link = graph.links.new
    add = graph.nodes.new
    output = add('ShaderNodeOutputMaterial')
    shader = add('ShaderNodeEmission')
    attr = add('ShaderNodeVertexColor')
    attr.layer_name = "Paint"
    color = attr.outputs[0]
    if not outline:
        texture = add('ShaderNodeTexNoise')
        texture.inputs['Scale'].default_value = 5.0 if meadow else 8.4
        texture.inputs['Detail'].default_value = 5
        texture.inputs['Roughness'].default_value = .68
        if meadow:
            ramp = add('ShaderNodeValToRGB')
            stops = ramp.color_ramp.elements
            for stop, pos, tint in [(stops[0], .21, 'd6eac1'), (stops[1], .76, 'fff6e3'),
                                    (stops.new(.5), .50, 'fbf5d8')]:
                stop.position = pos
                stop.color = rgb(tint)
            link(texture.outputs[0], ramp.inputs[0])
            color = ramp.outputs[0]
            texture = add('ShaderNodeTexNoise')
            texture.inputs['Scale'].default_value = 222
        grain = add('ShaderNodeMixRGB')
        grain.blend_type = 'OVERLAY'
        grain.inputs[0].default_value = .105 if meadow else .16
        link(color, grain.inputs[1])
        link(texture.outputs[0], grain.inputs[2])
        color = grain.outputs[0]
    link(color, shader.inputs[0])
    if outline:
        shell = add('ShaderNodeMixShader')
        link(add('ShaderNodeNewGeometry').outputs['Backfacing'], shell.inputs[0])
        link(add('ShaderNodeBsdfTransparent').outputs[0], shell.inputs[1])
        link(shader.outputs[0], shell.inputs[2])
        shader = shell
    link(shader.outputs[0], output.inputs[0])
    return mat


paint = material("Paper pigment")
edge = material("Far side ink", outline=True)
paper = material("Grass and sand", meadow=True)


def start(name, width, height):
    global group, origin
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    origin = Vector((len(sprites)*240 + {"field":500,"wash":1000}.get(name,0), 0, 0))
    sprites.append((name, width, height, origin.x))


def mesh(name, vertices, faces, color, rim=0, pen=ink):
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    group.objects.link(obj)
    obj.location = origin
    data.materials.append(paint)
    colors = data.color_attributes.new(name='Paint', type='FLOAT_COLOR', domain='POINT')
    hi, lo = [rgb(c) for c in color] if isinstance(color, tuple) else (rgb(color), rgb(color))
    light = Vector((-.53, -.36, .77))
    for vertex, swatch in zip(data.vertices, colors.data):
        level = max(0, min(1, .46 + .71 * vertex.normal.dot(light)))
        swatch.color = tuple(a*level+b*(1-level) for a, b in zip(hi, lo))
    if rim:
        # An expanded shell inks only the far side, including the gaps between limbs.
        shell = data.copy()
        shell.materials[0] = edge
        normals = [v.normal.copy() for v in data.vertices]
        for v, n, swatch in zip(shell.vertices, normals, shell.color_attributes['Paint'].data):
            v.co += n * rim
            swatch.color = rgb(pen)
        contour = bpy.data.objects.new("Ink " + name, shell)
        group.objects.link(contour)
        contour.parent = obj
        contour.hide_set(True)
    return obj


def loft(name, rows, color, rim=1.12, pen=ink, lobes=0, rough=0, steps=40):
    vertices, faces = [], []
    # Keep the same small twist along the lofted sections.
    phase = .13 * 16 / 24 if len(rows) == 25 else .13
    for row, (x, y, z, rx, ry) in enumerate(rows):
        for i in range(steps):
            a = tau*i/steps
            r = 1 + rough*(.65*cos(lobes*a+phase*row) + .35*sin((lobes-2)*a))
            vertices.append((x+rx*r*cos(a), y+ry*r*sin(a), z))
            j = row*steps+i
            k = row*steps+(i+1)%steps
            if row:
                faces.append((j-steps, k-steps, k, j))
    faces.extend((tuple(reversed(range(steps))), tuple(range(len(vertices)-steps, len(vertices)))))
    return mesh(name, vertices, faces, color, rim, pen)


def egg(name, center, radius, color, rim=1, pen=ink, skew=0, rough=0, tilt=0):
    x,y,z = center
    w,d,h = radius
    rows = []
    for j in range(25):
        a = (j/24-.5)*3.11
        s = sin(a)
        r = cos(a)*(1-.12*s)
        rows.append((x+skew*s,y,z+h*s,w*r,d*r))
    obj = loft(name, rows, color, rim, pen, 7, rough, 64 if rough else 32)
    if tilt:
        obj.rotation_euler.y = tilt
        obj.location += Vector(center) - obj.rotation_euler.to_matrix() @ Vector(center)


def soft_rows(rows):
    # Round the bends between the sculpted cross-sections without rounding the foot.
    result = []
    for i in range(len(rows)-1):
        a,b,c,d = (rows[max(0,min(len(rows)-1,i+k))] for k in (-1,0,1,2))
        for step in range(5):
            t = step/5
            result.append(tuple(v + .5*t*((w-u)+t*((2*u-5*v+4*w-q)+t*(3*(v-w)+q-u)))
                                for u,v,w,q in zip(a,b,c,d)))
    return result+[rows[-1]]


def leaf(x, y, z, dx, height, width, tint=("c1de8f","73a86e"), rim=.7):
    # A folded blade opens quickly at the root, then narrows into a hooked tip.
    curve = rng.uniform(.86,1.16)
    sweep = min(abs(dx)/max(1,height),1)
    def section(t):
        arc = t*(.45+.55*t)
        spread = width*(.026+sin(pi*t)**.87*(1.15-.55*t))
        return (x+dx*arc, y-curve*width*t*t*.64,
                z+height*(t+.24*sweep*sin(pi*t)),spread,spread*.57)
    loft("Blade",[section(j/20) for j in range(21)],tint,rim,green,steps=24)
    if height >= 18 and width >= 2.7:
        vein = []
        for j in range(13):
            px,py,pz,_,depth = section(.08+.69*j/12)
            mid = .08 + .24*sin(pi*j/12)
            vein.append((px,py-depth,pz,mid,mid*.75))
        loft("Midrib",vein,"d3e997",0,steps=10)


def flower(x, y, z, size, tint):
    # Petals turn away from a shared centre. A pale lip keeps small blossoms legible.
    tilt = rng.uniform(-.43,.43)
    for i in range(5):
        a = tau*i/5 + tilt
        r = size*rng.uniform(.92,1.06)
        egg("Petal",(x+r*.49*sin(a),y+.4*cos(a),z+r*.49*cos(a)),
            (r*.398,r*.25,r*.444),(tint,"ffceaa" if tint!="fff9e9" else "ffe8b7"),
            size*.082,"ad775d",tilt=a)
    egg("Pollen",(x,y-size*.31,z),(size*.31,size*.19,size*.31),("ffe996","e8a350"),.39,"bc8449")
    if size>=6.5:
        egg("Pollen light",(x-size*.085,y-size*.49,z+size*.07),(size*.085,.25,size*.065),"fff5c4",0)


def crown(x,y,z,w,h,tint, lobes=13, tilt=0, rim=1.45):
    # A single puff with overlapping arcs, a pale inner edge and a pigment wash.
    steps, bands = lobes*12, 36
    phase = rng.uniform(0,tau)
    points, faces, glazes = [], [], []
    for j in range(bands+1):
        a = .01 + j/bands*(pi-.02)
        for k in range(steps):
            t = tau*k/steps
            r = sin(a)
            scallop = (.5+.5*cos(lobes*t+phase+.28*sin(3*t)))**.46
            off = .035*sin(3*t+phase)+.028*cos(5*t)
            u = r*(1+r*r*(.113*(scallop-.68)+off))
            dx = w*u*cos(t)
            dz = h*u*sin(t)
            points.append((x+dx*cos(tilt)+dz*sin(tilt), y+.42*w*cos(a), z+dz*cos(tilt)-dx*sin(tilt)))
            glow = min(1, max(0, (r-.80)*7 + .18*sin(7*t+a)))
            glazes.append((glow, dz/h))
            if j:
                q = j*steps+k
                f = j*steps+(k+1)%steps
                faces.append((q-steps,f-steps,f,q))
    faces.extend((tuple(reversed(range(steps))),tuple(range(len(points)-steps,len(points)))))
    obj = mesh("Crown",points,faces,tint,rim,"765349")
    pale = rgb("e6f2be")
    high,low = map(rgb,tint)
    for (glow,v), swatch in zip(glazes,obj.data.color_attributes['Paint'].data):
        edge = glow*(.41+.19*v)
        top = .53+.35*v
        swatch.color = tuple((a*top+b*(1-top))*(1-edge)+c*edge for a,b,c in zip(high,low,pale))


def twin_leaves(x, y, z, scale):
    loft("Twig", [(x,y,z,.6,.6),(x+1,y,z+4*scale,.54,.54),(x+2,y,z+7*scale,.43,.43)],
         "899856",.5,green,steps=14)
    for side in (-1,1):
        egg("New leaf",(x+2+side*3.4*scale,y,z+(8.6+side*.74)*scale),
            (scale*2.45,scale*1.5,scale*4.4),("d9eb93","82ba76"),.72,green,tilt=side*1.02)


def riverstone(x,y,w,h,tint):
    # Smooth worn shoulders above a broad contact patch.
    profile = [(0,.76),(.052,.95),(.23,1),(.56,.95),(.78,.8),(.94,.52),(1,.13)]
    rows = [(x+w*.096*t,y,6+h*1.87*t,w*r,w*r*.48) for t,r in profile]
    loft("Riverstone",soft_rows(rows),tint,1.34 if w>12 else .98,"886254",5,.046,56)
    if w>12:
        egg("Quartz",(x-w*.14,y-w*.31,6+h*1.59),(w*.265,.9,max(.92,h*.062)),"fff4df",0,tilt=-.29)
        egg("Quartz",(x+w*.19,y-w*.29,6+h*1.69),(w*.073,.73,.78),"fff4df",0,tilt=-.25)



# Foliage and the forked trunk read as one shape at village scale.
for name, lean, canopy, tint, branches in [
    ("tree",-5,(-2,118,68,67,16,-.09),("adcf8f","87b480"),
        [(-28,84,117), (24,65,96)]),
    ("pear",7,(5,121,57,64,14,.13),("9ac896","75ac89"),
        [(-19,72,115), (29,91,133)]),
    ("elm",-2,(-2,109,71,56,15,.045),("c0d88b","8eb681"),
        [(-31,61,92), (34,72,102)])]:
    start(name,160,200)
    x,z,w,h,lobes,tilt = canopy
    # Keep the rounded crown clear of the trunk and its thin ink outline.
    crown(x,10,z-2.5,w,h,tint,lobes,tilt,1.93)
    # Let the root flare curve into a slim, rounded fork in front of the crown.
    bark = ("9b6852","7e5149")
    fork = [(-1,-4,13,13,7),(0,-6,23,10,7),(lean,-14,48,8,6),
            (lean*.52,-24,70,6.1,5),(lean,-31,91,4.8,4),
            (-lean*.29,-31,z+12,2.1,2),(-lean*.33,-31,z+14,.5,.5)]
    loft("Root flare",soft_rows(fork),bark,1.27,ink)
    for tip,base,top in branches:
        start_x = lean*.66
        loft("Bough",soft_rows([(start_x,-29,base-7,4.9,3.8),(tip*.42,-31,base+6,4.3,3.2),
            (tip*.84,-31,top-10,3.4,3),(tip,-31,top,1.8,1.6),(tip,-31,top+1,.63,.63)]),
            bark,1.1,ink)
    for side in (-1,1):
        leaf(side*10, -14, 14, side*10, 10+side*lean*.6, 3.2,("c7df88","8ebb76"),.91)
        leaf(side*12, -14, 14, side*4, 15-side*lean*.6, 2.8,("d4e594","98be74"),.83)
    if name == "pear":
        twin_leaves(25,-13,181,1.02)


for kind, width, height in [("bush",110,70),("flowers",110,70),("bed",180,78),("clover",96,40),
                            ("rockrose",136,60),("rock",104,72),("bank",100,72),("hollow",144,100)]:
    start(kind,width,height)
    if kind in ("bush","flowers","bed"):
        if kind == "bed":
            crown(-41,2,31,39,22,("aece8b","73ac85"),10,-.08)
            crown(43,3,32,38,27,("c8db92","8ebc7a"),11,.08)
            crown(2,-7,34,43,28,("afd392","7eb780"),13,.01)
            twin_leaves(9,-9,58,1.14)
        elif kind == "bush":
            crown(0,4,33,48,24,("a3cd91","7bb786"),13,-.075)
            twin_leaves(15,2,54,.95)
        else:
            crown(-15,3,31,32,23,("b8d893","7bb882"),11,-.14)
            crown(19,0,26,30,18,("bada97","8aba77"),10,.08)
    if kind in ("rock","rockrose","bank"):
        stones = {"rock": [(-14,31,24),(23,21,13)], "rockrose": [(-8,20,9),(12,10,5)],
                  "bank": [(-16,17,8),(17,12,7)]}[kind]
        for i,(x,w,h) in enumerate(stones):
            riverstone(x, -i*7,w,h,("eee2d1","c5afa2") if i else ("ece2d5","bbb3ad"))
        riverstone(8 if kind=="rock" else 18,-13,8,4,("f1e3cd","beb0a6"))
    if kind == "bank":
        for x,h,dx in [(-28,44,-5),(-13,51,3),(5,42,9)]:
            loft("Stem",[(x+dx*(j/16)**1.5,6,7+h*j/16,.74,.69) for j in range(17)],
                 ("bed278","8eae59"),.41,green,steps=16)
            egg("Reed",(x+dx,6,h+6),(2.69,2.6,7.22),("db9c60","a86845"),.72,tilt=dx*.035)
            egg("Reed glint",(x+dx-.59,3.62,h+7),(.58,.48,3.45),"f0c387",0,tilt=dx*.035)
        for x,dx,h in [(-25,-13,27),(-20,1,37),(-7,12,26),(9,-3,33),(15,12,35),(22,17,22)]:
            leaf(x,1,7,dx,h,3.25,("b6d98b","649d7b"))
    if kind == "hollow":
        bark = ("efbb80","bc825d")
        loft("Stump",soft_rows([(0,0,9,54,25),(0,0,19,47,24),(-3,0,36,40,23),(-2,0,74,38,24),
                      (0,0,81,40,25)]),bark,1.31,ink,6,.046,64)
        for x in (-37,39):
            leaf(x,-12,13,x*.45,23,8,bark,1.12)
        for j,r in enumerate([38,31,23,15,8]):
            egg("Annual ring",(j*.53,0,81+.69*j),(r,.62*r,.48),
                ("f7d99c" if j%2 else "f1ce90"),.53,"b88361")
        for x,y,z,r in [(-29,-17,74,7),(-23,-20,75,5),(29,-16,24,6)]:
            crown(x,y,z,r,r*.77,("b6ce79","8aaa69"),6,rim=.63)
        egg("Hollow",(-5,-25,30),(19,7,21),("a26d4c","875b4b"),1.45)
        egg("Inner bark",(-5,-29,27),(16,5,17),("815246","644e46"),.92)
        for x in (-30,23,29):
            egg("Bark",(x,-20,51),(.94,.87,rng.uniform(6,17)),"b37e56",0,skew=2)
        for x,y,s in [(-48,-27,11),(-33,-25,7),(39,-27,8)]:
            egg("Stem",(x,y,20),(s*.45,s*.45,s*.76),"fff5d5",.85)
            egg("Cap",(x,y,20+s*.81),(s,s*.78,s*.68),("ffc28b","db825b"),.96)
            egg("Spot",(x-2,y-s*.68,21+s*.95),(1.77,1.25,1.69),"fff6d4",0)
            if s >= 8:
                egg("Cap fleck",(x+s*.36,y-s*.69,20+s*.77),(1.12,.95,.91),"fff1c6",0)
    for j in range(5 if kind in ("bed","rockrose","clover") else 3):
        x = [-.365,-.245,.02,.153,.34][j]*width if kind in ("bed","rockrose","clover") else (j-1)*width*.33
        y = -height*.2 + rng.uniform(-4,2)
        z = height*.12+rng.uniform(1,3)
        if kind=="bed":
            y = -28
            z += 3
        if kind=="rock":
            if j!=2:
                continue
            x,y = 36,-17
        if kind=="hollow":
            if j != 2:
                continue
            x,y = 51,-19
        if kind=="clover":
            offset = 1.4*cos(j*3.8)
            for k in (-1,0,1):
                egg("Clover leaflet",(x+k*4+offset,y-3,z+5-abs(k)*2.25-k*offset),(3.45,1.7,4.86+.41*offset),
                    ("b4d797","68aa75"),.6,green,tilt=k*.98+offset*.16)
        else:
            for k in (-1,0,1):
                leaf(x+k,y-3,z,k*rng.uniform(4,8),rng.uniform(5,11),rng.uniform(1.67,3.08))
        if kind in ("bed","flowers","rockrose","clover") and (kind!="clover" or j%2==1):
            if kind in ("bed","rockrose") and j == 2:
                continue
            h = rng.uniform(13,19) if kind=="clover" else [16,27,19,14,24][j]
            s = 5 if kind=="clover" else rng.uniform(6.5,9)
            leaf(x,y,z,0,h,.82,rim=.32)
            flower(x,y-4,z+h,s,["fff9e9","ffc5b4","ffe293","fff6ea","fdaea0"][j])
            if kind!="clover" and j%2==0:
                flower(x+7,y-4,z+7,s*.62,"fff4d8")

for name,blades in [
    ("work_weed",[(-5,-7,7,1.32),(-3,-3,11,1.61),(-1,2,12.4,1.55),(2,6,9,1.56),(5,7,5,1.08)]),
    ("tuft",[(-3,-6,6,.68),(-1,-2,9,.76),(1,2,8,.74),(3,5,6,.69)]),
    ("sprig",[(-4,1,7,.81),(-2,5,10,.89),(2,7,6,.78)]),
    ("sedge",[(-4,-7,5,.8),(0,-2,8,.95),(4,4,6,.85)])]:
    start(name,32,16)
    work = name=="work_weed"
    for x,dx,h,w in blades:
        if work:
            leaf(x,0,1.58,dx,h,w,("c0db8c","709c66"),.76)
        else:
            # A few tapered, separated grass strokes in the pale green wash.
            loft("Grass stroke",[(x+dx*.61*t,0,2.1+h*t,(.45+.82*sin(pi*t)**.6)*w,.57)
                 for t in [j/12 for j in range(13)]],"67433e",0,steps=12)

start("blossom",22,22)
flower(0,0,11,8.9,"fff5df")

start("field",400,197)
up = Vector((0,sin(elevation),cos(elevation)))
plane = [
    Vector((x,0,98.5))+up*z for x,z in [(-202,-100),(202,-100),(202,100),(-202,100)]]
field = mesh("Meadow",plane,[(0,1,2,3)],"ffffff")
field.data.materials[0] = paper
# A transparent brush card uses the same orthographic view as the meadow.
start("wash",160,90)
brush = mesh("Watercolour edge",[Vector((x,0,45))+up*z for x,z in
             [(-81,-46),(81,-46),(81,46),(-81,46)]],[(0,1,2,3)],"ffffff")
wet = bpy.data.materials.new("Diluted edge")
wet.use_nodes = True
graph = wet.node_tree
graph.nodes.clear()
add = graph.nodes.new
link = graph.links.new
coord = add("ShaderNodeTexCoord")
uv = add("ShaderNodeSeparateXYZ")
link(coord.outputs["Generated"],uv.inputs[0])
flat = add("ShaderNodeCombineXYZ")
link(uv.outputs["X"],flat.inputs["X"])
link(uv.outputs["Z"],flat.inputs["Y"])
distance = add("ShaderNodeVectorMath")
distance.operation = "DISTANCE"
link(flat.outputs[0],distance.inputs[0])
distance.inputs[1].default_value = (.5,.5,0)
bleed = add("ShaderNodeTexNoise")
bleed.inputs["Scale"].default_value = 5.1
bleed.inputs["Detail"].default_value = 3
link(flat.outputs[0],bleed.inputs["Vector"])
delta = add("ShaderNodeMath")
delta.operation = "MULTIPLY_ADD"
link(bleed.outputs["Fac"],delta.inputs[0])
delta.inputs[1].default_value = .119
link(distance.outputs["Value"],delta.inputs[2])
fade = add("ShaderNodeValToRGB")
stops = fade.color_ramp.elements
stops[0].position = .049
stops[0].color = (.86,.86,.86,1)
stops[1].position = .497
stops[1].color = (0,0,0,1)
fade.color_ramp.interpolation = "EASE"
link(delta.outputs[0],fade.inputs[0])
wash = add("ShaderNodeMixShader")
link(fade.outputs[0],wash.inputs[0])
link(add("ShaderNodeBsdfTransparent").outputs[0],wash.inputs[1])
link(add("ShaderNodeEmission").outputs[0],wash.inputs[2])
link(wash.outputs[0],add("ShaderNodeOutputMaterial").inputs[0])
brush.data.materials[0] = wet
scene.frame_end = len(sprites)

for number, (name, width, height, center_x) in enumerate(sprites, 1):
    scene.frame_set(number)
    scene.timeline_markers.new(name, frame=number)
    camera.location = (center_x,-500*cos(elevation),500*sin(elevation)+height/2)
    camera.data.ortho_scale = max(width,height)
    camera.keyframe_insert(data_path='location')
    camera.data.keyframe_insert(data_path='ortho_scale')
    scene.render.resolution_x = width*(8 if name=="field" else 4)
    scene.render.resolution_y = height*(8 if name=="field" else 4)
    scene.render.filepath = str(folder / (name+'.png'))
    bpy.ops.render.render(write_still=True)
scene.frame_set(1)
scene.render.filepath = "//tree.png"
scene.render.resolution_x, scene.render.resolution_y = 640,800
bpy.ops.wm.save_as_mainfile(filepath=str(source.with_suffix(".blend")), compress=True)


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


manifest = {
    "status": "original_local_candidate",
    "distribution_allowed": False,
    "source": "art/environment/nature/nature.blend",
    "source_sha256": digest(source.with_suffix(".blend")),
    "generator": "art/environment/nature/nature.py",
    "generator_sha256": digest(source),
    "scope": "V2 로컬 배경 후보입니다. 1·64·128화의 밝은 땅과 연두색 풀무늬, 88화의 둥근 수관과 갈라진 줄기, 18화 재게시 화면의 새순을 참고했습니다. 시냇가의 바위·갈대·꽃과 지면의 굴곡 및 위치는 게임용으로 설계했습니다.",
    "references": ["https://www.anime-chiikawa.jp/images/episodes/001.jpg",
                   "https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp",
                   "https://www.anime-chiikawa.jp/images/episodes/064.jpg",
                   "https://www.anime-chiikawa.jp/images/episodes/088.jpg",
                   "https://www.anime-chiikawa.jp/images/episodes/128.jpg"],
    "sprites": []
}
for name,width,height,_ in sprites:
    path = folder / (name + ".png")
    data = path.read_bytes()
    scale = 8 if name=="field" else 4
    assert int.from_bytes(data[16:20],"big")==width*scale and int.from_bytes(data[20:24],"big")==height*scale
    manifest["sprites"].append({"path":"res://assets/candidates/v2_nature_models/"+path.name,
                                "sha256": digest(path)})
(folder / "SOURCE.json").write_text(json.dumps(manifest, indent=2, ensure_ascii=False)+"\n")
