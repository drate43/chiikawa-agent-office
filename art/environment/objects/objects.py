"""blender -b --factory-startup --python-exit-code 2 -P art/environment/objects/objects.py
One editable scene per object, sharing the village's orthographic camera, warm
ink and paper shader from buildings/build.py. Distances use local game pixels.
"""
import hashlib
import importlib.util
import json
import sys
from math import cos, sin, pi, radians, sqrt
from pathlib import Path
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
argv = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
repo = Path(argv[argv.index("--repo")+1]) if "--repo" in argv else HERE.parents[2]
if "--out" not in argv:
    if "--" not in sys.argv:
        sys.argv.append("--")
    sys.argv.extend(["--out", str(repo/"godot/assets/candidates/v2_object_models")])
spec = importlib.util.spec_from_file_location("village_paint", repo/"art/environment/buildings/build.py")
art = importlib.util.module_from_spec(spec)
spec.loader.exec_module(art)
board, box, line = art.board, art.box, art.line
GRAIN, BARK, WOOD, IVORY, MINT, ROSE, CREAM = art.GRAIN, art.BARK, art.WOOD, art.IVORY, art.MINT, art.ROSE, art.CREAM
SIZES = {"linen":(103,62), "garden":(72,46), "bundle":(76,58), "tea":(121,80),
         "bench":(131,70), "seed_basket":(80,80), "sticker_workbench":(170,81),
         "noodle_table":(144,65), "snack_basket":(56,42), "tidy_basket":(56,42),
         "work_sack":(38,42), "cushion":(110,70), "rest_mat":(150,90),
         "job_board":(110,69), "job_tag":(24,20), "job_tag_muted":(24,20), "lantern":(28,50)}
for part in ("floor","posts","roof"):
    SIZES["shade_"+part]=(250,140)
for stage in ("soil","sprout","leaves","flower","berry"):
    SIZES["garden_"+stage]=(130,80)
art.SIZES=SIZES


def lathe(name,x,y,d,profile,color,detail=False):
    """Keep the village projection, with denser rings on round props and wide rims."""
    radius=max(max(rx,ry) for _,rx,ry in profile)
    segments=96 if radius>45 else 64 if radius>5 else 48
    origin=art.xyz(x,y,d)
    ring=[(cos(i*2*pi/segments),sin(i*2*pi/segments)) for i in range(segments)]
    levels=[[origin+Vector((rx*u,ry*v,z)) for u,v in ring] for z,rx,ry in profile]
    return art.rings(name,levels,color,detail=detail)


def oval(name,x,y,d,rx,ry,rd,color,tilt=0,detail=False):
    # 31 latitude rings; the narrow caps stay planar to avoid polar pinching.
    profile=[(ry*sin(a),rx*cos(a),rd*cos(a)) for a in (j*pi/32 for j in range(-15,16))]
    ob=lathe(name,x,y,d,profile,color,detail)
    ob.rotation_euler.y=radians(tilt)
    return ob


def leaf(x,y,d,w,h,tilt,col):
    """A curved tip and raised central vein, oriented around the leaf's base."""
    u,v=sin(radians(tilt)),cos(radians(tilt))
    section=[]
    ridge=[]
    for i in range(17):
        t=i/16
        bend=w*.7*t*t
        radius=w*(.05+.95*sin(pi*t)**.69)*(1.17-.37*t)
        cx=x+h*t*u+bend*v
        cy=y-h*t*v+bend*u
        section.append([art.xyz(cx+v*radius*cos(a),cy+u*radius*cos(a),d+radius*.48*sin(a))
                        for a in (j*pi/16 for j in range(32))])
        if i<13:
            ridge.append((cx,cy,d-radius*.49-.18))
    art.rings('Folded blade',section,col,detail=True)
    line(ridge,d,art.MOSS,.82)


def repair(x,y,w,h,d):
    # Blue patch and visible hand stitches on the open work sack in TV episode 64.
    board("Mended linen",[(x,y+.4),(x+w,y),(x+w-.3,y+h),(x+.4,y+h-.2)],d,1.2,"a4cde2",.34)
    line([(x+1,y+h-1.4),(x+w*.5,y+h-1),(x+w-1,y+h-1.4)],d-.4,"83b1c9",.88)
    for u in (.24,.7):
        for v in (0,h):
            line([(x+w*u-.3,y+v-1),(x+w*u+.3,y+v+1)],d-.5,art.INK,.84)
    for u in (0,w):
        line([(x+u-.9,y+h*.52),(x+u+.9,y+h*.46)],d-.5,art.INK,.85)


def work_sack():
    # Roll the mouth back into the opening, where two rows of leaves overlap.
    profile=[(0,10.8,8.2),(1,13.4,9.4),(3.2,15.3,11),(8,17,13.1),(12,16.5,13),
             (16,14.8,11.5),(18,14.3,11),(18.8,15.8,11.6),(20.3,16,11.5),
             (21.2,15.1,10.9),(21.4,13.6,9.6),(20,12.8,8.8),(16,12,8)]
    lathe("Hemp sack",19,38,0,profile,"dfc19f")
    lathe("Turned cuff",19,38,0,[(17.6,13.7,11.7),(18.6,15,12.2),
          (20,15.2,12.1),(20.9,14.4,11.8),(21.1,13.5,10.3),(20.2,12.9,9.3)],"f8dbab",True)
    line([(5,23),(7,30),(11,34),(16,36)],-13.7,"bf926f",1.35,"Gathered side seam")
    line([(6,23),(8,29),(11,32)],-14,"ffeac5",1.1)
    for i,(x,y,t) in enumerate(((10,15,-34),(17,13,-14),(24,14,16),(29,16,40),
                                  (12,17,-20),(19,16,4),(25,17,28))):
        d=3-i*1.32
        oval("Bunched weeds",x,y,d,4.72,7.1,3.4,("aacc83","b7d989","d1e599")[i%3],t)
        line([(x-1,y-4),(x+.4,y-1),(x+.5,y+1)],d-3.9,"769751",1.04)
    line([(6,18),(12,19.5),(24,20),(32,18)],-12.1,art.INK,1.45)
    line([(5,19),(9,20),(18,21),(30,20),(33,19)],-12.3,"f9dfba",1.15)
    line([(7,21),(8,23),(11,25)],-13.5,BARK,1.05)
    line([(30,21),(28,24),(26,25)],-14,BARK,1.08)
    for x in (11,13):
        line([(x,28),(x-.6,30)],-13.7,GRAIN,.9)
    line([(16,25),(18,27),(21,28)],-14.1,GRAIN,.9)
    repair(19.8,26,9.7,8,-14.5)


def timber_grain(x,y,w,d):
    line([(x,y),(x+w*.31,y-.5),(x+w*.74,y+.1),(x+w,y-.2)],d,"c68b5c",1.05)
    line([(x+w*.29,y+2),(x+w*.77,y+2.4)],d,"ffe5b8",1.1)


def shadow(x,y,rx,ry=4,d=16):
    oval("Contact",x,y,d,rx,.75,ry/.19,"79654c",detail=True)


def bloom(x,y,d,r,color):
    for i in range(5):
        a=2*pi*i/5
        oval("Petal",x+cos(a)*r*.6,y+sin(a)*r*.6,d,r*.45,r*.43,r*.35,color,detail=True)
    oval("Pollen",x,y,d-r*.4,r*.31,r*.31,r*.22,art.SUN,detail=True)


def linen():
    shadow(51,56,47)
    for x in (10,89):
        art.timber(x,6,5,50,1)
        for y in (10,13):
            line([(x-1,y),(x+6,y+1)],-.8,"fbe8bd",1.85)
    line([(12,11),(29,14),(53,16),(76,14),(92,10)],-1,BARK,1.8)
    board("Cotton towel",[(19,13),(43,15),(41,42),(34,41),(24,43),(16,40)],-2,3,IVORY,1)
    board("Folded terry edge",[(35,16),(41,16),(39.7,35),(36,34),(34.5,29)],
          -2.45,1.2,"f0dfc4",.43,True)
    line([(20,15),(30,17),(41,17)],-3,"f2dfc2",1.3)
    for y in (35,38):
        line([(17,y),(24,y+1),(34,y),(41,y+1)],-2.2,art.SKY,1.6)
    board("Blue shirt",[(52,16),(58,16),(61,19),(65,18),(68,15),(73,14),
          (82,19),(79,26),(74,24),(75,40),(68,42),(53,42),(52,26),(48,29),(45,22)],-2,3,"a2d6e3",1.1)
    line([(55,17),(60,21),(65,21),(70,16)],-3,IVORY,1.6)
    for a,b in (((47,21),(51,27)),((79,19),(76,25))):
        line([a,b],-3,IVORY,1.75,"Turned sleeve")
    board("Gathered side",[(72,24),(73,37),(68,39),(70,35)],-2.6,1,"83c1d5",.45,True)
    line([(54,38),(62,39),(73,37)],-3,IVORY,1.35)
    bloom(66,29,-5,4,IVORY)
    for x,y,col in ((23,16,"eee3cd"),(37,17,"e9ddc4"),(56,23,"80bacb")):
        line([(x,y),(x-1,y+6),(x-.5,y+11)],-3,col,1.3)
    for x in (20,26,32,38):
        line([(x,32),(x+2,32.2)],-3,"d2bda9",.85)
    for x,y in [(22,13),(40,15),(54,16),(71,14)]:
        box("Clothespin",x-1,y-3,2.4,6,-4,3,WOOD,.68)
        oval("Pin spring",x,y,-5,.71,.72,.45,CREAM,detail=True)
    grip=[(77-8*cos(j*pi/24),46-7*sin(j*pi/24)) for j in range(25)]
    line(grip,-5,BARK,2.1)
    lathe("Linen basket",77,55,-8,[(0,8,5),(2,10,7),(9,11,7),(11,12,8),(11,10,6),(6,9,5)],WOOD)
    for x in (22,28,34):
        line([(x,35),(x+2,37),(x+4,35)],-6,"d69877",1.45)
    oval("Rolled towel",76,43.8,-11,6.7,2.6,3,"eed5bb",-7,True)
    line([(71,43),(75,42.6),(79,43.1)],-14.4,IVORY,1.2)
    for y in (48,52):
        line([(67,y),(77,y+1),(87,y)],-17,CREAM,1.8)
    for x in (73,80):
        line([(x,46),(x+.7,55)],-18,GRAIN,1)
    for x in (10,89):
        line([(x-4,52),(x,56),(x+3,50)],-2,art.MOSS,2)


def garden():
    # Keep the field prop's original pot and small watering can in a single crop.
    shadow(36,40,33)
    lathe("Clay pot",23,37,4,[(0,10,8),(3,11,9),(15,13.6,11),(16,15,12),
          (19,15,12),(19,12,9),(12,8,7)],"d2815f")
    lathe("Rolled clay lip",23,37,4,[(15,13.3,12),(16,14.1,12.4),(19,14,12.3),
          (19.4,13,11),(18,12,10)],"f0a074",True)
    line([(12,24),(13,29),(14,31)],-9,"f6b483",1.65)
    for i in [-1,0,1]:
        oval("Herb",23+i*6,13+(5 if i else 0),4,4.6,10,4,art.LEAF if i else "89b576",i*53)
    line([(17,27),(23,28),(29,27)],-9,IVORY,1.9)
    line([(16,30),(23,31),(30,30)],-9,GRAIN,1.15)
    leaf(21,18,-1,3.7,10,-44,"b6d47e")
    leaf(24,18,-2,3.2,12,22,"c0df8b")
    bloom(19,13,-6,5,ROSE)
    bloom(29,13,-6,4,IVORY)
    handle=[(50-8.5*cos(i*pi/24),26-13*sin(i*pi/24)) for i in range(25)]
    line(handle,-10,art.INK,4.3)
    line(handle,-12,MINT,2.4)
    board("Watering spout",[(44,29),(36,21),(32,24),(42,38)],-12,6,"83bebb",1.2)
    board("Brass rose",[(30,23),(36,18),(39,21),(33,26)],-14,3,CREAM,.9)
    for x,y in ((32.5,23),(34.5,21.5),(36.3,20)):
        oval("Sprinkler hole",x,y,-15,.58,.59,.45,GRAIN,detail=True)
    lathe("Watering can",50,41,-14,[(0,9,7),(1,10,8),(16,9,7),(18,9.8,7.4),
          (18,8,6),(13,7,5)],"94cfbf")
    line([(43,31),(43.8,35),(46,36)],-23,"e5f6e2",1.58)
    line([(49,37),(54,37.4),(58,36)],-23,"417c77",1.2)
    oval("Opening",50,24,-15,8,.7,6,"568e8b",detail=True)
    lathe("Enamel foot",50,41,-14,[(.1,9.2,7.3),(1.2,10.1,8.4),(2.6,10,8.2),
          (3,9.6,8)],"63aba3",True)
    line([(41,26),(48,27),(54,26.8),(58,26)],-23,"bae9da",1.45)
    line([(44,28),(45,36)],-21,IVORY,1.6)
    line([(48,28),(48,32)],-23,IVORY,1.25)
    leaf(55,40,-22,2.5,9,31,"c9df81")
    bloom(60,34,-26,4,CREAM)



def bundle():
    shadow(36,52,30)
    lathe("Soft linen bundle",33,51,0,[(0,12,9),(2,22,17),(8,25,18),(16,23,18),
          (23,19,14),(27,11,9),(30,15,12),(33,18,13),(32,13,11)],"f5dfad")
    for x,t in [(18,-45),(26,-14),(35,12),(45,38)]:
        oval("Harvest",x,16,1,5.2,11,5,"9dc688" if x%2 else "bdda87",t)
    line([(13,21),(23,24),(37,25),(51,20)],-16,BARK,2.8)
    for x in (23,28,37,43):
        board("Drawstring gather",[(x-2,21),(x,22),(x+1,26),(x-2,29)],
              -15.6,3,"deb982",.7,True)
    line([(12,36),(14,42),(20,46),(31,48),(40,47)],-19,"dcb57e",1.9,"Rolled hem")
    line([(13,34),(15,40),(19,43)],-19.5,"fff1cb",1.65)
    line([(18,42),(22,39),(24,35)],-19,"deb780",1.25)
    line([(20,28),(17,35)],-20,GRAIN,1.4)
    repair(36,33,12,9,-19)
    for side in (-1,1):
        line([(32+side*8*sin(i*pi/18),24-3*sin(i*pi/9)) for i in range(19)],-23,GRAIN,2.2)
        line([(32,25),(32+side*3,30),(32+side*5,33)],-22,GRAIN,1.6)
    for sign in (-1,1):
        line([(32,24),(32+8*sign,20),(32+10*sign,23),(32+7*sign,25),(32,24)],-24,BARK,2.72)
        line([(32,24),(32+8*sign,20),(32+10*sign,23),(32+7*sign,25),(32,24)],-25,CREAM,1.28)
    oval("Cord knot",32,24,-24,2.6,2.2,1,WOOD,detail=True)
    line([(45,24),(43,27),(41,28)],-19,GRAIN,1.6)
    line([(25,26),(29,30),(29,34)],-19,GRAIN,1.4)
    for x in (19,24,31,40):
        leaf(x,21,-7,4,10+(x%3),x-32,"b4d895")
    bloom(63,34,-26,4.7,IVORY)
    for x in (52,61):
        oval("Stray leaf",x,42,-19,4,10,5,art.LEAF,42)
        line([(x-6,50),(x+3,40)],-25,art.MOSS,1.22)


def bench():
    shadow(66,61,60,6,18)
    for x in (16,105):
        board("Back upright",[(x,8),(x+9,8),(x+12,63),(x+4,63)],4,9,BARK,1.7)
        box("Front leg",x,45,10,19,-14,12,"d89668",1.9)
        box("Rear foot",x+(6 if x<60 else -6),50,10,10,5,8,"ab714b",1.35)
        box("Tenon",x-1,52,12,4,-15,9,"b57952",1,True)
        line([(x+2.6,57),(x+3.2,61)],-15,"ffd394",1.4)
    box("Underseat rail",21,50.5,88,6.5,-5,9,"ad7048",1.5)
    line([(29,55.4),(101,55.4)],-6,"e4a16b",1.05)
    for y in (7,22):
        box("Slatted back",8,y,114,12,2,8,WOOD,2.7)
        for x in (21,109):
            oval("Brass pin",x,y+6,1,1.5,1.5,.7,"956440",detail=True)
    board("Seat",[(4,46),(126,46),(124,54),(6,54)],-17,36,"d59662",2.4)
    board("Seat top",[(4,46),(11,37),(118,37),(126,46)],-17.2,1.8,"ffd698",.58)
    line([(10,42),(89,42),(123,42)],-18,GRAIN,1.1)
    line([(7,45.4),(66,45.9),(123,45.4)],-18,"fff1c8",1.7)
    for x in (12,116):
        line([(x,39),(x-2 if x<60 else x+2,44)],-18,"ce955f",1.2)
    line([(47,16),(64,15),(75,16)],1,"c38950",1.25)
    for y in (11,26,47):
        timber_grain(30,y,20,1 if y<40 else -18)
        timber_grain(82,y+1,15,1 if y<40 else -18)
    for x in (21,110):
        oval("Recess",x,49,-17.9,1.7,1.3,.65,BARK,detail=True)
        line([(x-.5,48.7),(x+.5,48.2)],-18.7,CREAM,.8)
    for x,sign in ((13,-1),(115,1)):
        leaf(x,64,-20,2.6,9,sign*36,"a9ca78")
        leaf(x+sign*4,65,-21,2.4,7,sign*60,"ccdb83")
    oval("Fallen leaf",94,40,-19,5,2.1,1.8,art.LEAF,-18,True)
    line([(88,42),(92,40.7),(97,39)],-21,art.MOSS,.92)


def basket(kind):
    seed = kind=="seed_basket"
    x,y,r=(40,70,22) if seed else (28,38,24)
    shadow(x,y,r,2,13)
    for side in (-1,1):
        u=x+side*(r-9)
        board("Folded basket lining",[(u-5,y-18),(u+5,y-18),(u+4,y-11),(u,y-8),(u-5,y-12)],
              -18,1.5,("fff0b3" if seed else "ffc1a0" if kind=="snack_basket" else "badeda"),.65)
        line([(u-4,y-14),(u,y-11),(u+4,y-14)],-19,IVORY,1.26)
    grip=[(x-r*.85*cos(i*pi/48),y-15-(29 if seed else 19)*sin(i*pi/48)) for i in range(49)]
    line(grip,2,BARK,5.2)
    line(grip,.6,WOOD,2.9)
    for i in (11,15,19,23,27,31,35):
        u,v=grip[i]
        dx=(grip[i+1][1]-v)*.86
        line([(u+dx-.6,v-1.5),(u-dx+.6,v+1.5)],-1.5,CREAM,1.22)
    lathe("Wicker",x,y,0,[(0,r*.58,9),(2,r*.74,12),(9,r*.94,15),(15,r,16),
          (17,r*.96,16),(17,r*.88,13),(8,r*.6,8)],"daa063")
    lathe("Bent willow rim",x,y,0,[(14,r-1.3,16.1),(15,r-.85,16.7),(16.7,r-1.2,16.6),
          (17.4,r-1.6,16),(17.3,r-2,14),(16,r-3,13)],"ecb06c",True)
    line([(x-r*.63,y-2),(x-r*.3,y-1.2),(x+r*.3,y-1.2),(x+r*.63,y-2)],
         -18,"b6784b",1.42,"Basket foot")
    # Offset alternate cane strips, so the pale weft dips under each upright.
    for i in range(-3,4):
        line([(x+i*4.8,y-.5),(x+i*6.3,y-12)],-17,"ab6840",1.5)
    for row,level in enumerate((4,9,15)):
        for j in (-1,1):
            weave=[]
            for i in range(-30,31):
                u=i/30
                twist=pi*(3.6*u+row*.5)
                weave.append((x+u*(r*.7+level*.36),y-level-1.8*u*u+j*.6*sin(twist),-18+j*.55*cos(twist)))
            line(weave,-18,"f4bd75" if j<0 else "ffe2aa",1.47 if level<15 else 1.9)
    for side in (-1,1):
        oval("Handle join",x+side*(r-4),y-15,-19,1.85,2.3,1,"b58056",detail=True)
        line([(x+side*(r-4)-.8,y-15.5),(x+side*(r-4)+.8,y-15)],-20.4,CREAM,.8)
    if seed:
        for i,col in enumerate([MINT,ROSE,"9fc57f"]):
            leaf(x+10*(i-1),y-26,0,2.8,8,22*(i-1),"bdd976")
            oval("Seed",x+11*(i-1),y-20+(i%2)*2,-2-i,6.2,9,5,col,14*(i-1))
            oval("Seed glint",x+11*(i-1)-2,y-23,-10,1,2,.7,IVORY,detail=True)
    elif kind=="snack_basket":
        for i in (-1,0,1):
            oval("Baked bread",x+i*12,y-19-i%2,-4-4*(1-abs(i)),8.5,7.4,5.6,"ffc980" if i<=0 else "e6865b",i*25)
            line([(x+i*12-2,y-23),(x+i*12+1,y-21)],-15,"fff4cc",1.9)
            line([(x+i*12+1,y-24),(x+i*12+4,y-22)],-15,"fff4cc",1.35,"Bread score")
    else:
        for i,col in enumerate(["a0d3e2","ffe6b4","aacc93"]):
            xx=x+12*(i-1)
            box("Folded linen",xx-5,y-29+i*2,11,15,-6+i,9,col,2.5)
            box("Cloth fold",xx-4.4,y-29+i*2,9.7,3.6,-7.35,3,col,1.15,True)
            line([(xx-3,y-28+i*2),(xx+3,y-28+i*2)],-8,"fff0c8",1.05)
            line([(xx-5,y-26+i*2),(xx+5,y-26+i*2)],-8,IVORY,1.75)
            line([(xx-3,y-22+i*2),(xx+3,y-22+i*2)],-8,BARK,.86)


def lemon(x,y,d,r,finished=False):
    # A single skin, tapered at both ends. Only finished fruit bears the label.
    layers=[]
    for i in range(33):
        t=(i-16)/16
        b=r*(.79*sqrt(max(0,1-t*t))-.085*abs(t)**3+.105*abs(t)**12)
        layers.append([art.xyz(x+t*r,y+b*cos(a*pi/16),d+b*sin(a*pi/16)) for a in range(32)])
    art.rings("Lemon skin",layers,"ffe257")
    detail=d-r*.84
    for u,v in ((-.62,.09),(-.46,.31),(-.38,.07)):
        oval("Rind pore",x+r*u,y+r*v,detail,.65,.71,.4,"ba7835",detail=True)
    line([(x-r*.55,y-r*.36),(x-r*.38,y-r*.46),(x-r*.18,y-r*.51)],detail,IVORY,1.32)
    if finished:
        oval("Aquamarine seal",x+.18*r,y,detail,.41*r,.51*r,.8,"60cbd0",-19)
        line([(x+r*.09,y-r*.2),(x+r*.22,y-r*.29)],detail-1.2,"c4fcf2",1.5)


def low_table(work):
    w,h=(170,81) if work else (144,65)
    top = 54 if work else 34
    for x in (13,w-24):
        inset = x+(10 if x<40 else -10)
        board("Back leg",[(inset,top+3),(inset+9,top+3),(inset+10,h-10),
              (inset+2,h-10)],12,7,"b47951",1.45)
        board("Tapered foot",[(x,top+5),(x+13,top+5),(x+10,h-4),(x+1,h-4)],0,9,
              "cb8256" if work else "eab778",2.4)
        box("Shoulder joint",x+.8,top+8,10.9,4.5,-.65,5,"af6d48" if work else "cf905b",.8,True)
        line([(x+2,top+12),(x+10,top+12)],-1.5,CREAM,.95)
        line([(x+3,top+14),(x+4,h-7)],-1,GRAIN,1.2)
        line([(x+8,top+15),(x+7,h-7.7)],-1,"ffdc9f",1.18)
    for edge,side in ((24,1),(w-24,-1)):
        brace=[(edge,top+5),(edge+side*12,top+5),(edge+side*10,top+10),
               (edge+side*6,top+11),(edge+side*3,top+14),(edge,top+17)]
        board("Curved knee brace",brace,4,4,BARK,1.1)
    board("Low apron",[(4,top),(w-4,top),(w-8,top+9),(8,top+9)],-2,11,"cf9364" if work else WOOD,2)
    surface=board("Top",[(5,top),(17,5),(w-17,5),(w-5,top),(w-10,top+4),(11,top+4)],-4,5,
                  "f2bb80" if work else "ffe3b7",2)
    surface.modifiers["Rounded hand cut"].segments=8
    board("Bullnose edge",[(6,top-1.8),(w-6,top-1.8),(w-10.5,top+3),(11.5,top+3)],
          -4.72,3,"dda065" if work else "eec082",1.2,True)
    for side in (-1,1):
        line([(w/2+side*(w/2-20),7),(w/2+side*(w/2-10),top-4)],
             -5,"ffe4b4" if work else "ffefcc",1.48)
    for x in (17,w-35):
        line([(x,top-9),(x+12,top-10),(x+18,top-9)],-5,"daab74",1.25)
    # Keep the noodle service and live task anchors clear.
    for x in (17,w-20):
        oval("Joinery dowel",x,top+6.3,-2.6,1.35,1.15,.8,BARK,detail=True)
        line([(x-.4,top+6),(x+.5,top+5.6)],-3.5,CREAM,.74)
    timber_grain(29,top+5.6,24,-3.35)
    timber_grain(w-57,top+5.6,18,-3.35)
    for x in (15,w-31):
        timber_grain(x,top*.39,15,-5)
    line([(12,top+.3),(w*.47,top+1),(w-11,top+.3)],-5,"ffdea9",1.8)
    if work:
        board("Packing crate",[(22,43),(28,15),(84,15),(86,43),(84,49),(24,49)],-6,6,"89abb8",1.6)
        board("Crate interior",[(27,40),(31,18),(81,18),(82,40)],-7,2,"63869a",1,True)
        for i,(x,y,r) in enumerate(((42,19,12),(67,19,12),(32,33,10),(73,34,11),(53,32,13))):
            lemon(x,y,-8-i*4,r)
        board("Crate rim",[(22,39),(86,39),(84,48),(24,48)],-38,2,"a7c9ce",1.12)
        line([(25,41),(84,41)],-39,"e3f2e8",1.4)
        box("Recessed grip",45,42.5,18,3.1,-39,1,"5f7d8d",1.25,True)
        for x in (29,35,74,80):
            line([(x,42),(x,46)],-39,"7699a3",1.4)
        board("Release paper",[(89,14),(106,14),(110,47),(91,47)],-6,1.2,IVORY,.8)
        for i in range(3):
            x,y=98+i,20+10*i
            oval("Seal backing",x,y,-7,5.6,4.3,.82,"60cbd0" if i<2 else "ead7b7",detail=True)
            line([(x-2,y-1),(x,y-2)],-8.4,IVORY,1.2)
        board("Lifted corner",[(103,47),(109,40),(110,47)],-8,1,"ffd79b",.42)
        oval("Fruit contact",132,40,-6,16,3.2,.62,"ce9152",detail=True)
        lemon(131,29,-15,17,True)
    else:
        # Fold the crockery into the table scene. The central meal position stays free.
        oval("Glaze shadow",107,21,-5.7,14,2.5,.55,"79654c",detail=True)
        lathe("Tea saucer",101,23,-10,[(0,5,4),(1.6,8.4,7),(2.2,8.3,7),
              (2.6,7.4,6.2),(1.7,5,4)],"98bcaa",True)
        line([(94.5,21.4),(99,22.7),(104,22.4),(108,21.3)],-18,"dbecdc",1.1)
        for dx in (-1,1):
            line([(114+dx*1.9,14),(114+dx*4.45,1.98)],-10,art.INK,2.14,"Chopstick")
            line([(114+dx*2,13),(114+dx*4.38,2.24)],-11.3,"e6b77e",1.02)
        lathe("Utensil crock",114,21,-11,[(0,4.8,4),(1,5.5,4.5),(10,5.6,5),(11,6.1,5.2),(12,5.9,5),(12,4.9,4),(9,4.7,3.7)],"cf935c")
        line([(109,14),(114,14.6),(119,14)],-17.2,CREAM,1.42)
        line([(109.6,17.8),(114,18.3),(118.5,17.8)],-17.2,"a76142",1.25)
        line([(110.7,11),(110.7,13)],-17.4,IVORY,1.15)
        lathe("Teacup",101,22,-16,[(0,3.2,2.5),(1,3.4,3),(3,5,4),(8,6,5),(9,5.8,5),
              (9,4.95,4.3),(7,4.5,4)],"d9eec0")
        oval("Barley tea",101,13.4,-16.9,4.77,.98,3.68,"af702f",detail=True)
        line([(96.5,16),(100,17.1),(103,17),(106,16)],-22,MINT,1.34)
        line([(97,14),(100.3,14.6),(105.7,14)],-21.9,"b8cebc",.89)
        line([(97.5,20),(98.5,21.8),(103,21.9),(104.5,20)],-22.3,art.INK,1.45)


def mat(tea):
    x,y,w,h=(60,74,108,41) if tea else (75,76,141,52)
    a,b=x-w/2,x+w/2
    board("Woven mat",[(a,y),(a+14,y-h),(b-14,y-h),(b,y),(b-5,y+2),(a+5,y+2)],0,2.5,
          "fff0ce" if tea else "fff0b7",1)
    for j in range(14):
        u=(j+.5)/14
        cx=a+15+u*(w-30)
        line([(cx-1.8,y-h+3),(cx+1.8,y-h+3)],-2,"c59d62",1.22)
    # A folded selvage and alternating broad straps stay readable under a seated resident.
    for i in range(1,9,2):
        near = a+i*w/9
        far = a+14+i*(w-28)/9
        board("Woven strap",[(near,y-1),(far,y-h+1),(far+5,y-h+1),(near+6,y-1)],
              -.32,.7,"f7e1b6" if tea else "f4de9e",.24,True)
    box("Rolled mat edge",a+4,y-2.1,w-8,3.1,-1,2.2,"df976a" if tea else "bcba74",.95,True)
    line([(a+5,y-1.6),(b-5,y-1.6)],-2.3,"ffe5b1",1.05)
    for i in range(1,9):
        u=i/9
        line([(a+u*w,y),(a+14+u*(w-28),y-h)],-.6,"e9b583" if tea else "efd598",1.2)
    for i in range(1,6):
        u=i/6
        line([(a+14*u,y-u*h),(b-14*u,y-u*h)],-.7,"e9b583" if tea else "efd598",1.2)
    for s in (-1,1):
        line([(x+s*(w/2-4),y),(x+s*(w/2-17),y-h)],-.8,"dd946c" if tea else "b9b65d",3)
    for side in (-1,1):
        for j in range(9):
            u=(j+.5)/9
            cx=x+side*(w/2-4-13*u)
            cy=y-u*h
            line([(cx-1,cy),(cx+1,cy-.4)],-2.6,IVORY,1)
    for j in range(11):
        cx=a+8+j*(w-16)/10
        board("Bound reed",[(cx-1,y-2),(cx+1,y-2),(cx+2,y+1),(cx-1,y+1)],
              -1.35,1.8,"d7a664" if tea else "caca79",.44,True)
    if tea:
        for cx,cy,r in ((48,53,14),(83,50,9),(69,65,9)):
            oval("Tea contact",cx+1,cy,-3,r,2.2,.54,"79654c",detail=True)
        lathe("Pot foot",48,54,-22,[(0,8,7),(1,10,8),(3,10,8)],"68a694")
        lathe("Pot",48,53,-22,[(0,8,6),(3,14,11),(12,17,12),(21,13,10),(24,8,6)],MINT)
        handle=[(35-11*sin(i*pi/24),37+10*i/24-4*sin(i*pi/12)) for i in range(25)]
        line(handle,-21,art.INK,5.6)
        line(handle,-23,MINT,3.1)
        board("Spout",[(58,34),(68,29),(73,29),(65,43),(59,46)],-22,6,MINT,1.35)
        oval("Lid",48,29,-22,11,3.5,8,"79b5ad")
        oval("Finial",48,25,-22,3,3,3,CREAM)
        line([(39,29),(44,30),(53,30),(58,29)],-31,"d4ede2",1.4)
        line([(63,35),(68,31),(70,31)],-24,"d4ede2",1.45)
        line([(34,43),(39,45),(49,46),(59,45),(63,43)],-35,"74b09e",1.9)
        line([(36,40),(39,37),(42,36)],-35,IVORY,1.6)
        bloom(50,40,-36,4,IVORY)
        for x,y in [(83,50),(69,65)]:
            lathe("Cup foot",x,y+1,-40,[(0,4.5,4),(1,5.5,5),(2,5.4,5)],"7bb193")
            lathe("Cup",x,y,-40,[(0,5,5),(2,7,6),(10,9,8),(11,8,7),(10,6,6),(5,5,5)],"d7edc5")
            line([(x-6,y-5),(x,y-4),(x+6,y-5)],-49,"8abc8d",1.5)
            oval("Tea",x,y-10.2,-41,6.7,1.35,5,"a6713f",detail=True)
            line([(x-4,y-10.9),(x-.8,y-11.2)],-48,IVORY,.95)


def cushion():
    oval("Straw base",55,37,0,52,29,29,"edc08a")
    # The rush coil rounds down into the bound front edge.
    line([(55+49*cos(a),37+25.8*sin(a)) for a in (i*pi/64 for i in range(65))],
         -30,"c58b57",3.25,"Bound skirt")
    line([(55+49*cos(a),37+24.6*sin(a)) for a in (i*pi/64 for i in range(65))],
         -30.8,"ffde99",1.55,"Raised lip")
    for j in range(5):
        rx,ry=46-9*j,24-4.7*j
        for t in (-1,1):
            line([(55+(rx+t*1.4*sin(i*pi/4+j*.9))*cos(i*pi/36),36+(ry+t*1.05*sin(i*pi/4+j*.9))*sin(i*pi/36),
                   -31+t*.88*cos(i*pi/4+j*.9)) for i in range(73)],
                 -31,"d69d69" if t<0 else "fff1c8",2.6)
    for j in range(18):
        a=j*pi/9
        line([(55+rx*cos(a),36+ry*sin(a)) for rx,ry in ((44,22),(49,26))],-33,"f7d59b",1.85)
    oval("Knot",55,36,-33,3.7,2.7,1,CREAM,detail=True)
    # Cross the outer binding twice per turn at the edge of the rush pad.
    for i in range(32):
        a=i*pi/16
        line([(55+rx*cos(a+t),37+ry*sin(a+t)) for rx,ry,t in
              ((48,25,-.03),(49,26,.004),(50,27,.015))],-32,BARK,1.2)
    for j in (-1,1):
        line([(52,36+j*1.4),(55,36),(58,36-j*1.4)],-35,"b98462",.94)


def garden_state(stage):
    oval("Soil",65,67,8,60,9,23,"efbe85")
    for x,y,sign in ((24,68,-1),(107,66,1)):
        leaf(x,y,-25,2.7,10,37*sign,"9dbc64")
        leaf(x+4*sign,y+1,-26,3,8,56*sign,"c4df87")
    # The same planting ridge stays in place from bare ground to fruit.
    for x,y,rx in ((29,65,12),(49,62,12),(65,64,16),(84,62,10),(101,65,12)):
        oval("Raised earth",x,y,-13,rx,2.85,3.5,"e1a769",detail=True)
        line([(x-rx*.76,y),(x-2,y-1.65),(x+rx*.58,y-1.45)],-17,"ffdc9e",1.32)
    line([(14,69),(27,72),(46,74),(65,74.9),(84,74),(103,72),(116,69)],
         -18,"d09a65",1.65,"Earthen lip")
    for x,y in [(14,66),(28,70),(43,65),(62,71),(83,67),(103,70)]:
        line([(x,y+1),(x+5,y-1),(x+10,y)],-17,GRAIN,1.3)
    for x,y in ((19,71),(39,66),(53,70),(73,66),(96,71),(108,67)):
        oval("Clod",x,y,-18,2.25,1.34,1.04,"ce986a",detail=True)
        line([(x-1,y-.6),(x+.5,y-.8)],-19.5,CREAM,.85)
    if stage=="soil":
        return
    if stage=="sprout":
        oval("Planting hole",63,65,-22,7.5,1.89,2,"ad7448",detail=True)
        line([(63,65),(65,49),(64,46)],-30,art.MOSS,3.25,"Stem")
        line([(62.6,63),(64.1,53)],-32,"d3e586",1.06)
        leaf(64,58,-32,3.55,10,58,"96bd67")
        for x,t in ((54,-57),(74,57)):
            oval("New leaf",x,45,-22,6,13,4,"a8d67d",t)
            side=1 if x>65 else -1
            line([(64,51),(x,45),(x+side*7,41)],-32,"6d9f65",1.6)
            line([(x-side*3,41),(x+side,39.6),(x+side*4,39.4)],-29,"dded98",1.53)
            line([(x,45),(x,41)],-28,"83b872",1.4)
            line([(x,45),(x+side*5,46)],-28,"83b872",1.4)
        return
    for i,(x,y,r) in enumerate([(64,29,24),(40,39,23),(89,39,22),(23,48,16),(106,48,16),(63,47,26)]):
        oval("New growth",x,y,i*-4,r,r*.87,r,"a4cc76" if i<3 else "91b866")
        oval("Sunlit tip",x-3,y-r*.52,-49,r*.35,r*.14,2,"cde882",-15,True)
    for x,y in ((29,56),(51,36),(79,37),(96,56),(65,64)):
        for side in (-1,1):
            leaf(x,y,-51,3.7,10,side*56,"7da955" if side<0 else "bad97d")
    for j,(x,y) in enumerate([(21,49),(42,32),(64,21),(88,31),(106,48),(56,51),(80,54)]):
        line([(x-6,y-5),(x,y),(x+5,y-6)],-53,"648f54",2.5)
        for side in (-1,1):
            leaf(x,y-1,-54,2.7,9,side*42,"b9db82" if side<0 else "9bc372")
        if stage=="flower":
            oval("Flower cup",x+.6,y+1,-57,7.8,7.35,2,"799f54",detail=True)
            bloom(x,y,-61,8,ROSE if j in (0,2,5) else IVORY)
            oval("Pollen glint",x-.55,y-.82,-67,.81,.66,.5,IVORY,detail=True)
        elif stage=="berry":
            oval("Berry",x,y+1,-58,6.2,6.2,6,"ec8971")
            oval("Glint",x-2,y-1,-65,1.5,1.7,.6,"ffecbe",detail=True)
            for side in (-1,1):
                oval("Calyx",x+side*1.8,y-4.5,-65,2.7,1.45,1.5,"648f54",side*24,True)
            line([(x+2,y+4),(x+4,y+2)],-65,"cc7259",1.17)


def shelter_roof():
    # Each section is a closed cross-section of canvas. The centre sags, with soft
    # creases at the tie-downs. The rear panel rolls over into a short turned hem.
    layers=[]
    piping=[]
    rim=[]
    for i in range(97):
        t=i/96
        sag=sin(t*pi)**1.8
        x=7+t*236
        front=4+t*242
        top=4.4+5*sag
        bottom=30.4+10*sag+1.35*(1-sag**4)*sin(6*pi*t)**2
        fold=1.8*cos(t*8*pi)+.55*sin(t*12*pi)
        section=[(x,top,15),(x,top+.8,16),(x,top+2,16),
                 (front,bottom-1,4+fold),(front,bottom,2+fold),(front,bottom-.4,fold),
                 (front,bottom-2,-1+fold),(front,bottom-5,-1+fold),
                 (x,top+3,12+fold*.5),(x,top+1,13)]
        layers.append([art.xyz(*p) for p in reversed(section)])
        piping.append((front,bottom-4,fold-1.55))
        rim.append((x,top+2,12+fold*.5))
    art.rings("Draped canvas",layers,"f8eddb")
    line(piping,0,"9eaaa1",2.65)
    line(rim,0,"fff1c8",1.25)
    for j in range(4,93,4):
        line([(x,y+2,d-.2) for x,y,d in piping[j:j+2]],0,"ffebc3",1.06)
    # Sewn-in tapes follow the actual folds, with reinforced corners over both posts.
    for i in range(16,96,16):
        x,y,d=rim[i]
        u,v,w=piping[i]
        line([(x,y,d-.5),((x+u)/2,(y+v)/2,(d+w)/2-.9),(u,v,w-.6)],0,
             "d7cbb0",1.75,"Panel join")
        line([(x+1,y+1,d-1),(u+1,v-1,w-1)],0,"ffedbf",1.15,"Felled seam")
    for x,side in ((25,1),(225,-1)):
        board("Canvas reinforcement",[(x-15*side,8),(x+12*side,25),(x-17*side,25)],
              -3.6,2,"e8b47b",.65,True)
        line([(x-12*side,12),(x+5*side,23)],-4.2,"ffebbd",1.5)
        oval("Brass eyelet",x-7*side,21,-5,2.6,2.5,1.5,BARK,detail=True)
        oval("Eyelet lip",x-7*side,21,-6.4,1.62,1.65,.75,CREAM,detail=True)
        line([(x-7*side,21),(x,30)],-7.3,BARK,2.1,"Tie-down")
    for x in (40,80,170,210):
        y=10+5*sin(pi*(x-7)/236)
        line([(x,y),(x+(x-125)*.08,y+12)],-2,"dfaa75",1.5)
        line([(x+1,y),(x+1+(x-125)*.08,y+10)],-3,"fff1c1",1.2)


def shelter(part):
    if part=="floor":
        shadow(125,119,114,16,55)
        for x in (28,48,191,212):
            line([(x,106),(x+6,105.6),(x+10,106.6)],-114,"d0975f",1.05)
        lathe("Deck",125,109,0,[(0,113,106),(3,116,107),(6,116,107),(7,113,104)],"fbe1b1")
        lathe("Curved deck apron",125,109,0,[(.5,113,106),(2,115,107.4),
              (4.3,116,107.6),(5,115.6,107.4)],"d69968",True)
        for j,x in enumerate((33,61,93,125,157,189,217)):
            ry=19.2*sqrt(1-((x-125)/112)**2)
            line([(x,102-ry),(x,102+ry)],-112,"e7bb8d",1.35)
            line([(x+1.3,103-ry),(x+1.3,101+ry)],-112.8,"fff0c8",1.28)
            for u in (-1,1):
                oval("Countersunk peg",x+4,102+u*(ry-3),-113,1.1,.8,.6,"bc835b",detail=True)
            if x<217:
                timber_grain(x+9,102+4*sin(j*2),13,-113)
        line([(125+113*cos(j*pi/64),105+19.2*sin(j*pi/64)) for j in range(2,63)],
             -114,"ce9964",1.8)
    elif part=="posts":
        for x in (25,225):
            art.timber(x-5,22,10,102)
            box("Footing",x-8,113,16,14,-2,11,"b89477",2.45)
            box("Stone socket",x-7,108.5,14,6,-3,10,"d1b494",1.66)
            line([(x-5,110),(x+4,110.4)],-4,IVORY,1.16)
            for y in (43,100):
                line([(x-5,y-4),(x+5,y+3)],-4,BARK,2.8,"Pole lashing")
                line([(x-5,y-4),(x+5,y+3)],-5.6,"f5cf91",1.53)
            oval("Wood knot",x+1,81,-2,1.9,3.8,1,"c48252",10,True)
            line([(x+1,79),(x+.55,81.5),(x+1,83)],-3,"ffd09b",1.1)
            for y in (54,94):
                line([(x-4,y-4),(x+4,y+3)],-3,BARK,2.62)
                line([(x-4,y+3),(x+4,y-4)],-4,"fbde9e",2.35)
            for y in (45,49,102):
                lathe("Twine binding",x,y,5,[(0,6,6),(1,6.3,6),(2.4,6.1,5.8),(3,5.6,5)],"edc184")
                line([(x-5,y-1.6),(x+5,y-.8)],-2,CREAM,1.18)
            line([(x-2,57),(x-.5,68),(x-2,73),(x-3,76)],-1,"f9d7a1",1.34)
            for j,t in enumerate([-51,15,50]):
                oval("Embankment",x+6*(j-1),121,-15+j,5,11,4,art.LEAF,t)
                bloom(x+7*(j-1),125-j%2*9,-22,5,IVORY if j==2 else ROSE)
    else:
        shelter_roof()


def job_board():
    for x in (6,104):
        box("Post",x-3,25,6,41,3,6,BARK,1.38)
        line([(x,52),(x+.6,56),(x-.3,61)],2,WOOD,1.25)
    box("Frame",2,3,106,47,0,6,"c08d5d",1.45)
    box("Cork",3,4.5,104,43.5,-1,1.6,"ffe5bc",.45)
    for x in (6,104):
        box("Upright collar",x-3.63,50.2,7.25,3.5,-.8,6,"ca8856",.95,True)
        line([(x-3,51),(x+3,51)],-1.6,CREAM,1.16)
    box("Top moulding",4,3.4,102,2.7,-1.75,2,"d89960",.85,True)
    box("Bottom moulding",4,45,102,3.9,-1.65,2,"d8a36f",.85,True)
    line([(5,45.6),(105,45.6)],-2.3,CREAM,1.12)
    for x in (4.4,105.6):
        box("Rebated frame",x-1,5,2,41,-1.8,2,"dba772",.58,True)
    # Keep the central title and the four hanging ticket slots unobstructed.
    for x in (12,81):
        line([(x,11),(x+16,11)],-1.5,GRAIN,1.32)
        line([(x+5,13),(x+13,13.2)],-1.5,"f8b67e",1)
    for x in (7,103):
        for y in (8,46):
            oval("Board stud",x,y,-2.2,1.45,1.45,.8,BARK,detail=True)
            line([(x-.5,y-.4),(x+.4,y-.8)],-3.2,CREAM,.7)
    line([(5,17),(53,17.4),(105,17)],-1.8,"e5bb8a",1.25)
    for x in (6,104):
        line([(x-2.6,52),(x+2.6,54),(x-2.6,56)],-5,CREAM,1.64)
    # The labels and removable slips stay live in IdleArmorHub.
    for i in range(4):
        x=110*(i+.5)/4
        oval("Ticket peg",x,20,-2.9,1.44,1.44,1.25,BARK)
        oval("Brass glint",x-.4,19.45,-4.3,.65,.64,.5,CREAM,detail=True)
    for x in (16,83):
        timber_grain(x,46,10,-2.1)


def lantern():
    line([(14,1),(14,27)],0,BARK,2)
    for side in (-1,1):
        line([(14,16),(14+side*4.2,22),(14+side*3.6,25)],-.6,BARK,1.35,"Suspension loop")
    lathe("Sliding cord knot",14,17,-1,[(0,1.5,1.5),(1,2.25,2),(3,2.2,2),(4,1.5,1.5)],WOOD)
    line([(12.4,15),(15.6,14.6)],-3.3,CREAM,.91)
    oval("Warm halo",14,36,13,13,13,6,"fff0c8",detail=True)
    for y in (28,46):
        lathe("Bamboo cap",14,y,-1,[(0,3.6,3),(1,4.2,3.8),(3.1,4.2,3.8),(4,3.8,3)],BARK)
        line([(11,y-2),(17,y-2)],-5,WOOD,.94)
    profile=[]
    for j in range(41):
        t=j/40
        r=4+4*sin(pi*t)-.35*sin(5*pi*t)**4
        profile.append((18*t,r,r*.86))
    lathe("Pleated paper globe",14,44,-3,profile,"ffca62")
    for y in (29,32,35,38,41):
        radius=7.5-abs(35-y)*.3
        line([(14+radius*cos(i*pi/16),y+sin(i*pi/16)) for i in range(17)],-11,"e38b48",.97)
    for sign in (-1,1):
        line([(14+sign*2,26),(14+sign*4.7,35),(14+sign*2.5,43)],-11.8,"f7ab53",1.24)
    oval("Highlight",11,33,-12,1.4,2.4,.8,IVORY,detail=True)


def draw(name):
    if name.endswith("_basket"):
        basket(name)
    elif name.startswith("shade_"):
        shelter(name[6:])
    elif name.startswith("garden_"):
        garden_state(name[7:])
    elif name.startswith("job_tag"):
        board("Work slip",[(2,2),(21,1.6),(22.5,15),(19,18.5),(1.5,18)],0,2,
              "ffdb9f" if name=="job_tag" else "ddd0bc",.6)
        board("Turned corner",[(18.6,18),(18.6,14.5),(22,14.5)],-1,1.2,
              "ffda93" if name=="job_tag" else "e6d9c6",.28,True)
        line([(18.7,17.7),(18.7,14.7),(22,14.7)],-1.6,BARK,.72)
        line([(4,4),(20,4)],-1.3,CREAM,.84)
        oval("Paper reinforcement",12,4,-1.6,2.1,1.62,.7,
             "ffe7b8" if name=="job_tag" else "ece1ce",detail=True)
        oval("Cord hole",12,3.8,-2.3,.91,.85,.44,BARK,detail=True)
        line([(3,15.8),(14,16)],-1.5,"d18d57" if name=="job_tag" else "b9a68f",.94)
    elif name in ["tea","rest_mat"]:
        mat(name=="tea")
    elif name in ["sticker_workbench","noodle_table"]:
        low_table(name=="sticker_workbench")
    else:
        globals()[name]()


def source():
    def digest(path):
        return hashlib.sha256(path.read_bytes()).hexdigest()
    refs=["village_field_details_v2/"+key+".svg" for key in ["linen","garden","tea","bundle"]]
    refs.extend(["blender_pipeline_demo/seed_basket_0001.png","village_bench_canon_style_v1/bench.png",
                 "idle_work_sack_20261127/sack.png","village_sticker_workbench_20261030/sticker_workbench.png",
                 "village_rest_mat_20261030/mat_runtime_150x90.png","idle_noodle_table_20261104/noodle_table_empty_144x65.png",
                 "village_pantry_basket_20261030/basket.png","idle_snack_basket_20261105/snack_basket_56x42.png",
                 "idle_rest_cushion_20261105/rest_cushion_110x70.png"])
    refs.extend("idle_shared_shade_refined_20261104/layer_"+n+".png" for n in ("01_floor","02_posts_flowers","03_roof"))
    refs.extend("idle_shared_garden_bush_20261105/state_"+n+".png" for n in ("00_soil","01_sprout","02_leaves","03_flowers","04_berries"))
    data={"generator":"art/environment/objects/objects.py",
          "shared_model_tools":"art/environment/buildings/build.py",
          "model":"art/environment/objects/objects.blend",
          "approval":"local_candidate","distribution_allowed":False,
          "density":art.SCALE,
          "method":"Editable orthographic V2 meshes with turned rims, joined timber, folded cloth, woven bindings, garden growth and canvas panels. The original footprints, meal space, work positions and live tag anchors are preserved. No external textures.",
          "visual_references":{
              "https://www.anime-chiikawa.jp/images/episodes/126.jpg":"Yellow lemons, aqua oval seals and packing tubs. Table and crate are V2 staging.",
              "https://www.anime-chiikawa.jp/images/episodes/064.jpg":"Open cloth sack, folded rim, leaf tips and blue hand-stitched repair.",
              "https://www.anime-chiikawa.jp/images/episodes/127.jpg":"Canvas supported on slender poles, not the exact form of the V2 community shelter.",
              "https://www.anime-chiikawa.jp/images/episodes/159.jpg":"Pale green teacup. The picnic setting uses V2 props."
          },
          "source_hashes":{"art/environment/objects/objects.py":digest(HERE/"objects.py"),
                           "art/environment/objects/objects.blend":digest(HERE/"objects.blend"),
                           "art/environment/buildings/build.py":digest(repo/"art/environment/buildings/build.py")},
          "inputs":{n:digest(repo/"godot/assets/candidates"/n) for n in refs},
          "sprites":[{"path":f"res://assets/candidates/v2_object_models/{key}.png",
                      "sha256":digest(art.out/(key+".png"))} for key in SIZES]}
    (art.out/"SOURCE.json").write_text(json.dumps(data,indent=2)+"\n",encoding="utf-8")


def main():
    if not bpy.app.background:
        raise RuntimeError("Use Blender in background mode")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.file_preview_type = "NONE"
    empty=bpy.context.scene
    for key in art.args.only or SIZES:
        art.scene_for(key)
        draw(key)
        bpy.ops.render.render(write_still=True,scene=art.scene.name)
        art.scene.render.filepath="//../../../godot/assets/candidates/v2_object_models/"+key+".png"
    bpy.data.scenes.remove(empty)
    if not art.args.only:
        bpy.context.window.scene=bpy.data.scenes["tea"]
        for area in bpy.context.screen.areas:
            if area.type=="VIEW_3D":
                area.spaces.active.region_3d.view_perspective='CAMERA'
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"objects.blend"),compress=True,relative_remap=False)
        source()


if __name__=="__main__":
    main()
