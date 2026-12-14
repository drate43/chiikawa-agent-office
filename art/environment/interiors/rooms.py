"""Editable stages for the 504 × 300 V2 room panel. Run via build_v2_shop_views.mjs."""
import argparse
import hashlib
import json
import sys
from math import cos, sin, pi
from pathlib import Path

import bpy

base = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument('--repo',type=Path,default=base.parents[2])
parser.add_argument('--out',type=Path)
parser.add_argument('--only',nargs='+')
parser.add_argument('--samples',type=int,default=6)
parser.add_argument('--density',type=int,default=4)
args = parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
assets = args.repo / 'godot/assets/candidates'
out = args.out or assets / 'v2_interior_models'
# The shop models and their brush materials are shared with the outdoor world.
sys.path.insert(0,str(args.repo/'art/environment'))
sys.argv = [sys.argv[0],'--','--repo',str(args.repo),'--out',str(out),'--samples',str(args.samples)]
from buildings import build as town
from buildings.build import (line, box, oval, lathe, board, arch, INK, IVORY, WOOD, LEAF,
                             GRAIN, ROSE, MINT, SKY, CREAM, SUN, MOSS, BARK)
town.SCALE = args.density
PEACH, LILAC, TEAL, MILK, HONEY = 'f8ceab','cbb7d7','76b7ad','fffced','f4d5a1'


def model(draw, x, y, scale, depth=0):
    """Scale the actual village meshes around a new local origin, keeping their editability."""
    before = set(town.scene.objects)
    draw()
    for ob in set(town.scene.objects)-before:
        ob.location = town.xyz(x,y,depth) + ob.location*scale
        ob.scale *= scale


def shade(x,y,rx,ry,d):
    oval('Contact wash',x,y,d,rx,ry,1,'79654c',detail=True)


def pot(x,y,d,s=1):
    lathe('Clay planter',x,y,d,[(h*s,r*s,r*s) for h,r in
          [(0,10),(2,12),(19,15),(20,17),(24,17),(25,14)]],'dc976e')
    line([(x-12*s,y-15*s),(x,y-14*s),(x+12*s,y-15*s)],d-15*s,CREAM,2*s)
    for i in (-2,2,-1,1,0):
        oval('Sage leaf',x+i*s*6,y-(37-abs(i)*3)*s,d+i*.6,7*s,18*s,6*s,
             (LEAF,MOSS,'9abe77','bedf90','83b475')[i+2],i*26)


def flower(x,y,d,col,s=1):
    for i in range(5):
        a=2*pi*i/5
        oval('Petal',x+5*s*cos(a),y+5*s*sin(a),d,4*s,4*s,2*s,col,detail=True)
    oval('Pollen',x,y,d-2,3*s,3*s,s,SUN,detail=True)


def cup(x,y,d,col=IVORY):
    # Round the lip and foot, and wrap an oval enamel handle behind the wall of the cup.
    lathe('Enamel mug',x,y,d,[(0,7,7),(1,8,8),(2,8,8),(4,10,10),(14,10.6,10.6),
          (18,11,11),(19,10.7,10.7),(19,9.2,9.2),(5,8,8)],col)
    lathe('Rolled rim',x,y,d,[(16,10.8,10.8),(17,11.4,11.4),(18.4,11.2,11.2)],MILK,True)
    oval('Tea',x,y-18,d,9,.7,8,'ac9254',detail=True)
    handle=[(x+9+7.5*sin(i*pi/16),y-10-5.3*cos(i*pi/16)) for i in range(17)]
    line(handle,d,INK,5,'Enamel handle')
    line(handle,d-2,col,2.7,'Handle glaze')
    line([(x-6,y-12),(x-6,y-9),(x-5,y-7)],d-9.7,'fff4da',1.5,'Glaze glint')


def bowls(x,y,d,n=3):
    for i in range(n):
        lathe('Nested bowl',x,y-7*i,d,[(0,9,9),(3,10,10),(8,15,15),(15,18,18),
              (17,18,18),(17,16,16),(8,12,12)],MILK)
        lathe('Glaze stripe',x,y-7*i,d,[(12,17.5,17.5),(14,18.3,18.3)],TEAL,True)


def mat(x,y,w,h,col):
    shade(x+3,y+5,w+3,h+1,168)
    oval('Woven floor mat',x,y,161,w,h,5,col)
    for ratio,c in ((.91,IVORY),(.85,col),(.76,'fff0cd')):
        oval('Bound edge',x,y,152+24*(ratio-.91),w*ratio,h*ratio,1,c,detail=True)
    for i in range(28):
        a=pi*i/14
        line([(x+w*r*cos(a),y+h*r*sin(a)) for r in (.79,.833)],146,'b8876a',1)


def table(x,y,w):
    shade(x,y,w*.57,12,121)
    for offset in (-.38,.38):
        u=x+w*offset
        board('Tapered table leg',[(u-6,y-36),(u+6,y-36),(u+5,y),(u-5,y)],91,12,WOOD,2)
        line([(u-2,y-18),(u-3,y-12),(u-2,y-6)],89,HONEY,1.4,'Wood fibre')
    box('Apron',x-w*.41,y-31,w*.82,8,86,9,'bc8056',2)
    for side in (-1,1):
        oval('Peg',x+w*.37*side,y-26.5,84,1.9,1.9,1.5,HONEY,detail=True)
    box('Low table',x-w/2,y-39,w,10,64,57,HONEY,3)
    for u in (.06,.69):
        line([(x+w*(u-.5),y-35),(x+w*(u-.37),y-35)],63,'dfaa75',1.4)


def curtains(x,y,w,col,d=160):
    for side in (-1,1):
        start=x+side*w
        board('Tied curtain',[(start+side*9,y),(start-side*31,y),(start-side*27,y+18),
            (start-side*18,y+42),(start-side*5,y+53),(start-side*14,y+81),
            (start+side*8,y+78)],d,7,col,1.8)
        line([(start-side*17,y+2),(start-side*15,y+27),(start-side*2,y+53),
              (start-side*6,y+78)],d-1,IVORY,2)
        box('Tie',start-10,y+52,21,6,d-3,6,HONEY,2)


def window(x,y,col,round_top=True,night=False):
    sky='546799' if night else 'b6def0'
    hill='7b94ab' if night else 'b7db94'
    if round_top:
        for r,c,d in ((49,BARK,202),(46,HONEY,198),(40,sky,194)):
            oval('Porthole',x,y,d,r,r,3,c)
        if night:
            moonlight(x+16,y-16,189,8)
        else:
            oval('Cloud',x+14,y-16,190,18,5,2,IVORY,detail=True)
        oval('Far hill',x-6,y+21,189,25,10,3,hill,detail=True)
        box('Crossbar',x-3,y-42,6,84,184,4,HONEY)
        box('Crossbar',x-42,y-3,84,6,182,4,HONEY)
    else:
        box('Window reveal',x-62,y-41,124,82,202,11,BARK,4)
        box('Blue light',x-56,y-36,112,73,197,5,sky,1)
        if night:
            moonlight(x+18,y-18,193,8)
        for side in (-1,1):
            if not night:
                oval('Cloud',x+side*25,y-15,194,19,6,1,IVORY,detail=True)
            oval('Far hill',x+side*24,y+24,194,30,12,1,hill if night else 'bad997',detail=True)
        box('Crossbar',x-3,y-37,6,76,183,5,HONEY)
        box('Crossbar',x-58,y-2,116,5,181,4,HONEY)
        curtains(x,y-43,60,col)
    box('Sill',x-63,y+41,126,7,157,25,HONEY,2)


def lamp(x,y,d,col,night=False):
    if night:
        for r in (38,24):
            oval('Warm pendant glow',x,y+6,d+r,r,r*.78,1,'f7e1b6',detail=True)
    line([(x,-5),(x,y-25)],d,BARK,3)
    oval('Pendant bulb',x,y,d,10,10,9,'ffefac')
    lathe('Enamel shade',x,y,d,[(0,24,23),(3,24,23),(15,16,15),(19,7,7),(24,5,5)],col)
    line([(x-15,y-7),(x-10,y-13),(x-6,y-14)],d-20,IVORY,1.9)


def cottage(wall,col,x,arched=True,night=False):
    box('Plaster',-16,-15,536,201,242,9,wall,0,True)
    box('Pine floor',-12,170,530,146,235,3,'f6dcba',0,True)
    for i,y in enumerate((184,205,232,265,298)):
        line([(0,y),(192,y+.5),(502,y)],231,'ddb58d',1.1)
        for j in range(3):
            a=(i*79+j*151)%470
            line([(a,y+6),(a+19,y+6.2),(a+30,y+5.7)],229,'fff5dc',1.45)
            line([(a+16,y+10),(a+40,y+10.4)],229,'e8bb91',1)
            if i<4:
                line([(a-9,y),(a-11,y+21+5*i)],228,'dcae86',1)
    for i in range(10):
        a=i*51
        box('Wainscot',a-2,133,51,43,222,14,'f1c995' if i%2 else 'edbe8d',1,True)
        line([(a-2,135),(a-2,175)],218,GRAIN,1)
    for y in (130,169):
        box('Moulding',-10,y,527,9,214,21,WOOD,2)
    for side in (-1,1):
        inner=252+side*209
        outer=252+side*260
        board('Return wall',[(inner,0),(outer,-14),(outer,215),(inner,177)],207,14,wall,1,True)
        for v,h in ((127,9),(171,7)):
            board('Skirting return',[(inner,v),(outer,v+30),(outer,v+30+h),(inner,v+h)],201,8,WOOD,1)
        box('Post',inner-9,-8,18,190,199,31,WOOD,2)
        line([(inner-4,43),(inner-5,80),(inner-2,149)],198,GRAIN,1.3)
        scratches(inner,113,196,GRAIN,2)
        shade(inner,182,16,4,193)
    box('Beam',-8,-6,520,19,190,33,HONEY,1)
    line([(42,9),(172,10),(228,9)],189,'fff2cb',1.6)
    window(x,76,col,arched,night)
    if night:
        return
    for j in range(2):
        left=x-33+j*36
        board('Pool of window light',[(left,182),(left+27,182),(left-6,264),(left-47,264)],188,1,'fff0c8',0,True)

def scratches(x,y,d,color,amount=3,width=1.1):
    """Short broken pencil marks. Vary the length and spacing within each cluster."""
    for i in range(amount):
        u=x+i*3.2
        line([(u,y+sin(i)),(u-1,y+3.4+1.1*cos(2*i))],d,color,width)


def bedding(x,y,w,h,trim,straw=False):
    """Lay the sheet around the live sleeper's feet. The folded end stays to one side."""
    shade(x+4,y+7,w+6,h+2,176)
    corners=[(x-.83*w,y-h),(x+.87*w,y-h),(x+w,y+h-3),(x+w-3,y+h+3),
             (x-w+3,y+h+3),(x-w,y+h-2)]
    board('Woven rush' if straw else 'Floor futon',corners,158,15,'e4c890' if straw else MILK,1.7)
    for side in (-1,1):
        a=x+side*w
        b=x+side*w*.84
        line([(b-5*side,y-h),(a-6*side,y+h-1)],154,trim,4)
        if straw:
            for i in range(6):
                v=y-h+6+i*7
                start=x+side*(w*.84+i*2-10)
                line([(start,v),(start-side*18,v+.4)],153,'c69f65',1.2)
    line([(x-w+4,y+h-2),(x+8,y+h-1),(x+w-5,y+h-2)],154,trim,1.8)
    side=1 if straw else -1
    cx=x+side*(w-32)
    # The duvet folds back into two soft rolls; it does not occlude the animated body.
    for j in range(2):
        box('Soft folded quilt',cx-29,y-16-j*12,58,17,125+j,32,MILK,7.5)
    line([(cx-24,y-10),(cx+5,y-9),(cx+25,y-10)],122,trim,1.5)
    line([(cx-18,y-20),(cx-12,y-23),(cx+2,y-23)],122,'d8cfc2',1.2)
    scratches(cx+18,y-23,121,'d4c6b7',2)


def study_guide(x,y,scale):
    """Open exercise book with a marked sprout, a bound second volume and a green pencil."""
    def pages():
        for side in (-1,1):
            for delta,d,color in ((3,31,MOSS),(0,27,MILK)):
                board('Practice sheets',[(side*u,v+delta) for u,v in
                    [(0,-24),(11,-29),(28,-30),(36,-7),(18,-6),(0,0)]],d,3,color,1)
            line([(0,-1),(side*17,-7),(side*35,-8)],25,GRAIN,1.1)
        for j in range(3):
            line([(-24+j,-23+j*5),(-14,-22+j*5),(-7,-19+j*5)],23,'967468',1.4)
        line([(16,-15),(16,-22)],21,MOSS,1.5)
        for side in (-1,1):
            oval('Specimen leaf',16+side*4,-22,21,5,2.9,1,LEAF,-side*25,True)
        line([(12,-11),(19,-13),(25,-13)],21,BARK,1.4)
        board('Green pencil',[(-46,-25),(-28,-6),(-32,-3),(-51,-20)],17,4,'70b272',1)
        board('Sharpened cedar',[(-32,-3),(-28,-6),(-26,-1)],16,3,HONEY,.3)
        line([(-47,-21),(-36,-10)],15,'d3ef9f',1.1)
    model(pages,x,y,scale)


def sleeping_place(x,y,straw=False):
    """Keep the full sleeper frame clear between the fold and the opposite edge."""
    w=89
    shade(x+3,y+6,w+5,32,182)
    outline=[(x-76,y-26),(x+76,y-26),(x+w,y+22),(x+w-3,y+26),
             (x-w+3,y+26),(x-w,y+22)]
    if straw:
        board('Woven rush',outline,158,11,'d2d8a0',2)
        for i in range(21):
            v=y-24+i*2.3
            span=71+i*.55
            line([(x-span,v),(x-34,v+.3),(x+span,v)],155,
                 'bdc283' if i%2 else 'ebedb9',.8)
        for side in (-1,1):
            line([(x+side*72,y-25),(x+side*84,y+23)],153,'929f76',7)
            line([(x+side*70,y-25),(x+side*82,y+23)],151,'e7e4b8',1)
        line([(x-83,y+23),(x+83,y+23)],154,'b08c63',2)
    else:
        board('Futon gusset',[(u,v+6) for u,v in outline],165,18,'e6cec6',2)
        board('Cotton ticking',outline,155,17,MILK,2)
        line([(x-76,y-22),(x-85,y+20),(x-80,y+23),(x+81,y+23),
              (x+85,y+20),(x+76,y-22)],151,'e4a9ad',2)
        for u in (-55,-18,19,56):
            line([(x+u-2,y+11),(x+u,y+12),(x+u+3,y+11)],151,'e3d3c9',1.2)
    # A puffed cross section at each fold, with a turned-back edge and a piped seam.
    side=1 if straw else -1
    cx=x+side*72
    trim='8ab8bf' if straw else 'e7a2ad'
    shade(cx,y+4,23,6,145)
    for j in range(2):
        top=y-6-11*j
        levels=[]
        for z,r in ((0,.78),(2,.96),(6,1),(10,.94),(12,.72),(13,.30)):
            levels.append([town.xyz(cx+22*r*u,top+14*r*v-z,118-35*r*v)
                           for u,v in ((1,0),(.96,-.83),(.79,-1),(-.81,-1),
                                       (-.97,-.8),(-1,0),(-.95,.8),(-.78,1),(.8,1),(.96,.8))])
        town.rings('Puffed quilt fold',levels,MILK).modifiers.new('Soft corners','SUBSURF').render_levels=2
        line([(cx-19,top+2),(cx-15,top+4),(cx+11,top+4),(cx+19,top+2)],80,trim,1.4)
    line([(cx-19,y-20),(cx-13,y-23),(cx-3,y-23)],79,'decaba',1.3)
    scratches(cx+12,y-25,79,'d4c6b7',2)


def moonlight(x,y,d,r):
    # Local to the glass or the opening. Layer a crescent just behind the stone mullion.
    oval('Moon disc',x,y,d,r,r,.7,'fff1ba',detail=True)
    oval('Moon shadow',x+r*.4,y-r*.32,d-1.6,r*.86,r*.86,.6,'546799',detail=True)
    for dx,dy,size in ((-1.7,1.8,1.2),(2.1,1.8,.85),(-1.5,-1.35,.72),(1.7,.4,.62)):
        u,v=x+r*dx,y+r*dy
        line([(u-size,v),(u+size,v)],d-1,MILK,.85)
        line([(u,v-size*1.4),(u,v+size*1.4)],d-1,MILK,.85)


def chiikawa_room(night=False):
    box('Ivorywash',-10,-10,530,330,260,3,'fffaf3',0,True)
    # Two thin washes follow the curve of the dome, with a broken line at the skirting.
    oval('Dome shadow',252,257,244,323,101,5,'e9dbd4',detail=True)
    oval('Curved floor',252,258,232,323,96,5,'efe9e5',detail=True)
    line([(252+318*cos(i*pi/50),258-96*sin(i*pi/50)) for i in range(51)],224,'ac8e7a',1.55)
    for r,c,d in ((72,'d4bca9',218),(69,'f4e4db',213),(63,'e3f0e9',207)):
        board('Recessed entry',arch(147,97,r,r,168),d,6,c,2)
    board('Stone threshold',[(80,168),(214,168),(222,175),(73,175)],196,16,'f6e7d9',1.7)
    line([(86,169),(210,169)],194,'cba792',1.4)
    for y in (109,135):
        box('Porcelain hinge',78,y,14,12,197,8,IVORY,3)
    oval('Key plate',188,125,201,8,13,3,'c8a379')
    oval('Brass knob',188,121,193,6,6,6,SUN)
    line([(185,120),(186,118),(189,118)],186,MILK,1.7)
    line([(188,130),(188,134)],195,INK,2)
    line([(92,89),(95,76),(104,65)],203,'fffdf5',2)
    box('Window reveal',332,35,91,87,214,11,'e2c4aa',5)
    box('Plaster frame',335,38,85,81,211,8,'fff2dd',3.5)
    for x in (339,380):
        for y in (42,81):
            color = ('546799' if y==42 else '859dca') if night else 'fff5d6'
            box('Glazed pane',x,y,36,34,207,5,color,2)
            if night and (x,y)==(380,42):
                moonlight(397,57,204,7)
            else:
                line([(x+5,y+15),(x+12,y+7),(x+21,y+7)],203,'c8dcf7' if night else MILK,1.5 if night else 2.6)
    box('Sunlit sill',327,120,102,7,177,33,'f2d4ab',2)
    line([(336,121),(379,121),(407,121)],175,MILK,1.6)
    for left,right in (() if night else ((339,374),(380,416))):
        for a,b in ((.0,.43),(.49,1)):
            board('Window light',[(left-64*a,127+121*a),(right-64*a,127+121*a),
                  (right-64*b,127+121*b),(left-64*b,127+121*b)],196,1,'fff0c8',0,True)
    for x,y in [(25,80),(215,97),(465,35),(312,127),(26,238),(321,272),(457,238),(248,191)]:
        line([(x,y),(x+12,y-1.5)],186,'c1a497',1.2)
        line([(x+5,y+3),(x+14,y+2)],186,'c1a497',1.0)
    sleeping_place(173,244)
    # Wall pegs for the key and the small, ear-trimmed shoulder bag.
    for x in (247,282):
        oval('Wall peg',x,68,161,3.5,3.5,4,WOOD)
    line([(238,112),(242,83),(247,69),(253,85),(258,110)],155,'c47576',2.5)
    for x in (236,259):
        oval('Purse piping',x,108,150,5,5,3,ROSE)
    oval('Rosy pouch',247,119,142,17,14,6,'f499a2')
    line([(233,115),(247,117),(261,115)],133,IVORY,1.6)
    oval('Purse stud',247,119,132,3,3,1,SUN)
    line([(282,69),(282,80)],149,BARK,2)
    oval('Key bow',282,86,139,7.5,7,3,SUN)
    oval('Key eye',282,86,135,3,3,1,MILK,detail=True)
    line([(282,92),(282,109),(280,109)],136,GRAIN,6)
    line([(282,91),(282,108),(279,108)],132,SUN,4)
    line([(281,101),(276,101)],132,SUN,4)
    # Leave (290,216) free for the live alarm and its star.
    shade(398,218,79,16,151)
    for side in (-1,1):
        for depth in (-1,1):
            u=393+side*(38 if depth==1 else 48)
            v=216-depth*7
            shade(u,v,9,2,140)
            lathe('Round table foot',u,v,87+depth*34,[(0,4,4),(3,5,5),(30,6,6),(34,8,8)],'df8791')
    lathe('Rose study table',393,186,86,[(0,68,66),(2,73,71),(8,73,71),(11,70,68)],'f4a9b5')
    lathe('Pink rolled edge',393,186,86,[(5,73,71),(7,73.4,71.4)],'ffc7cc',True)
    line([(350,194),(372,196),(402,197),(428,195)],12,'ffddd4',1.9)
    study_guide(378,179,.75)
    for side in (-1,1):
        board('Open notebook',[(404,190),(404+side*20,187),
              (404+side*17,176),(404+side*8,176),(404,179)],6,2,MILK,.6)
        for j in range(3):
            line([(404+side*3,181+j*3),(404+side*9,179+j*3),
                  (404+side*15,179+j*3)],4,'927a73',1.1)
    cup(438,175,86,IVORY)
    shade(56,205,26,6,124)
    for i,c in enumerate((MINT,SKY,ROSE)):
        town.stack(36-i,197-i*7,39,112-i,c,(-1)**i)
    box('Reading slip',60,181,4,12,106,2,'ffac78',.5)


def stone(x,y,rx,ry,d,colour):
    """Uneven facets taper behind a rounded lip rather than a row of balls."""
    profile=[(-.97,-.21),(-.74,-.79),(-.24,-1),(.58,-.88),(.97,-.32),
             (.9,.59),(.39,.98),(-.36,.93),(-.91,.57)]
    # Inset the front and taper the sides into the mouth of the cave.
    levels=[]
    for depth,r,shift in ((32,.79,0),(12,1,0),(-4,.89,-.03),(-15,.58,-.14)):
        levels.append([town.xyz(x+(u*r+shift)*rx,y+(v*r+shift)*ry,d+depth)
                       for u,v in profile])
    block=town.rings('Water-worn limestone',levels,colour,smooth=False)
    bevel=block.modifiers.new('Eroded edges','BEVEL')
    bevel.width,bevel.segments=4,3
    line([(x-rx*.64,y-ry*.48),(x-rx*.51,y-ry*.63),(x-rx*.27,y-ry*.69)],d-19,'f8f3ed',1.5)
    scratches(x+rx*.43,y+ry*.58,d-19,'a89291',2)


def camera_chest():
    # A small two-drawer cabinet, with a camera strap looped behind the lens.
    shade(432,189,45,9,146)
    box('Chest',393,130,76,55,119,38,'c99563',3)
    for x in (398,453):
        box('Wooden foot',x,182,10,7,120,20,'a77553',2)
    box('Chest top',389,123,84,8,115,43,WOOD,2)
    for y in (133,156):
        box('Inset drawer',396,y,69,22,115,7,'e5b578',1.5)
        oval('Drawer escutcheon',430,y+11,113,6,5,2,'b07449',detail=True)
        oval('Drawer pull',430,y+11,108,4,3.5,4,HONEY)
        line([(401,y+6),(411,y+5),(416,y+6)],112,CREAM,1)
        line([(441,y+16),(448,y+15),(453,y+13),(461,y+14)],112,'c68f5b',1)
        line([(445,y+17),(454,y+15),(459,y+16)],112,'ffe0a6',1)
    line([(415,103),(402,99),(396,104),(395,121),(390,135),(397,138),(403,133),(404,113),(421,107)],109,TEAL,2.6)
    box('Camera body',410,98,39,24,89,14,'484e60',3)
    box('Camera rim',409,96,40,6,88,14,IVORY,1)
    box('Shutter',414,93,7,4,92,6,INK,1)
    box('Flash',414,105,6,9,86,4,IVORY,1)
    for r,c,d in [(10,MILK,84),(7,'41526d',82),(4,'718eaf',80)]:
        oval('Lens',434,111,d,r,r,1,c,detail=True)
    oval('Catchlight',436,109,77,2,2,1,MILK,detail=True)


def hachiware_room(night=False):
    box('Cavern',-16,-12,537,330,270,5,'e5e3e7',0,True)
    box('Limestone dust',-10,145,524,180,253,6,'edeaec',0,True)
    edge=[(-10,168),(112,169),(172,163),(187,167),(225,161),(259,161),(271,155),
          (312,151),(334,159),(352,160),(362,156),(421,162),(463,166),(514,170)]
    board('Chalk wall',[(-10,-12),(514,-12)]+edge[::-1],236,10,'e0dfe4',4,True)
    line(edge,233,'8e776e',1.65)
    for x,y in ((199,52),(293,91),(365,37),(458,95)):
        line([(x+4,y-42),(x+8,y-16),(x,y),(x+16,y+21),(x+22,y+24)],229,'937b75',1.6)
        line([(x,y),(x-17,y+7),(x-32,y+5)],229,'9d837b',1.5)
        scratches(x+5,y+12,229,'a78d84')
        scratches(x-21,y+10,229,'a78d84',2)
    board('Cave opening',arch(59,92,81,84,174),219,7,'546799' if night else 'c6eaf5',1,True)
    if night:
        moonlight(76,71,215,13)
        for x,y in ((48,83),(98,48),(116,61),(53,105),(107,105),(82,115)):
            oval('Distant starlight',x,y,214,1.1,1.1,.6,MILK,detail=True)
    else:
        for x,y,w,h in ((66,81,27,6),(80,76,13,9),(96,81,16,6)):
            oval('Cloud over the mouth',x,y,214,w,h,2,MILK,detail=True)
    for x,y,r,col,depth in [(94,135,57,'bad7b4',211),(32,145,56,'c6df9e',209),
                            (101,148,48,'d6e99e',207)]:
        oval('Meadow bank',x,y,depth,r,26,3,('7089a1' if depth==211 else '82aaa7') if night else col,detail=True)
    for u,v in ((55,144),(108,139),(87,151)):
        line([(u-3,v-5),(u,v),(u+3,v-6)],203,'91ba71',1.4)
        flower(u+5,v-5,201,IVORY,.43)
    if not night:
        board('Opening light',[(21,172),(138,171),(281,302),(67,302)],199,1,'fff0c8',0,True)
    for index,(x,y,w,h) in enumerate([(4,73,35,107),(56,6,72,29),(141,17,38,45),
                     (150,75,29,38),(160,131,34,39),(471,21,64,40),(485,88,35,57),
                     (484,151,47,47),(-4,210,41,105)]):
        stone(x,y,w,h,188-index*4,('cfced4','dbd7d8','c4c3ca')[index%3])
    for x,y in [(41,160),(100,165)]:
        line([(x-5,y-8),(x,y),(x+4,y-10)],151,MOSS,1.8)
    for j in range(15):
        x=54+(107*j)%408
        y=174+(37*j)%120
        line([(x-4,y+2),(x,y),(x+7,y+1),(x+12,y-1)],180,'b6a39e',1.25)
        if not j%2:
            scratches(x-7,y+5,179,'c4b6ad')
    sleeping_place(318,203,True)
    shade(115,236,65,10,130)
    # Skew the back of the carton so the top and a side remain visible together.
    corners=((59,234,91),(164,234,91),(180,222,154),(75,222,154))
    town.rings('Cardboard table',[[town.xyz(u,v-z,d) for u,v,d in corners] for z in (0,41)],
               'e3bb87',smooth=False)
    line([(59,193),(164,193),(180,181)],90,GRAIN,1.2)
    line([(164,193),(164,234)],90,GRAIN,1.4)
    box('Packing tape',106,193,13,41,89,3,'f9dcac',1,True)
    board('Folded tape',[(106,193),(122,181),(135,181),(119,193)],88,2,'f9dcac',.3,True)
    line([(128,181),(112,193),(112,233)],86,GRAIN,1.15)
    line([(63,195),(103,195)],86,'f8deac',1.4)
    seal = line([(167,196),(176,189),(176,194),(167,201)],89,BARK,1.2)
    seal.data.splines[0].use_cyclic_u = True
    for x in (132,142):
        line([(x,210),(x,201)],86,'b58658',1.7)
        line([(x-3,204),(x,200),(x+3,204)],86,'b58658',1.7)
    line([(128,212),(146,212)],86,'b58658',1.4)
    scratches(69,198,87,GRAIN)
    scratches(148,219,87,GRAIN,4)
    bowls(91,188,67,1)
    cup(141,188,65,'b9d78d')
    for i in (-1,1):
        oval('Green onion',141+3*i,169,63,1.7,.8,1,MOSS,detail=True)
    model(camera_chest,23,-5,1)
    # Ribbon on a vase, separate from the live actor.
    shelf(322,92,72)
    lathe('Flower vase',357,87,126,[(0,9,9),(5,12,12),(18,11,11),(26,7,7),(29,8,8)],MILK)
    for i in (-1,1):
        line([(357,59),(357+10*i,43+abs(i)*4)],124,MOSS,2)
        oval('Vase leaf',357+11*i,54,122,6,3,2,LEAF,-i*20,True)
        flower(357+10*i,41+i*3,120,ROSE,1.13)
    for side in (-1,1):
        oval('Silk loop',357+side*6,63,111,6,4,2,'74c4e6',-side*25)
        line([(357,64),(357+side*7,73)],110,'519dbb',3.6)
    oval('Knot',357,64,106,3,3,2,SKY)
    guitar()


def guitar():
    shade(220,188,25,5,123)
    soundboard=[(203,151),(200,144),(201,137),(205,133),(213,131),
        (221,133),(225,139),(227,146),(234,151),(239,158),(240,167),(238,176),
        (231,183),(221,187),(211,186),(204,182),(200,176),(198,167),(199,160)]
    board('Guitar body',soundboard,110,14,'ae6239',2)
    board('Spruce face',[(217+(u-217)*.92,159+(v-159)*.94) for u,v in soundboard],
          108,3,'e3ab65',1,True)
    line([(202,166),(204,175),(209,180),(215,182)],106,CREAM,1.25)
    board('Neck',[(190,91),(199,88),(220,146),(212,149)],106,5,BARK,1)
    oval('Machine head',193,88,102,7,12,6,WOOD,-19)
    oval('Rosette',216,152,101,9,9,2,'fee0a4',detail=True)
    oval('Sound hole',216,152,99,7,7,2,INK,detail=True)
    line([(211,172),(228,168)],99,INK,3)
    for u in (-2,0,2):
        line([(193+u,89),(219+u,170)],96,CREAM,.8)
    for j in range(4):
        line([(194+j*3,108+j*9),(204+j*3,105+j*9)],98,IVORY,1.2)
    for j in range(3):
        for side in (-1,1):
            oval('Peg',193+side*8+2*j-2,82+j*6-side*2,101,2,2,2,IVORY)

def shelf(x,y,width,col=WOOD):
    for a in (x+9,x+width-18):
        box('Bracket',a,y,9,16,133,9,BARK,2)
        oval('Bracket pin',a+4.5,y+11,131,1.5,1.6,1.5,HONEY,detail=True)
    box('Hanging shelf',x,y-3,width,8,108,35,col,1.6)
    line([(x+4,y-.5),(x+width*.63,y-1),(x+width-4,y-.5)],106,'f9d9a7',1.4,'Shelf bevel')


def books(x,y,d,count=5):
    for i in range(count):
        color=(ROSE,TEAL,'e2af67',SKY,LILAC,'ea9978')[i%6]
        h=(28,36,31,33,38,29)[i%6]
        u=x+i*12
        lean=6 if i==count-1 else 0
        board('Bound volume',[(u+lean,y-h),(u+lean+12,y-h),(u+12,y),(u,y)],d,15,color,1)
        line([(u+2+lean*.75,y-h+7),(u+10+lean*.75,y-h+7)],d-1,IVORY,2)
        line([(u+2,y-5),(u+9,y-5)],d-1,IVORY,1)


def greenery(x,y,d,scale=1):
    for i in (-2,2,-1,1,0):
        oval('Leaf fan',x+i*10*scale,y-13*scale,d+i,6*scale,(17-abs(i))*scale,4*scale,
             (MOSS,'b5d784','96be7d',LEAF,MOSS)[i+2],i*27)
    for i in (-1,1):
        flower(x+i*12*scale,y-11*scale,d-7,IVORY if i==1 else ROSE,scale*.64)


def clearing(framed=True,grove=False,night=False):
    box('Clear sky',-15,-15,536,337,289,4,'546799' if night else 'b8e0ed',0,True)
    if night:
        # The veranda eaves and the two tree canopies leave different gaps in the sky.
        x,y = (351,66)
        if grove:
            x,y = (354,35) if framed else (249,53)
        moonlight(x,y,269,15)
        for i in range(19):
            u,v=25+i*25, 15+(i*31)%85
            if abs(u-x)>25:
                oval('Starlight',u,v,265,1,1,.5,MILK,detail=True)
    else:
        for x,y in ((103,46),(385,66),(252,32)):
            for i in (-1,1,0):
                oval('Cloud',x+i*22,y+abs(i)*8,271,27,16-abs(i)*6,6,'ffffed',detail=True)
    for x,y in ((42,139),(171,151),(397,132)):
        oval('Soft down',x,y,251,160,49,11,'789ca7' if night else 'bedf9a',detail=True)
    if grove:
        for i,(x,y) in enumerate([(106,49),(192,72),(278,52),(380,61),(466,48)]):
            if night:
                y+=43
            board('Distant trunk',[(x-5,y),(x+7,y),(x+4,118),(x+12,142),
                  (x-11,142),(x-4,120)],232,5,'d3b695',1,True)
            for j in (-1,1,0):
                oval('Orchard canopy',x+j*25,y+abs(j)*10,227+i*.3,34,37-abs(j)*9,2,
                     (('6c968d','75a394','81ae9d') if night else ('a4ce93','aed898','badf97'))[i%3],detail=True)
            # Small lobes at the sunward edges keep the crown readable in a hollow.
            for j in range(4):
                a=.23+j*.83
                u,v=x+38*cos(a),y-20*sin(a)
                oval('Leaf cluster',u,v,219,12+j,10,3,('86b1a4' if night else 'c4e4a3'),j*11,True)
                oval('Leaf tips',u-4,v-2,215,4.3,1.7,1,'a2beb2' if night else 'e1efb4',-23,True)
            line([(x-1,96),(x+1,112)],230,'b38964',1.2)
    box('Grass',-10,134,530,182,239,4,'b4cdb8' if night else 'e2edbd',0,True)
    for i in range(9):
        x=22+i*61
        oval('Low hedge',x,143+5*sin(i),213,39,23+6*cos(i*4),16,'82ae98' if night else 'aed389',detail=True)
    if framed:
        for x,y,s in [(-93,-29,1.72),(396,-17,1.57)]:
            model(town.shade,x,y,s,142)
        for x,y,s in [(39,170,1),(441,167,.76),(13,277,1.4),(472,260,1.2)]:
            greenery(x,y,80,s)
    for i in range(13):
        x=(7+53*i)%499
        y=172+(i*37)%123
        line([(x-3,y-5),(x,y),(x+1,y-6)],206,'94b672',1.65)
        line([(x+4,y),(x+7,y-3)],206,MOSS,1.5)


def fruit(x,y,d):
    for i,col in enumerate(('f6ad56','ed8068','f7c957')):
        xx=x+(i-1)*19
        oval('Apple',xx,y-10,d,11,10,10,col)
        oval('Leaf',xx+4,y-21,d-2,6,2,3,MOSS,-24)
        line([(xx,y-18),(xx+1,y-23),(xx+3,y-25)],d-4,BARK,1.3,'Fruit stem')
        line([(xx-7,y-13),(xx-5,y-15)],d-10,MILK,2)


def stump(x,y,rx,d):
    shade(x,y+3,rx*1.16,7,d+41)
    lathe('Tree stump',x,y,d,[(0,rx,31),(6,rx*.94,30),(25,rx*.86,28),(29,rx*.9,29)],'c98e67')
    oval('Heartwood',x,y-29,d,rx*.86,1,28,HONEY,detail=True)
    for r in (.35,.68):
        line([(x-4+rx*r*cos(i*pi/12),y-29+r*6*sin(i*pi/12)) for i in range(23)],d-31,GRAIN,1.2)
    for i in (-2,-1,0,1,2):
        u=x+i*rx*.32
        line([(u,y-18+sin(i)*4),(u+2,y-11),(u+1,y-4)],d-32,'855d4b',1.4)


def usagi_room(night=False):
    clearing(grove=True,night=night)
    model(town.shade,-37,-92,2.64,177)
    if night:
        # Unroll a flower-trimmed mat beside the folded snack cloth.
        mat(235,221,72,40,'efab79')
        for x in (179,291):
            flower(x,221,125,ROSE,.85)
    else:
        for x,y,rx in ((159,221,34),(215,245,25),(278,235,47),(320,213,24)):
            oval('Filtered light',x,y,181,rx,7,2,'fff0c8',-6,True)
    # A grass clearing with a travelling snack, no fixed house.
    for x,y in [(190,238),(244,244),(288,230),(319,224),(156,231)]:
        line([(x-5,y-6),(x,y+1),(x+3,y-5)],151,MOSS,1.65)
    stump(395,226,56,82)
    fruit(390,196,44)
    shade(110,245,54,8,106)
    # A folded picnic cloth and dorayaki with a visible seam of red bean filling.
    board('Picnic cloth',[(51,228),(130,214),(167,237),(83,251)],98,2,'efaf9c',.7)
    for i in range(5):
        line([(59+i*15,227-i*2.6),(88+i*15,249-i*2.6)],97,MILK,1.5)
    for x,y in [(99,225),(130,235),(85,238)]:
        for j,(radius,pigment) in enumerate(((18,'e7a356'),(16,'874e42'),(19,'edae54'))):
            oval('Dorayaki',x,y-j*5,24-(y-225)-j,radius,4.8,8,pigment,detail=j==1)
        line([(x-9,y-12),(x-2,y-13),(x+4,y-13)],-2,CREAM,1.8)
    greenery(43,247,-42,.95)
    for i in range(5):
        flower(301+i*14,155+7*sin(i),106,IVORY if i%2 else ROSE,.7)


def shisa_room(night=False):
    cottage('ffedce',ROSE,366,False,night)
    lamp(239,43,128,'e78464',night)
    shelf(61,93,117)
    for i in range(3):
        bowls(81+i*38,87,126,3-i)
    # Work apron and tea towel hang below the dishes.
    line([(181,76),(274,76)],140,BARK,4)
    for x in (194,216):
        line([(x,77),(x+3,88)],132,TEAL,4)
    board('Work apron',[(193,84),(220,84),(221,103),(228,128),(186,128),(192,101)],127,5,'7dbbb9',1.2)
    box('Patch pocket',198,104,17,14,123,3,MINT,1)
    line([(199,108),(215,108)],122,IVORY,1)
    box('Towel',235,73,32,39,128,5,IVORY,2)
    for y in (103,107):
        line([(236,y),(265,y)],126,TEAL,1.4)
    mat(209,212,75,39 if night else 22,'e89f78')
    table(372,225,145)
    model(town.spot_shisa,310,136,1.42,12)
    cup(415,181,72,TEAL)
    for i in range(4):
        line([(413+i*2,165),(407+i*5,138-3*sin(i))],74,INK,2.4)
        line([(413+i*2,165),(407+i*5,138-3*sin(i))],72,WOOD,1.2)
    box('Storage bench',54,149,78,50,93,33,'d49666',3)
    for i in range(3):
        box('Bench slat',57+i*24,151,23,45,89,5,WOOD,1.4)
    pot(84,144,69,.8)
    for i in range(3):
        flower(74+i*10,113-4*(i%2),48,ROSE,.71)
    bowls(114,144,74,2)


def kani_room(night=False):
    cottage('fce1de',ROSE,122,False,night)
    # Sort and repair used books at a smaller desk than the market display.
    box('Bookcase',278,21,172,157,147,21,'b98562',3)
    for x in (277,440):
        box('Column',x,22,11,157,114,41,WOOD,2)
    for j,y in enumerate((23,71,119,169)):
        box('Book ledge',275,y,178,8,106,48,HONEY,1.7)
        if j:
            books(290,y-6,125,6 if j==2 else 8)
    for j in range(3):
        town.stack(375+j*3,106-j*8,49,117-j,(MINT,ROSE,LILAC)[j],j-1)
    for x,y,col,h in [(395,39,ROSE,26),(411,44,TEAL,21),(399,137,LEAF,26),(415,130,SKY,33)]:
        board('Book cloth',[(x,y),(x+12,y+1),(x+12,y+h),(x,y+h)],118,11,col,1)
        line([(x+3,y+4),(x+9,y+4)],117,MILK,1.5)
    lamp(213,49,122,ROSE,night)
    table(142,233,147)
    model(town.spot_kani,78,141,1.56,24)
    cup(180,188,65,ROSE)
    for j,c in enumerate((MINT,'e57c86',SUN)):
        line([(177+j*3,171),(173+j*7,143+j*3)],60,c,3)
    for y,col in [(198,SKY),(190,ROSE),(182,LEAF)]:
        town.stack(224,y,42,67,col,1)
    line([(257,182),(257,200),(260,197),(264,200),(264,182)],62,ROSE,2)
    # A little wall-mounted string of page markers.
    line([(194,72),(217,78),(241,79),(264,72)],150,GRAIN,1.4)
    for x,y,col in [(201,74,LEAF),(222,78,ROSE),(243,78,SKY)]:
        board('Ribbon bookmark',[(x,y),(x+10,y),(x+10,y+27),(x+5,y+21),(x,y+27)],142,3,col,.6)
        line([(x+2,y+6),(x+8,y+6)],141,MILK,1.5)
    bedding(365,235,86 if night else 81,39 if night else 21,'e99fac')


def rakko_room(night=False):
    cottage('f5ebdb',SKY,349,True,night)
    mat(302,241 if night else 242,91,40 if night else 28,'aacddc')
    table(118,235,139)
    model(town.spot_rakko,64,135,1.78,31)
    cup(157,190,58,IVORY)
    # Hang a travelling cloak by its fastener; leave the centre clear for resting.
    box('Coat rail',63,41,89,8,152,11,WOOD,2)
    for x in (76,107,139):
        oval('Hook',x,46,146,4,4,4,GRAIN)
    board('Travelling cloak',[(105,47),(127,57),(139,104),(132,109),(114,113),(91,111),
          (75,103),(84,82),(90,60)],133,9,MILK,2)
    for x in (91,110,126):
        line([(106,64),(x,100)],130,'d8cccc',1.65)
    box('Folded collar',85,54,45,13,126,14,IVORY,5)
    oval('Clasp',107,62,119,5,5,4,SKY)
    lamp(245,35,147,TEAL,night)
    box('Café frame',174,47,48,57,161,7,GRAIN,2)
    box('Dessert menu',178,51,40,49,159,3,'fff3d2',1,True)
    board('Café shortcake',[(184,72),(207,67),(211,85),(184,85)],148,4,IVORY,1)
    line([(185,78),(209,77)],146,ROSE,3)
    oval('Berry',198,66,146,5,5,4,'ea7761')
    line([(187,92),(209,92)],146,BARK,1.4)
    pot(436,203,58,1.16)


def kurimanju_room(night=False):
    clearing(framed=False,night=night)
    # Open tea stop, shaded by a light roof and raised above the clearing.
    board('Veranda',[(54,157),(445,157),(530,311),(-20,311)],194,7,'eeca99',1)
    for y in (174,200,231,267):
        line([(54-(y-157)*.49,y),(445+(y-157)*.55,y)],191,GRAIN,1.3)
        line([(67,y+3),(431,y+3)],191,CREAM,1.2)
    for x in (55,429):
        box('Veranda post',x,9,19,160,115,26,WOOD,2)
        line([(x+5,56),(x+6,86),(x+5,151)],113,GRAIN,1.4)
    box('Eave',-5,-6,516,33,105,38,BARK,2)
    box('Eave lip',-4,17,515,12,100,12,WOOD,1)
    for i in range(4):
        box('Split tea curtain',81+48*i,27,46,37+(i%2)*3,98,7,'7bb4a5',2)
        line([(87+48*i,32),(89+48*i,49)],96,'bcdfbe',1.9)
    stump(101,169,33,68)
    table(349,221,163)
    model(town.spot_kurimanju,271,121,1.93,32)
    oval('Tea kettle',401,157,54,23,19,17,'93aca9')
    lathe('Lid',401,141,57,[(0,17,15),(4,17,15),(7,7,7),(11,5,5)],TEAL)
    board('Spout',[(417,151),(437,137),(445,138),(421,166)],55,9,'93aca9',2)
    line([(378,155),(381,124),(385,120),(414,120),(421,124),(425,155)],73,INK,5)
    line([(79,139),(118,131)],31,BARK,3)
    for i,c in enumerate((LEAF,MILK,ROSE)):
        oval('Dango',93+i*11,135-i*2,26,7,7,6,c)
    greenery(24,262,71,1.21)
    greenery(474,243,65,1.07)
    if night:
        # Open the green zabuton across the floorboards, keeping its stitched rim.
        shade(184,239,79,41,128)
        box('Unfolded tea cushion',108,189,152,84,106,24,'adc78e',11)
        box('Quilted linen',115,195,138,71,100,15,'d4dfae',7,True)
        for x in (121,247):
            line([(x,200),(x,229),(x,260)],97,IVORY,2)
        for u in (127,234):
            for v in (204,254):
                line([(u,v),(u+6,v+6)],96,MOSS,1.25)
                line([(u,v+6),(u+6,v)],96,MOSS,1.25)
        return
    shade(184,239,68,16,118)
    box('Seat cushion',119,226,130,22,106,69,'adc78e',8)
    line([(123,237),(160,239),(214,238),(246,236)],105,IVORY,1.6)


def momonga_room(night=False):
    clearing(framed=False,grove=True,night=night)
    # The far hills show through an open hollow behind the leaf mobile.
    for side in (-1,1):
        def side_wall(profile,d,col):
            board('Tree hollow',[(252+side*x,y) for x,y in profile],d,16,col,3)
        side_wall([(-5,-10),(265,-10),(265,222),(104,172),(127,112),(108,68),(56,33),(-5,24)],189,'d29b72')
        side_wall([(-5,-10),(265,-10),(265,222),(137,180),(148,128),(141,75),(94,28),(-5,9)],173,'e6b987')
        for i in range(3):
            x=252+side*(158+i*25)
            line([(x-side*24,10),(x-4,46),(x+8,102),(x,157)],170,'bf875d',2)
            line([(x+7,32),(x+14,64),(x+14,88)],169,CREAM,1.6)
        # A knot and two interrupted arcs follow the grain of the hollow.
        u,v=252+side*190,95 if side>0 else 127
        for r in (6,11):
            line([(u+side*r*cos(i*pi/12),v+1.47*r*sin(i*pi/12)) for i in range(22)],164,
                 'ba835f' if r==6 else 'f1ce98',1.55,'Growth ring')
    oval('Resting nook',252,282,161,337,114,6,'f3dbb5',detail=True)
    model(town.spot_momonga,35,105,2.93,55)
    shelf(366,128,116)
    fruit(419,121,122)
    for x,y,r,col in ((77,47,14,MINT),(113,86,16,SKY),(150,50,12,ROSE)):
        line([(x,-8),(x,y)],143,BARK,1.4)
        oval('Mobile leaf',x,y,132,r*.63,r,3,col,27)
        line([(x-r*.43,y+r*.74),(x+r*.42,y-r*.75)],128,MOSS,1.5)
    greenery(433,227,47,1.55)
    greenery(16,268,41,1.4)
    pad_radius=39 if night else 19
    shade(254,250,92,pad_radius+9,115)
    for i in range(14):
        a=i*pi/7
        oval('Fleece piping',254+74*cos(a),245+(pad_radius-1)*sin(a),97,17,11,10,'decde5')
    oval('Fleece pad',254,243,81,78,pad_radius,12,'fff9f9',detail=True)
    for i in range(28):
        a=pi*(i+.25)/14
        line([(254+72*cos(a+j*.025),243+(pad_radius-3)*sin(a+j*.025)) for j in range(4)],
             74,'d9b9cc',1.1,'Fleece stitch')
    for x,y in ((39,251),(172,218),(359,235),(406,252)):
        scratches(x,y,71,'b3886f',2)

def ramen():
    box('Floor',-18,-10,540,333,277,8,'f8cb95',0,True)
    box('Kitchen',-15,-8,540,209,253,7,'ffebc4',0,True)
    box('Celadon tiles',77,46,337,125,239,8,'cde4df',1,True)
    for i in range(7):
        x=84+i*47
        for y in (48,94,139):
            line([(x,y),(x+.4,y+15),(x,y+39)],236,'a19a89',1.1)
    for y in (47,92,137):
        for x in range(89,395,47):
            line([(x,y),(x+24,y+.5),(x+38,y)],236,'a19a89',1.1)
    for x,y in ((98,71),(162,115),(238,60),(285,126),(346,108),(378,75)):
        scratches(x,y,233,'aba192',3)
    # A ledge above the helper, with refill bowls and a rack of clean towels.
    shelf(234,61,105)
    for i in range(2):
        bowls(258+i*38,55,123,2-i)
    line([(339,64),(391,64)],120,BARK,4)
    box('Clean towel',351,62,30,36,115,5,IVORY,1.8)
    line([(353,90),(379,90)],113,TEAL,2)

    for x in (4,63,403,486):
        box('Kitchen pillar',x,-8,17,211,224,17,BARK,1)
        line([(x+6,7),(x+4,64),(x+7,126)],222,WOOD,1.5)
    box('Entrance',18,32,46,173,234,5,'fff9de',1,True)
    for y in (157,181,201):
        box('Timber rail',17,y,51,5,211,8,WOOD,1)
    greenery(43,151,218,.9)
    for x in (25,45):
        box('Split curtain',x,39,19,53,196,5,'ef8d6b',1.5)
        line([(x+5,43),(x+5,61)],195,'ffc9a2',1.7)
    for y in (88,123,156):
        box('Kitchen shelf',411,y,81,7,145,27,WOOD,2)
        for x in (432,470):
            bowls(x,y-5,159,3 if y==88 else 2)
    box('Side counter',405,158,96,41,121,26,'a4a4a4',2)
    box('Range',75,142,80,54,166,24,'a8a7a4',2)
    board('Vent hood',[(88,6),(139,6),(153,53),(76,53)],170,33,'bbb5a9',2)
    box('Vent lip',74,49,81,7,163,26,'99958e')
    lathe('Stockpot',114,140,142,[(0,21,21),(4,24,24),(36,24,24),(39,26,26),(41,24,24)],'c4ccc8')
    line([(95,108),(95,132)],121,IVORY,3)
    for i in (-1,1):
        box('Handle',108+i*27,111,11,6,139,5,BARK,1)
        x=113+i*7
        line([(x,94),(x+3,88),(x,81),(x+1,76)],136,IVORY,2.6)
    box('Ceiling beam',-10,-3,528,19,130,25,BARK,2)
    for x in (186,372):
        lamp(x,54,80,'f3b453')
    shade(273,244,192,15,113)
    box('Counter plinth',97,165,338,69,83,28,'df9b62',2)
    for i in range(13):
        x=102+i*26
        line([(x,169),(x,230)],82,GRAIN,1.3)
        line([(x+6,180+i%3*4),(x+6,202+i%3*6)],82,WOOD,1.6)
    box('Kick board',97,226,339,9,77,8,'b97a51')
    # y=153 is the back edge of the red pass under the live owner and helper.
    box('Red lacquer pass',90,164,356,12,52,57,'da7167',2)
    line([(98,166),(440,166)],51,'ffc29c',2)
    # Working end of the counter. Tops line up with the live actor clip at y=153.
    line([(114,122),(128,83)],124,INK,5)
    line([(114,122),(128,83)],121,IVORY,2)
    for x,y,col in ((398,155,'cf7055'),(418,155,'969982')):
        lathe('Condiment jar',x,y,72,[(0,7,6),(2,8,7),(15,8,7),(19,5,5)],col)
        box('Jar cap',x-7,y-21,14,4,65,12,HONEY,1)
        box('Paper label',x-6,y-12,12,7,63,3,IVORY,1,True)
        line([(x-3,y-9),(x+3,y-9)],61,BARK,1)
    lathe('Chopstick pot',107,158,67,[(0,9,8),(18,11,9),(20,10,8),(20,8,7),(4,7,6)],'985852')
    for i in range(5):
        p=[(103+i*2,141),(99+i*4,121+4*sin(i))]
        line(p,65,INK,2.4)
        line(p,63,CREAM,1.35)
    for x in (136,243,355,463):
        line([(x,203),(x+(x-252)*.24,300)],239,'d79e72',1.2)
    for y in (220,258,298):
        line([(0,y),(250,y+.8),(504,y)],239,'d79e72',1.3)

    for x,y in ((171,207),(278,207),(384,202)):
        shade(x,y+44,29,6,46)
        for dx in (-1,1):
            a=x+dx*13
            box('Stool leg',a-3,y,7,44,18,8,BARK,1)
        box('Foot rest',x-14,y+30,29,5,21,5,WOOD)
        lathe('Stool',x,y+7,12,[(0,20,16),(3,23,19),(9,23,19),(12,21,17)],'717c92')
    board('Sunbeam',[(9,209),(67,209),(163,302),(70,302)],121,1,'fff0c8',0,True)


def outdoor():
    clearing()
    left=[(128,177),(105,222),(147,252),(75,308)]
    right=[(344,307),(309,250),(383,221),(375,176)]
    board('Footpath',left+right,189,1,'ffebc2',0,True)
    for x,y in ((156,274),(171,281),(259,256),(310,241),(287,276),(212,246)):
        line([(x,y),(x+10,y-2),(x+16,y-2)],176,'edc892',1.6)


    # Soft shoulders on both sides of the approach, outside the live visitor path.
    for x,y,side in [(111,211,-1),(123,237,-1),(116,276,-1),(349,235,1),(332,279,1)]:
        oval('Grass island',x+9*side,y,167,14,4,2,'cedd96',detail=True)
        for j in range(3):
            oval('Grass blade',x+(6+3*j)*side,y-3,165-j,1.55,4.4+j,1.2,
                 (MOSS,'b7d578','91bd72')[j],(j-1)*26,True)
        oval('Worn gravel',x-8*side,y+6,170,3,1.55,1.3,'e7bd8b',detail=True)
    # More distant shapes share the floor colour and stay behind the live visitors.
    for x,y in [(67,175),(99,274),(343,289),(416,242),(369,181),(243,263)]:
        scratches(x,y,175,'b89869',2)
    for x,y in [(102,280),(378,250),(61,193),(448,174)]:
        for i in (-1,0,1):
            oval('Clover',x+i*4,y+abs(i)*3,166,3,3,1,'9cc47b',detail=True)


def labor():
    outdoor()
    shade(252,224,149,14,140)
    model(town.labor,112,8,2)
    model(lambda: town.sack(0,0,0,25),72,228,1.27,40)
    # Mark the blue mends with crossed stitches.
    for x,y,w,d in ((77,210,14,9),(345,202,18,-83),(153,143,14,-62)):
        for i in (2,7,12):
            line([(x+i-1,y-2),(x+i+1,y+2)],d,INK,1.2)
            line([(x+i-1,y+w*.8-2),(x+i+1,y+w*.8+2)],d,INK,1.2)
    for i in (0,1):
        x=296+i*24
        box('Job slip',x,78+5*i,22,34,29,3,IVORY if i else CREAM,1)
        oval('Drawing pin',x+10,79+5*i,26,2,2,1,GRAIN)
        for j in range(3):
            line([(x+4,87+5*i+6*j),(x+17-j*2,87+5*i+6*j)],25,BARK,1.2)
    # Stamp pad and register on the unoccupied right corner.
    box('Register',285,147,44,8,-24,19,'9db9a1',1.5)
    box('Ledger pages',288,148,40,4,-25,4,IVORY,1,True)
    lathe('Ink stamp',319,143,-28,[(0,8,6),(5,8,6),(6,4,4),(13,3,3),(19,6,5)],'bb755b')
    for x in (398,465):
        box('Notice stake',x,188,9,50,62,8,BARK)
    box('Job board',387,167,95,47,50,9,WOOD,2)
    for i,c in enumerate([IVORY,ROSE,MINT,IVORY]):
        x=394+i*22
        box('Posted job',x,176,16,26,43,3,c,1)
        oval('Peg',x+8,177,40,2,2,2,GRAIN)
        for j in (0,1):
            line([(x+4,186+j*6),(x+12-j*3,186+j*6)],41,BARK,1.3)


def pochette():
    outdoor()
    shade(252,225,163,14,141)
    model(town.pochette,90,11,2)
    # Spare pouches on the outside posts, leaving the middle of the stall open.
    for x,col in [(89,'ed9da3'),(413,'a0cbcc')]:
        hook=115 if x<200 else 388
        line([(x-11,157),(hook,109),(x+12,157)],-22,BARK,3.4)
        line([(x-11,157),(hook,109),(x+12,157)],-24,HONEY,1.8)
        box('Shoulder pouch',x-17,151,34,28,-31,13,col,6)
        board('Scalloped flap',[(x-16,153),(x+16,153),(x+13,164),(x,168),(x-13,164)],-35,5,IVORY,1)
        oval('Brass clasp',x,165,-38,3,3,2,SUN)
    for x in (153,346):
        # Tiny thread stitches, close to the folded hems of the sleepwear.
        for j in range(5):
            line([(x-23+j*10,205),(x-19+j*10,205)],-55,'b37f74',1)
    line([(108,70),(250,68),(398,70)],-27,'c79685',1.3)
    pot(62,236,8,1.24)
    for j in range(3):
        flower(50+14*j,187-j%2*9,-10,ROSE if j%2 else IVORY,.84)
    greenery(451,220,5,1.35)


def bookshop_visit():
    outdoor()
    shade(252,217,135,16,141)
    model(town.bookshop_v2,131.6,29,2.8)
    model(town.spot_kani,54,165,1.91)
    # A small sorting crate with paper-wrapped seconds at the end of the bookcase.
    shade(411,220,42,8,74)
    box('Sorting crate',372,174,78,45,23,28,'d69f6f',2)
    books(380,190,12,5)
    for y in (186,203):
        box('Pine slat',369,y,84,14,4,10,HONEY,1.2)
        for x in (375,448):
            oval('Nail head',x,y+7,2,1.5,1.5,1,BARK,detail=True)
    for x,y,col in [(182,133,ROSE),(320,133,MINT)]:
        board('Trailing bookmark',[(x,y),(x+9,y),(x+9,y+20),(x+5,y+16),(x,y+20)],-26,3,col,.6)
    for i in range(5):
        x=170+i*22.4
        line([(x,123),(x+10,123)],-13,'f8e5c0',2)
    board('Book ribbon',[(246,201),(246,219),(251,215),(255,219),(255,201)],-57,2,ROSE,.6)
    greenery(462,238,4,1.1)


def exam_study():
    outdoor()
    model(town.home,73,11,1.17,31)
    table(326,221,190)
    study_guide(304,178,1.08)
    # A specimen and a stack of study cards link the open-air desk to the workbook.
    for j in range(3):
        town.stack(353+j*2,168-j*7,38,39-j,(LEAF,ROSE,SKY)[j],j-1)
    for x in (365,370):
        line([(x,151),(x+4,174)],33,CREAM,1.6)
    pot(62,212,14,1.05)
    greenery(454,228,3,1.04)
    for j,(x,y) in enumerate(((115,224),(142,229),(126,246))):
        line([(x,y),(x+3,y-15)],47,MOSS,1.9)
        oval('Pressed leaf',x-3,y-6,43,6,3,2,LEAF,21)
        flower(x+3,y-15,40,(IVORY,SUN,ROSE)[j],.75)

def provenance(rooms):
    def sha(path):
        return hashlib.sha256(path.read_bytes()).hexdigest()
    originals = ['village_interiors_20261103b/'+name+'.png'
                 for name in ('chiikawa_room','hachiware_cave_room','hut_room')]
    originals.append('ramen_counter_room_20261128/room.png')
    originals.extend('village_facades_v2/rooms/'+key+'.svg'
                     for key in ('labor','pochette','bookshop_visit','exam_study'))
    model='art/environment/interiors/rooms.blend'
    paths = ['art/environment/buildings/build.py','art/environment/interiors/rooms.py']
    record = {
        'generator':'tools/asset_pipeline/build_v2_shop_views.mjs',
        'model':model,
        'approval':'local_candidate',
        'distribution_allowed':False,
        'inputs':{key:sha(assets/key) for key in originals},
        'source_hashes':{p:sha(args.repo/p) for p in paths+[model]},
        'density':args.density,
        'sprites':[{'path':f'res://assets/candidates/v2_interior_models/{key}.png',
                    'sha256':sha(out/(key+'.png'))} for key in rooms],
        'method':'13 settings plus eight nighttime lighting variants in editable orthographic Blender scenes. Existing V2 images inform placement only. Stalls use the outdoor mesh builders. Staff, residents and the clock use live overlays.',
        'staging':'The domed room and cave use TV and licensed prop references in original layouts. Six further rest areas and the outdoor study desk are invented V2 settings, not established residences. Bedroom lighting at night is a V2 interpretation. No external artwork is embedded.',
        'visual_references':{
            'https://www.anime-chiikawa.jp/images/episodes/349.jpg':'Low pink round table, green pencil, two open books and curved floor line indoors.',
            'https://www.anime-chiikawa.jp/images/episodes/159.jpg':'Pale fractured cave and green cup.',
            'https://mezamashi.media/articles/-/6724':'Broadcaster synopsis places the ribbon vase in the cave.',
            'https://www.anime-chiikawa.jp/images/episodes/017.jpg':'Pale rock and fine irregular fissures.',
            'https://www.anime-chiikawa.jp/images/episodes/057.jpg':'Study book and four-pane window.',
            'https://www.anime-chiikawa.jp/images/episodes/064.jpg':'Patched drawstring sacks of grass.',
            'https://www.anime-chiikawa.jp/images/episodes/125.jpg':'Pale tiles behind a red pass.',
            'https://www.anime-chiikawa.jp/images/episodes/127.jpg':'Light canvas canopy and poles.',
            "https://www.anime-chiikawa.jp/images/episodes/128.jpg":"Pink and blue hoods with distinct ear shapes.",
            'https://www.anime-chiikawa.jp/images/episodes/338.jpg':'Dango and tree stump in a clearing, used for the tea stop.',
            'https://www.segatoys.co.jp/brand/chiikawahouse/chiikawaouchi/':'Licensed product reference for the arched entry, four-pane window, futon, shoulder pouch and key.',
            'https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/':'Licensed product reference for guitar, carton, green rush mat, folded quilt, camera, chest and blue vase ribbon.',
            'https://www.segatoys.co.jp/brand/chiikawahouse/hachiwareouchi/images/mv/goods_pc.webp':'Two pink flowers on the shelf, dark camera on the two-drawer chest. Their positions, light and material details are V2 staging.'
        }
    }
    (out/'SOURCE.json').write_text(json.dumps(record,indent=2)+'\n')

def render(rooms):
    if not bpy.app.background:
        raise RuntimeError('Use a separate background Blender process')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.context.preferences.filepaths.file_preview_type = 'NONE'
    empty = bpy.context.scene
    for key in args.only or rooms:
        town.SIZES[key]=(504,300)
        town.scene_for(key)
        town.scene.view_layers[0].freestyle_settings.linesets[0].linestyle.thickness = args.density*1.62
        rooms[key]()
        bpy.ops.render.render(write_still=True,scene=town.scene.name)
        town.scene.render.filepath = f"//../../../godot/assets/candidates/v2_interior_models/{key}.png"
        print("Rendered",key,flush=True)
    bpy.data.scenes.remove(empty)
    if not args.only:
        bpy.context.window.scene=bpy.data.scenes['chiikawa_room']
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.region_3d.view_perspective='CAMERA'
        bpy.ops.wm.save_as_mainfile(filepath=str(base/'rooms.blend'),compress=True,relative_remap=False)
        provenance(rooms)

rooms = {name:globals()[name] for name in """chiikawa_room hachiware_room usagi_room shisa_room kani_room
    rakko_room kurimanju_room momonga_room ramen labor pochette bookshop_visit exam_study""".split()}
for key,draw in list(rooms.items()):
    if key.endswith('_room'):
        rooms[key+'_night'] = lambda draw=draw: draw(night=True)
render(rooms)
