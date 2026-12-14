"""Four forest encounters. Profiles and colors follow the V2 sprite.png files."""

from math import cos, sin, tau, sqrt

from forms import INK, group, oval, panel, pose, stroke, sweep


IVORY = "fff8ef"
WHITE = "fffdfb"
SIDES = (-1, 1)


def dekatsuyo():
    yellow = "fff584"
    mane = group("Mane · weight shift", 160, 260, 0)
    oval("Saffron coat", 160, 178, 0, 137, 119, 95, yellow, parent=mane, ink=4)
    # The locks curl back into the dome. The roots lie on its front surface.
    for i in range(34):
        a = tau * i / 34
        pts = []
        for r, angle in [(0.993, a), (0.954, a - .087), (.887 + .025 * cos(i * 3), a - .127)]:
            pts.append((160 + 137 * r * cos(angle), 178 + 119 * r * sin(angle),
                        -95 * sqrt(1 - r * r) - .4))
        stroke("Combed outer lock", pts, width=3.6, parent=mane)
    for x, y, rotation, n in [(109, 105, -.5, 4), (192, 126, .5, 3),
                               (228, 155, 1.0, 4), (76, 184, -1.3, 3),
                               (83, 148, -.55, 3), (247, 212, 1.45, 2)]:
        for i in range(n):
            a = rotation + (i - (n - 1) / 2) * .22
            cx, cy = x + (i - (n - 1) / 2) * 9 * cos(rotation), y + (i - (n - 1) / 2) * 9 * sin(rotation)
            pts = []
            for side in (-1, 0, 1):
                u = cx + side * 6 * sin(a) + side ** 2
                v = cy - side * 6 * cos(a)
                pts.append((u, v, -95 * sqrt(max(0, 1 - ((u-160)/137)**2 - ((v-178)/119)**2)) - 1))
            stroke("Undercoat curl", pts, width=3, parent=mane)

    face = group("Lion · sniff", 154, 220, -89, mane)
    sweep("Cream ruff", [(154,171,-86,1,1), (154,173,-86,32,17), (154,184,-86,52,31),
                         (154,199,-86,61,39), (154,215,-86,64,42), (154,226,-86,73,40),
                         (154,244,-86,71,33), (154,257,-86,59,24), (154,262,-86,43,20),
                         (154,271,-86,32,14), (154,276,-86,17,8), (154,277,-86,1,1)],
          WHITE, parent=face, ink=4)
    for s in SIDES:
        base = 153 + s * 31
        sweep("Curving horn", [(base,177,-107,11,11), (base,167,-108,11.4,11.4),
                               (base,154,-107,8,8), (base+s*3,146,-106,5,5),
                               (base+s*10,141,-105,1,1)], WHITE, parent=face)
        for y, w, offset in [(171,10,0), (161,9,0), (152,7,1)]:
            x = base + s * offset
            stroke("Horn ring", [(x-w, y-2*s, -112), (x,y+2,-120), (x+w,y+2*s,-112)],
                   width=2.8, parent=face)
        x = 154 + s * 29
        for dx, dy, radius in [(-7,0,4.2), (0,-3,5.6), (7,0,4.2)]:
            oval("Cloud brow", x+dx, 198+dy, -126, radius, radius, 5, WHITE, parent=face, ink=2.4)
        oval("Chestnut eye", x, 214, -125, 10.8, 14, 7, "44231e", parent=face, ink=0)
        stroke("Reflected warm light", [(x-4,204,-130), (x-6,213,-131.5), (x-4,222,-130.5)],
               "d99d9d", 1.8, parent=face)
        oval("Eye glint", x-2.4, 206, -131, 1.9, 1.9, .9, WHITE, parent=face, ink=0)
    panel("Toothy grin", [(115,236),(124,240),(144,241),(154,237),(165,240),(181,239),(195,232),
                          (191,246),(183,255),(169,257),(138,257),(128,254),(122,248)],
          -130, 11, "44231e", bevel=2, parent=face, ink=1.6)
    for i in range(5):
        x = 128 + i * 13
        y = 241 - (3 if i == 2 else 0)
        panel("Upper tooth", [(x-4.7,y),(x+4.7,y),(x,y+5.4)], -132, 3, WHITE, bevel=.5, parent=face, ink=0)
    for i in range(4):
        x = 134 + i * 13
        panel("Lower tooth", [(x-4.8,254),(x,248),(x+4.8,254)], -132, 3, WHITE, bevel=.5, parent=face, ink=0)
    panel("Rose nose", [(137,224),(149,225),(154,226),(166,224),(171,225),(170,231),
                        (164,233),(154,238),(144,233),(137,230)],
          -136, 10, "c79089", bevel=2, parent=face, ink=2.7)
    stroke("Chin", [(146,264,-110),(154,265,-110),(163,264,-110)], width=2.6, parent=face)
    legs = []
    for s in SIDES:
        x = 160 + s * 94
        leg = group("Three-toed leg", x, 259, -62)
        stroke("Shin", [(x-5*s,259,-64),(x+5*s,268,-64),(x,293,-57)], width=6.5, parent=leg)
        for toe in (-1,0,1):
            stroke("Toe", [(x,292,-57),(x+6*toe,295,-62),(x+9*toe,301-4*abs(toe),-64)], width=6, parent=leg)
        legs.append(leg)
    for i in range(8):
        phase = tau * i / 8
        pose(mane, i+1, dx=4*sin(phase), dy=-4*abs(sin(phase)), tilt=1.6*sin(phase))
        pose(face, i+1, dd=-16, dy=2*sin(phase*2), tilt=-4*sin(phase-.5), yaw=5*sin(phase-.5))
        for s, leg in zip(SIDES, legs):
            step = max(0, s * sin(phase))
            pose(leg, i+1, dy=-9*step, tilt=10*step*s)


def mask():
    crimson, feather, gold = "ee405f", "f5e8de", "ffcd44"
    cx = 141
    oval("Lion rump", 188, 237, 24, 47, 48, 40, gold)
    oval("Lion back", 147, 239, 15, 79, 45, 57, gold)
    tail = group("Ribbon tail", 215, 209, 21)
    sweep("Tail · turquoise", [(210,209,21,2,2),(221,201,21,5,5),(236,195,24,5,5),
                              (248,201,29,4.8,5),(249,226,26,4,4),(258,238,23,3,3),
                              (257,247,22,.5,.5)], "60bce2", parent=tail)
    fan = group("Plume fan", 168, 179, 25)
    for i, (x,y) in enumerate([(130,110),(144,96),(164,101),(235,97),(248,112),(265,120),(266,139)]):
        x0, y0 = 144 + 7*i, 184 + 3*i
        d = 40-i*4
        sweep("Tapered plume", [(x0,y0,d,2,2), (x0*.7+x*.3,y0*.7+y*.3,d,8,7),
                                (x0*.3+x*.7,y0*.3+y*.7,d,10,9),
                                (x0*.1+x*.9,y0*.1+y*.9,d,6,5), (x,y,d,.5,.5)],
              feather, parent=fan, ink=2.6)
        for f in (.6, .72):
            u, v = x0*(1-f)+x*f, y0*(1-f)+y*f
            stroke("Plume barb", [(u-6,v-3,d-8),(u,v,d-10),(u+5,v+5,d-8)], "ad8d82", 1.2, fan)
    head = group("Festival mask", cx, 204, -35)
    oval("Scarlet mask", cx, 193, -35, 74, 45, 33, crimson, parent=head, ink=4)
    jaw = group("Carved jaw", cx, 209, -62, head)
    for s in SIDES:
        leg = group("Front paw", cx+s*59, 263, 16)
        x = cx+s*59
        sweep("Ankle", [(x,242,16,6,5),(x,253,16,17,15),(x,276,16,13,12),
                        (x,291,16,8,8),(x,295,16,1,1)], gold, parent=leg)
        for toe in range(-1,2):
            u = x+toe*6
            sweep("Gold toe", [(u,283,13,2,2),(u,289,13,5.4,6),(u+toe*3,301-3*abs(toe),12,.7,.7)],
                  gold, parent=leg, ink=2.4)
        ear = group("Upright ear", cx+44*s, 163, -33, head)
        x = cx+46*s
        sweep("Outer ear", [(x,34,-28,.5,.5),(x,44,-30,8,7),(x,73,-31,17,13),
                            (x,112,-31,19,16),(x,142,-32,15,13),(x,170,-34,6,6)],
              crimson, parent=ear, ink=4)
        sweep("Lacquer inlay", [(x,70,-47,.5,.5),(x,90,-50,5,5),(x,110,-51,6,6),
                                 (x,130,-50,4,5),(x,149,-47,.6,.6)], WHITE, parent=ear, ink=2.4)
        for x0, y0, w, h in [(68,196,14,23),(68,236,16,24),(48,268,14,19)]:
            for layer in range(3):
                oval("Ivory curl", cx+s*(x0-6*layer), y0-sin(layer)*3, -22-12*layer,
                     w,h,12, IVORY, tilt=17*s, parent=head, ink=2.2)
        x = cx + s * 50
        oval("Porcelain eye", x, 189, -67, 16.3, 16.3, 10, WHITE, parent=head)
        oval("Wood pupil", x, 189, -76, 10, 10.5, 4, "41251d", parent=head, ink=0)
        oval("Pinpoint", x+2, 185, -80, 2.2, 2.2, 1, WHITE, parent=head, ink=0)
        for i in range(8):
            phase = tau * i / 8
            step = max(0, s * sin(phase))
            pose(ear, i+1, tilt=s*5*abs(sin(phase)))
            pose(leg, i+1, dy=-7*step, tilt=-8*s*step)
    for i in range(-1,2):
        x = cx+i*23
        panel("Brow crest", [(x-9,151),(x,134+4*(i==0)),(x+10,151)], -52, 18, IVORY, parent=head)
        oval("Round crest", x,155,-58,11.5,10.5,10, IVORY, parent=head, ink=2.5)
        spiral = []
        for j in range(19):
            t = j/18
            r = 1+t*9.5
            spiral.append((x + r*cos(t*tau*1.15),155 + r*sin(t*tau*1.15),-69+t*t*6))
        stroke("Crest spiral", spiral, width=2.6, parent=head)
    outline = [(cx-60,211),(cx-47,208),(cx-28,219),(cx,215),(cx+28,219),
               (cx+47,208),(cx+60,211),(cx+52,234),(cx+36,268),(cx+26,279),
               (cx+13,284),(cx-13,284),(cx-26,279),(cx-36,268),(cx-52,234)]
    panel("Open maw", outline, -69, 28, "43221b", bevel=4, parent=jaw, ink=3)
    stroke("Carved chin", [(cx-55,228,-71),(cx-48,244,-71),(cx-32,277,-72),
                           (cx,286,-72),(cx+32,277,-72),(cx+48,244,-71),(cx+55,228,-71)],
           IVORY, 9, jaw, ink=2.5)
    panel("Notched tongue", [(cx-20,267),(cx-17,259),(cx-12,255),(cx-5,254),(cx,269),
                             (cx+5,254),(cx+12,255),(cx+17,259),(cx+20,267),
                             (cx+12,273),(cx-12,273)], -71, 4, IVORY, bevel=1.6, parent=jaw, ink=1.5)
    for i in range(-2,3):
        x, y = cx+11*i, 279 - 1.3*i**2
        panel("Lower fang", [(x-4.8,y),(x,y-13+abs(i)*2),(x+4.8,y)], -74, 7,
              WHITE, bevel=.7, parent=jaw, ink=.65)
    for i in range(-4,5):
        x, y = cx+9*i, 224 - .33*i**2
        panel("Upper fang", [(x-4,y-4),(x,y+10-abs(i%2)*4),(x+4,y-4)], -75, 8,
              WHITE, bevel=.7, parent=head, ink=.7)
    for s in SIDES:
        x = cx+51*s
        sweep("Side tusk", [(x,209,-73,1,1),(x,214,-74,6,6),(x,224,-74,5.6,5),
                            (x+s*2,238,-72,.5,.5)], WHITE, parent=head, ink=1.8)
    stroke("Top lip", [(cx-63,228,-73),(cx-52,207,-73),(cx-27,221,-75),
                        (cx,215,-75),(cx+27,221,-75),(cx+52,207,-73),(cx+63,228,-73)],
           IVORY, 7.4, head, ink=2.5)
    oval("Nose bridge", cx, 202,-66,16,10,9, crimson, parent=head, ink=2.2)
    for s in SIDES:
        oval("Nostril", cx+19*s,208,-74,3.1,3.1,2,INK,parent=head,ink=0)
    for i, call in enumerate([0,.2,.5,1,.8,.4,.1,0]):
        phase = tau * i / 8
        pose(head, i+1, dy=-3*abs(sin(phase)), tilt=2*sin(phase), yaw=3*sin(phase))
        pose(jaw, i+1, sy=1-.26*call, pitch=8*call)
        pose(tail, i+1, tilt=-19*sin(phase))
        pose(fan, i+1, tilt=-8*call)


def ode():
    lemon = "fff69b"
    body = group("Big stride", 160, 251, 0)
    sweep("Lemon pear", [(160,31,0,1,1),(160,34,0,23,19),(160,48,0,51,44),
                         (160,72,0,70,62),(160,101,0,78,73),(160,125,0,77,73),
                         (160,147,0,72,69),(160,174,0,78,68),(160,204,0,90,74),
                         (160,231,0,87,66),(160,250,0,70,49),(160,262,0,47,36),
                         (160,267,0,22,17),(160,268,0,1,1)],
          lemon, parent=body, ink=5)
    face = group("Look round", 160, 112, -71, body)
    oval("Round muzzle", 162, 134, -75, 20, 24.5, 13, "ffd29f", parent=face, ink=4)
    oval("Little mouth", 163, 134, -88, 3, 4.5, 1.2, INK, parent=face, ink=0)
    oval("Cyclops eye", 161, 87, -83, 24, 23.5, 17, WHITE, parent=face, ink=4.3)
    pupil = oval("Searching pupil", 161, 82, -100, 3.8, 3.8, 1.8, INK, parent=face, ink=0)
    for s in SIDES:
        x = 160 + s * 36
        leg = group("Short leg", x, 246, 0)
        sweep("Stocky calf", [(x,223,0,3,3),(x,245,0,20,22),(x,276,0,18,19),
                              (x,291,0,17,17),(x,298,0,3,4)], lemon, parent=leg, ink=4)
        oval("Wide foot", x+4*s, 291, -7, 24, 10, 24, lemon, parent=leg, ink=4)
        arm = group("Beckon", 160+70*s, 156, -30, body)
        oval("Rounded shoulder", 160+77*s, 181, -23, 34, 39, 33, lemon, parent=arm, ink=4)
        sweep("Bent forearm", [(160+97*s,179,-39,3,3),(160+82*s,188,-47,18,23),
                                (160+64*s,194,-66,19,19),(160+47*s,194,-78,17,17),
                                (160+31*s,190,-81,12,12),(160+25*s,189,-80,1,1)],
              lemon, parent=arm, ink=4)
        oval("Knuckle", 160+27*s, 185, -84, 17, 20, 17, lemon, parent=arm, ink=3)
        oval("Thumb", 160+14*s, 180, -91, 11, 13, 10, lemon, tilt=-25*s, parent=arm, ink=3)
        stroke("Thumb crease", [(160+13*s,185,-102),(160+18*s,188,-101),(160+23*s,186,-101)],
               width=3.6, parent=arm)
        for i, gather in enumerate([0, .3, .8, 1, .85, .25, 0, -.12]):
            phase = tau * i / 8
            step = max(0, s * sin(phase))
            pose(leg, i+1, dx=s*4*step, dy=-7*step, tilt=-s*6*step)
            pose(arm, i+1, dx=6*s*gather, dy=-2*gather, tilt=s*10*gather)
    for i, gaze in enumerate([0, -.3, -.9, -1, -.85, -.35, .2, .15]):
        phase = tau * i / 8
        pose(body, i+1, dx=4*sin(phase), dy=-3*abs(sin(phase)), tilt=1.6*sin(phase))
        pose(face, i+1, dx=4*gaze, dy=-2*gaze, dd=-8, yaw=5*gaze)
        pose(pupil, i+1, dx=8*gaze, dy=-7*gaze)


def goblin():
    from forms import surface, xyz

    mint = "caf2a2"
    bounce = group("Skipping", 160, 240, 0)
    # A folded, closed skirt with a saw-tooth hem in front and back.
    rings = []
    count = 40
    for radius, y, teeth in [(59,189,0),(78,220,0),(96,263,12),(91,263,12),(57,191,0)]:
        ring = []
        for j in range(count):
            a = tau * j / count
            r = radius + (j % 2)*2
            ring.append((160 + r*sin(a), y+teeth*(j%2)+9*cos(a), -r*.82*cos(a)))
        rings.append(ring)
    faces = []
    for k in range(len(rings)):
        start, end = k * count, (k+1) % len(rings) * count
        for j in range(count):
            n = (j+1) % count
            faces.append((start+j, start+n, end+n, end+j))
    surface("Folded hide", [p for ring in rings for p in ring], faces, xyz(160,238,0),
            "edbd90", bounce, 4)
    for a in (-.60, .31, .96):
        for j in range(3):
            angle = a + j*.08
            u, d = 160+93*sin(angle), -78*cos(angle)
            y = 254+3*j-9*abs(a)
            stroke("Leather stitch", [(u,y,d),(u+2*sin(angle),y+5,d-1)],
                   width=3, parent=bounce)
    head = group("Watch the trail", 158, 200, -9, bounce)
    oval("Green puff", 160, 151, -9, 107, 98, 90, mint, parent=head, ink=5)
    sweep("Little crown", [(169,35,-9,1,1),(169,38,-9,7,8),(169,45,-9,12,13),
                           (169,58,-9,17,18),(169,65,-9,9,9)], mint, parent=head, ink=4)
    for s in SIDES:
        leg = group("Tiny foot", 160+39*s, 265, 2)
        oval("Bean foot", 160+39*s, 280, 2, 13, 20, 16, mint, parent=leg, ink=4)
        arm = group("Wave", 160+98*s, 157, -21, head)
        oval("Bean arm", 160+111*s, 161+3*s, -21, 24, 14, 17, mint, tilt=-s*24, parent=arm, ink=4)
        x = 144 + s*31
        eyelid = group("Blink", x, 118+s*2, -94, head)
        oval("Bright eye", x, 118+s*2, -94, 12.7, 13.1, 6.5, "42251e", parent=eyelid, ink=0)
        oval("Eye highlight", x-1, 113+s*2, -100, 4, 3.9, 2, WHITE, parent=eyelid, ink=0)
        oval("Eye shimmer", x-.5, 124+s*2, -100, 3.3, 1.7, 1, WHITE, parent=eyelid, ink=0)
        cx, cy = 144 + s*59, 143+2*s
        x_depth = -9 - 90*sqrt(1-((cx-160)/107)**2)
        cheek = group("Round blush", cx, cy, x_depth, head)
        oval("Blush", cx, cy, x_depth, 23, 15, 4, "ffadb2", parent=cheek, ink=0)
        for j in (-1,0,1):
            u = cx+j*9
            stroke("Blush hatch", [(u-2,cy+4,x_depth-4),(u+2,cy-4,x_depth-4)],
                   width=3.2, parent=cheek)
        for i, wave in enumerate([0, -.12, .4, 1, .5, .94, .5, .1]):
            phase = tau * i / 8
            step = max(0, s * sin(phase))
            pose(leg, i+1, dy=-9*step, tilt=s*12*step)
            pose(arm, i+1, tilt=(-48 if s>0 else 18)*wave, dy=-3*wave)
            pose(eyelid, i+1, sy=.18 if i == 5 else 1)
            pose(cheek, i+1, yaw=24 if s>0 else -43)
    stroke("Mouse smile", [(129,142,-99),(136,146,-101),(143,142,-101),
                           (144,135,-101),(146,142,-101),(153,146,-101),(160,142,-101)],
           width=6, parent=head)
    stroke("Chin line", [(141,155,-101),(144,156,-101),(147,155,-101)], width=4.4, parent=head)
    for i in range(8):
        phase = tau * i / 8
        pose(bounce, i+1, dx=3*sin(phase), dy=-4*abs(sin(phase)), tilt=1.6*sin(phase))
        pose(head, i+1, dd=-71, tilt=-3*sin(phase), yaw=3*sin(phase))
