"""Blender cel rig of the four forest visitors, drawn from three user-supplied stills.

From the V2 root:
blender -b --factory-startup --python-exit-code 2 -P art/creatures/goblin_group/build.py -- /tmp/goblin-stage
Frames 1..8 are the forest conversation, 9..16 the walk and 17..24 the album close-up.
Frame 25 holds the separate forest prop. Frames 26..57 and 58..89 show the four
visitors separately, first at rest and then walking, in FEET order.
"""
import hashlib
import json
from math import cos, radians, sin, tau
from pathlib import Path
import subprocess
import sys
import tempfile

import bpy
from mathutils import Vector

INK, EYE = "31201e", "201718"
MINT, HIDE, PEACH = "cae3ab", "e1cabd", "ffb7c3"
# Local coordinates are measured from the point of the crown, y increases downwards.
FEET = ((90,142), (241,159), (76,287), (226,304))
STRIPS = (("goblin_group",1), ("goblin_group_walk",9), ("goblin_chicken",17))
MEMBERS = (("goblin_members",26), ("goblin_members_walk",58))
MEMBER_SCALE = .95
MEMBER_CENTERS = (1600,2080,2560,3040)
SOURCES = {
    "march": "154849a5996b5df2b40250f0fb0ccecac117dbf4d9371ca0c3c85225598a068e",
    "quartet": "de54d80f36b8b59ad7e0545102a49bdd36cbcf13802d1075cb2ea4b1ffe321f5",
    "closeup": "819951cdbe01ac9cc482e13f79e1c5028c71e94007c8fd2474609e8822a8e351",
}


def paint(tone):
    if tone in bpy.data.materials:
        return bpy.data.materials[tone]
    def linear(n):
        v = n/255
        return v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4
    mat = bpy.data.materials.new(tone)
    mat.diffuse_color = (*map(linear, bytes.fromhex(tone)), 1)
    if mat.node_tree is None:
        mat.use_nodes = True
    graph = mat.node_tree
    graph.nodes.clear()
    output = graph.nodes.new("ShaderNodeOutputMaterial")
    shader = graph.nodes.new("ShaderNodeEmission")
    shader.inputs[0].default_value = mat.diffuse_color
    graph.links.new(shader.outputs[0], output.inputs[0])
    return mat


def joint(name, parent=None, x=0, y=0, data=None):
    obj = bpy.data.objects.new(name, data)
    if parent:
        parent.users_collection[0].objects.link(obj)
        obj.parent = parent
    else:
        collection = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(collection)
        collection.objects.link(obj)
    obj["anchor"] = (float(x),float(y),0.)
    if data is None:
        obj.empty_display_size = 4
    set_pose(obj)
    return obj


def set_pose(obj, frame=None, dx=0, dy=0, tilt=0, sx=1, sy=1):
    pivot = Vector(obj["anchor"])
    if obj.parent:
        pivot -= Vector(obj.parent["anchor"])
    obj.location = (pivot.x+dx, -pivot.y-dy, 0)
    obj.rotation_euler.z = -radians(tilt)
    obj.scale = (sx,sy,1)
    if frame is not None:
        for field in ("location","rotation_euler","scale"):
            obj.keyframe_insert(field,frame=frame)


def path(first, *segments):
    """Each segment is a line, a quadratic or a cubic with explicit handles."""
    points = [first]
    for seg in segments:
        start = Vector(points[-1])
        end = Vector(seg[-2:])
        if len(seg) == 2:
            points.append(seg)
            continue
        a = Vector(seg[:2])
        for i in range(1,13):
            t = i/12
            u = 1-t
            if len(seg)==4:
                v = u*u*start + 2*t*u*a + t*t*end
            else:
                b = Vector(seg[2:4])
                v = u**3*start + 3*u*u*t*a + 3*t*t*u*b + t**3*end
            points.append(tuple(v))
    return points


def ellipse(x,y,rx,ry,angle=0):
    c,s = cos(radians(angle)),sin(radians(angle))
    return [(x+c*rx*cos(t)-s*ry*sin(t),y+s*rx*cos(t)+c*ry*sin(t))
            for t in (i*tau/40 for i in range(40))]


def line(parent,name,points,z,width=4.1,tone=INK,closed=False):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.bevel_depth = width*.5
    data.bevel_resolution = 2
    data.use_fill_caps = True
    spline = data.splines.new("POLY")
    spline.points.add(len(points)-1)
    for i, (pt,xy) in enumerate(zip(spline.points,points)):
        pt.co = (xy[0],-xy[1],z,1)
        pt.radius = 1 + .045*sin(3*tau*i/len(points))
        if not closed and i in (0,len(points)-1):
            pt.radius = .76
    spline.use_cyclic_u = closed
    data.materials.append(paint(tone))
    joint(name,parent,data=data)


def cel(parent,name,points,z,tone,width=0):
    # A slightly extruded, editable cutout. The rim has its own stroke weight.
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "2D"
    data.fill_mode = "BOTH"
    data.extrude = .18
    spline = data.splines.new("POLY")
    spline.points.add(len(points)-1)
    for pt,(x,y) in zip(spline.points,points):
        pt.co = (x,-y,0,1)
    spline.use_cyclic_u = True
    data.materials.append(paint(tone))
    layer = joint(name,parent,data=data)
    layer.location.z = z
    if width:
        line(parent,name+" · ink",points,z+.5,width,closed=True)


def face(head, close):
    look = joint("Expression",head,0,120)
    eyes = []
    for side in (-1,1):
        x = side*(30.6 if close else 32.7)
        y = (120 if close else 113) + .7*side
        eye = joint("Ink eye",look,x,y)
        shine = joint("Eye lights",eye,x,y)
        eyes.append((eye,shine))
        cel(eye,"Round eye",ellipse(x,y,10.45,10.25),21,EYE)
        cel(shine,"Upper light",ellipse(x-1.1,y-2.45,5.15,3.55,-24),22,"fffefd")
        line(shine,"Reflected light",path((x-3.5,y+4.1),(x-.8,y+6.3,x+4.2,y+3.2)),22,1.65,"fffdfa")
        x = side*(57.5 if close else 59)
        y = (138 if close else 136)+.6*side
        cel(look,"Cheek rim",ellipse(x,y,20.8,15.6,side*4),18,"ebcead")
        cel(look,"Blush",ellipse(x,y,19.7,14.6,side*4),19,PEACH)
        for k in range(4):
            u = x-12+7.4*k
            v = y-2.2+.8*(k%2)
            line(look,"Cheek tick",path((u-1.7,v+4.8),(u-.6,v+1,u+2.5,v-4.8)),20,2.65)
    y = 143 if close else 137
    mouth = joint("Little smile",look,0,y)
    line(mouth,"Smile",path((-12,y-2.2),(-11,y+4,-1,y+4,0,y-2.6),
                            (.2,y+4,10,y+4,12,y-1.8)),21,4.2,EYE)
    for x,off in ((-12,-2.2),(0,-2.6),(12,-1.8)):
        cel(mouth,"Smile tip",ellipse(x,y+off,1.94,2.2),21.4,EYE)
    chin = joint("Chin",look,.3,y+10)
    line(chin,"Chin dash",path((-4,y+9),(-1,y+11.8,3,y+11.3,5,y+9)),21,3.8,EYE)
    return look,eyes,mouth,chin


def silhouette(parent,close):
    if close:
        # The arm and cheek have a continuous contour in the album still.
        contour = path((22,30),(69,35,95,64,105,104),(124,100,139,101,140,104),
                       (141,123,124,136,111,141),(109,158,101,176,91,183),
                       (105,179,123,174,118,186),(113,197,99,199,92,199),
                       (93,208),(45,223,-71,207,-86,179),(-97,167,-99,156,-101,145),
                       (-117,140,-134,125,-135,109),(-134,104,-116,105,-101,110),
                       (-95,65,-67,39,-18,27),(-12,15,-5,0,0,0),(6,1,15,19,19,30))
    else:
        contour = path((26,28),(62,35,85,55,94,101),(104,96,125,86,132,89),
                       (134,107,117,129,102,132),(101,144,98,159,90,170),
                       (76,194,40,214,0,213),(-47,213,-73,192,-88,179),
                       (-99,165,-104,147,-101,132),(-120,126,-131,111,-131,93),
                       (-128,90,-109,92,-96,99),(-92,62,-60,31,-18,26),
                       (-14,16,-7,1,-4,0),(1,0,13,13,22,26))
    cel(parent,"Mint silhouette",contour,12,"c8e6aa" if close else MINT)
    line(parent,"Ear to ear",contour,13,4.9 if not close else 4.4)


def hem(parent,close):
    edge = path((-90,156),(84,166),(86,205,90,220,94,237),(81,232),(77,244),(62,242),
                (54,252),(39,247),(31,256),(17,250),(5,258),(-7,250),(-20,254),
                (-34,248),(-46,252),(-56,242),(-70,242),(-74,233),(-89,238),
                (-85,226),(-92,208,-94,174,-90,156))
    if not close:
        edge = [(x, y-9*max(0,(y-210)/48)) for x,y in edge]
    cel(parent,"Scalloped tunic",edge,-9,"c9a68d" if close else HIDE,4.25)
    if close:
        for x,y,n in ((-58,217,4),(39,237,4),(73,213,2)):
            for i in range(n):
                u,v=x+4*i,y+3*(i%2)
                line(parent,"Hide stitch",[(u,v),(u+1.6,v+4.2)],-5,1.65)

def snack(arm):
    # Coordinates relative to the right hand in the supplied close-up.
    crust = path((115,184),(124,173,111,164,116,151),(110,135,121,128,128,122),
                 (127,99,141,86,151,88),(171,91,186,113,170,133),
                 (171,149,166,151,158,159),(154,172,144,164,137,170),
                 (129,177,129,188,115,184))
    cel(arm,"Fried chicken",crust,24,"db9568",4.3)
    cel(arm,"Crisp top",path((132,122),(132,99,142,90,154,95),(167,99,169,111,168,120),
                             (154,128,152,116,140,130),(131,139,120,138,132,122)),25,"f4b37d")
    cel(arm,"Crust shade",path((119,177),(135,165,149,157,159,137),
                               (162,144,157,162,146,163),(131,163,133,179,119,177)),25,"c67b55")
    for x,y in ((144,112),(153,116),(125,147),(129,151),(149,154),(154,151),(166,124),(143,140)):
        line(arm,"Fleck",[(x,y),(x+1.8,y-3.2)],26,1.85)
    line(arm,"Crinkle",path((132,126),(132,134,137,135,143,135)),26,2.85)


# One front-facing march cycle per visitor. Positive x faces the right of the cel.
# Waist and feet stay planted while conferring. Only the face leads each reply.
def idle_gesture(index,step,f,head,look,left,right,mouth,chin):
    if index==0:
        # Lean towards the upper-right neighbour, cupping the near cheek.
        lean=(0,.28,.83,.96,1,.93,.55,.12)[step]
        talk=(0,0,.65,.1,1,.34,0,0)[step]
        set_pose(head,f,tilt=1+6.3*lean,dy=1.8*lean)
        set_pose(look,f,dx=4+13*lean,dy=4*lean)
        set_pose(left,f,tilt=-12*lean,dy=2*lean)
        set_pose(right,f,dx=-8*lean,dy=-16*lean,tilt=-74*lean)
        set_pose(mouth,f,sy=1-.5*talk,sx=1-.15*talk)
        set_pose(chin,f,dy=2*talk)
    elif index==1:
        # The eyes scan outside the group before settling back on the speaker.
        scan=(-.86,-.14,.76,1,.84,-.14,-1,-1)[step]
        lift=(.05,.35,.8,1,.94,.5,.15,0)[step]
        set_pose(head,f,dy=-4*lift,tilt=-2.2+2.2*lift)
        set_pose(look,f,dx=18*scan,dy=-10*lift,sx=.95)
        set_pose(left,f,tilt=-14+19*lift,dy=3)
        set_pose(right,f,dx=4*lift,dy=-8*lift,tilt=-35*lift)
        set_pose(mouth,f,sy=.88)
        set_pose(chin,f,dy=-1)
    elif index==2:
        # Lower the gaze and the hand on the near side; the held detail follows it.
        dip=(0,.12,.44,.9,1,.91,.55,.13)[step]
        set_pose(head,f,dy=6*dip,tilt=.9*dip)
        set_pose(look,f,dx=2*dip,dy=15*dip)
        set_pose(left,f,tilt=-30*dip,dy=6*dip)
        set_pose(right,f,tilt=14*dip,dy=5*dip)
        set_pose(mouth,f,sy=1-.17*dip)
        set_pose(chin,f,sy=.13)
    else:
        # Turn up and left, then give one small nod without swaying the torso.
        turn=(.26,.66,1,1,.99,.94,.75,.41)[step]
        nod=(0,0,.05,.35,1,.65,.14,0)[step]
        set_pose(head,f,tilt=-6*turn,dy=6*nod-1.5*turn)
        set_pose(look,f,dx=-16*turn,dy=-8*turn+10*nod,sx=.96)
        set_pose(left,f,dx=-5*turn,dy=-7*turn,tilt=33*turn)
        set_pose(right,f,tilt=30*turn,dy=4*turn)
        set_pose(mouth,f,sy=1-.41*nod)
        set_pose(chin,f,dy=nod)


def march(index,k,f,feet,body,head,look,left,right,mouth,chin):
    # Foot contact lasts four ticks. The other foot clears the hem on a low arc.
    length,clearance,rise,swing=((17,10,2.5,12),(12,7,2,8),(20,12,3.6,14),(15,14,4.5,16))[index]
    beat=sin(tau*k/8)
    for side,foot in zip((-1,1),feet):
        tick=(k+(4 if side<0 else 0))%8
        reach=(1,.5,0,-.5,-1,-.68,0,.68)[tick]
        lift=(0,0,0,0,0,.67,1,.64)[tick]
        bend=(0,0,0,0,0,16,8,-10)[tick]
        set_pose(foot,f,dx=-length*reach,dy=-clearance*lift,tilt=side*bend)
    set_pose(body,f,dy=-rise*beat**2)
    set_pose(head,f,tilt=(2.4,-1.2,.25,-3.2)[index],dy=(1,-2,3,0)[index]+beat**2)
    set_pose(look,f,dx=(.8,-12,-3,-8)[index],dy=(2,-6,6,-2)[index])
    set_pose(left,f,tilt=(4,-20,0,17)[index]+swing*beat,dy=(-2,4,0,-5)[index]+3*beat)
    if index==2:
        set_pose(right,f,tilt=6-8*beat,dy=-2*beat)
    else:
        set_pose(right,f,tilt=(-28,-7,0,13)[index]-swing*beat,dy=(-9,-3,0,2)[index]-3*beat)
    set_pose(mouth,f)
    set_pose(chin,f,sy=.13 if index==2 else 1)


def performer(index,close=False):
    root = joint("Album · chicken" if close else "Forest visitor %s" % (index+1))
    if close:
        set_pose(root,dx=480+143,dy=304-260*.949,sx=.949,sy=.949)
    else:
        x,floor=FEET[index]
        set_pose(root,25,dx=x,dy=floor-260*.493,sx=.493,sy=.493)
        set_pose(root,26,dx=MEMBER_CENTERS[index],dy=304-260*MEMBER_SCALE,sx=MEMBER_SCALE,sy=MEMBER_SCALE)
    feet=[]
    for side in (-1,1):
        x=side*(86 if close else 49)
        foot=joint("Stepping foot",root,x,240)
        feet.append(foot)
        cel(foot,"Tiny heel",ellipse(x,247 if close else 247.5,9.0,11.3,-36*side),-16,MINT,4.0)
    body=joint("Shoulders",root,0,206)
    hem(body,close)
    head=joint("Crown and ears",body,0,174)
    silhouette(head,close)
    look,eyes,mouth,chin=face(head,close)
    left=joint("Left hand",body,-83,178)
    right=joint("Right hand",body,92,181)
    if close:
        cel(left,"Curled hand",path((-82,181),(-102,176,-108,199,-92,205),
                                    (-79,212,-67,197,-81,192),(-80,189,-82,181)),17,MINT,4.4)
        line(left,"Thumb",path((-81,192),(-85,191,-87,193)),18,3.5)
        snack(right)
    else:
        for arm,x,side in ((left,-87,-1),(right,91,1)):
            z = 26 if index==0 and side==1 else 1
            cel(arm,"Small hand",ellipse(x,182,17,7.6,side*27),z,MINT,4.1)
        if index==2:
            cel(right,"Hanging detail",path((99,184),(121,193,142,198,151,215),
                (161,235,141,247,127,228),(119,219,112,199,99,190)), -4,"cea98d",4.1)
            for u,v in ((126,210),(130,211),(134,216)):
                line(right,"Hatch",[(u,v),(u+1,v+3.8)],-1,1.55)
    if close:
        for i in range(8):
            f=i+17
            nod=(0,.28,.82,1,.6,.2,.04,0)[i]
            lift=(0,.15,.62,1,.83,.4,.12,.02)[i]
            for eye,shine in eyes:
                set_pose(eye,f,sy=.19 if i==6 else 1)
                set_pose(shine,f,sx=.001 if i==6 else 1)
            set_pose(right,f,tilt=-8*lift,dx=1.5*lift,dy=-2*lift)
            set_pose(head,f,tilt=1.6*lift,dy=nod*1.8)
            set_pose(look,f,dx=4.7*lift,dy=1.7*lift)
            set_pose(left,f,dy=-2.7*nod)
            set_pose(mouth,f,sy=1-.35*nod)
            set_pose(chin,f,dy=-nod)
        return
    # Key the same rig at group size for the album and full size for the field.
    for action,(_,first) in enumerate(MEMBERS):
        for i in range(8):
            k=(i+(0,3,1,5)[index])%8
            for f in (1+8*action+i,first+8*index+i):
                for eye,shine in eyes:
                    set_pose(eye,f,sy=.19 if k==6 else 1)
                    set_pose(shine,f,sx=.001 if k==6 else 1)
                if action:
                    march(index,k,f,feet,body,head,look,left,right,mouth,chin)
                else:
                    set_pose(body,f)
                    for foot in feet:
                        set_pose(foot,f)
                    idle_gesture(index,k,f,head,look,left,right,mouth,chin)


def mushroom():
    # The mushroom stays rooted in the forest when the group walks away.
    plant=joint("Forest · mushroom")
    set_pose(plant,dx=1120,dy=160)
    cel(plant,"Ground",ellipse(0,105,128,27),-6,"a3b670")
    cel(plant,"Stem",path((-35,1),(-30,40,-64,92,-32,111),(4,127,50,109,41,83),
                          (31,26,23,6,25,0)),0,"fff1d1",10)
    cel(plant,"Cap",path((-120,9),(-118,-54,-62,-114,-6,-118),
                         (68,-124,120,-42,123,5),(129,54,-127,51,-120,9)),9,"de8364",10)
    for x,y,rx,ry,a in ((-64,-42,22,16,-33),(7,-87,23,13,4),(60,-23,23,19,20)):
        cel(plant,"Cap spot",ellipse(x,y,rx,ry,a),11,"ffe7bb")
    for x,y,tilt in ((-58,82,-32),(65,90,30)):
        cel(plant,"Grass",ellipse(x,y,12,31,tilt),15,"a8c574",6)


def stage():
    scene=bpy.context.scene
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    scene.name="Forest and album"
    scene.frame_start,scene.frame_end,scene.render.fps=1,89,6
    for name,frame in STRIPS:
        scene.timeline_markers.new(name,frame=frame)
    for i in range(4):
        performer(i)
    performer(0,close=True)
    mushroom()
    scene.timeline_markers.new("Mushroom",frame=25)
    lens=bpy.data.cameras.new("Square cel")
    lens.type="ORTHO"
    lens.ortho_scale=320
    lens.clip_end=700
    camera=bpy.data.objects.new("Framing",lens)
    scene.collection.objects.link(camera)
    scene.camera=camera
    for f,x in ((16,160),(17,640),(24,640),(25,1120)):
        camera.location=(x,-160,380)
        camera.keyframe_insert("location",frame=f)
    for name,first in MEMBERS:
        for index,x in enumerate(MEMBER_CENTERS):
            start=first+index*8
            scene.timeline_markers.new(f"{name} · {index+1}",frame=start)
            camera.location=(x,-160,380)
            for f in (start,start+7):
                camera.keyframe_insert("location",frame=f)
    scene.render.engine="CYCLES"
    scene.cycles.samples=24
    scene.cycles.use_denoising=False
    scene.render.resolution_x=scene.render.resolution_y=320
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.view_settings.view_transform="Standard"
    scene.render.image_settings.color_mode="RGBA"
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath="//renders/"
    scene.frame_set(1)
    return scene


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def build(destination):
    if not bpy.app.background or "--factory-startup" not in sys.argv:
        raise RuntimeError("Use blender -b --factory-startup in a separate process.")
    destination.mkdir(parents=True,exist_ok=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.preferences.filepaths.file_preview_type="NONE"
    scene=stage()
    model=destination/"goblin_group.blend"
    bpy.ops.wm.save_as_mainfile(filepath=str(model),compress=True)
    with tempfile.TemporaryDirectory() as frames:
        scene.render.filepath=frames+"/"
        bpy.ops.render.render(animation=True)
        mushroom_file=destination/"goblin_mushroom.png"
        mushroom_file.write_bytes((Path(frames)/"0025.png").read_bytes())
        for key,first in STRIPS+MEMBERS:
            rows = 4 if (key,first) in MEMBERS else 1
            subprocess.run(["ffmpeg","-v","error","-y","-start_number",str(first),
                            "-i",frames+"/%04d.png","-vf",f"tile=8x{rows}","-pix_fmt","rgba",
                            "-frames:v","1",str(destination/(key+".png"))],check=True)
    source="art/creatures/goblin_group/build.py"
    record={
        "status":"unapproved_temporary_candidate",
        "distribution_allowed":False,
        "canon_status":"user_supplied_reference",
        "scope":"사용자가 올린 행진, 네 마리, 치킨을 든 한 마리 그림을 보고 Blender로 새로 그렸습니다. 숲길과 강변에서는 네 마리가 이동하며 치킨은 앨범에서만 보입니다. 프레임 사이의 동작과 대사는 V2에서 구성했습니다.",
        "user_reference_sha256":SOURCES,
        "member_scale":MEMBER_SCALE,
        "member_rows":["top_left","top_right","bottom_left","bottom_right"],
        "member_gestures":["옆으로 기울어 소곤거리기","주위를 둘러보기","앞쪽 내려다보기","옆 친구를 보며 끄덕이기"],
        "forest_prop":{"file":mushroom_file.name,"sha256":sha(mushroom_file),"frame":25},
        "source":source,
        "source_sha256":sha(Path(__file__)),
        "columns":8,"cell_size":[320,320],"foot_pivot":[160,304],"fps":6,
        "sprites":[{
            "path":f"res://assets/candidates/v2_encounter_models/{key}.png",
            "sha256":sha(destination/(key+".png")),"first_frame":first,
            "model":"art/creatures/goblin_group/goblin_group.blend","model_sha256":sha(model),
            "generator":source
        } for key,first in STRIPS+MEMBERS]
    }
    (destination/"goblin_group.json").write_text(json.dumps(record,ensure_ascii=False,indent=2)+"\n")


if __name__=="__main__":
    build(Path(sys.argv[sys.argv.index("--")+1]).resolve())
