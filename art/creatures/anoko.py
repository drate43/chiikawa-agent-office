"""Anoko, alert with one forepaw raised. Proportions follow the V2 encounter drawing."""
from math import cos, pi, sin, sqrt

from forms import group, lathe, oval, pose, stroke, surface, sweep, xyz


FUR, COAT, PEACH, SEAFOAM = "fffafa", "f1dfd7", "f4c09e", "8bb4a9"


def plume():
    tail = group("Tail · root", 237, 165, 57)
    # The pale, ridged underside peeks out from behind the rising green plume.
    sweep("Tail · belly", [
        (224, 185, 69, 1, 1), (236, 172, 69, 13, 14), (260, 152, 69, 19, 18),
        (272, 128, 69, 21, 19), (274, 100, 69, 19, 17), (269, 76, 69, 14, 13),
        (258, 59, 69, 7, 7), (248, 50, 69, 1, 1),
    ], FUR, parent=tail)
    for start, end in [((248, 146), (270, 167)), ((260, 126), (284, 150)),
                       ((268, 109), (292, 129)), ((268, 89), (293, 110)),
                       ((263, 70), (289, 90))]:
        x, y = start
        stroke("Tail · fold", [(x, y, 49), (x+14, y+8, 48), (*end, 57)],
               width=2.7, parent=tail)
    sweep("Tail · crest", [
        (219, 174, 46, 1, 1), (232, 159, 46, 16, 16), (248, 137, 46, 26, 26),
        (254, 108, 46, 27, 27), (247, 82, 46, 25, 24), (243, 62, 46, 19, 18),
        (247, 46, 46, 13, 12), (255, 32, 46, 7, 7), (264, 24, 46, 1.2, 1.2),
    ], SEAFOAM, parent=tail, ink=3.6)
    return tail


def paw(label, x, y, d, shoulder, bend, fur):
    limb = group(label + " · shoulder", *shoulder)
    sx, sy, sd = shoulder
    bx, by = bend
    sweep(label + " · hock", [
        (sx, sy-10, sd, 2, 2), (sx, sy, sd, 17, 16), (bx, by, d, 21, 19),
        (x+9, y-20, d, 18, 17), (x+3, y-11, d, 16, 14), (x, y-5, d, 1, 1),
    ], fur, parent=limb)
    for i in (-1, 0, 1):
        tx, ty = x+12*i, y-2+2*i
        td = d-14+3*abs(i)
        sweep(label + " · claw", [
            (tx+5, ty-15, td, 1, 1), (tx+4, ty-12, td, 5.2, 5.4),
            (tx+1, ty-7, td-1, 5.4, 5.6), (tx-4, ty-1, td-2, .6, .6),
        ], PEACH, parent=limb, ink=2.1)
        stroke(label + " · claw crease", [(tx-1, ty-10, td-6), (tx+3, ty-9, td-7),
                                          (tx+6, ty-6, td-6)], width=1.65, parent=limb)
    return limb


def eye(head, x, y, d):
    oval("Wide eye", x, y, d+3, 18, 15, 14, "fffefe", tilt=8, parent=head, ink=0)
    arcs = [i*pi/8 for i in range(17)]
    lid = [(x+18.5*cos(a)-2.1*sin(a), y+15.4*sin(a)+2.5*cos(a), d) for a in arcs]
    stroke("Eye · lid", lid, width=2.9, parent=head)
    oval("Iris", x+.6, y+3, d-6, 12.7, 10.9, 6.8, "e1d7d8", tilt=8, parent=head, ink=0)
    spiral = [(2.8, 6.7), (1.2, 5.3), (-1.4, 5.3), (-2.9, 7.8), (-2.1, 10.8),
              (1.8, 12.9), (8.3, 11.8), (13, 5.3), (11.6, -2.1), (6.9, -7),
              (-1.5, -8), (-9, -4.8), (-12.2, 2.5), (-10.4, 9.6), (-5.5, 13.3)]
    points = [(x+u, y+v, d-7.8-6.6*sqrt(max(0, 1-((u-.6)/13)**2-((v-3)/11.4)**2)))
              for u, v in spiral]
    stroke("Iris · inward curl", points, width=2.9, parent=head)


def face():
    head = group("Head · look", 116, 161, -43)
    oval("Brow and cheeks", 116, 144, -43, 76, 69, 56, FUR, parent=head, ink=3.8)
    ears = []
    for x, y, sign in [(90, 80, -1), (180, 103, 1)]:
        ear = group("Ear · pivot", x, y, -33, parent=head)
        oval("Ear · large lobe", x+10*sign, y-13, -32, 14.2, 15.2, 13.5, FUR, parent=ear)
        oval("Ear · small lobe", x-5*sign, y-7, -33, 9.5, 9.4, 8, FUR, parent=ear)
        ears.append(ear)
    for x, y, w, h, tilt in [(51, 118, 18, 12, 15), (40, 140, 20, 12, -28),
                              (45, 157, 19, 11, -42), (54, 173, 15, 10, -42),
                              (184, 152, 18, 13, 20), (182, 171, 16, 11, 36),
                              (173, 184, 14, 10, 38)]:
        oval("Cheek · tuft", x, y, -41, w, h, 15, FUR, tilt=tilt, parent=head)
    oval("Forehead · base", 121, 104, -91, 5.4, 5.3, 11, PEACH, parent=head, ink=0)
    sweep("Forehead · horn", [(122, 92, -98, .7, .7), (121, 98, -101, 4.3, 5),
                              (121, 105, -101, 7.2, 7), (120, 108, -101, 5.7, 5),
                              (120, 110, -101, 1, 1)], PEACH, parent=head, ink=2.7)
    eye(head, 81, 138, -102)
    eye(head, 146, 149, -102)
    stroke("Brow · far", [(98, 122, -97), (100, 124, -98)], width=3.4, parent=head)
    stroke("Brow · near", [(131, 129, -99), (134, 128, -99)], width=3.4, parent=head)
    oval("Smile · tongue", 108, 166, -101.5, 4.2, 3.3, 2, "f7baad", parent=head, ink=1.8)
    stroke("Smile", [(99, 163, -102), (101, 166, -103), (106, 165, -104),
                     (108, 161, -104), (110, 166, -104), (114, 168, -103),
                     (117, 166, -102)], width=3.1, parent=head)
    stroke("Chin", [(104, 174, -95), (106, 175, -95.5), (109, 175, -95.5)],
           width=2.2, parent=head)
    return head, ears


def bib(chest):
    oval("Mane · shoulder", 128, 206, -27, 65, 49, 42, FUR, tilt=10, parent=chest)
    for x, y, tilt in [(180, 217, 45), (170, 231, 30), (157, 240, 8)]:
        oval("Mane · side", x, y, -32, 17, 12, 14, FUR, tilt=tilt, parent=chest)
    # A single continuous ruff. The scalloping recedes towards the centre of the chest.
    edge = [(45, 202), (58, 187), (76, 184), (89, 188), (100, 197), (115, 189),
            (133, 189), (148, 196), (158, 210), (159, 224), (152, 237), (140, 240),
            (132, 248), (120, 252), (112, 249), (100, 254), (88, 252), (81, 245),
            (72, 246), (64, 242), (60, 235), (50, 235), (47, 229), (49, 222),
            (44, 218), (41, 214)]
    rim = []
    for i, (x, y) in enumerate(edge):
        before, after, far = (edge[j % len(edge)] for j in (i-1, i+1, i+2))
        for t in (0, .25, .5, .75):
            rim.append(tuple(.5*(2*b+t*(c-a+t*(2*a-5*b+4*c-d+t*(3*b-a-3*c+d))))
                             for a, b, c, d in zip(before, (x, y), after, far)))
    rings = []
    for step in range(-12, 13):
        phase = step*pi/25
        r = cos(phase)
        ring = []
        for x, y in rim:
            dx, dy = x-100, y-218
            radius = sqrt((dx/58)**2 + (dy/33)**2)
            scale = r**2 + (r-r**2)/radius
            ring.append((100+dx*scale, 218+dy*scale, -95+29*sin(phase)))
        rings.append(ring)
    surface("Mane · scalloped bib", *lathe(rings), xyz(100, 218, -95), FUR, chest, 3.4)


def anoko():
    tail = plume()
    chest = group("Chest · breath", 161, 219, 4)
    oval("Coat · flank", 195, 191, 11, 71, 59, 53, COAT, tilt=-14, parent=chest, ink=3.8)
    paw("Far hind", 172, 276, 39, (201, 214, 37), (199, 242), "e2cfc6")
    paw("Near hind", 220, 289, -5, (230, 210, -4), (235, 244), COAT)
    fore = paw("Far fore", 50, 292, -5, (82, 208, -2), (73, 246), FUR)
    paw("Near fore", 123, 304, -39, (160, 218, -33), (146, 257), FUR)
    bib(chest)
    head, ears = face()
    for i in range(8):
        frame = i+1
        lift = (0, 0, 4, 13, 16, 10, 0, 0)[i]
        nod = (0, 3, -1, -6, -5, -1, 4, 2)[i]
        turn = (0, 2, 0, -4, -6, -3, -1, 0)[i]
        flick = (0, 0, 5, 13, -4, 2, 0, 0)[i]
        pose(fore, frame, dy=-.37*lift, tilt=.82*lift)
        pose(chest, frame, dy=.4*nod, tilt=-.2*nod)
        pose(head, frame, dx=.35*turn, dy=nod, yaw=turn, pitch=.32*nod,
             tilt=(0, 2, 0, -6, -9, -6, -2, 0)[i])
        pose(ears[0], frame, tilt=-flick)
        pose(ears[1], frame, tilt=flick*.65)
        pose(tail, frame, tilt=(0, 3, 5, 2, -4, -10, -8, -4)[i],
             yaw=(0, 3, 5, 2, -3, -6, -5, -2)[i])
