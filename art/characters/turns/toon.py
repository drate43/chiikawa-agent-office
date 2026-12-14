"""Blender batch: blender -b -P art/characters/turns/toon.py -- /absolute/output"""
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector


sys.path.insert(0,str(Path(__file__).resolve().parent))
from portrait import portrait
from paws import arm_pose, rounded_paw, refine_silhouette
from gait import ANGLES, walk_cycle

out = Path(sys.argv[-1])
root = Path.cwd()
village = json.loads((root / "godot/data/idle_game/village.json").read_text())
angles = dict(S=0, SE=40, E=90, NE=132, N=180, NW=-132, W=-90, SW=-40)


def material(name, color):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    nodes.clear()
    emission = nodes.new("ShaderNodeEmission")
    emission.inputs[0].default_value = (*color, 1)
    mat.node_tree.links.new(emission.outputs[0], nodes.new("ShaderNodeOutputMaterial").inputs[0])
    return mat


def oval(name, xyz, radius, mat, tilt=0):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, location=xyz)
    obj = bpy.context.object
    obj.name = name
    obj.scale = radius
    obj.rotation_euler.y = tilt
    obj.data.materials.append(mat)
    return obj


def props():
    ink = bpy.data.materials["Cocoa"]
    white = bpy.data.materials["Glint"]
    pink = material("Petal", (1,.46,.57))
    leaf = material("Leaf", (.22,.56,.19))
    mint = material("Cover", (.664,.836,.34))
    gold = material("Gold", (1,.61,.12))
    honey = material("Honey", (.76,.32,.075))
    crust = material("Crust", (.47,.19,.06))
    paper = material("Paper", (1,.93,.72))
    sky = material("Cloth", (.25,.62,.83))
    red = material("Berry red", (.91,.13,.13))
    # Reactions keep the portrait pupils and add tears or an open mouth.
    for i in (-1,1):
        x = (.281 if character=="usagi" else .289)*i
        oval("Wet", (x,-.87,1.37), (.075,.025,.038), sky)
        oval("Wet", (x+.02,-.901,1.38), (.02,.012,.019), white)
        oval("Tear", (x,-.864,1.3), (.045,.016,.088), sky)
        oval("Glitter", (i*1.02,-.32,1.53), (.033,.024,.129), gold)
        oval("Glitter", (i*1.02,-.32,1.53), (.09,.024,.037), gold)
    oval("Song", (0,-.89,1.173), (.106,.02,.107), ink)
    oval("Song", (0,-.918,1.123), (.069,.009,.042), pink)
    oval("Ooh", (0,-.883,1.183), (.047,.026,.06), ink)
    for obj in bpy.context.scene.objects:
        if obj.name.split(".")[0] in ("Wet","Tear","Song","Ooh"):
            obj.location.z-=.108 if character!="usagi" else .065
            obj.location.y-=.045
    # Keep the open book's spine visible between the two gripping paws.
    def page(side,y,z,w,h,color):
        obj=oval("Book",(side*.215,y,z),(w,.027,h),color)
        for v in obj.data.vertices:
            for i in (0,2):
                v.co[i]=math.copysign(abs(v.co[i])**.25,v.co[i])
            v.co.z+=.26*side*v.co.x*w/h
    for side in (-1,1):
        page(side,-.906,.61,.228,.297,ink)
        page(side,-.942,.61,.201,.267,mint)
        page(side,-.975,.822,.188,.021,paper)
        oval("Book",(side*.217,-.98,.727),(.116,.014,.019),paper,-side*.24)
        oval("Book",(side*.215,-.98,.475),(.126,.014,.015),leaf,-side*.24)
    oval("Turn", (0,-1.021,.833), (.122,.016,.123), paper)
    oval("Pencil", (.44,-1.09,.77), (.043,.038,.285), honey, .51)
    oval("Pencil", (.58,-1.10,1.01), (.05,.046,.057), pink)
    # A waist between the two bouts, with a short bridge and three dark strings.
    wood = material("Maple", (.724,.405,.154))
    oval("Guitar", (-.332,-.99,.533), (.367,.092,.373), wood)
    oval("Guitar", (.09,-.99,.602), (.312,.09,.315), wood)
    oval("Guitar", (.562,-.97,.672), (.485,.057,.074), wood, -.134)
    oval("Guitar", (1.015,-.997,.742), (.177,.078,.142), wood, -.134)
    oval("Guitar", (-.147,-1.103,.594), (.106,.023,.106), ink)
    oval("Guitar", (-.493,-1.091,.535), (.018,.021,.124), ink, -.24)
    for k in (-1,0,1):
        oval("Guitar", (-.012,-1.119,.604+.058*k), (.363,.012,.014), ink, -.134)
        for side in (-1,1):
            oval("Guitar", (1.005+.076*k,-1,.749+.011*k+.138*side), (.014,.021,.039), ink)
    for side in (-1,1):
        oval("Guitar", (1.024,-1.083,.742+.038*side), (.062,.012,.012), ink, -.134)
    # Only the seated song uses the stump. It stays level through the strum.
    oval("Stool", (0,.06,.11), (.779,.54,.236), crust)
    oval("Stool", (0,.059,.187), (.739,.565,.132), wood)
    for x in (-.62,-.562,.523,.668):
        oval("Stool",(x,-.334,.034),(.012,.014,.065),crust,-x*.17)
    # The red counter belongs to the room. The bowl moves with the diner.
    bowl=material("Porcelain",(.82,.90,1))
    oval("Bowl",(0,-1.03,.54),(.41,.16,.247),ink)
    oval("Bowl",(0,-1.06,.54),(.382,.167,.222),bowl)
    oval("Bowl",(0,-1.09,.70),(.417,.195,.118),ink)
    oval("Bowl",(0,-1.11,.71),(.389,.195,.093),honey)
    oval("Bowl",(0,-1.211,.558),(.33,.022,.027),red)
    for i in range(-3,4):
        oval("Bowl",(i*.084,-1.25,.77+.038*math.cos(i)),(.066,.052,.066),paper if i%2 else gold)
    for i in (-1,1):
        oval("Sticks",(.29,-1.33,.85+.049*i),(.017,.02,.304),crust,1.39)
    for i in (-1,0,1):
        oval("Noodles",(.041*i,-1.228,.92),(.024,.028,.15),gold,.12*i)
    oval("Note",(.99,-.32,1.64),(.082,.024,.061),honey)
    oval("Note",(1.05,-.32,1.75),(.021,.024,.12),honey)
    oval("Note",(1.10,-.32,1.85),(.079,.024,.022),honey,.38)
    for i in (-1,1):
        oval("CoverMark",(i*.242,-1.016,.606),(.041,.021,.084),leaf,i*.50)
    oval("CoverMark",(.201,-1.016,.607),(.031,.021,.083),leaf,-.37)
    oval("CoverMark",(.27,-1.016,.607),(.031,.021,.083),leaf,.70)
    # A shallow bite remains in the rim until the next serving.
    for name in ("Cake","Bitten"):
        for x,y,z,rx,ry,rz,col in [(0,-1,.474,.854,.108,.328,paper),
                                    (0,-1.048,.535,.838,.105,.311,wood),
                                    (-.20,-1.144,.51,.428,.03,.089,honey),
                                    (.278,-1.142,.477,.27,.025,.043,honey),
                                    (-.194,-1.184,.541,.14,.023,.073,gold)]:
            item=oval(name,(x,y,z),(rx,ry,rz),col)
            if col==gold:
                for v in item.data.vertices:
                    for axis in (0,2):
                        v.co[axis]=math.copysign(abs(v.co[axis])**.46,v.co[axis])
                item.rotation_euler.y=-.13
            if name=="Bitten" and rx>.8:
                for v in item.data.vertices:
                    v.co.z-=.336*math.exp(-((v.co.x+.089)/.155)**4)*max(0,v.co.z)**2
    # The wedge is broad at its base, with a pale underside and bands of syrup.
    for i in range(14):
        f=i/13
        oval("Slice",(-.31+.31*f,-1,.254+.746*f),(.603-.527*f,.124,.106),
             paper if i<3 else gold if i in (5,9) else wood)
    oval("Slice",(-.31,-1.012,.181),(.567,.102,.076),wood)
    oval("Wrap",(.39,-1,.52),(.23,.061,.139),paper,-.44)
    oval("Wrap",(.38,-1.06,.56),(.18,.017,.018),crust,.32)
    oval("Rice",(-.38,-.959,.75),(.226,.09,.21),ink)
    oval("Rice",(-.38,-1,.75),(.20,.1,.18),paper)
    for i in range(9):
        a=math.tau*i/9
        oval("Rice",(-.38+.157*math.cos(a),-1,.75+.14*math.sin(a)),(.065,.072,.065),paper)
    for x,z in [(-.46,.77),(-.35,.82),(-.30,.71)]:
        oval("Rice",(x,-1.11,z),(.014,.01,.024),crust,.45)
    for x,z in [(.125,1.02),(.19,1.069),(-.111,1.04)]:
        oval("Crumb",(x,-.95,z),(.026,.018,.023),honey)
    oval("Bun", (0,-1,.64), (.245,.14,.184), honey)
    oval("Bun", (0,-1.064,.69), (.229,.117,.149), gold)
    oval("Bun", (.02,-1.19,.73), (.076,.015,.021), paper,-.33)
    oval("Sack", (0,-.984,.365), (.38,.15,.336), paper)
    oval("Sack", (0,-1.005,.595), (.41,.16,.07), crust)
    for i in range(-2,3):
        oval("Sack", (i*.118,-1.009,.683), (.083,.048,.142), leaf, i*.32)
    for plant,root_name in (("Weed","Root"),("Sprig","SprigRoot")):
        for i in (-1,0,1):
            blade=oval(plant,(i*.091,-.925,.313-.018*abs(i)),(.035,.032,.17-.016*abs(i)),leaf,i*.60)
            for v in blade.data.vertices:
                v.co.x*=1-.52*v.co.z
                v.co.x+=i*.52*max(0,v.co.z)**2
        oval(root_name, (0,-.918,.118), (.024,.025,.081), crust)
    oval("Fruit", (0,-1,.58), (.145,.09,.14), red)
    oval("Fruit", (.057,-1,.734), (.047,.039,.086), leaf,.91)
    oval("Stem", (0,-.88,.245), (.031,.027,.191), leaf)
    for k in range(5):
        a=k*math.tau/5
        oval("Flower", (.105*math.sin(a),-.933,.49+.105*math.cos(a)), (.079,.044,.081), pink)
    oval("Flower", (0,-1,.49), (.071,.026,.071), gold)
    oval("Sheet", (0,-.951,.563), (.4,.046,.254), sky)
    for k in range(3):
        oval("Sheet", (-.21+k*.155,-1,.595), (.058,.021,.053), paper)
    oval("Stamp", (.22,-1.036,.62), (.062,.03,.062), pink)


def pose(action, frame, count, direction):
    # Durations and staging are authored for the village, not traced TV frames.
    chii, hachi, usa = (character==c for c in ("chiikawa","hachiware","usagi"))
    name = action.replace(character+"_unique_", "signature")
    t = frame/count
    p = frame/max(count-1,1)
    def pulse(start, peak, end):
        x = (t-start)/(peak-start) if t<peak else (end-t)/(end-peak)
        return .5-.5*math.cos(math.pi*max(0,min(1,x)))
    def beat(rate=1, delay=0):
        return math.sin(math.tau*(rate*t-delay))
    def rhythm(a,b,c):
        return a if chii else b if hachi else c
    sway = beat(1,rhythm(.07,0,.13))
    roll, yaw, lift, height = 0,0,0,1
    eyes, mouth = "open", "normal"
    hands = {}
    guides = {}
    show = set()
    offset = {}
    def hold(x,z,depth=1.14):
        for side in (-1,1):
            hands[side] = (x*side,-depth,z)
    def move(kinds,x=0,y=0,z=0):
        for k in kinds.split():
            show.add(k)
            offset[k]=Vector((x,y,z))
    breath = (1-math.cos(math.tau*t))*.5
    chin=0
    if name=="idle":
        height -= breath*rhythm(.028,.02,.039)
        eyes = "closed" if frame==2 else "open"
        if direction=="S":
            if chii:
                hold(.118,.666+.053*breath,.876)
            elif hachi:
                hands[1]=(.812,-.58,.686+.26*breath)
                if frame==2:mouth="sing"
            else:
                hands={-1:(-.062,-.958,.704),1:(.083,-.805,.755+.021*breath)}
    elif name=="walk":
        step=cycle[frame]
        roll,lift,hands=step.roll,step.rise,step.hands
    elif name in ("context_sleeping","waking_up"):
        # 239: curled nap, rubbing the eyes and then stretching.
        rise = 0 if name=="context_sleeping" else min(1,max(0,(p-.14)/.62))
        nap = (1+math.cos(math.pi*rise))/2
        roll = rhythm(-1,1,-1)*nap*1.47
        lift = (1-math.cos(roll))*rhythm(1.10,1.10,1.38)
        height = 1-.084*nap+.026*breath
        eyes = "closed" if nap>.32 or (p<.92 and hachi) else "open"
        hold(.31,.88+.04*sway,.815)
        if name=="waking_up":
            stretch = pulse(.31,.72,1.09)
            hands[-1]=(-.31-.635*stretch,-.93+.259*stretch,.87+.286*stretch)
            hands[1]=(.32+.598*stretch,-.96+.247*stretch,1.057+.102*beat(2))
            if stretch>.4: mouth="sing"
    elif name=="grass_pull" and not hachi:
        tug=(0,.08,1,.39,0,0,0,0) if chii else (0,.33,1,.52,0,0,0,0)
        pull=tug[frame]+tug[(frame+4)%8]
        roll=(tug[frame]-tug[(frame+4)%8])*(.055 if chii else .115)
        height=(.921 if chii else .84)+(.098 if chii else .197)*pull
        lift=0 if chii else .074*pull
        if chii:
            eyes="closed" if frame==5 else "open"
            mouth="open" if frame==6 else "normal"
        else:
            eyes="closed" if frame in (1,5) else "open"
            mouth="sing" if frame in (2,6) else "normal"
    elif name in ("grass_pull","grass_pull_hard","signature01"):
        # The root appears only after contact, while the body rebounds.
        hard = name=="grass_pull_hard"
        quick = usa and not hard
        down = pulse(0,.25,.5)+pulse(.5,.75,1) if quick else pulse(0,.47,.72)
        pull = pulse(.24,.42,.62)+pulse(.74,.91,1.06) if quick else pulse(.46,.72,1.01)
        if hard:
            down += .27*pulse(.18,.28,.37)
        reach = rhythm(-.075,.09,.053)
        if name=="signature01":
            reach += rhythm(.12,.18,-.1)*sway
            roll = rhythm(-.14,.16,.24)*sway
        elif hard:
            roll = -.16*pull+.076*down
        else:
            roll = reach*down
        lift = pull*rhythm(.042,.067,.14)
        height = 1-down*rhythm(.21,.18,.24)+.046*pull
        z = .351-.062*down+.398*pull
        hold(.126,z,1.03)
        for side in hands:
            hands[side]=(hands[side][0]+reach,-1.03,z+.022*side*beat(2))
        move("Weed",reach,z=.43*pull)
        if pull>.19: move("Root",reach,z=.43*pull)
        if down>.67: eyes="closed"
        if pull>.71: mouth="open" if chii else "sing"
        if hard and chii and down>.4: show.add("Wet")
    elif name in ("gathering","receive_reward","canon_share","garden_look_local"):
        give = pulse(.12,.59,1.07)
        height -= .07*breath
        if name=="gathering":
            show.add("Sack")
            hands[-1]=(-.35,-1.14,.55)
            hands[1]=(.54-.47*give,-1.12,.86-.21*give)
            move("Weed",.51-.45*give,-.17,.57-.24*give)
        elif name=="garden_look_local":
            move("Stem Flower",-.32)
            yaw=-.25*give
            hands[-1]=(-.48,-.89,.52+.21*give)
            if give>.8: mouth="open"
        else:
            x = .4*give if name=="canon_share" else -.30*(1-give)
            z = .65+.22*give
            move("Fruit",x,z=z-.58)
            hands={-1:(x-.18,-1.08,z),1:(x+.18,-1.08,z)}
            if usa and name=="receive_reward": lift=.2*give
            if give>.66: mouth="sing"
    elif name in ("studying","qualification_exam","sticker_work"):
        turn = pulse(.25,.55,.82)
        height -= .061*turn
        if name=="sticker_work":
            show.add("Sheet")
            press = pulse(.04,.37,.62)+pulse(.6,.80,1)
            hands[-1]=(-.37,-1.02,.53)
            hands[1]=(.25,-1.09,.90-.29*press)
            move("Stamp",-.047,z=.235*(1-press)-.042)
        else:
            show.add("Book")
            hold(.415,.561,1.06)
            if name=="studying":
                if turn>.01: move("Turn",.24*beat(1,.25),z=.15*turn)
                hands[1]=(.40-.35*turn,-1.07,.565+.215*turn)
            else:
                move("Pencil",-.155*breath,z=.12*beat(2))
                hands[1]=(.37-.155*breath,-1.15,.67+.12*beat(2))
    elif name=="ramen_dining":
        # 42: pause before ordering. 125: topped noodles, bowl at the counter.
        slurp=rhythm((0,0,.12,.42,1,.82,.29,0),(0,.32,.79,1,.62,.24,0,0),
                     (0,.57,1,.46,.08,.75,1,.33))[frame]
        z=.11*slurp if usa else 0
        move("Bowl",z=z)
        if usa:
            hold(.36,.57+z,1.25)
        else:
            hands[-1]=(-.339,-1.242,.58)
            move("Sticks",z=.18*slurp)
            hands[1]=(.461,-1.399,.882+.18*slurp)
            guides[1]=(-.75,0,.72+.31*slurp)
            if hachi and frame in [0,1,7]: mouth="sing"
        if slurp>.41:
            move("Noodles",z=.045*slurp)
            mouth="open"
        height-=.065*slurp
    elif name=="eating":
        if chii:
            # Both paws stay on the rim as the chin lowers to take a bite.
            bite=(0,.19,.68,1,.36,.10,.11,0)[frame]
            move("Cake" if frame<4 else "Bitten",z=.304*bite)
            hold(.713,.503+.304*bite,1.203)
            guides={s:(-s,0,-.20+.32*bite) for s in (-1,1)}
            if frame in (1,2):mouth="sing"
            if frame>=4:show.add("Crumb")
            height-=.15*bite
            chin=(0,0,0,0,.061,.011,.055,0)[frame]
        elif hachi:
            # A pause to look at the snack, one bite and a short, satisfied reply.
            bite=(0,.15,.82,1,.70,.08,0,0)[frame]
            move("Rice",.324*bite,z=.218*bite)
            show.add("Wrap")
            hands[-1]=(-.495+.324*bite,-1.173,.657+.218*bite)
            hands[1]=(.526,-1.137,.538)
            guides={-1:(1,0,.28+.36*bite),1:(-1,0,-.49)}
            if frame in (2,3):mouth="open"
            if frame==6:mouth="sing"
            if frame in (4,5):show.add("Crumb")
            yaw=-.12*bite
        else:
            # Roll the face up around the cheek line. The soles and shoulders stay put.
            pitch=(0,.03,.50,.801,.91,.535,.307,.145)[frame]
            neck=Vector((0,0,1.305))
            look=Matrix.Translation(neck) @ Matrix.Rotation(-pitch,4,'X') @ Matrix.Translation(-neck)
            portion=(1,.96,.91,.914,.546,0,0,0)[frame]
            tip=look @ Vector((-.045 if frame==0 else 0,-.956,1.085 if frame==0 else 1.146))
            if portion:
                show.add("Slice")
                # The tip stays at the lips while the rim tips up towards the camera.
                advance=Matrix.Rotation(-(0,.065,.83,2.07,2.12)[frame],4,'X')
                wedge=Matrix.Translation(tip) @ advance @ Matrix.Diagonal((portion,1,portion,1))
            if frame<3:
                for side in (-1,1):
                    hands[side]=wedge @ Vector((-.217+side*.372,-.198,-.546))
                guides={s:(-s,0,.095+.30*frame) for s in (-1,1)}
            else:
                hold((.425,.471,.496,.466,.428)[frame-3],.578+.043*breath,.721)
                guides={s:(-s*.45,0,-1) for s in (-1,1)}
            if 2<=frame<=4:mouth="open"
            if 4<=frame<=6:show.add("Crumb")
    elif name=="canon_leisure":
        if hachi:
            show.add("Stool")
            lift=.114
            mouth="sing" if frame not in (3,7) else "normal"
            if t>.6: eyes="closed"
        else:
            savor = pulse(.08,.46,.88)
            move("Bun",z=.36*savor)
            hold(.235,.643+.36*savor,1.14)
            if usa: lift=.104*abs(beat(2))
    elif name in ("resting","shade_seat_local"):
        height=.86+.034*breath
        # Distinct small gestures, with a quiet hold between repetitions.
        if chii:
            yaw=-.16
            hands={-1:(.107,-.862,.625+.013*beat(2)),1:(-.087,-.874,.807+.014*beat(2))}
            if 2<=frame<=5:eyes="closed"
            if frame in (3,4):mouth="sing"
        elif hachi:
            hands={1:(.805,-.592,.735+.22*breath)}
            eyes="closed" if frame in (3,4) else "open"
            mouth="sing" if 2<=frame<=4 else "normal"
        else:
            hands={-1:(-.065,-.961,.709+.022*breath),1:(.076,-.819,.736-.016*breath)}
            chin=.094*breath
            eyes="closed" if frame in (4,5) else "open"
            mouth="normal"
    elif name in ("codex_disappointed","codex_surprised","surprised","waiting","codex_idle","hunting"):
        if name=="codex_disappointed":
            height-=p*rhythm(.18,.11,.08)
            roll=rhythm(-.12,.13,-.21)*p
            hold(.39,.94-.23*p,.81)
            if chii:
                show.add("Wet")
                if t>.34: move("Tear",z=-.33*p)
            elif hachi and t>.56: eyes="closed"
        elif name in ("codex_surprised","surprised"):
            shock = pulse(0,.18,.66)
            lift=shock*rhythm(.068,.11,.255)
            roll=shock*rhythm(-.16,.13,-.066)
            height-=shock*.091
            if shock>.15: mouth="open"
            if chii: hold(.385,.72+.38*shock,.955)
            if hachi: yaw=.32*breath
            if usa: hold(.886,.614+.329*shock,.403)
            if name=="surprised": show.add("Glitter")
        elif name=="hunting":
            # A watchful look along the trail. No equipment is required.
            height-=.09*breath
            near=-1 if direction=="E" else 1
            reach=rhythm(.26+.1*breath,.30+.05*sway,.15+.25*breath)
            up=rhythm(.652+.12*breath,.645+.178*breath,.547+.15*breath)
            hands[near]=(near*.862,-reach,up)
            guides[near]=(0,-.78,.33*breath-.20 if chii else -.63+1.14*breath)
        elif name=="waiting":
            hold(.166,.71+.045*beat(2),.769)
            if frame==4: eyes="closed"
        else:
            height-=.025*breath
            if not usa and t>.72: eyes="closed"
    elif name in ("signature02","signature03","celebrating","canon_friend"):
        jump=pulse(.07,.24,.47)+pulse(.48,.72,.94)
        if chii:
            hold(.53,.84+.27*jump,.835)
            lift=.116*jump
            if jump>.72: eyes="closed"
        elif hachi:
            hands[1]=(.889,-.472,.973+.128*beat(2))
            mouth="sing"
        else:
            lift=.26*jump
            hold(.892,.686+.306*jump,.416)
            mouth="sing" if jump>.36 else "normal"
        if name=="signature02":
            yaw += rhythm(-.32,.27,-.43)*breath
            roll=.13*sway
        elif name=="signature03":
            show.add("Glitter")
            roll=-.125*jump
        elif name=="celebrating":
            if t>.52: show.add("Glitter")
        else:
            lift*=.32
            hands[-1]=(-.869,-.485,.898+.147*beat(2))
    else:
        raise ValueError(name)
    # Preserve the activity selected by the simulation while giving each resident
    # different staging, contact points and pauses. These beats are game choreography.
    if chii:
        if name in ("studying","qualification_exam"):
            # Point at the line, pause, then raise the pencil to think.
            if name=="studying":
                hands[-1]=(-.403,-1.08,.577)
                hands[1]=(.284+.081*beat(),-1.115,.74+.03*beat(2))
                guides[1]=(-.89,0,-.62)
            else:
                think=pulse(.34,.66,1)
                move("Pencil",-.14*think,z=.19*think)
                hands[1]=(.37-.14*think,-1.17,.66+.19*think)
        elif name=="canon_friend":
            hold(.14,.81,.91)
            height=1-.155*pulse(.08,.48,.88)
            if frame in (3,4,5): eyes="closed"
        elif name=="signature02":
            hold(.41,.99,.91)
            yaw=-.28*breath
            lift=0
        elif name=="signature03":
            hands[-1]=(-.31,-.88,.61)
            hands[1]=(.872,-.55,.68+.364*breath)
            mouth="open"
        elif name=="gathering":
            move("Weed",.045,-.17,.55-.20*give)
            hold(.19,.88-.19*give,1.21)
            if give>.71: eyes="closed"
        elif name=="garden_look_local":
            height-=.12*give
            hands[1]=(.22,-.81,.82)
        elif name=="canon_share":
            height-=.11*give
            eyes="closed" if give>.72 else "open"
        elif name=="context_sleeping":
            hold(.14,.82+.03*breath,.88)
        elif name=="waking_up":
            hands[-1]=(-.22,-.87,.85)
            hands[1]=(.27,-.94,.95+.22*rise+.055*beat(2))
            if rise>.7: mouth="open"
        elif name=="codex_idle":
            hold(.13,.72,.89)
            if frame in (2,3): eyes="closed"
        elif name=="hunting":
            height-=.08*breath
    elif hachi:
        if name in ("grass_pull","grass_pull_hard","signature01"):
            # Brace with one arm and lift the root to inspect it.
            hands[-1]=(-.809,-.46,.59+.28*down)
            hands[1]=(reach+.095,-1.04,.33+.43*pull)
            if pull>.55: mouth="sing"
        elif name=="studying":
            hold(.40,.62+.13*breath,1.09)
            move("Book",z=.13*breath)
            show.discard("Turn")
            if frame in (1,2,5,6): mouth="sing"
        elif name in ("canon_friend","signature02","signature03"):
            hands.pop(-1,None)
            if name=="canon_friend":
                hands[1]=(.874,-.48,.828+.15*beat(2))
                if frame in (0,4,7): mouth="normal"
            elif name=="signature02":
                hands[1]=(.29,-.89,1.01)
                yaw=.32*sway
                mouth="open"
            else:
                eyes="closed"
        elif name in ("waiting","codex_idle"):
            hands={1:(.21,-.92,.82+.12*breath)}
            if name!="waiting" and frame in (2,3,5): mouth="sing"
        elif name=="context_sleeping":
            hands.clear()
            mouth="open" if frame in (3,4) else "normal"
        elif name in ("canon_share","receive_reward"):
            hands[-1]=(x-.10,-1.11,z-.11)
            hands[1]=(.77,-.69,.62+.36*give)
            mouth="sing" if frame in (1,2,5,6) else "normal"
        elif name=="garden_look_local":
            hands[1]=(.73,-.59,.66+.33*give)
            mouth="sing"
        elif name=="codex_disappointed":
            hands={1:(.39,-.86,.94)}
            yaw=.32*beat()
    else:
        if name in ("studying","qualification_exam"):
            # Rapid page search, then a single emphatic mark.
            if name=="studying":
                flip=pulse(0,.29,.53)+pulse(.51,.74,1)
                move("Turn",.26-.32*flip,z=.105*math.sin(math.pi*flip))
                hands[1]=(.36-.218*flip,-1.136,.76+.063*flip)
                guides[1]=(-.96,0,-.41)
            else:
                mark=pulse(.20,.52,.72)
                move("Pencil",-.12*mark,z=.21-.32*mark)
                hands[1]=(.37-.12*mark,-1.16,.88-.32*mark)
                height-=.10*mark
                mouth="sing" if mark>.6 else "normal"
        elif name in ("canon_friend","signature02"):
            if name=="canon_friend":
                hold(.859,.70+.272*jump,.483)
                lift=.14*jump
            else:
                hands.clear()
                yaw=.60*sway
                mouth="normal"
                lift=0
        elif name in ("waiting","codex_idle","codex_disappointed"):
            hands.clear()
            if name=="codex_disappointed": yaw=-.44*p
            if name=="waiting":
                hands[1]=(.75,-.58,.72+.24*beat(2))
                mouth="sing" if frame in (2,6) else "normal"
        elif name in ("context_sleeping","waking_up"):
            hold(.66,.57,.59)
            if name=="waking_up":
                lift+=.16*pulse(.62,.84,1)
                hold(.652+.19*stretch,.575+.459*stretch,.69)
                if rise>.7:mouth="sing"
        elif name in ("grass_pull_hard","signature01"):
            hold(.131,.34+.43*pull,1.036)
            for s in hands:
                hands[s]=(hands[s][0]+reach,-1.036,hands[s][2])
        elif name=="sticker_work":
            hands[-1]=(-.30,-1.12,.65-.09*beat(2))
        elif name=="gathering":
            lift=.09*give
            mouth="sing" if frame in (3,4) else "normal"
        elif name in ("canon_share","receive_reward"):
            hands[-1]=(-.77,-.63,.61+.33*give)
            hands[1]=(x+.10,-1.12,z-.08)
            mouth="sing" if give>.38 else "normal"
        elif name=="garden_look_local":
            move("Stem Flower",-.30,z=.43*give)
            hands[-1]=(-.32,-.99,.32+.43*give)
            hands[1]=(.79,-.58,.87)
        elif name=="hunting":
            lift=.10*breath
    if name in ("studying","qualification_exam"):
        move("CoverMark",z=offset.get("Book",Vector()).z)
    if chii and name=="celebrating":
        # 44: a small side-to-side dance with a musical note.
        hands={-1:(-.56,-.72,.62+.21*beat()),1:(.42,-.85,.72-.18*beat())}
        eyes="closed"
        show.discard("Glitter")
        move("Note",z=.12*breath)
        roll=.16*sway
    if hachi and name in ("canon_leisure","signature03"):
        show.add("Guitar")
        yaw=0
        # Rest on the far edge, sweep the three strings, then let the arm drop.
        strum=((0,.63),(.92,.707),(1,.526),(.21,.469)) if name=="canon_leisure" else (
            (0,.63),(.63,.711),(1,.569),(.29,.478),(.87,.687),(1,.497),(.79,.639),(.12,.563))
        reach,z=strum[frame%len(strum)]
        hands={-1:(-.638+.365*reach,-1.204,z),1:(.644,-1.112,.634)}
        guides={-1:(.16+.91*reach,0,-1+.66*reach),1:(.34,0,1)}
    if (chii or usa) and name in ("resting","shade_seat_local","idle") and hands:
        slope=(.38 if name=="idle" else .035) if chii else .54
        guides={s:(-s,0,slope) for s in (-1,1)}
    brow="Brow"
    if chii and name in ("studying","qualification_exam") and frame in (1,2,3,4,5,6):
        brow="FocusBrow"
    if hachi and ((name=="canon_friend" and mouth=="sing") or
                  (name in ("surprised","codex_surprised") and mouth=="open")):
        brow="SpeakingBrow"
        if name=="surprised" and frame in (1,2,3): mouth="sing"
    if mouth=="sing": show.add("Song")
    if mouth=="open": show.add("Ooh")
    pivot = (1.37 if usa else 1.05) if name in ("context_sleeping","waking_up") else .92
    # Bow about the feet without scaling faces or anything held in the paws.
    body = Matrix.Rotation(roll,4,'Y') @ Matrix.Rotation(yaw,4,'Z') @ Matrix.Rotation(.54*(1-height)-chin,4,'X')
    body.translation = Vector((-math.sin(roll)*pivot,0,lift))
    # Released blades lie on the ground while the other arm takes its turn.
    ground = {}
    if name=="grass_pull" and not hachi:
        for s,plant,root_name in ((-1,"Weed","Root"),(1,"Sprig","SprigRoot")):
            phase=frame if s<0 else (frame+4)%8
            raised=tug[phase]
            dropped=phase in (3,4,5)
            x=(.703 if chii else .653)+(.166 if chii else .213)*raised
            z=(.397,.357,.647,.516,.464,.444,.418,.397)[phase]+(.09*raised if usa else 0)
            hands[s]=body.inverted() @ Vector((s*(x-.04),-1.038,z))
            guides[s]=(s*(-.23+1.16*raised),0,-1+.848*raised)
            # Use the stem as pivot. The exposed root and its leaves turn together.
            base_x=.832 if dropped else x
            base_z=(.317 if phase==3 else .212) if dropped else z-.182
            tilt=(.19,.24,.59,1.26,1.65,1.65,.13,.17)[phase]
            anchor=Matrix.Translation((s*base_x,-.925,base_z)) @ Matrix.Rotation(s*tilt,4,'Y')
            ground[plant]=anchor @ Matrix.Translation((0,.925,-.182))
            if 2<=phase<=5:ground[root_name]=ground[plant]
    angle = math.radians((ANGLES if name=="walk" else angles)[direction])
    camera.location = center+Vector((-7*math.sin(angle),-7*math.cos(angle),.125 if name in ("idle","walk") else .44))
    camera.rotation_euler = (center-camera.location).to_track_quat("-Z","Y").to_euler()
    view = body.to_3x3().transposed() @ (center-camera.location).normalized()
    for obj, base in parts.items():
        kind = obj.name.split('.')[0]
        matrix = base.copy()
        side = 1 if base.translation.x>0 else -1
        if obj in accessories:
            if kind in ground:
                obj.hide_render=False
                obj.matrix_world=ground[kind] @ base
                continue
            obj.hide_render = kind not in show
            if obj.hide_render: continue
            if kind=="Slice":
                matrix=wedge @ Matrix.Translation((0,1,-1.07)) @ matrix
            if kind=="Stool":
                obj.matrix_world=base
                continue
            matrix.translation += offset.get(kind,Vector())
        else:
            obj.hide_render = False
            if kind.startswith("Lid"):
                obj.hide_render=eyes!="closed"
            if kind.startswith(("Eye","Spark","Smile glint")):
                obj.hide_render = eyes!="open"
            if kind.startswith(("Smile","Lip","Mouth","Tongue","Chin")) and not kind.startswith("Smile glint"):
                obj.hide_render = mouth=="open" or (mouth=="sing" and not kind.startswith("Smile"))
            if kind=="Paw":
                if side not in hands:
                    hands[side] = (side*.767,-.174,.587)
                    guides[side] = (side*.12,-.084,-.174)
                if name=="idle" and direction in ("E","W"):
                    # Fold the near paw against the chest, keeping the other behind the cheek.
                    near = side == (1 if direction=="W" else -1)
                    reach = .655 if chii else .622 if hachi else .68
                    hands[side] = (side*.706, -reach if near else -.36, .812+.018*breath)
                    guides[side] = (0, -.104, .25)
                x,_,z = hands[side]
                guide = guides.get(side, (x-.655*side,0,z-.754))
                shoulder=Vector((side*.58,-.23,.728))
                matrix, grip = arm_pose(shoulder,hands[side],Vector(guide),view,name=="walk")
                palms[obj].matrix_world = body @ grip
            if kind in ("Ear","Inner"):
                # In a true profile the far ear is covered by the near one.
                lag=.21*beat(2,.185) if name=="walk" else .111*beat(2,.125)
                if direction in ("E","W"):
                    obj.hide_render=side!=(-1 if direction=="E" else 1)
                    if chii:
                        matrix.translation=(side*.216,.053,2.17)
                        matrix=matrix @ Matrix.Diagonal((1,.77,.86,1))
                    elif hachi:
                        matrix.translation=(side*.35,.046,2.106)
                        matrix=matrix @ Matrix.Diagonal((1,1.12,1,1))
                    else:
                        # Bend the ear and its inner patch about the same crown root.
                        bend=Matrix.Rotation(-.46+.26*lag,4,'X')
                        matrix.translation=Vector((0,matrix.translation.y,0))
                        root=Matrix.Translation((side*.166,.001,2.117))
                        swivel=Matrix.Rotation(side*.45,4,'Z')
                        matrix=root @ bend @ Matrix.Translation((0,0,.393)) @ swivel @ Matrix.Diagonal((1,1,.90,1)) @ matrix
                elif usa:
                    matrix = matrix @ Matrix.Rotation(-.268+lag,4,'X') @ Matrix.Rotation(side*.08*sway,4,'Y')
            if usa and kind in ("Puff","Tuft"):
                # The eight tufts and their core share a single root at the rump.
                matrix.translation+=Vector((0,.088,.076))
            elif chii and kind=="Puff":
                matrix.translation.y=.696
            if kind=="Tail" and hachi:
                # The root stays behind the hip while the visible tip swings to the left.
                flick=.144*beat(2,.18) if name=="walk" else .076*sway
                tip=Vector((-.937,.445,.41+flick))
                root=Vector((-.115,.566,.398))
                if name=="walk":
                    tip=Vector((-.764+.087*sway,.952,.479+flick))
                    root=Vector((-.139,.505,.386))
                elif direction in ("E","W"):
                    tip=Vector((0,1.022,.506+flick))
                    root=Vector((0,.53,.369))
                axis=tip-root
                radii=base.to_scale()
                radii.z*=axis.length/.54
                matrix=Matrix.LocRotScale((tip+root)*.5,axis.to_track_quat("Z","Y"),radii)
            if "Stool" in show and kind=="Foot":
                matrix.translation=Vector((side*.086,-.61,.108+.019*side))
                matrix=matrix @ Matrix.Rotation(-.59,4,'X')
            if name=="walk" and kind=="Foot":
                obj.matrix_world=step.foot(obj,base,side)
                continue
        # The face now follows the head surface. Occlusion comes from the mesh.
        if abs(angles[direction])>=132 and kind in ("Song","Ooh"):
            obj.hide_render=True
        if obj in face:
            if kind in ("Brow","SpeakingBrow","FocusBrow"):
                obj.hide_render=kind!=brow
            profile=kind.endswith("Profile")
            if profile != (direction in ("E","W")) or (face[obj]!="Head" and abs(angles[direction])>90):
                obj.hide_render=True
            if profile and direction=="W":
                matrix=Matrix.Diagonal((-1,1,1,1)) @ matrix
        if usa and name=="eating" and (obj in face or kind in ("Ear","Inner","Ooh","Crumb")):
            if kind in ("Ear","Inner"):
                # The ears flex at the crown and spring back before the face settles.
                ear_pitch=(0,.03,.40,.48,.535,.255,.114,.145)[frame]
                matrix=Matrix.Translation(neck) @ Matrix.Rotation(-ear_pitch,4,'X') @ Matrix.Translation(-neck) @ matrix
            else:
                matrix=Matrix.Translation((0,-.301*math.sin(pitch),0)) @ look @ matrix
        obj.matrix_world = body @ matrix


for resident in village["residents"]:
    character = resident["id"]
    filename = "Chiikawa.blend" if character == "chiikawa" else character + ".blend"
    source = root/"art/characters"/character/"solo_3d_v2"/filename
    bpy.ops.wm.open_mainfile(filepath=str(source))
    scene = bpy.context.scene
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 256
    # Cached Cycles materials can turn Hachiware's blue black late in a batch.
    scene.render.use_persistent_data = False
    scene.cycles.samples = 5
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    camera = scene.camera
    camera.data.ortho_scale = 4.05 if character=="usagi" else 3.6
    center = Vector((0,0,1.47 if character=="usagi" else 1.15))
    for mat in list(bpy.data.materials):
        material(mat.name, {"Cocoa":(.054,.024,.024),"Milk":(1,.857,.58) if character=="usagi" else (1,.994,.991),
                 "SkyBlue":(.187,.433,.606),"Peach":(1,.43,.51)}.get(mat.name,mat.diffuse_color[:3]))
    for obj in list(scene.objects):
        if obj.name.startswith(("Eye","Spark","Smile","Lip","Blush","Flush","Brow","Mouth","Tongue","Chin")):
            bpy.data.objects.remove(obj,do_unlink=True)
    # Each row describes the belly, shoulder, cheek and crown in (radius, height).
    # Keep the original topology and pivots so held objects and poses still fit.
    contours={
        "chiikawa": (
            ((0,.128),(.473,.128),(.725,.367),(.713,.743)),
            ((.713,.743),(.915,.855),(1.01,1.059),(1.01,1.306)),
            ((1.01,1.306),(1.01,1.773),(.592,2.135),(0,2.135))),
        "hachiware": (
            ((0,.117),(.481,.117),(.712,.346),(.7,.732)),
            ((.7,.732),(.934,.884),(1.004,1.095),(1.004,1.31)),
            ((1.004,1.31),(1.004,1.793),(.568,2.115),(0,2.115))),
        "usagi": (
            ((0,.147),(.497,.147),(.753,.373),(.731,.754)),
            ((.731,.754),(.933,.88),(.985,1.116),(.985,1.305)),
            ((.985,1.305),(.985,1.825),(.585,2.165),(0,2.165)))
    }
    # Back radii share the belly, shoulder and crown heights above. The rear
    # cheek meets the back with a softer turn than the chin on the front.
    rear={
        "chiikawa": ((0,.469,.713,.662),(.662,.762,.825,.825),(.825,.825,.478,0)),
        "hachiware": ((0,.476,.697,.661),(.661,.763,.817,.817),(.817,.817,.475,0)),
        "usagi": ((0,.535,.753,.693),(.693,.796,.84,.84),(.84,.84,.486,0)),
    }[character]
    head=scene.objects["Head"]
    local=head.matrix_local.copy()
    inv=local.inverted()
    levels=[(local @ v.co).z for v in head.data.vertices]
    cuts=(min(levels),.70,1.25,max(levels))
    for v in head.data.vertices:
        x,y,z=local @ v.co
        k=0 if z<cuts[1] else 1 if z<cuts[2] else 2
        t=(z-cuts[k])/(cuts[k+1]-cuts[k])
        if k==0:t=math.sqrt(t)
        if k==2:t=1-math.sqrt(1-t)
        p=[Vector((r,h,d)) for (r,h),d in zip(contours[character][k],rear[k])]
        while len(p)>1:p=[a.lerp(b,t) for a,b in zip(p,p[1:])]
        radius,level,back=p[0]
        az=math.atan2(y/.889,x)
        depth=.888*radius if y<0 else back
        v.co=inv @ Vector((radius*math.cos(az),depth*math.sin(az),level))
    head.data.update()
    for o in scene.objects:
        side=1 if o.location.x>0 else -1
        if o.name.startswith("Foot"):
            o.scale.x*=.96
            o.location.x=side*{"chiikawa":.132,"hachiware":.173,"usagi":.142}[character]
        if o.name.startswith("Puff"):
            o.scale *= 1.16 if character=="chiikawa" else 1.055
            if character=="usagi":
                for v in o.data.vertices:
                    x,y,z=v.co
                    scallop=1+.069*math.cos(8*math.atan2(z,x))*min(1,(x*x+z*z)/.023)
                    v.co.x*=scallop
                    v.co.z*=scallop
                o.data.update()
        if character=="usagi" and o.name.startswith("Tuft"):
            o.scale*=.83
        if character=="hachiware" and o.name.startswith("Tail"):
            # A cupped centreline rises to the tip in the tail's own moving frame.
            for v in o.data.vertices:
                t=v.co.z/.27
                v.co.x*=1+.16*t
                v.co.y=v.co.y*(1+.16*t)-.071*(1-t*t)
            o.data.update()
        # Keep paired ears and their inner patches on the same crown.
        if o.name.startswith(("Ear","Inner")):
            if character=="usagi":
                o.location.x=side*.166
                o.scale.x*=.978
                o.scale.z*=.919
                o.location.z=2.463
                for v in o.data.vertices:
                    t=v.co.z/.473
                    v.co.x=v.co.x*(1+.085*t)+side*.026*t*t
                    v.co.y+=.041*t*t
                o.data.update()
            elif character=="chiikawa":
                o.scale=Vector((1.225,1.218,1.117))
                o.location.x=side*.514
                o.location.z=2.085
                o.location.y=-.067+side*.137
            else:
                o.location.z=2.027
                o.location.y=-.04+side*.154
                o.location.x=side*.458
                for v in o.data.vertices:
                    t=max(0,v.co.z/.315)
                    v.co.x=v.co.x*(1.065-.095*t)+side*.027*t*t
                    v.co.z*=1.017
                    v.co.y*=.945
                o.data.update()
    refine_silhouette(scene.objects)
    face=portrait(character,head,None,material)
    original = set(scene.objects)
    props()
    accessories = set(scene.objects)-original
    bpy.context.view_layer.update()
    parts = {obj:obj.matrix_world.copy() for obj in scene.objects if obj.type=="MESH" and obj.name!="Studio"}
    tip_mesh = rounded_paw(bpy.data.materials["Milk"], bpy.data.materials["Cocoa"])
    palms = {}
    for obj in parts:
        if obj.name.split(".")[0]=="Paw":
            # The original shoulder pivot stays on the same side of the torso.
            obj.data=obj.data.copy()
            midpoint=(Vector(obj.bound_box[0])+Vector(obj.bound_box[6]))*.5
            obj.data.transform(Matrix.Translation(-midpoint))
            parts[obj]=parts[obj] @ Matrix.Translation(midpoint)
            radii=[max(abs(v.co[i]) for v in obj.data.vertices) for i in range(3)]
            obj.data.transform(Matrix.Diagonal((*[1/r for r in radii],1)))
            palms[obj]=bpy.data.objects.new("Palm",tip_mesh)
            scene.collection.objects.link(palms[obj])
    assert len(palms)==2
    outlines = {}
    for obj in parts:
        if obj.name.split(".")[0] in ("Ear","Foot","Cake","Bitten","Slice","Rice","Wrap","Book","Pencil","Guitar","Sheet","Bun","Puff","Tail","Sack","Fruit"):
            edge = obj.copy()
            edge.data = obj.data.copy()
            edge.data.materials.clear()
            edge.data.materials.append(bpy.data.materials["Cocoa"])
            scene.collection.objects.link(edge)
            outlines[obj] = edge
    clips = [(a,d,n) for d in angles for a,n in (("idle",4),("walk",8))]
    for name in village["action_clip_ids"]+resident.get("action_clip_ids",[]):
        directions = ("E","W") if name=="hunting" else ("S",)
        clips.extend((name,d,8) for d in directions)
    samples = []
    (out/character).mkdir(parents=True,exist_ok=True)
    cycle=walk_cycle(character,out/character,camera)
    for name,direction,count in clips:
        scene.timeline_markers.new(name+"_"+direction, frame=len(samples)+1)
        for frame in range(count):
            pose(name,frame,count,direction)
            for obj, edge in outlines.items():
                edge.hide_render = obj.hide_render
                thickness = (1.06,1.055,1.06)
                if obj.name.startswith("Puff"):
                    thickness=(1.235,1.22,1.235) if character=="chiikawa" else (1.15,1.14,1.15)
                if obj.name.startswith("Ear"):
                    edge.hide_render=obj.hide_render or character!="usagi" or direction not in ("E","W","SE","SW","NE","NW")
                    thickness=(1.15,1.25,1.035)
                edge.matrix_world = obj.matrix_world @ Matrix.Diagonal((*thickness,1))
                edge.location += (center-camera.location).normalized()*.065
            # Resolve camera and ink offsets before baking the first key of each turn.
            bpy.context.view_layer.update()
            samples.append([(obj, obj.matrix_world.copy(), obj.hide_render)
                            for obj in [camera,*parts,*palms.values(),*outlines.values()]])
            scene.render.filepath = str(out/character/f"{name}_{direction}_{frame}.png")
            bpy.ops.render.render(write_still=True)

    scene.frame_start = 1
    scene.frame_end = len(samples)
    scene.render.fps = 8
    for i, sample in enumerate(samples,1):
        for obj, matrix, hidden in sample:
            obj.matrix_world = matrix
            obj.hide_render = obj.hide_viewport = hidden
            for key in ("location","rotation_euler","scale","hide_render","hide_viewport"):
                obj.keyframe_insert(data_path=key,frame=i)
    scene.frame_set(1)
    scene.render.filepath = "//preview/"
    bpy.ops.wm.save_as_mainfile(filepath=str(out/character/"motions.blend"),compress=True)
