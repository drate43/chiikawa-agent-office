"""The supplied two-kendama performer in a short alternating wrist routine."""
from math import cos, pi, sin

from forms import group, lathe, oval, pose, stroke, surface, sweep, xyz


WHITE, RED, WOOD = "f7f9ff", "ff6967", "edb780"


def robe(body):
    # The bell and head share one continuous profile. The fluted hem stays planted.
    profile = [(96, 1, 1), (98, 19, 16), (106, 37, 32), (120, 53, 47),
               (138, 62, 54), (155, 65, 55), (170, 62, 53), (184, 54, 48),
               (197, 47, 42), (217, 43, 39), (240, 42, 38), (261, 44, 40),
               (278, 48, 41), (286, 55, 44), (292, 60, 47), (295, 58, 44),
               (297, 47, 36), (297, 1, 1)]
    rings = []
    for y, w, depth in profile:
        ring = []
        for j in range(96):
            a = j*pi/48
            fall = max(0, (y-276)/21)*min(1, w/42)
            flare = fall*cos(8*a)
            ring.append((159+(w-2*flare)*cos(a), y-3*flare, (depth-3*flare)*sin(a)))
        rings.append(ring)
    bell = surface("Fluted white robe", *lathe(rings), xyz(159, 198, 0), WHITE, body, 4)
    for mesh in (bell, *bell.children):
        mesh.modifiers.new("Rounded profile", "SUBSURF").render_levels = 2


def expression(body):
    for side in (-1, 1):
        stroke("Smiling eye", [(156+side*u, y, d) for u, y, d in
               [(12, 136, -54), (15, 137, -53.5), (19, 139, -53)]], width=4, parent=body)
        sweep("Curled moustache", [(156+side*u, y, -63, r, r*.8) for u, y, r in [
            (-1, 150, 1), (5, 154, 7), (13, 158, 11), (20, 161, 8.5),
            (27, 162, 5.2), (32, 161, 2.5), (35, 158, .6)]], WHITE, parent=body, ink=3.4)
    oval("Button nose", 156, 146, -73, 4.5, 4.5, 5.5, RED, parent=body, ink=3)
    cap = group("Crown · balance", 159, 96, -18, parent=body)
    oval("Red crown", 159, 83, -37, 20, 20, 20, RED, parent=cap, ink=4)
    oval("Red finial", 159, 51, -37, 9.5, 9.5, 9.5, RED, parent=cap, ink=4)
    return cap


def performer_arm(body, side, x, y):
    arm = group("Shoulder", 159+side*37, 207, 0, parent=body)
    sweep("Sleeve", [(159+side*24, 205, 0, 2, 2), (159+side*37, 210, -5, 14, 14),
                     (159+side*59, y-4, -13, 10, 11), (x, y, -20, 10, 10),
                     (x+side*9, y-2, -20, 1, 1)], WHITE, parent=arm, ink=3.8)
    wrist = group("Wrist · grip", x, y, -30, parent=arm)
    sweep("Turned wooden handle", [(x, y+h, -31, r, r) for h, r in [
        (1, 1), (0, 7), (-4, 8), (-9, 5), (-24, 6), (-31, 4), (-40, 1)]],
        WOOD, parent=wrist, ink=3.1)
    sweep("Crosspiece · cup pair", [(x+u, y-29, -31, r, r) for u, r in [
        (-20, 1), (-19, 10), (-15, 11), (-8, 8), (0, 8), (8, 8),
        (15, 11), (19, 10), (20, 1)]], WOOD, parent=wrist, ink=3.1)
    for sign in (-1, 1):
        stroke("Cup rim", [(x+sign*14, y+h, -42) for h in (-36, -29, -22)],
               width=2, parent=wrist)
    oval("Red ball", x, y-47, -36, 10, 10, 10, RED, parent=wrist, ink=3.3)
    oval("Grip · palm", x, y+3, -28, 10, 9, 9, WHITE, parent=wrist, ink=3)
    sweep("Grip · thumb", [(x-6, y+6, -31, 1, 1), (x-4, y+3, -39, 5, 5),
                           (x+1, y+2, -40, 4, 4), (x+5, y+3, -38, 2, 2)],
          WHITE, parent=wrist, ink=2.4)
    return arm, wrist


def kendama():
    body = group("Curtain call", 159, 302, 0)
    robe(body)
    cap = expression(body)
    left, red_left = performer_arm(body, -1, 79, 235)
    right, red_right = performer_arm(body, 1, 235, 218)
    for i in range(8):
        frame = i+1
        sway = (0, 1, 2, 1, 0, -1, -2, -1)[i]
        pose(body, frame, yaw=sway, sy=1+.006*(0, 1, 2, 1, 0, 1, 2, 1)[i])
        pose(cap, frame, tilt=(0, 2, 6, 4, 0, -2, -6, -4)[i])
        pose(left, frame, tilt=(0, 9, 19, 12, 2, -6, -9, -5)[i])
        pose(right, frame, tilt=(0, 6, 8, 4, -3, -15, -23, -13)[i])
        pose(red_left, frame, tilt=(-3, -24, -55, -77, -91, -78, -43, -14)[i])
        pose(red_right, frame, tilt=(137, 126, 93, 60, 26, 10, 43, 99)[i])
