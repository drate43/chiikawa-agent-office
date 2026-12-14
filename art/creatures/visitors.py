"""A three-beat rise for the stars and a curled trunk for the visitor in the dream."""
from math import cos, sin, tau
from forms import INK, group, lathe, oval, pose, stroke, surface, sweep, xyz


def star_trio():
    for order,x in enumerate((60,160,260)):
        y = 261
        star = group("Voice %d"%(order+1),x,y,0)
        # A rounded five-lobed profile with a convex face and back.
        rows = []
        for ring in range(1,28):
            a = ring*tau/56
            row = []
            for j in range(80):
                t = j*tau/80
                radius = (40+8*cos(5*t)-.5*cos(10*t))*sin(a)
                row.append((x+radius*sin(t),y-radius*cos(t),20*cos(a)))
            rows.append(row)
        surface("Star",*lathe(rows),xyz(x,y,0),"ffea56",star,2.2)
        for shift in (-9,9):
            eye = x+shift
            oval("Round eye",eye,y-4,-20,4.6,4.7,3,INK,parent=star,ink=0)
            oval("Reflection",eye,y-5,-23,2.6,2,1,"ffffff",parent=star,ink=0)
            stroke("Glint",[(eye-1.7,y-2,-23),(eye,y-1.3,-23),(eye+1.7,y-2,-23)],
                   "fffde9",1,star)
        singing = group("Sing",x,y+1,-22,star)
        sweep("Vowel",[(x,y+1,-22,2,1),(x,y+2,-22,3.7,2),(x,y+6,-22,3.2,2),
                       (x,y+8,-22,2.4,1.5),(x,y+9,-22,.5,.5)],"f28b8b",singing,1.6)
        stroke("Smile",[(x-4.7,y+.5,-25),(x,y+1.4,-25),(x+4.7,y+.5,-25)],width=2,parent=star)
        stroke("Chin",[(x-1,y+13,-21),(x+1,y+13,-21)],width=1.5,parent=star)
        for i in range(8):
            t = (i-order*2)*tau/8
            beat = max(0,sin(t))
            pose(star,i+1,dy=-16*beat,tilt=5*sin(t))
            pose(singing,i+1,sy=.68+.54*beat)


def elephant():
    hide, cream = "67646b", "fff4d9"
    chest = group("Breath",160,256,0)
    for sign in (-1,1):
        x = 160+sign*29
        oval("Heel",x,276,0,18,24,19,hide,parent=None,ink=4)
        arm = group("Shoulder",160+sign*49,151,0,chest)
        sweep("Sleeve",[(160+sign*44,138,0,2,2),(160+sign*55,146,2,18,16),
                        (160+sign*67,171,3,17,16),(160+sign*70,192,3,14,14),
                        (160+sign*69,204,3,10,8),(160+sign*67,207,3,1,1)],hide,arm,3.5)
        for i in range(8):
            pose(arm,i+1,tilt=sign*8*sin(i*tau/8))
    sweep("Coat",[(160,118,0,2,2),(160,140,0,49,42),(160,175,0,60,45),
                  (160,232,0,63,45),(160,262,0,47,32),(160,268,0,2,2)],hide,chest,4)
    oval("Cream breast",160,202,-38,36,43,16,cream,parent=chest,ink=3)
    head = group("Sleepy nod",160,135,-10,chest)
    for sign in (-1,1):
        x = 160+sign*55
        pinna = group("Flap",x,55,5,head)
        oval("Ear",x,53,4,35,31,16,hide,sign*23,pinna,3.5)
        oval("Lobe",x+sign*21,63,6,17,15,12,hide,parent=pinna,ink=3)
        stroke("Ear fold",[(x-14,49,-28),(x,43,-29),(x+10,48,-28)],width=3.4,parent=pinna)
        for i in range(8):
            pose(pinna,i+1,tilt=sign*12*sin(i*tau/8-.5),dx=sign*2*sin(i*tau/8))
    oval("Head",160,87,-17,70,63,57,hide,parent=head,ink=3.5)
    oval("Face",160,100,-56,55,49,32,cream,parent=head,ink=3)
    for sign in [-1,1]:
        x = 164+sign*15
        stroke("Closed eye",[(x-sign*2,80,-89),(x+sign*2,82,-89)],width=3.4,parent=head)
    stroke("Smile",[(149,112,-91),(154,115,-91),(161,112,-91)],width=3,parent=head)
    stroke("Chin",[(155,121,-91),(161,121,-91)],width=2.6,parent=head)
    trunk = group("Trunk curl",170,101,-84,head)
    sweep("Trunk",[(161,95,-87,1,2),(168,102,-89,17,12),(190,122,-91,16,14),
                   (214,131,-91,15,14),(225,130,-91,13,11),(234,126,-91,7,7),
                   (237,125,-91,.5,.5)],cream,trunk,3.5)
    for dx,dy in [(0,0),(7,7),(15,13)]:
        stroke("Trunk crease",[(176+dx,99+dy,-108),(171+dx,102+dy,-108),
                               (168+dx,106+dy,-108)],width=2.8,parent=trunk)
    for i in range(8):
        t = i*tau/8
        pose(head,i+1,tilt=3*sin(t),dy=2*sin(t))
        pose(trunk,i+1,tilt=-22*sin(t-.45))
        pose(chest,i+1,sy=1+.018*sin(t))
