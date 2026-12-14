"""Greeting adapted from V2's tv_encounter_yamanba_v2/sprite.png."""

from forms import INK, group, oval, panel, pose, stroke, sweep


def yamanba():
    hair, skin = "fffafa", "ffe2b4"
    sage, cream, gold = "a4b28b", "fff3df", "eec980"
    torso = group("Greeting · bow", 160, 198, 0)
    head = group("Nod", 160, 133, -12, torso)
    oval("White mantle", 160, 102, 21, 69, 68, 36, hair, parent=head)
    for s in (-1,1):
        # Flowing side locks recede behind the shoulders.
        for x,y,w,h in [(66,107,13,40),(60,127,11,35),(56,143,9,30)]:
            sweep("Turned lock", [(160+s*(x-10),y-9,16,4,4),(160+s*(x-9),y,16,w,15),
                                  (160+s*x,y+h*.58,16,w-2,10),(160+s*(x+3),y+h*.85,16,5,5),
                                  (160+s*(x+10),y+h,16,.5,.5)], hair, parent=head, ink=2.5)
        for x,y in [(65,101),(70,128),(60,136),(57,150)]:
            stroke("Silver strand", [(160+s*x,y,-3),(160+s*(x-4),y+7,-3)], width=1.4, parent=head)
        for x,y in [(63,85),(62,111)]:
            sweep("Flyaway", [(160+s*47,y-32,5,1,1),(160+s*51,y-22,5,13,13),
                               (160+s*x,y-8,4,10,12),(160+s*(x+10),y-6,4,6,7),
                               (160+s*(x+15),y-8,4,.5,.5)], hair, parent=head, ink=2.5)

    sweep("Smile lines", [(160,53,-13,1,1),(160,54,-13,18,16),(160,63,-13,34,24),
                           (160,85,-13,47,31),(160,105,-13,49,34),(160,121,-13,43,29),
                           (160,132,-13,27,20),(160,135,-13,10,10),(160,135.5,-13,1,1)],
          skin, parent=head)
    for s in (-1,1):
        sweep("Centre part", [(160,49,-15,12,13),(160+16*s,45,-15,12,17),
                              (160+33*s,52,-15,12,15),(160+48*s,64,-14,10,13),
                              (160+60*s,74,-13,7,9),(160+72*s,74,-13,.5,.5)],
              hair, parent=head, ink=2.5)
        for y in [43,49]:
            stroke("Hair parting", [(160+5*s,y,-32),(160+11*s,y-1.5,-33),(160+16*s,y,-33)],
                   width=1.4, parent=head)
        x = 160+17*s
        oval("Happy eye",x,90,-44,7,7,4,hair,parent=head,ink=2)
        stroke("Closed lid",[(x-7,92,-48),(x,89,-49),(x+7,92,-48)],width=1.8,parent=head)
        sweep("White brow", [(x-6*s,77,-43,1,1),(x-2*s,78,-44,5,4),
                             (x+6*s,81,-44,4,4),(x+14*s,81,-44,.5,.5)], hair, parent=head,ink=1.8)
        for k in [0,5]:
            x = 160+(31+k)*s
            stroke("Laugh crease",[(x,101,-43),(x+s*3,106,-43),(x+s*2,111,-43)],
                   width=1.45,parent=head)
    oval("Laugh",160,114,-47,28,9.6,4,"603329",parent=head,ink=2)
    for s in (-1,1):
        oval("Tongue",160+s*6,118,-51,7,4.5,2.4,"f49b96",parent=head,ink=0)
        oval("Tooth",160+s*17,118,-51,3.2,4.3,2.3,hair,parent=head,ink=1.1)
    sweep("Hooked nose",[(160,95,-45,4,3),(160,101,-49,6,7),
                          (160,111,-54,3.7,5),(160,114,-54,.6,.6)], skin, parent=head,ink=1.8)
    stroke("Chin",[(153,129,-39),(160,130,-39),(167,129,-39)],width=1.7,parent=head)

    sweep("Sage skirt", [(160,181,0,28,24),(160,218,0,35,28),(160,255,0,40,34),
                          (160,272,0,40,35),(160,277,0,26,25),(160,278,0,1,1)], sage)
    oval("Linen hem",160,277,0,36,6,32,cream,ink=2.5)
    sweep("Overlapping robe",[(160,118,0,13,12),(160,134,0,34,26),(160,155,0,38,31),
                               (160,186,0,35,29),(160,223,0,40,36),(160,233,0,29,26),
                               (160,236,0,1,1)],sage,parent=torso)
    panel("Collar",[(141,130),(179,130),(160,155)],-34,12,cream,parent=torso,ink=2)
    stroke("Wrap",[(178,135,-36),(161,156,-36),(146,181,-36)],width=1.7,parent=torso)
    stroke("Tie",[(129,176,-31),(160,180,-37),(191,176,-31)],cream,3.2,torso,ink=1.7)
    oval("Gold clasp",160,180,-39,3,3,3,gold,parent=torso,ink=1.4)
    for s in (-1,1):
        x = 160+s*16
        oval("Sandal",x,297,0,14,5,18,gold,ink=2)
        oval("Sock",x,290,-2,12,8,15,hair,ink=2)
        stroke("Sandal band",[(x-11,289,-16),(x,295,-18),(x+11,289,-16)],gold,2,ink=1.4)
        x = 160+s*25
        stroke("Skirt pleat",[(x,225,-27),(x+s*1.5,252,-29),(x+s*2,276,-26)],width=1.6)
        arm = group("Join hands",160+32*s,146,-19,torso)
        sweep("Sleeve",[(160+32*s,134,-10,1,1),(160+34*s,144,-11,11,13),
                         (160+36*s,170,-15,16,16),(160+35*s,196,-17,17,15),
                         (160+37*s,219,-16,10,10),(160+39*s,231,-16,1,1)],
              sage,parent=arm,ink=2.5)
        panel("Cuff",[(160+s*x,y) for x,y in [(46,165),(13,194),(30,214),(43,222),(49,187)]],
              -37,15,sage,bevel=4,parent=arm,ink=2)
        stroke("Sleeve crease", [(160+44*s,166,-40),(160+40*s,173,-40),
                                 (160+17*s,195,-40)], width=1.85, parent=arm)
        for k in range(3):
            x = 160+s*(39+k*3)
            stroke("Stitch", [(x,187+2*k,-39),(x-1.2*s,190+2*k,-39)], width=1.2, parent=arm)
        d = -46+s*6
        oval("Palm",160+s*12,205,d,12,7.5,8,skin,tilt=-s*20,parent=arm,ink=2)
        for k in range(3):
            u = 160+s*(3+2*k)
            stroke("Finger",[(u+4*s,203+3*k,d-7),(u,205+3*k,d-8),(u-2*s,207+3*k,d-7)],
                   width=1.3,parent=arm)
        for i,gather in enumerate([0,.38,.9,1,1,1,.75,.2]):
            pose(arm,i+1,dx=s*(6-7*gather),dy=-7*gather,tilt=s*2*gather)
    for i,bow in enumerate([0,.08,.36,.88,1,.81,.31,.04]):
        pose(torso,i+1,pitch=7*bow,dy=1*bow)
        pose(head,i+1,pitch=13*bow,dy=2*bow,dd=-25)
