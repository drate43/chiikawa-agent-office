"""Run blender -b --factory-startup --python-exit-code 2 -P art/environment/buildings/build.py.
Each named scene is editable independently. The drawing plane uses the original
village's local coordinates. Depth increases away from the orthographic camera.
"""
import argparse
import hashlib
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector
from math import cos, sin, pi, radians, sqrt

BASE = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("--repo", type=Path, default=BASE.parents[2])
parser.add_argument("--out", type=Path)
parser.add_argument("--only", nargs="+")
parser.add_argument("--samples", type=int, default=16)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
out = (args.out or args.repo / "godot/assets/candidates/v2_building_models").resolve()
out.mkdir(exist_ok=True, parents=True)
SCALE = 3
INK, WOOD, GRAIN, BARK = "68483d", "e9b779", "ad714c", "9b6b4e"
IVORY, SUN, ROSE, SKY = "fff8eb", "ffd858", "f3ada5", "a8d6ea"
MINT, LEAF, MOSS, PALE = "a6d6cb", "abcd80", "699964", "d5e999"
STONE, CREAM, RUST = "d4d2d4", "ffe6b2", "c7775a"
SIZES = {"home":(152,148), "cave":(156,141), "shade":(144,111),
         "ramen":(154,131), "labor":(140,114), "pochette":(162,111),
         "bookshop_v2":(86,70), "hunt":(144,117)}
SIZES.update({"spot_" + key:(48,36) for key in ("shisa","kani","rakko","kurimanju","momonga")})


def linear(hexcolor):
    return tuple(((s/255+.055)/1.055)**2.4 for s in bytes.fromhex(hexcolor))


def paint(pigment):
    material = bpy.data.materials.get(pigment)
    if material:
        return material
    material = bpy.data.materials.new(pigment)
    material.diffuse_color = (*linear(pigment), 1)
    tree = material.node_tree
    tree.nodes.clear()
    def node(kind, x, y):
        n = tree.nodes.new('ShaderNode' + kind)
        n.location = (x,y)
        return n
    def math_node(kind, x, y, a, b):
        n = node("Math", x, y)
        n.operation = kind
        tree.links.new(a, n.inputs[0])
        if isinstance(b, float):
            n.inputs[1].default_value = b
        else:
            tree.links.new(b, n.inputs[1])
        return n.outputs[0]
    geometry = node("NewGeometry", -1200, 200)
    light = node("VectorMath",-960, 200)
    light.operation = 'DOT_PRODUCT'
    light.inputs[1].default_value = (-.46,-.55,.70)
    tree.links.new(geometry.outputs["Normal"],light.inputs[0])
    ramp = node("MapRange", -750, 200)
    for idx,val in enumerate([-.48,.74,.74,1.045],1):
        ramp.inputs[idx].default_value = val
    tree.links.new(light.outputs["Value"],ramp.inputs[0])
    wash = node("TexNoise",-945,-125)
    wash.inputs["Scale"].default_value = .21
    wash.inputs["Detail"].default_value = 4.5
    wash.inputs["Roughness"].default_value = .73
    tree.links.new(geometry.outputs["Position"],wash.inputs["Vector"])
    mottling = math_node('MULTIPLY',-730,-125,wash.outputs["Fac"],.21)
    shade = math_node('ADD',-500,120,ramp.outputs[0],mottling)
    shade = math_node('SUBTRACT',-305,120,shade,.10)
    ao = node("AmbientOcclusion",-515,-145)
    ao.samples = 5
    ao.inputs["Distance"].default_value = 5.0
    contact = math_node('MULTIPLY',-290,-155,ao.outputs["AO"],.24)
    contact = math_node('ADD',-100,-155,contact,.76)
    strength = math_node('MULTIPLY',100,80,shade,contact)
    emit = node("Emission",300,80)
    emit.inputs["Color"].default_value = material.diffuse_color
    tree.links.new(strength,emit.inputs["Strength"])
    surface = emit.outputs[0]
    if pigment in ("f7e1b6","fff0c8","79654c","859858"):
        opacity = {"f7e1b6":.34,"fff0c8":.46,"79654c":.22,"859858":.28}[pigment]
        blend = node("MixShader",560,40)
        blend.inputs[0].default_value = opacity
        tree.links.new(node("BsdfTransparent",300,-80).outputs[0],blend.inputs[1])
        tree.links.new(surface,blend.inputs[2])
        surface = blend.outputs[0]
    tree.links.new(surface,node("OutputMaterial",800,80).inputs[0])
    return material


def put(name, data, color, where, detail=False):
    obj = bpy.data.objects.new(name,data)
    (marks if detail else scene.collection).objects.link(obj)
    data.materials.append(paint(color))
    obj.location = where
    return obj


def xyz(x,y,d):
    return Vector((x,d,(-y - d*sin(angle))/cos(angle)))


def solid(name, verts, faces, color, bevel=0, smooth=False, detail=False):
    origin = sum(verts,Vector())/len(verts)
    data = bpy.data.meshes.new(name)
    data.from_pydata([v-origin for v in verts],[],faces)
    data.update()
    ob = put(name,data,color,origin,detail)
    if smooth or bevel:
        for p in data.polygons:
            p.use_smooth = True
    if bevel:
        mod = ob.modifiers.new("Rounded hand cut", "BEVEL")
        mod.width, mod.segments = bevel, 4
        mod.harden_normals = True
        ob.modifiers.new("Weighted broad faces","WEIGHTED_NORMAL")
    return ob


def board(name, pts, d, depth, color, bevel=.55, detail=False):
    """A front profile and a real back wall. Positive winding in screen space."""
    n = len(pts)
    if sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(pts,pts[1:]+pts[:1])) < 0:
        pts = list(reversed(pts))
    front = [xyz(x,y,d) for x,y in pts]
    verts = front + [v+Vector((0,depth,0)) for v in front]
    faces = [tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return solid(name,verts,faces,color,bevel,detail=detail)


def box(name,x,y,w,h,d,depth,color,r=.7,detail=False):
    return board(name,[(x,y),(x+w,y),(x+w,y+h),(x,y+h)],d,depth,color,r,detail)


def rings(name,levels,color,smooth=True,detail=False):
    n = len(levels[0])
    faces = [tuple(reversed(range(n)))]
    for j in range(len(levels)-1):
        for i in range(n):
            k = j*n+i
            b = j*n+(i+1)%n
            faces.append((k,b,b+n,k+n))
    faces.append(tuple(range(n*(len(levels)-1),n*len(levels))))
    return solid(name,[p for row in levels for p in row],faces,color,smooth=smooth,detail=detail)


def lathe(name,x,y,d,profile,color,detail=False):
    base = xyz(x,y,d)
    levels = [[base+Vector((rx*cos(i*pi/20),ry*sin(i*pi/20),z))
               for i in range(40)] for z,rx,ry in profile]
    return rings(name,levels,color,detail=detail)


def oval(name,x,y,d,rx,ry,rd,color,tilt=0,detail=False):
    ob = lathe(name,x,y,d,[(ry*sin(a),rx*cos(a),rd*cos(a))
        for a in [i*pi/24 for i in range(-11,12)]],color,detail)
    ob.rotation_euler.y = radians(tilt)
    return ob


def line(pts,d,color=INK,width=1.2,name="Brush stroke"):
    data = bpy.data.curves.new(name,'CURVE')
    data.dimensions = '3D'
    data.bevel_depth, data.bevel_resolution = width/2, 2
    data.use_fill_caps = True
    curve = data.splines.new('POLY')
    curve.points.add(len(pts)-1)
    locs = [xyz(p[0],p[1],p[2] if len(p)>2 else d) for p in pts]
    origin = locs[0]
    for i,p in enumerate(locs):
        curve.points[i].co = (*(p-origin),1)
    return put(name,data,color,origin,True)


def arch(x,y,rx,ry,bottom):
    return [(x+rx*cos(i*pi/24),y-ry*sin(i*pi/24)) for i in range(24,-1,-1)] + [(x+rx,bottom),(x-rx,bottom)]


def scene_for(key):
    global scene,angle,marks
    w,h = SIZES[key]
    angle = radians(18 if key.startswith("spot_") else 11)
    scene = bpy.data.scenes.new(key)
    scene.use_fake_user = True
    bpy.context.window.scene = scene
    marks = bpy.data.collections.new(key + " • painted details")
    scene.collection.children.link(marks)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = args.samples
    scene.cycles.use_denoising = False
    scene.render.resolution_percentage = 100
    scene.render.resolution_x, scene.render.resolution_y = w*SCALE,h*SCALE
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.view_settings.view_transform = 'Standard'
    scene.render.use_freestyle = True
    fs = scene.view_layers[0].freestyle_settings
    lines = fs.linesets.new("Walnut contour") if not fs.linesets else fs.linesets[0]
    lines.select_crease = False
    lines.select_by_collection = True
    lines.collection = marks
    lines.collection_negation = 'EXCLUSIVE'
    lines.linestyle.color = linear(INK)
    lines.linestyle.thickness = SCALE*(1.18 if w<=48 else 1.5 if w<95 else 1.85)
    lines.linestyle.caps = 'ROUND'
    camera = bpy.data.cameras.new("Town orthographic")
    camera.type = "ORTHO"
    camera.ortho_scale = max(w,h)
    camera.clip_end = 1000
    view = bpy.data.objects.new("Entrance camera",camera)
    scene.collection.objects.link(view)
    view.location = xyz(w/2,h/2,0) + Vector((0,-cos(angle),sin(angle)))*400
    view.rotation_euler = (pi/2-angle,0,0)
    scene.camera = view
    scene.render.filepath = str(out / (key+".png"))


def home(*, outdoors=False):
    dome = lathe("Stucco dome",76,128,44,[(0,70,51),(4,74,53),(27,74,52),(49,71,49),
         (73,65,44),(90,56,40),(102,44,33),(110,28,23),(114,15,11),(115,4,3)],IVORY)
    dome.modifiers.new("Soft plaster", "SUBSURF").render_levels = 2
    if outdoors:
        cottage_front()
        return
    board("Arched reveal",arch(74,94,37,39,139),-11,43,"afcfc9",1.6)
    board("Mint entry",arch(74,94,33,35,138),-12,4,"d7edeb",1.35)
    line(arch(74,94,37,39,139)[:-2],-11.3,INK,1.65)
    line(arch(74,94,33,35,138)[:-2],-12.3,"94bcb5",1.05)
    line([(41,89),(42,86),(44,81)],-12.3,IVORY,1.4)
    box("Enamel name plaque",114,73,20,17,-10,24,CREAM,1.7)
    for s in [-1,1]:
        oval("Leaf emblem",124+s*3,81,-11,3.7,2,1,MOSS,-s*40,True)
    line([(124,81),(124,86)],-12,MOSS)
    box("Limestone step",33,140,82,4,-15,15,"ebd9bb",1.6)


def cave():
    # Real hollow arch. Inner and outer rings taper towards the rear of the hill.
    inner = [(27,130),(25,97),(31,70),(43,51),(61,41),(83,37),(106,42),(123,59),(131,80),(132,107),(129,131)]
    outer = [(4,132),(3,98),(6,62),(9,39),(25,23),(79,13),(125,22),(145,31),(152,72),(150,99),(153,132)]
    # A continuous bank avoids radial block seams around the opening.
    board("Stone bank",outer+inner[::-1],0,37,"e2e1e5",1.4)
    board("Rear cave wall",[(23,130),(20,76),(56,39),(112,38),(139,73),(139,130)],35,9,"aba8b4",2)
    board("Natural recess",[(33,122),(42,81),(64,64),(95,60),(115,80),(125,122)],32,4,"d8d6db",1.58)
    for edge in [[(40,89),(51,86),(57,84),(64,83),(67,81),(70,76),(76,67),(78,63)],
                 [(64,83),(66,90),(73,96),(76,101)],[(70,76),(82,78),(93,82),(99,82),(108,78),(110,74)],
                 [(99,82),(101,91),(107,98),(115,100),(121,99)]]:
        line(edge,31,"897878",1.04)
    for edge in [[(4,106),(12,100),(17,89),(16,84),(8,70)],[(17,89),(26,84)],
                 [(7,49),(18,54),(27,55),(35,43)],[(27,55),(33,64)],
                 [(132,93),(141,84),(150,87)],[(141,84),(138,70),(142,64),(150,56)],
                 [(61,41),(57,36),(49,32)],[(113,48),(126,44),(129,33)]]:
        line(edge,-.6,"857575",1.18)
    oval("Sandy hollow",77,129,8,63,4,40,"f2e9d9")
    line([(33,126),(37,129),(116,129)],-5,"beb1aa",1.05)
    box("Packing crate",34,115,35,15,-8,16,"e9bd89",1.1)
    line([(35,129),(68,129)],-9,INK,1.6)
    line([(52,115),(52,129)],-8.6,GRAIN,1.25)
    for x in (40,43,62):
        line([(x,120),(x+1,124)],-8.6,GRAIN,1.15)
    lathe("Enamel bowl",49,113,-3,[(0,5,4),(2,7,6),(7,10,8),(8,10,8),(8,8,6),(5,6,5)],"c4dc98")
    for x,y,rx,ry in [(25,32,21,12),(53,24,29,12),(82,22,27,15),(113,24,25,12),(136,31,15,11)]:
        oval("Soft moss cap",x,y,-2,rx,ry,24,LEAF)
        oval("Sunlit clump",x-2,y-3,-23,rx*.54,ry*.25,8,"c6df94",detail=True)
        for side in (-1,1):
            line([(x+side*4,y-6),(x+side*6,y-10)],-35,"6c995f",1.1)
    for x,y,r in [(15,130,11),(135,129,13),(146,133,7)]:
        board("Loose rock",[(x-r,y+5),(x-r+3,y-4),(x+2,y-8),(x+r,y-1),(x+r-2,y+6)],-11,11,"dfdada",1.8)
    for x in (13,137):
        line([(x-4,134),(x,137),(x,129)],-13,MOSS,1.9)
        line([(x+4,136),(x+8,131)],-13,MOSS,1.7)


def shade():
    trunk = [(14,100),(22,77),(24,47),(20,30),(49,32),(37,64),(40,86),(47,100),(29,96)]
    board("Forked trunk",trunk,0,20,"e7b78a",3)
    for edge in [[(24,92),(28,79),(27,71)],[(33,79),(34,90)],[(36,94),(39,95)]]:
        line(edge,-.55,"b88058",1.65)
    oval("Filtered shade",68,98,0,61,1,34,"859858",detail=True)
    for x,y,rx,ry,t in [(28,46,24,17,10),(48,49,28,18,6),(77,50,26,16,-8),(109,43,27,18,-6),
                          (31,33,27,16,-16),(53,21,24,16,-18),(78,24,27,17,4),(104,30,22,16,12)]:
        oval("Crown",x,y,14-y*.22,rx,ry,17,"98c67d" if y>40 else "bade8d",t)
    for x,y in [(29,31),(58,18),(92,22),(113,35),(58,45)]:
        oval("Patch of light",x,y,-12,9,3.3,1,"d8ec9e",tilt=-14,detail=True)
    for x,y in [(16,40),(49,28),(91,38),(116,49)]:
        line([(x-4,y-2),(x-1,y+1),(x+2,y-3)],-19,MOSS,1.65)
    for x,y,r in [(113,84,8),(123,80,10),(133,85,8)]:
        oval("Fern bank",x,y,1,r,r,7,LEAF)
    for x in (14,88,95):
        line([(x-4,100),(x,103),(x+1,95)],-36,"748952",1.5)


def ramen():
    box("Warm plaster shell",6,14,142,114,0,39,"fff2d8",2)
    box("Turquoise tile wall",12,47,130,77,-.9,1.5,"c7dfdb",.6)
    for x in [34,62,90,118]:
        line([(x,49),(x,91)],-1.25,"8ba7a6",1.1)
    for y in [67,85]:
        line([(18,y),(137,y)],-1.29,"8ba7a6",1.1)
    box("Service front",16,90,120,21,-7,8,"a46349",.7)
    box("Red serving counter",12,85,128,8,-9,10,"d77f7e",1.12)
    box("Sandstone floor",14,110,126,17,-18,21,"efd4ad",.4)
    for x in [60,94]:
        line([(x,116),(x-4,125)],-18.7,"bb926c",1.15)
    # Facade and sign stay at their original anchors for the Godot door/lettering.
    box("Yellow fascia",1.43,3,151.14,37,-23,9,"ffd54a",2.2)
    line([(6,7),(53,6),(148,7)],-23.6,"fff1a0",2)
    line([(7,35),(29,35)],-23.6,"f5b03f",1.4)
    line([(128,35),(147,35)],-23.6,"f5b03f",1.4)
    for x in (12,137.8):
        box("Outer rail",x,46,4.2,79,-18,7,"dae8e5",.84,True)
        line([(x if x<77 else x+4.2,46),(x if x<77 else x+4.2,124)],-19,INK,1.38)
    for x in (16,106):
        box("Door jamb",x,47,32,78,-19,12,"d5e7e3",1.15)
        box("Glazed leaf",x+4,51,24,66,-19.8,3,"bedde9",.9)
        line([(x+20,109),(x+26,103)],-20.5,"f4fdfc",1.6)
        box("Sliding grip",43 if x<60 else 107,81,3.8,13,-22,4.6,GRAIN,1)
    for x,y,skew in [(23,65,-1)]:
        board("Pinned order",[(x,y),(x+15,y+skew),(x+15-skew,y+16),(x-skew,y+16-skew)],-21.6,1.2,IVORY,.5)
        for n in range(2):
            line([(x+3,y+5+n*4),(x+11-n*2,y+5+n*4+skew*.4)],-22.4,BARK,1.2)
    for x in [116,122,127]:
        oval("Noodles",x,74,-22,4,4,2,"eabb66",detail=True)
    lathe("Serving bowl",121,84,-24,[(0,5,3),(2,7,4),(7,10,6),(9,10,6)],IVORY)
    for x in [117,124]:
        line([(x,65),(x-1,62),(x+1,58),(x+1,55)],-23,IVORY,2.2)
    box("Open door sill",9,125,136,4.4,-23.5,8,"e7d2b4",1)


def sack(x,y,d,r):
    """An open cloth lip around several layers of curved grass tips."""
    profile = [(0,.63,.48),(.05,.82,.61),(.21,.96,.72),(.53,1,.77),(.87,.86,.67),
               (1.02,.78,.61),(1.09,.89,.65),(1.17,.94,.67),(1.23,.90,.65),
               (1.25,.82,.60),(1.18,.77,.55),(.94,.73,.51)]
    lathe("Gathered hemp",x,y,d,[(r*z,r*w,r*h) for z,w,h in profile],"e1c39f")
    # Short bundles curl back into the bag. Each blade tapers along its own folded spine.
    for j in range(2):
        for i in range(7-j):
            t = i-3+.5*j
            bx = x + t*r*.222
            by = y - r*(1.17-.09*j)
            depth = d+r*(.20-.47*j)
            height = r*(.36+.11*cos(3*i+2*j)-.045*j)
            lean = r*(.035*t+.20*sin(i*2+j))
            rows = []
            for k in range(13):
                f = k/12
                width = r*(.185*(1-f**2.2)+.012)
                spine = bx+lean*f**2.5
                rows.append([xyz(spine+width*cos(a),by-height*f,depth+width*.48*sin(a))
                             for a in [n*pi/10 for n in range(20)]])
            rings("Grass tuft",rows,("a2c88b","d6e8ac","b7d88e","dce9ae")[(i+j)%4],detail=True)
            if j or i%2==0:
                line([(bx+lean*f**2.5,by-height*f,depth-r*.115) for f in (.03,.38,.68,.94)],0,"64815a",.85)
    rim = [(x+.85*r*cos(a),y-r*(1.15-.13*sin(a)),d-.70*r*sin(a)-.5) for a in [k*pi/24 for k in range(25)]]
    line(rim,0,INK,1.1)
    line([(u,v+.95,z-.3) for u,v,z in rim[3:-3]],0,"ffe1b1",1.05)
    board("Blue repair",[(x+.12*r,y-.57*r),(x+.56*r,y-.63*r),(x+.56*r,y-.20*r),(x+.15*r,y-.19*r)],
          d-r*.8,1.5,"9acbe2",.38)
    for ox in (.23,.45):
        for oy in (.59,.20):
            line([(x+r*ox-.4,y-r*oy-1),(x+r*ox+.38,y-r*oy+1)],d-r*.85-1,INK,.88)
    for sign in (-1,1):
        line([(x+r*.78*sign,y-r*1.08),(x+r*.65*sign,y-r*.86),(x+r*.50*sign,y-r*.78)],d-r,BARK,1.15)
    for a in (-.61,-.45,-.32):
        line([(x+a*r,y-.63*r),(x+a*r-.65,y-.47*r)],d-.82*r,BARK,.83)
    line([(x-.12*r,y-.83*r),(x-.13*r,y-.65*r)],d-r,BARK,1)
    line([(x-.22*r,y-.74*r),(x-.04*r,y-.72*r)],d-r,BARK,.91)


def timber(x,y,width,height,d=1):
    box("Shop post",x,y,width,height,d,width,WOOD,1)
    line([(x+2,y+height*.33),(x+2.3,y+height*.58)],d-.38,GRAIN,.95)
    line([(x+width*.6,y+height*.63),(x+width*.65,y+height*.81)],d-.38,GRAIN,1.12)


def labor(*, outdoors=False):
    if outdoors:
        # A shallow back rail leaves the landscape visible through the booth.
        box("Low back rail",11,63,111,16,22,4,"eee1c5",1)
        box("Back rail cap",12,62,109,3,21,7,"cb946a",.9)
    else:
        box("Cream back wall",11,26,111,53,22,4,"f9ebcb",1)
        line([(21,36),(21,70)],21,GRAIN)
        line([(112,35),(112,71)],21,GRAIN)
    for x in (7,121):
        timber(x,21,9,88,2)
        box("Post base",x-1,92,11,17,.6,11,GRAIN,1)
    box("Desk carcass",12,78,115,31,-8,26,WOOD,1)
    for col in range(6):
        x = 12+col*19
        box("Desk panel",x,80,18.85,30,-9,2,"edbb82" if col%2 else "e8ad78",.55,True)
        line([(x+1,81),(x+1,108)],-9.4,GRAIN,1)
        line([(x+7,86+col%3*4),(x+7,96+col%3*4)],-9.8,"ffe0a6",1.35)
    line([(13,109),(125,109)],-10,INK,1.75)
    box("Receiving ledge",2.3,74,134,7.7,-15,21,"f7cb8c",1.6)
    line([(10,76),(109,76)],-15.5,CREAM,1.6)
    box("Awning hem",2.3,20,134,6.8,-12,15,"c39f7c",.96)
    # A pitched canopy with real thickness and four sewn breaks.
    roof = [Vector((x,d,z)) for x,d,z in ((2,-13,-17.8),(137,-13,-17.8),
        (125,24,-9.9),(14,24,-9.9))]
    rings("Pitched canvas",[[v+Vector((0,0,-2.6)) for v in roof],roof],"fff2d3",False)
    for x in [25,53,81,109]:
        line([(x,19.8,-13.3),(69+(x-69)*.82,5.0,24)],0,"dcc6a8",1.55)
    sack(18,76,-14,14.6)
    sack(113,108,-23,20)


def pajamas(x, col):
    """Two empty one-piece suits on the stall rail. Their openings show the fabric lining."""
    pink = col == ROSE
    shell = "f5baba" if pink else "aadef3"
    lining = "ca838a" if pink else "779fc6"
    line([(x,51),(x-1,47),(x+1,44),(x+1.5,41),(x,40),(x-2,40),(x-3,42)],-4,INK,1.25,"Hook")
    for side in (-1,1):
        tip=x+side*9
        if pink:
            oval("Rounded hood ear",tip,48,-4,3.72,3.86,2.9,shell)
        else:
            board("Pointed hood ear",[(tip-side*4,49),(tip+side*3.7,43.4),
                  (tip+side*4.4,49.2),(tip+side*3,53)],-5,5,shell,.92)
    outline = [(-6,59),(-12,62),(-17,71),(-15,74),(-12,74.7),(-8.7,70),(-9,77),
        (-8,83),(-1,83),(-.1,79),(1.4,83),(8.3,83),(9,76),(8.8,70),
        (12,74.7),(15,74),(17,71),(12,62),(6,59)]
    board("Brushed cotton suit",[(x+dx,y) for dx,y in outline],-5,5.6,shell,1.32)
    oval("Hood",x,55,-6.5,13.6,9.8,5.3,shell)
    oval("Hood lining",x,56.4,-11.3,10.4,6.4,1.75,lining,detail=True)
    oval("Inside fold",x,57.65,-12.4,8.85,4.85,1.25,"e2a3a0" if pink else "91bcda",detail=True)
    for side in (-1,1):
        line([(x+10*side,57),(x+9*side,54),(x+7*side,52),(x+3*side,51),(x,51)],-14,INK,1.06)
        line([(x+side*11.5,72.5),(x+side*15.8,70)],-5.66,IVORY,1.58)
        line([(x+side*2,80.8),(x+side*7.4,80.8)],-6,IVORY,1.15)
        line([(x+side*5.7,73.7),(x+side*7.4,72.7)],-6.1,lining,1.0)
    line([(x,65),(x,78)],-6,lining,.84)
    for k in (66.5,71,75.5):
        oval("Shell button",x,k,-6.45,1.16,1.16,.73,IVORY,detail=True)
    line([(x-6,48.7),(x-4,48),(x-2,47.8)],-10.5,IVORY,1.14)


def pochette():
    box("Peach blanket",6,104,150,3.8,-31,109,"ffdfc4",1.6)
    line([(10,103,-31),(152,103,-31)],0,"dc8b83",1.5)
    for x in (10,146):
        timber(x,25,6,73,0)
        timber(x+(-10 if x>100 else 10),27,5,60,46)
        for y in [48,80]:
            box("Twine knot",x-.45,y,6.9,2,-.8,7,"c38f61",.7)
    box("Clothing rail",14,42,132,3.2,1,5,"b8825d",1.05)
    # The eaves dip gently under their own weight.
    roof = []
    for i in range(17):
        t = i/16
        x = 2+158*t
        y = 23.5-16.35*(1-abs(2*t-1)) + 1.3*sin(pi*2*t)**2
        roof.append((x,y))
    board("Canvas roof",roof+[(159.9,29),(80,28),(2,29)],-10,24,IVORY,1.2)
    for x in (23,132):
        line([(x,22),(81+(x-81)*.38,12)],-10.6,"e2d4c2",1.4)
    board("Canvas hem",[(2,25),(82,24),(160,25),(160,35),(82,34),(2,35)],-11,26,"ece6df",1)
    for x in [7,12,148,152]:
        line([(x,27),(x,30)],-11.6,"957568",1.25)
    for x in (33,129):
        pajamas(x,ROSE if x<80 else SKY)
        for y,w,c in [(93,34,"b7d9a7" if x<80 else "f8e9a0"),(86,30,"ffdb88" if x<80 else ROSE)]:
            box("Folded sleepwear",x-w/2,y,w,7,-25,14,c,3.1)
        line([(x-13,92),(x+13,92)],-25.45,INK,1.28)
        line([(x,84,-12),(x,86,-25.6),(x,100,-25.6)],0,IVORY,1.8)


def stack(x,y,width,d,color,slope=0):
    """A single bound volume, pivoted about its spine."""
    top = [(x,y),(x+width,y+slope),(x+width,y+slope+7),(x,y+7)]
    board("Book jacket",top,d,10,color,1)
    board("Deckled edges",[(x+4,y+1.6),(x+width-1,y+1.6+slope),
        (x+width-1,y+5.4+slope),(x+4,y+5.4)],d-.5,1,IVORY,.4,True)
    line([(x+3,y+1.5),(x+3,y+5.4)],d-.6,BARK,.75)


def bookshop_v2():
    box("Book case back",9,11,68,52,10,6,BARK,1.3)
    for x in [5,75]:
        timber(x,12,6,54,-2)
    for y in [11,37,58]:
        box("Shelf",4,y,78,6,-4,15,WOOD,1.4)
    for i,(height,color) in enumerate([(14,SKY),(18,ROSE),(15,CREAM),(13,"a3bf8a"),(18,SKY),(16,"bd97b9"),(17,CREAM)]):
        x = 12+i*8+(4 if i>=5 else 0)
        lean = -4 if i==5 else 0
        board("Used volume",[(x+lean,37-height),(x+7+lean,37-height),(x+7,37),(x,37)],-2,10,color,.6)
        line([(x+1+lean*.72,42-height),(x+6+lean*.72,42-height)],-2.55,IVORY,1.32)
    for x,y,w,c,slope in [(9,5,22,ROSE,-1),(48,5,23,LEAF,-.5),
                           (9,44,23,LEAF,0),(9,51,25,ROSE,0),(54,44,21,"b69fce",0),(53,51,22,SKY,-.8)]:
        stack(x,y,w,-3.5,c,slope)
    line([(5,58),(81,58)],-18,INK,1.05)
    box("Browser's rest",2.6,59,81,7,-17,30,WOOD,1.5)
    for s in [-1,1]:
        def spread(corner,depth,color):
            pts = [(42+dx*s,y) for dx,y in corner]
            board("Open folio",pts,depth,3,color,.58)
        spread([(0,52),(18,47),(24,62),(14,62),(0,65)],-17,RUST)
        spread([(0,51),(8,47),(18,46),(21,59),(11,59),(0,62)],-18.5,IVORY)
        for row in [52,55]:
            line([(42+5*s,row+1),(42+15*s,row-1)],-19,"ae8062",.9)


def hunt():
    # Node 2025 is at frame (88,99). Only the terrain owns the path to it.
    oval("Board shadow",33,59,211,30,1,28,"79654c",detail=True)
    for x in (9,46):
        timber(x,12 if x==9 else 20,6,47 if x==9 else 39,211)
    box("Flag post",10,4,4,30,212,5,BARK,.95)
    board("Signal pennant",[(13,6),(22,4),(37,6),(31,11),(37,16),(22,14),(13,15)],210,2,"ef8758",.6)
    line([(18,9),(26,8)],209,IVORY,2)
    box("Return ledger",4,21,53,25,207,5,WOOD,1)
    box("Ledger rain lip",3,18,55,5,206,10,GRAIN,1)
    for i,(x,skew) in enumerate(((7,-1),(24,.55),(40,-.48))):
        board("Posted request",[(x,26),(x+14,26+skew),(x+14,39+skew),
              (x+11,42+skew),(x,42)],206,1.2,(IVORY,"fdf1d2","f5f2df")[i],.35,True)
        line([(x,26),(x,42),(x+11,42+skew),(x+14,39+skew),(x+14,26+skew)],
             205.3,"976e50",.87)
        board("Paper curl",[(x+11,42+skew),(x+11,39+skew),(x+14,39+skew)],205,1,
              "e3bf91",.15,True)
        for j in (0,1):
            line([(x+2,37.7+j*1.9),(x+10-3*j,37.7+skew*.7+j*1.9)],204.8,BARK,.82)
    # Three small illustrated slips remain legible when the scene is zoomed out.
    for x,y in ((11.4,31.5),(14,30),(16.6,31.5)):
        oval("Track toe",x,y,204.5,1.08,1.3,.7,"98644e",detail=True)
    oval("Track pad",14,34.3,204.4,2.68,1.95,1.05,"98644e",detail=True)
    board("Ridge sketch",[(25.6,36),(29,30.5),(31.5,33.3),(33.6,29.8),(36.5,36)],
          204.3,1,"739370",.25,True)
    line([(27.5,32.5),(29,30.5),(30.8,32.7),(31.5,33.3),(33.6,29.8),(35.5,33.5)],
         203.7,"657259",.92)
    line([(47,30.2),(47,35)],204.5,INK,1.1)
    for side in (-1,1):
        oval("Rotor sketch",47+2.25*side,30.6,204,2.76,.94,.7,"b68045",-11,True)
        line([(47,32.5),(47+side*3,33),(47+side*4,35.8)],204.2,"7f5b45",1.1)
    box("Return slips",31,49,28,12,193,11,BARK,1)
    for x in [35,42,49]:
        board("Folded slip",[(x,47),(x+7,44),(x+9,52),(x,52)],195,3,CREAM,.65)
    box("Lip",29,51,31,4,192,6,WOOD,1)
    for x,y in [(6,58),(65,60)]:
        line([(x-4,y-6),(x,y),(x+3,y-8)],-10,"839451",1.9)


def soft_shadow(x=24,width=20):
    oval("Soft ground contact",x,31,2,width,.65,10,"79654c",detail=True)


def spot_shisa():
    soft_shadow()
    board("Green study guide",[(4,24),(29,19),(34,27),(8,32)],1,10,"70aa88",.95)
    board("Page block",[(7,22),(29,18),(31,25),(9,29)],0,9,"fff3cd",.85)
    board("Book spine",[(4,23),(7,7),(29,5),(32,19),(8,23)],-1.2,4,"94c78e",1)
    line([(11,8),(9,21)],-1.8,MOSS,1.2)
    board("Label",[(14,11),(25,9),(26,14),(14,16)],-2,1,IVORY,.38)
    line([(17,13),(23,12)],-2.5,GRAIN,.93)
    board("Folded cloth",[(21,28),(33,15),(45,26),(43,30),(24,32)],-6,8,"eee5dd",1.45)
    board("Rolled edge",[(22,28),(33,15),(44,26)],-6.8,3,IVORY,.7)
    line([(33,17),(30,25),(39,24)],-7.45,"bfac99",1)


def spot_kani():
    soft_shadow()
    stack(6,24,35,-3,"94b9d0",-1)
    stack(9,15,34,-4,"e1907b",2)
    stack(5,9,31,-5,"c69768",-2)
    line([(15,5,-1),(16,9,-6),(17,16,-6)],0,IVORY,2)
    line([(22,15,-5),(22,22,-5)],0,CREAM,2.3)


def spot_rakko():
    soft_shadow()
    lathe("Plate",24,30,0,[(0,12,9),(1.5,17,12),(2.5,17,12),(2,12,10)],CREAM)
    lathe("Parfait stem",24,28,-1,[(0,6,3.7),(1,6,3.7),(2,2.5,2),(7,2.1,2),(10,8,4)],"c2e5e5")
    lathe("Dessert dish",24,23,-1,[(0,3,3),(1,7,5),(5,11,7),(9,12.1,7.5)],"f4b39a")
    line([(15,17),(20,19),(27,17),(33,18)],-9,IVORY,2.6)
    for x,y in [(18,12),(24,11),(30,12)]:
        oval("Whipped cream",x,y,-2,5.8,5.2,4,IVORY)
    board("Biscuit",[(29,12),(36,3),(40,5),(34,15)],1,3,"e6aa69",1.2)
    for x,y in [(33,8),(35,5.5)]:
        line([(x,y),(x+3.6,y+2.5)],.3,BARK,.9)
    oval("Strawberry",20,7.5,-6,4.6,4.3,4.5,"f47769")
    oval("Highlight",18.4,6,-10.5,1,1,1,"fff8f5",detail=True)
    line([(16,2),(20,4),(23,2)],-7,MOSS,1.84)


def spot_kurimanju():
    soft_shadow()
    lathe("Tea cup",15,28,0,[(0,5,5),(.7,7,6),(3,8,7),(16,11,10),(17,10,9),(16,8,7),(6,6,5)],"f0f1e6")
    lathe("Green glaze",15,28,0,[(4,8.6,7.6),(8,9.65,8.6)],"8eb9ac",True)
    oval("Green tea",15,13,-.5,8.7,.85,8,"a1b771",detail=True)
    line([(24,14),(29,12),(31,13),(32,16),(31,20),(26,23),(23,22)],1,CREAM,3.4,"Cup handle")
    for x in (12,18):
        line([(x,7),(x-.7,5),(x+.4,2)],-.5,IVORY,1.7,"Steam")
    lathe("Snack tray",33,31,-9,[(0,10,7),(1.4,13,9),(2.4,13,9)],WOOD)
    oval("Bun",33,24,-11,9,6,7,"f1c17f")
    oval("Brown sugar",33,21.6,-11,8,4,6,"bd8051",detail=True)


def spot_momonga():
    soft_shadow()
    oval("Leaf",35,13,2,5.6,11.8,2.8,LEAF,39)
    line([(28,22),(40,8)],-1,MOSS,1.4)
    line([(35,14),(34,9)],-1,MOSS,1)
    for i in range(12):
        a = i*pi/6
        oval("Fluffy trim",24+15*cos(a),21+7*sin(a),0,5.6,5,5.2,"f4edf2" if i<6 else IVORY)
    oval("Soft cushion",24,20,-3,18,10,9,"fffdfa",detail=True)
    line([(16,17),(20,19),(25,18),(28,19),(31,17)],-13,"ceb8a8",1.15)
    for side in (-1,1):
        oval("Silk bow",35+3.8*side,25,-12,3,3.8,2.1,SKY,15*side)
    oval("Bow knot",35,25,-14,2,2,2,"cee9f0")


def flower(x,y,d,r,colour):
    for i in range(5):
        a=2*pi*i/5
        oval("Petal",x+r*cos(a),y+r*sin(a),d,r*.86,r*.72,.85,colour,i*72,True)
    oval("Pollen",x,y,d-1,r*.78,r*.78,.76,"eda848",detail=True)


def cottage_front():
    # Unbroken plaster, a single flush arch and a small enamel sign to its right.
    # The lower edge of the threshold still meets the original garden approach.
    board("Recessed entry",arch(74,96,36,38,139),-10,44,"b8dcd9",1.2)
    board("Mint door",arch(74,96,33.5,35.3,137.8),-11.2,3.2,"e5f2ed",1,True)
    line(arch(74,96,36,38,139)[:-2],-12,INK,1.62)
    line(arch(74,96,34.5,36,138)[:-2],-12.2,"acd3d2",1.2)
    line([(40,96),(40,137.6),(108,137.6),(108,96)],-12,"b4dcdb",1.55)
    board("Soft threshold",[(37,137),(111,137),(111,141),(108,142),(40,142),(37,141)],
          -13,10,"d6e9e1",1,True)
    line([(38,142),(63,142.2),(84,142),(110,141.9)],-14,INK,1.36)
    box("Ceramic nameplate",113,71,22,18,-10,2.2,"fff6e8",.95)
    line([(113.4,73),(114,71.3),(133,71.3),(134.8,72)],-11,INK,1.6)
    # A line engraving, with the same rounded ears as the provided V2 resident.
    contour=[(119,78),(118,76),(118.5,74.8),(120,74.3),(121.2,75),(121.6,76),
             (124,75.7),(126.4,76),(126.8,75),(128,74.3),(129.5,74.8),(130,76),
             (129,78),(130,79.4),(130.4,81),(130,82.8),(128.5,84.2),(126.4,84.9),
             (124,85.2),(121.6,84.9),(119.5,84.2),(118,82.8),(117.6,81),(118,79.4),(119,78)]
    line(contour,-11,"ac9984",1.08)
    for x in (121.6,126.4):
        oval("Enamel dot",x,80,-11.4,.81,.82,.48,"927b65",detail=True)
    line([(122.6,82),(123.3,82.5),(124,81.9),(124.7,82.5),(125.4,82)],-11.5,"98816b",.83)
    for x,y in ((23,88),(45,58),(96,45),(125,110)):
        for k in range(3):
            line([(x+k*2,y-k*.45),(x+k*2-.4,y+2.4-k*.45)],-11,"b69982",.68)
    for x,y in ((19,130),(30,132),(125,132),(134,128)):
        for k in (-1,0,1):
            line([(x+k,y),(x+k*3,y-3.2-1.6*(k==0))],-17,MOSS,1.25)


def cave_mouth():
    # Tapered stone returns from the entrance to the much narrower rear wall.
    opening=[(27,125),(25,97),(31,70),(43,51),(61,41),(83,37),(106,42),(123,59),(131,80),(132,107),(129,125)]
    recess=[(37,123),(40,99),(45,82),(55,74),(67,65),(80,64),(94,62),(111,76),(117,94),(120,106),(122,123)]
    for i in range(len(opening)-1):
        front=[xyz(*p,1.1) for p in opening[i:i+2]]
        back=[xyz(*p,30.5) for p in recess[i:i+2]]
        solid("Weathered reveal",front+back,[(0,1,3,2)],
              ("c3bfc5","b8b4c0","bbb7c2","adaab8","a8a4b2","a8a5b2","aeabb7","bcb9c4","c2bec4","c6c2c5")[i],detail=True)
    line([(*p,29) for p in recess],0,"8a7f87",1.05)
    line([(27,124),(25,97),(31,70)],-1.3,INK,1.52)
    line([(131,80),(132,107),(129,124)],-1.3,INK,1.52)
    for x,y in ((64,84),(99,83),(108,79),(18,91),(27,56),(141,85)):
        for j in (-1,0,1):
            line([(x+j*1.8,y),(x+j*1.8+.65,y+2.6-j*.44)],-2,"a2938f",.73)
    for x,y,r in ((31,97,4),(36,89,5),(123,78,3),(126,86,3)):
        line([(x,y),(x+r,y-3)],-.4,"8b7c84",1.15)
    # A rolled rim and a small vase recall the furniture visible inside the room.
    line([(40,108),(45,109),(51,109.5),(57,108)],-13,"fff9e5",1.6)
    oval("Unglazed jar foot",108,124,-6,8,1.3,5,"ac9993",detail=True)
    lathe("Blue flower vase",108,123,-7,[(0,4,4),(2,6,5),(8,7.2,6),(12,5,4),(14,3.4,3),
          (17,3.4,3),(18,4.2,4),(19,4.2,4),(19,2.8,3),(15,2.8,3)],"94c4d7")
    line([(104,113),(103,116),(104,118)],-14,IVORY,1.45)
    for x,y,c in ((102,99,IVORY),(113,95,"ffe096"),(108,91,"fab7ab")):
        line([(108,105),(x,y)],-9,MOSS,1.5)
        flower(x,y,-12,2.8,c)
    for s in (-1,1):
        oval("Vase leaf",108+5*s,102,-10,2.7,5,2,LEAF,53*s,True)
        oval("Ribbon tail",108+2.5*s,109,-13,3.3,1.8,1,ROSE,-23*s,True)
    for x,y in ((28,40),(109,36)):
        line([(x,y),(x-2,y+6),(x,y+13),(x-2,y+19)],-27,"689451",1.14)
        for j in range(3):
            oval("Rock vine",x-1+(-1)**j*2,y+5+j*6,-28,2.7,4,2,
                 ("92b85e","acd271","b7d57d")[j],(-1)**j*41,True)


def shade_bough():
    board("Sheltering limb",[(31,68),(49,64),(64,54),(68,56),(55,69),(38,75)],1,12,"ca8c61",1.25)
    line([(39,71),(49,67),(55,63)],-.5,"f3c88f",1.36)
    for x,y,rx,ry,c in ((47,59,14,9,"83b574"),(71,56,19,10,"89bb73"),
                         (94,54,12,9,"91bd72"),(111,47,11,10,"90c877"),
                         (43,32,16,10,"bde28e"),(69,28,13,9,"c8e994")):
        oval("Layered leaves",x,y,-13,rx,ry,9,c,tilt=-8,detail=True)
        line([(x+rx*cos(t*.1),y+ry*sin(t*.1)) for t in range(7,24)],-24,"729753",1.42)
        if y<36:
            oval("Leaf glint",x-4,y-2,-25,5.4,2.4,1,"def29e",-15,True)
    board("Foot of fern bank",[(104,91),(107,88),(136,86),(139,93),(128,98),(111,98)],5,10,MOSS,2,True)
    for x,y,r in ((111,89,6),(121,92,7),(133,89,5)):
        oval("Wild fern",x,y,-9,r,r*.86,5,"99c771",detail=True)
        for sign in (-1,1):
            oval("Frond",x+sign*2,y,-16,1.6,4,1,"c9e893",sign*38,True)
    for x,y,r in ((43,97,5),(51,99,3.5)):
        lathe("Mushroom stem",x,y,-29,[(0,r*.5,2),(r*1.1,r*.36,1.6)],"f8e2b8")
        oval("Mushroom cap",x,y-r,-32,r,r*.56,2,"df9367")
        oval("Little spot",x-1,y-r-1,-35,r*.32,r*.22,1,IVORY,detail=True)
    for x,y in ((109,86),(121,86),(131,93)):
        flower(x,y,-18,1.68,IVORY if x!=121 else SUN)


def work_counter():
    # The label occupies x=26..106 above the awning. Keep its middle light.
    for x,side in ((15,1),(122,-1)):
        board("Diagonal brace",[(x,27),(x+side*20,27),(x+side*18,30),(x,45)],5,7,"cb905a",1.1)
        line([(x,40),(x+side*13,29)],4.4,"f3c281",1.5)
        oval("Brass joint",x-side*3,32,.4,1.75,1.75,.85,"ffe3a0")
    # A straight, pale canvas awning instead of a second boutique valance.
    board("Canvas drop",[(2.6,20.1),(136,20.1),(136,26),(75,27.2),(2.6,26)],
          -13.5,6,"f7f2e6",.82)
    line([(5,24.8),(73,26),(134,24.8)],-14.5,"d1b797",1.2)
    box("Ticket batten",88,31,30,4,20,7,"c99363",.77)
    # A hooked hand bell and ticket rack hang from the cross piece.
    box("Ticket batten",17,31,26,4,20,7,"c99363",.77)
    line([(31,35),(31,39),(29.5,40)],10,INK,1.65)
    lathe("Hand bell",31,48,9,[(0,5.4,3.7),(1.8,4.6,3),(5,3.6,3),(6.7,2.4,2),
          (7.6,1,1),(8,1.3,1)],"efd48d")
    oval("Bell tongue",31,48.7,9,1.35,1.5,1.3,GRAIN,detail=True)
    line([(27.8,46.5),(30.5,46.8),(34.4,46.4)],5,IVORY,.94)
    box("Lower rail",13,105,80,4,-10.8,6,"ce875a",1,True)
    line([(17,106),(90,106)],-11.6,"f5b276",.93)
    # A small grass emblem on the panel underneath the receiving ledge.
    oval("Desk medallion",64,94,-11,13.2,9.7,2.7,"f9e5af")
    for s in (-1,1):
        oval("Sprout",64+s*3.2,93,-14,2.4,5.1,1.25,"709c5d",s*48,True)
    line([(64,95),(64,100)],-15,MOSS,1.8)
    for x in (22,42,84):
        oval("Peg",x,86,-10.2,1.2,1.2,.7,BARK,detail=True)
    line([(10,79),(85,79)],-16.2,"d59e61",1.2)


def tailor_stall():
    # Set the scalloped cloth over the existing beam. Keep the central aisle open.
    for i in range(8):
        x=2.8+19.55*i
        hem=[(x+j*19.55/16,32.4+5.7*sin(pi*j/16)**.62) for j in range(17)]
        col=("f2e0d7","fffbf0","dce8e5","fffbf0")[i%4]
        board("Folded valance",[(x,25.5),(x+19.55,25.5)]+hem[::-1],-12.6,3.5,col,.7,True)
        line(hem,-13.5,"88614f",1.45)
        line([(a,b-2) for a,b in hem[3:-3]],-13.5,"e7d4b5" if i%2 else IVORY,1.07)
    for s in (-1,1):
        for j in range(3):
            x=81+s*(9+j*24)
            line([(81+4*s,10),(x,23)],-11.3,"e7cfbf",1.4)
        x=81+s*39
        line([(x,89),(x+4*s,91),(x+7*s,89)],-26.6,"dda777",1.24)
        for i in range(2):
            oval("Ribbed bow",x+s*(7+4.3*i),85,-27,2.6,3.2,1.8,IVORY,-28+56*i,True)
        oval("Knot",x+s*9,85,-29,1.7,1.7,1.1,CREAM,detail=True)
    box("Seam binding",3,23.8,156,2.4,-13.7,6,"cca78f",.9,True)
    # Stitched pennant inset into the centre of the canvas.
    for s in (-1,1):
        oval("Bow motif",81+s*5,17,-12.2,4.6,3.5,1.7,"edaca5",s*-20,True)
    oval("Ribbon centre",81,17,-14,2.4,2.6,1.8,"cc7974",detail=True)
    for x in (13,149):
        for y in (55,79):
            line([(x-3,y-2),(x+3,y+1)],-5,CREAM,1.56)
            line([(x+3,y-2),(x-3,y+1)],-5.5,"daaa6c",1.32)
        box("Foot ferrule",x-3,91,6,6,-1,7,"b8825d",.75)


def noodle_shop():
    # The sign, counter and sliding doors retain their exact screen-space stops.
    box("Transom shade",6,41.1,142,4.8,-20,14,"995e42",.8)
    line([(9,42.3),(146,42.3)],-21.2,"e99d71",1.5)
    for x in (21,111):
        board("Sky in glass",[(x,55),(x+20,55),(x,78)],-20.12,.45,"c2e4ed",0,True)
        line([(x,58),(x,110)],-20.7,"e5f4ef",1.6)
        box("Sliding shoe",x-1,118,24,4,-21.3,3.4,"8caeb4",.72,True)
        line([(x+1,119),(x+19,119)],-22.2,IVORY,.86)
    # The cashier label is drawn dynamically in the centre of the yellow sign.
    for x in (27,127):
        for j in (-1,0,1):
            line([(x+j*3-1,20),(x+j*3,17),(x+j*3-1,14)],-24.8,"b66e33",1.04)
        board("Bowl on fascia",[(x-8,22),(x+8,22),(x+4,28),(x-4,28)],
              -24.3,1.3,"fff8eb",0,True)
        line([(x-8,22),(x-4,28),(x+4,28),(x+8,22),(x-7.7,22)],-25.3,"a75a3c",1.25)
        line([(x-4,29.4),(x+4,29.4)],-25,"a75a3c",1.45)
    line([(50,87),(104,87)],-10.2,"ffc2a0",1.44)
    box("Counter apron",49,94,56,3.4,-9,3,"814f3f",.7,True)
    line([(50,110),(104,110)],-20,"ae7b52",1.3)
    for x in (53,76,99):
        line([(x,112),(x-2,115)],-20,"dab184",1.12)
    line([(49,121),(105,121)],-20,"f9dfb2",1.72)


def book_display():
    # A turned page sweeps above the existing open book, with a darker paper edge.
    for side in (-1,1):
        corner=[(42+u*side,v) for u,v in ((0,51),(7,46),(14,45),(17,57),(10,58),(0,62))]
        board("Raised endpaper",corner,-20.3,1.85,"ffe9b5",.55,True)
        line(corner[:4],-21.3,"996646",1.25)
        for y in (51,54,57):
            line([(42+side*4,y+1),(42+side*11,y-1.5)],-21.5,"bd8962",.95)
    line([(42,51),(42,61)],-22,"ae684b",1.35)
    board("Bound marker",[(37,48),(40,50),(39,57),(38,55),(36,56)],-21.9,.75,"d45d55",.25,True)
    for x in (7,73):
        box("Brass corner",x,59,6,5,-18.3,3.4,"ca8b50",.8,True)
        oval("Peg",x+3,61,-19.5,1,1,.8,CREAM,detail=True)
    for x in (14,36,59):
        line([(x,39),(x+10,39)],-5.3,"ffe1a3",1.36)
    # Small handwritten slips hang from the shelf rail on the two sides.
    for x,skew in ((10,-.65),(68,.8)):
        board("Book price card",[(x,38),(x+9,38+skew),(x+9,46+skew),(x,46)],-9,1,IVORY,.3)
        oval("Card peg",x+4.5,39,-10,1,.95,.5,GRAIN,detail=True)
        for k in range(2):
            line([(x+1.9,41.7+k*2),(x+7-1.4*k,41.7+k*2+skew*.5)],-10,BARK,.76)
    for x,y in ((14,28),(30,30),(46,26),(66,28)):
        line([(x,y),(x+2.4,y-.35)],-3.6,"a38368",.83)
    # An ink pot and pencils rest between the piles.
    lathe("Ink crock",40,11,-3,[(0,3,2),(2,4,3),(4,3,2),(5.5,3,2)],"72a9b2")
    line([(40,7),(37,2.3)],-6,BARK,1.76)
    line([(41,7),(43,3.6)],-6,RUST,1.45)


def return_station():
    board("Weather cap",[(2.8,18),(9,16.9),(51,16.9),(58,18),(57,21),(3,21)],204,10,"b57449",.74)
    line([(6,18),(55,18)],203,"f5bd76",1.45)
    for x in (9,48):
        box("Post foot",x-.5,52,7,6.5,209,7,GRAIN,.83)
        line([(x,54),(x+5,54)],207,CREAM,1.2)
    line([(7,44),(54,44)],205,"a56940",1.1)
    box("Slotted front",32,55,26,5,191,9,"d48e58",.8,True)
    box("Brass handle",41,55.4,9,2.9,190,3,"ffcf79",1,True)
    line([(35,49),(39,48),(40,50)],193,"ac7150",1)
    for x,y,r in ((19,58,6),(25,60,5)):
        oval("Trail verge",x,y,-2,r,r*.79,3,LEAF,detail=True)
        line([(x-2,y),(x,y+2),(x+1.5,y-2)],-6,MOSS,1.25)


def exterior_details(name):
    """The panel scenes import the shared builders; only the outdoor camera sees these details."""
    if name == "cave":
        cave_mouth()
        for x,y in ((17,69),(8,95),(33,43),(62,80),(91,86),(139,54),(137,94),(144,109)):
            d=29 if 46<x<111 else -2
            for i in range(3):
                line([(x+i*2,y),(x+i*2+.5,y+2+i%2)],d,"9d8e8a",.8)
        for x,y in ((18,39),(71,34),(124,37),(138,39)):
            oval("Lichen",x,y,-20,3.6,1.8,1.3,"a3c478",-24,True)
        line([(38,117),(64,117)],-9.4,CREAM,1.1)
        for x,y in ((85,126),(104,132),(73,132)):
            oval("Chalk pebble",x,y,-10,2.8,1.22,.9,"ded2c1",detail=True)
        line([(43,111),(48,112),(55,111)],-13.5,"95b277",1.18)
        # Keep the back wall pale. A thin seam around the carton reads through the open arch.
        for x,y,w in ((10,39,6),(41,35,7),(56,33,4),(103,33,4),(122,37,6),(142,41,5)):
            for j in range(3):
                oval("Hanging moss",x+j*2.6,y-1+2*sin(j+1),-24,w*.64,4+j,2.7,
                     ["9fc16c","b8d978","c6df8e"][j],j*21-23,True)
            line([(x-1,y+2),(x+1,y+4),(x+2,y+2)],-27,"708c57",1.0)
        line([(36,117),(49,119),(51,118),(66,118)],-10.3,BARK,.85)
        board("Tape tab",[(51,116),(55,116),(55,123),(51,122)],-10.6,.9,"ffe2a8",.35,True)
        for x,y in ((25,129),(117,130),(109,129)):
            line([(x,y),(x+4,y-.3)],-16,"b9a696",.8)
    elif name == "shade":
        shade_bough()
        # Thin branching bark along the pale trunk; keep the ground under it free.
        board("Pale bark",[(16,96),(24,75),(25,60),(37,61),(35,75),(37,88),(43,98),(30,94)],
              -3,3.8,"f2d5b5",1,True)
        for path in (((21,91),(26,78),(26,70)),((34,90),(32,81),(32,74)),
                     ((30,75),(30,69),(35,64)),((23,94),(26,88))):
            line(path,-4,"aa7d5c",1)
        for x,y in ((25,45),(58,22),(80,48),(118,34),(126,87)):
            for side in (-1,1):
                oval("Paired leaf",x+side*2.3,y,-20,3.6,1.6,1.1,"cfe88e",-side*35,True)
            line([(x-2.7,y-.8),(x,y+1.7),(x+3,y-.8)],-22,"70965c",1)
        for x,y in ((21,91),(42,98),(105,94)):
            line([(x-4,y-4),(x,y+1),(x+2,y-5)],-35,"70934e",1.15)
        for x in (50,87):
            oval("Dappled light",x,97,-36,7,1.6,1,"fff0c8",-7,True)
    elif name == "ramen":
        noodle_shop()
        # Pots and a cup rail are visible in the narrow strips beside the server.
        box("Enamel shelf",50,61,54,2.8,-3,6,"f7dcb6",.5)
        for x in (54,61,95,102):
            lathe("Stacked bowls",x,60,-4,[(0,2,2),(2,3.6,3),(4,4,3),(5,3.6,3)],IVORY,True)
            line([(x-3,57),(x,57.6),(x+3,57)],-7.4,"bc6d60",.88)
        lathe("Stockpot",57,84,-5,[(0,6,4),(1,7,5),(11,7,5),(12,7.7,5.6),(13,7,5)],"b4c2c0")
        line([(57,72),(54,66)],-11,INK,1.35)
        line([(52,76),(52,81)],-12,IVORY,1.18)
        for x in (20,110):
            box("Upper glazing rail",x,52,24,2.3,-20.15,2,"d7eded",.5,True)
            line([(x+2,66),(x+11,56)],-20.5,"e5f6f6",1.8)
            line([(x+4,115),(x+19,115)],-20.6,"8ebdc6",1.1)
        oval("Menu pin",30,66.8,-23,1.15,1.2,.65,GRAIN,detail=True)
        for x in (20,110):
            for k in range(2):
                line([(x+4+k*6,103),(x+15+k*5,89+k*2)],-20.65,"f5fcff",1.6-k*.5)
        for x in (13,141):
            oval("Fascia rivet",x,12,-24,1.6,1.6,1.3,"d59b42",detail=True)
        line([(113,79),(121,80),(129,79)],-31,"cc7669",1.25)
        for x in (116,120,124):
            line([(x-1.6,74),(x-1.8,71),(x,69.6),(x+2,70.6),(x+1,74)],-29,"b57936",1.1)
        oval("Egg white",126,72,-30,3.7,3,1.4,IVORY,-18,True)
        oval("Yolk",126,72,-31.5,1.96,1.8,.65,"f9ad45",detail=True)
        for x,y in ((117,70),(120,73),(123,69)):
            oval("Scallion",x,y,-31,1.5,1,.5,MOSS,33,True)
        for x in (26,118):
            line([(x,127),(x+11,127)],-24.1,IVORY,1.12)
    elif name == "labor":
        work_counter()
        # The stamped tickets sit on the clerk's right, clear of the animated hands.
        box("Stack of work slips",89,68,20,5,-14.8,12,"f9dfa1",.8)
        line([(90,70),(106,70)],-15.4,"bf955a",.86)
        lathe("Ink seal",106,69,-17,[(0,3.3,3),(2,3.3,3),(3,1.6,1.6),(6,1.4,1.4),(7,2.5,2.5),(9,2.3,2.3)],RUST)
        for x in (17,55,100):
            oval("Fastener",x,24,-13,1.32,1.26,.85,BARK,detail=True)
        for x in (92,104):
            box("Work ticket",x,33,10,15,19,1.5,IVORY,.65)
            oval("Brass pin",x+5,34.5,17.7,1.2,1.2,.7,GRAIN,detail=True)
            for i in range(2):
                line([(x+2,38+i*3),(x+8-i,38+i*3)],18,BARK,.82)
    elif name == "pochette":
        tailor_stall()
        for x in (33,129):
            # Binding around the folded stock at both sides of the blanket.
            for dx in (-12,-7,5,10):
                line([(x+dx,96),(x+dx+3,96)],-26.1,"ae8060",.9)
        for x,side in ((12,1),(150,-1)):
            # A pair of canvas ties and a little gathering at the blanket corners.
            for j in range(3):
                line([(x-2,47+j),(x+3,48+j)],-4.5,"f9d69d",.75)
            for k in range(3):
                line([(x+side*(1+3*k),103),(x+side*(1+3*k),107)],-32.5,"cb847c",.86)
        for x,side in ((33,1),(129,-1)):
            line([(x,65),(x+side*5,68)],-8,"bb916a",.91)
            board("Cotton swing tag",[(x+side*4,67),(x+side*8,66.6),
                  (x+side*10,72),(x+side*5,73)],-9,1.1,"fff6dc",.46,True)
            line([(x+side*5.7,70.5),(x+side*8.5,70)],-10,"a27558",.85)
            for dx in (-10,5):
                line([(x+dx,88),(x+dx+4,88)],-25.8,"fff7ed",1.18)
            for i in range(3):
                line([(x+side*(9+i*2),59),(x+side*(9.4+i*2),57)],-12.8,IVORY,.7)
        for x in (13,149):
            oval("Canvas snap",x,30,-12,1.8,1.8,.9,"b68465",detail=True)
    elif name == "bookshop_v2":
        book_display()
        for x in (9,76):
            for y in (14,40):
                oval("Peg",x,y,-5,1.2,1.2,.8,GRAIN,detail=True)
        for x,y,col in ((17,26,"ba7152"),(32,30,"c38f65"),(45,24,"6b9da5"),(68,25,"b38450")):
            line([(x-1.6,y),(x+1.3,y)],-3.23,col,.83)
            line([(x-1.6,y+1.8),(x+.7,y+1.8)],-3.23,col,.75)
        for side in (-1,1):
            line([(42+side*3,60),(42+side*9,57.5),(42+side*19,57.1)],-20,"c7aa8e",.85)
        board("Page dog ear",[(55,47),(60,46),(60.8,50.8)],-20,.6,"f3cba1",0,True)
        board("Bookmark",[(40,61),(44,61),(44,66),(42,64),(40,66)],-20,1,ROSE,.4)
        for x in (12,20,28,36,44,64):
            line([(x+1,34),(x+6,34)],-3,CREAM,1)
    elif name == "hunt":
        return_station()
        for x in (14,31,47):
            oval("Register pin",x,27,204.5,1.1,1.2,.75,GRAIN,detail=True)
        for x,y in ((39,44),(47,21)):
            line([(x,y),(x+6,y-.3)],204,CREAM,1)
        line([(14,6),(14,15)],209,CREAM,1.2)
    elif name == "spot_kani":
        # A cloth-bound bundle, with a large bow that stays readable at 48 px.
        board("Cloth marker",[(31,19),(35,19),(35,26),(33,24),(31,26)],-6,1,ROSE,.28)
        board("Resale label",[(26,10),(35,9),(36,14),(27,15)],-8,1.3,"fff6d7",.53,True)
        line([(28,11.7),(33.5,11)],-8.7,BARK,.85)
        line([(28,13.5),(31.8,13)],-8.8,BARK,.8)
        line([(14,27),(27,27)],-6,CREAM,.8)
        line([(20,18),(26,18.5)],-6.8,"caab88",.76)
        line([(21,29),(35,28.6)],-6.8,"c7ac89",.71)
        line([(15,10),(16,20),(17,30)],-7.3,"d5a478",3.6)
        line([(15,10),(16,20),(17,30)],-8.5,"ffe6af",2.35)
        for s in (-1,1):
            oval("Cloth loop",16+s*3.9,7.65,-9,4.2,2.7,1.9,"f2a791",s*-20)
            line([(16+s*1.3,8),(16+s*5,13)],-10.9,"e1896c",1.84)
        oval("Loop knot",16,7.65,-11,2.2,2.1,1.4,"ee9276",detail=True)
        for x,y in ((25,10.4),(25,12.3),(21,26)):
            line([(x,y),(x+6,y-.45)],-6.6,"d8ae85",.85)
    elif name == "spot_shisa":
        # Open the folded paper enough to read the graphite and pencil point.
        board("Study sheet",[(19,27),(31,16),(43,25),(42,28),(24,31)],-8.1,.9,"fff8e8",.32,True)
        for j in (0,1,2):
            line([(24+j*1.4,25+j*1.66),(32+j*2,23+j*1.6)],-8.8,"a58f80",.79)
        line([(13,20),(25,18)],-2.4,"cde5a2",1.22)
        line([(28,29),(40,27)],-8,MINT,1.12)
        oval("Corner seal",27,15,-3,1.2,1.2,.6,"edd38e",detail=True)
        line([(10,26),(21,24)],-3,"dcb77d",1.1)
        board("Pencil",[(29,21),(37,6),(40,7.6),(32,23),(28,25)],-9.1,3,"ffce68",.46)
        board("Sharpened cedar",[(29,21),(32,23),(28,25)],-12.2,.5,"efd1a4",0,True)
        line([(29.1,23.4),(28,24.8)],-12.7,INK,1.15)
        line([(35.8,8.6),(39,10.3)],-10.3,RUST,1.8)
        line([(32,19),(36,12)],-10.4,IVORY,.97)
        for x in (11,21):
            oval("Thread stitch",x,18 if x==11 else 7,-2.5,1.1,.6,.45,CREAM,detail=True)
    elif name == "spot_rakko":
        for x,y in ((18,8),(20,10),(22,7)):
            oval("Berry pip",x,y,-11,.55,.77,.4,CREAM,detail=True)
        line([(21,21),(25,22),(31,20)],-10,"fbe1c2",1.1)
        # The spoon is tucked behind the bowl, not across its foot.
        line([(18,24),(9,10)],1,INK,3.85)
        line([(18,24),(9,10)],0,"add2d8",2.05)
        oval("Spoon bowl",8.9,9,0,3.3,5.1,1.7,"badee3",-28)
        oval("Spoon glint",8,8,-2,.9,2.7,.45,IVORY,-28,True)
        for side in (-1,1):
            oval("Mint sprig",29+2.3*side,8,-7,2.1,3.5,1.2,
                 MOSS if side>0 else LEAF,side*42,True)
        # A loose syrup ribbon follows the curve of the glass.
        line([(14,15.5),(18,17),(21,16.7),(24,18.1),(28,17.4),(32,16.3),(34,15.5)],
             -10,"d17769",1.55)
        for x,y in ((18,17.8),(24,19),(31,17.1)):
            oval("Berry syrup",x,y,-10,.93,1.5,.8,"d17769",detail=True)
        line([(17.4,21),(20,22),(22,22.1)],-10.3,"fff8eb",1.35)
        line([(28,28),(34,27),(38,26)],-12,IVORY,1.1)
    elif name == "spot_kurimanju":
        for side in (-1,1):
            line([(15+side*1.9,11.3),(15+side*4,11.9),(15+side*5.5,12.5)],-11.2,
                 "dce8ad",.75)
        line([(10.4,20.8),(16,21.6),(19.5,21.2)],-11.5,"f6f1db",.98)
        for x in (28,31,34,37):
            oval("Toasted sesame",x,18.9+sin(x),-19,.79,.45,.46,CREAM,tilt=x*19,detail=True)
        line([(11,20),(11,17)],-12,IVORY,1.23)
        lathe("Tea saucer",15.3,30,-1,[(0,8,5),(1.1,11,6),(2.2,11,6),(2.5,9,5)],"c4e0cd")
        line([(8,14),(12,15.2),(17,15.25),(22,14)],-11,"d9e9aa",1.05)
        line([(9,24),(15,25),(20,24)],-11,"6fa89e",1.23)
        board("Folded leaf",[(22,28),(23,24),(27,26),(32,28),(28,30)],-17.2,2,"9db65d",.65,True)
        line([(22,27),(25,28),(30,28)],-18.3,"718850",.9)
        oval("Chestnut glaze",32,20,-17,3.6,2.8,1.75,"e89d5f",detail=True)
        line([(30,19),(32,18.6)],-19,CREAM,1.18)
    elif name == "spot_momonga":
        for j in range(7):
            x=11+3.1*j
            y=23.8+.9*cos(j*.88)
            line([(x,y),(x+1.45,y+.2)],-14,"bd97a8",.84)
        for side in (-1,1):
            line([(21+side*4.5,16.8),(21+side*2.6,18)],-14,"d6bdcc",.8)
            line([(21+side*2.9,20.1),(21+side*5,20.9)],-14,"d6bdcc",.76)
        line([(34,27),(32,30),(35,29)],-16,"8eb5d4",1.1)
        oval("Folded back leaf",13,10,2,4.4,9.2,2.2,"9bbe74",-53)
        line([(17,13),(9,7)],-1,MOSS,1.22)
        line([(13,10),(9.4,10)],-1.4,"e8f2c0",.93)
        line([(35,14),(40,13)],-1.3,"e8f2c0",1)
        line([(11,8),(12,5)],-1,MOSS,1)
        for x,y in ((10,25),(16,27),(22,28),(28,27)):
            oval("Silk piping",x,y,-10,4.3,2.1,1.7,"dac7df",detail=True)
            oval("Gather",x,y-1.2,-11,3.6,1.5,1,"fff2e5",detail=True)
        oval("Button dimple",21,18,-13,2.85,1.65,.9,"efd9d8",detail=True)
        oval("Tuft button",21,18,-14,1.24,1,.86,"c599af",detail=True)
        flower(34,12,-9,2.46,"f9b8c9")

    # Preserve the footprint. Round only curved organic parts and existing bevels;
    # keep window faces and painted marks planar.
    rounded=("Crown","Soft moss cap","Fern bank","Grass tuft","Fluffy trim","Soft cushion",
             "Whipped cream","Strawberry","Bun","Noodles","Leaf emblem","Paired leaf")
    for ob in scene.objects:
        if ob.type != "MESH":
            continue
        for mod in ob.modifiers:
            if mod.type == "BEVEL":
                mod.segments = 8 if ob.name.startswith(("Stone bank","Loose rock","Glazed leaf")) else 6
        if ob.name.startswith("Stucco dome"):
            plaster=ob.modifiers["Soft plaster"]
            plaster.levels,plaster.render_levels=2,3
        elif ob.name.startswith(rounded):
            modifier=ob.modifiers.new("Soft silhouette","SUBSURF")
            modifier.levels,modifier.render_levels=1,1


def provenance():
    def sha(path):
        return hashlib.sha256(path.read_bytes()).hexdigest()
    candidates = args.repo / "godot/assets/candidates"
    inputs = {}
    sprites = []
    for key in SIZES:
        group = "village_field_details_v2" if key.startswith("spot_") else "village_facades_v2"
        ref = f"{group}/{key}.svg"
        inputs[ref] = sha(candidates / ref)
        sprites.append({"path": f"res://assets/candidates/v2_building_models/{key}.png",
                        "sha256": sha(out / f"{key}.png")})
    data = {
        "generator":"art/environment/buildings/build.py",
        "model":"art/environment/buildings/village-buildings.blend",
        "approval":"local_candidate",
        "distribution_allowed":False,
        "inputs":inputs,
        "sprites":sprites,
        "density": SCALE,
        "method": "Custom meshes, painted shaders and silhouette ink. Input SVGs guide shapes, colors and door offsets only. No downloaded textures. The cave vase, shop fittings, field props and illustrated hunt requests are V2 staging. The hunt station keeps its original anchor and contains no terrain paths.",
        "visual_references": {
            "https://anna-movies.com/chiikawa/assets/images/anime-episode-024-abema-1.webp": "ABEMA still, repost. Pale dome, mint entry and small nameplate.",
            "https://anna-movies.com/chiikawa/assets/images/anime-episode-018-abema-1.webp": "ABEMA still, repost. Open counter and hand bell.",
            "https://anna-movies.com/chiikawa/assets/images/anime-episode-041-abema-1.webp": "ABEMA still, repost. Pale blue glass.",
            "https://www.anime-chiikawa.jp/images/episodes/017.jpg": "Rock, low furniture and bowl.",
            "https://www.anime-chiikawa.jp/images/episodes/238.jpg": "Grey rock with fine, branching fissures.",
            "https://www.anime-chiikawa.jp/images/episodes/129.jpg": "Rotor and claw motif only. The signboard is fictional.",
            "https://www.anime-chiikawa.jp/images/episodes/130.jpg": "Pale trunk and rounded foliage.",
            "https://www.chiikawaofficial.com/characters": "Secondhand books. Shelf and price slips are V2 staging.",
            "https://www.anime-chiikawa.jp/images/episodes/064.jpg": "Work bags",
            "https://www.anime-chiikawa.jp/images/episodes/125.jpg": "Red counter and pale tile",
            "https://www.anime-chiikawa.jp/images/episodes/127.jpg": "Canvas and poles",
            "https://www.anime-chiikawa.jp/images/episodes/128.jpg": "Pink round hood ears and pointed blue hood ears. The empty suits, hooks and stall display are V2 staging."
        }
    }
    (out / "SOURCE.json").write_text(json.dumps(data, indent=2)+"\n", encoding="utf-8")


def main():
    if not bpy.app.background:
        raise RuntimeError("Build this source in a background Blender process")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    empty = bpy.context.scene
    for name in args.only or SIZES:
        scene_for(name)
        if name in {"home", "labor"}:
            globals()[name](outdoors=True)
        else:
            globals()[name]()
        exterior_details(name)
        bpy.ops.render.render(write_still=True,scene=scene.name)
        scene.render.filepath = f"//../../../godot/assets/candidates/v2_building_models/{name}.png"
        print("Rendered",name,flush=True)
    bpy.data.scenes.remove(empty)
    if not args.only:
        bpy.context.window.scene = bpy.data.scenes["home"]
        for area in bpy.context.screen.areas:
            if area.type == "VIEW_3D":
                area.spaces.active.region_3d.view_perspective = 'CAMERA'
        provenance()
        bpy.ops.wm.save_as_mainfile(filepath=str(BASE / "village-buildings.blend"),compress=True,relative_remap=False)


if __name__ == "__main__":
    main()
