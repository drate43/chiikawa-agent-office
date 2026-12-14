"""Town-created pebble and forest beast, plus the two existing insect encounters."""
from math import cos, sin, tau
from forms import INK, group, oval, pose, stroke, sweep, panel


def moss_pebble():
    chip, moss, leaf = "d5b999", "93bb67", "c0da78"
    stone = group("Weight shift",160,260,0)
    sweep("Riverstone", [(160,104,0,2,4),(160,123,0,91,60),(160,161,0,128,87),
                         (160,216,0,139,89),(160,258,0,133,76),(160,278,0,96,45),
                         (160,283,0,3,3)],chip,stone,5)
    feet = []
    for x,y,z in [(49,271,34),(157,272,34),(116,280,-23),(257,280,-23)]:
        foot = group("Pebble toes", x,y,z)
        oval("Clay foot", x,y,z,20,20,17,"b18768" if z>0 else chip,parent=foot,ink=4)
        for shift in [-6,6]:
            stroke("Cut",[(x+shift-1,y+7,z-18),(x+shift+1,y+3,z-18)],width=3,parent=foot)
        feet.append(foot)
    # Isolated lichen drops overlap one another along the upper edge.
    oval("Turf",158,146,0,125,45,86,moss,parent=stone,ink=4)
    for x,y,r,depth in [(54,157,-11,-39),(86,138,-7,-60),(121,129,3,-68),
                        (161,128,4,-69),(207,130,13,-59),(243,149,17,-50),(270,175,32,-21)]:
        oval("Cushion moss",x,y,depth,34 if x<247 else 24,23,20,moss,r,stone,3.6)
    stroke("Sunlit ridge",[(66,128,-71),(86,118,-80),(99,118,-81),(116,105,-84),
                            (141,106,-86),(155,111,-86),(179,106,-86),(199,117,-85)],
           "dbea87",7,stone)
    fern = group("Fern curl",162,106,0,stone)
    stroke("Stem",[(159,108,-9),(172,76,-11),(197,55,-12),(230,46,-12),(251,51,-12)],
           leaf,10,fern,3)
    for x,y,a,w in [(168,68,-36,19),(187,48,-24,22),(209,40,-14,20),(196,76,-48,17),(224,66,-42,17)]:
        oval("Pinna",x,y,3,12,w,8,leaf,a,fern)
    stroke("Fern rachis",[(165,92,-19),(180,68,-20),(207,52,-22),(232,47,-21)],"688547",3,fern)
    for x,y,d in [(55,204,-64),(127,200,-91)]:
        oval("Eye",x,y,d,7,10,5,INK,parent=stone,ink=0)
        oval("Glint",x-1,y-4,d-6,2,2,1,"fff9ee",parent=stone,ink=0)
        direction = 1 if x<80 else -1
        stroke("Frown",[(x-direction*10,y-20,d-5),(x+direction*11,y-15,d-6)],width=5,parent=stone)
        oval("Rose",x-direction*10,y+18,d,13,4,4,"e9947b",parent=stone,ink=0)
    stroke("Pout",[(78,222,-93),(86,218,-94),(93,221,-95)],width=4,parent=stone)
    panel("Pale facet",[(199,203),(237,194),(253,211),(226,222),(206,218)],-88,21,"efdbb5",1,stone,0)
    stroke("Vein",[(209,240,-89),(225,233,-83)],"a7836a",3,stone)
    for i in range(8):
        t = i*tau/8
        pose(stone,i+1,dx=3*sin(t),dy=-4*sin(t)**2,tilt=2.7*sin(t))
        pose(fern,i+1,tilt=10*sin(t-.5))
        for j,foot in enumerate(feet):
            swing = sin(t) * (1 if j in [0,3] else -1)
            pose(foot,i+1,dx=6*cos(t+j%2*3.14),dy=-10*max(0,swing),tilt=8*swing)


def bug():
    # Five shell sections rise and settle in sequence, as in an inchworm gait.
    segments = []
    for i,(x,y,rx,ry,tilt) in enumerate([(90,158,74,80,-24),(121,185,65,88,-31),
            (167,211,63,83,-16),(211,221,60,75,-3),(248,226,52,60,16)]):
        depth = i*12
        shell = group("Shell %d"%i,x,y,depth)
        segments.append(shell)
        oval("Carapace",x,y,depth,rx,ry,48,"c7ab93",tilt,shell,4)
        if i == 0:
            oval("Umber mark",76,166,-47,34,31,5,"886c5c",20,shell,0)
            stroke("Groove",[(110,119,-58),(91,157,-57),(54,185,-53)],width=4,parent=shell)
            for k in range(3):
                stroke("Bristle",[(32+6*k,139+2*k,-43),(34+6*k,134+2*k,-44)],width=2.6,parent=shell)
        if 1 <= i <= 3:
            seam = [[(156,137),(143,177),(123,205),(91,225)],
                    [(189,159),(195,194),(186,235),(168,263)],
                    [(232,172),(241,209),(238,254),(224,277)]][i-1]
            stroke("Shell fold",[(u,v,-54+i*5) for u,v in seam],"673f31",3.6,shell)
        if i == 3:
            for k in range(4):
                stroke("Bristle",[(209-k,221+5*k,-32),(214-k,223+5*k,-33)],width=2.5,parent=shell)
        for u,v,a in [[(36,103,-41),(52,88,-38),(72,78,-25),(91,74,-14),(111,74,3)],
                    [(137,89,12),(156,106,27)],[(175,123,33),(198,137,21)],[(225,145,-7)],
                    [(252,157,18),(277,175,28)]][i]:
            oval("Ivory spine",u,v,depth+18,7,19,7,"fff3d6",a,shell,3.5)
    for i in range(8):
        t = i*tau/8
        for j,part in enumerate(segments):
            wave = max(0,sin(t-j*.85))
            pose(part,i+1,dx=(2-j)*4.4*wave,dy=5-(21-7*min(3,j))*wave,tilt=(2-j)*3*sin(t-j*.85))


def kabuto():
    cocoa, cream = "ae7758", "fff8f1"
    head = group("Horn nod",160,221,0)
    oval("Suit",160,248,0,76,43,53,cocoa,ink=4)
    oval("Belly",160,246,-49,54,37,25,cream,ink=3.5)
    oval("Carapace hood",160,163,-1,117,108,86,cocoa,parent=head,ink=4.5)
    oval("Velvet face",160,163,-40,94,85,64,cream,parent=head,ink=4)
    fork = group("Fork",160,74,0,head)
    sweep("Horn",[(116,32,0,3,3),(121,31,0,13,12),(136,39,0,15,15),
                  (160,48,0,17,15),(183,39,0,15,15),(199,31,0,13,12),(204,32,0,3,3)],cocoa,fork,4)
    for tip in [122,198]:
        oval("Horn tip",tip,32,0,13.6,13.6,14,cocoa,parent=fork,ink=3.5)
    oval("Horn base",160,60,-11,24,25,24,cocoa,parent=fork,ink=0)
    eyes = []
    hands = []
    for sign in [-1,1]:
        x = 160+sign*28
        eye = group("Blink",x,145,-101,head)
        eyes.append(eye)
        oval("Dot",x,145,-101,7,7.7,4,INK,parent=eye,ink=0)
        oval("Catchlight",x-1,142,-106,2.4,2.4,1,"ffffff",parent=eye,ink=0)
        oval("Blush",x+15*sign,160,-99,15,10,3,"ee9c9d",parent=head,ink=0)
        for shift in [-7,0,7]:
            cx = x+15*sign+shift
            stroke("Flush",[(cx-1,163,-105),(cx+1,157,-105)],width=2.6,parent=head)
        hand = group("Wave",160+sign*75,226,0)
        oval("Mitten",160+sign*77,245,-29,12,22,12,cocoa,-sign*9,hand,4)
        hands.append(hand)
        oval("Paw",160+sign*43,284,0,16,16,23,cocoa,ink=4)
    stroke("Muzzle",[(149,158,-108),(154,161,-109),(160,156,-110),(166,161,-109),(171,158,-108)],width=3.5,parent=head)
    stroke("Chin",[(156,170,-108),(160,172,-108),(164,170,-108)],width=3,parent=head)
    for i in range(8):
        wave = [0,.2,.8,1,.66,.95,.46,.1][i]
        pose(head,i+1,tilt=5*wave,dy=-4*wave)
        pose(fork,i+1,tilt=4*sin(i*tau/8))
        for j,eye in enumerate(eyes):
            pose(eye,i+1,sy=.25 if i==5 else 1)
            pose(hands[j],i+1,tilt=-98*wave if j else 12*wave)


def wild_beast():
    fur, ivory, shade = "ac989d", "fff0dc", "856362"
    body = group("Trot",148,232,0)
    bush = group("Brush",217,210,15,body)
    sweep("Bottlebrush",[(212,217,22,5,6),(247,201,21,19,16),(269,172,18,30,22),
                         (276,146,20,26,21),(281,126,23,11,9),(284,119,26,.5,.5)],fur,bush,4)
    sweep("Ivory tip",[(266,161,-2,1,1),(274,147,-2,24,13),(279,133,2,19,11),
                        (284,119,6,.7,.7)],ivory,bush,2.8)
    oval("Torso",151,220,0,89,54,49,fur,-5,body,4)
    oval("Bib",101,224,-24,38,46,34,ivory,-18,body,0)
    head = group("Sniff",94,218,-39,body)
    for x,y,a in [(61,142,-14),(122,148,17)]:
        outer = [(x-23,y+17),(x-13,y-29),(x+1,y-38),(x+23,y+16)]
        panel("Pricked ear",outer,-48,24,fur,5,head,4)
        panel("Inner ear",[(x-13,y+6),(x-5,y-22),(x+9,y+6)],-54,6,"e7bbb2",1,head,1.5)
    oval("Head",84,176,-48,57,49,47,fur,4,head,4)
    oval("Mask",72,174,-91,20,15,6,shade,6,head,0)
    oval("Far mask",36,171,-77,8,12,6,shade,6,head,0)
    oval("Short muzzle",50,197,-87,30,18,17,ivory,17,head,2)
    oval("Nose",30,187,-103,10,7,6,INK,parent=head,ink=0)
    stroke("Lip",[(31,196,-104),(40,201,-108),(50,199,-108)],width=2.7,parent=head)
    for x,d in [(37,-85),(70,-99)]:
        oval("Eye",x,172,d,5.5,7,4,INK,parent=head,ink=0)
        oval("Glint",x-1,169,d-5,2,2,1,"ffffff",parent=head,ink=0)
    legs = []
    for x,d,s in [(102,23,1),(194,23,-1),(109,-32,-1),(213,-27,1)]:
        leg = group("Stride",x,231,d)
        legs.append((leg,s))
        sweep("Hock",[(x,222,d,4,5),(x,234,d,17,16),(x+5,251,d,17,14),
                       (x+6,269,d,12,12),(x,290,d,11,10),(x-6,297,d,3,4)],
              fur if d<0 else shade,leg,4)
        oval("Paw",x-5,291,d-6,16,9,12,ivory if d<0 else shade,parent=leg,ink=4)
    for i in range(8):
        t = i*tau/8
        pose(body,i+1,dy=-6*sin(t)**2,tilt=2*sin(t))
        pose(head,i+1,tilt=6*sin(t-.5))
        pose(bush,i+1,dx=-11,tilt=12*sin(t+.4))
        for leg,s in legs:
            pose(leg,i+1,tilt=16*s*sin(t),dy=-10*max(0,s*cos(t)))
