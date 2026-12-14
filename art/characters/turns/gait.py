"""One forward cycle per resident. Camera azimuth never changes the skeleton."""
import math
from mathutils import Matrix, Vector

ANGLES = dict(S=0, SE=45, E=90, NE=135, N=180, NW=-135, W=-90, SW=-45)

# Half step, toe clearance, torso roll, rise, arm swing, paw rest (x, y, z).
GAITS = {
    'chiikawa':  (.266, .092, .047, .027, .151, (.654, -.309, .505)),
    'hachiware': (.309, .119, .062, .044, .234, (.684, -.230, .493)),
    'usagi':     (.322, .148, .085, .067, .284, (.703, -.252, .529)),
    'shisa':     (.302, .124, .071, .049, .211, (.602, -.275, .486)),
    'kani':      (.262, .091, .039, .026, .143, (.568, -.274, .459)),
    'rakko':     (.317, .161, .022, .035, .121, (.799, -.352, .471)),
    'kurimanju': (.277, .090, .041, .027, .145, (.606, -.238, .455)),
    'momonga':   (.306, .139, .085, .054, .243, (.622, -.296, .501)),
}


class Step:
    def __init__(self, character, i):
        self.span, self.clearance, roll, rise, arm, rest = GAITS[character]
        self.index = i
        self.stance = .227 if character == "kurimanju" else .203
        phase = math.tau*i/8
        self.roll = roll * math.sin(phase)
        self.rise = rise * math.sin(phase)**2
        self.feet = {}
        self.hands = {}
        for side in (-1, 1):
            swing = side * math.cos(phase - .13)
            # The hand swings back on the side of the advancing foot.
            self.hands[side] = Vector((side*(rest[0]+.058*swing), rest[1]+arm*swing,
                                       rest[2]+arm*(.36*swing*swing-.12*swing)))

    def foot(self, obj, base, side):
        # Forward is -Y. The planted foot recedes linearly during the four
        # contact intervals, then passes the other foot on a low arc.
        if side in self.feet:
            return self.feet[side]
        k = (self.index + (4 if side < 0 else 0)) % 8
        reach = (1,.5,0,-.5,-1,-.68,0,.68)[k]
        toe = (-.13,0,0,0,.17,.46,.09,-.3)[k]
        foot = Matrix.Rotation(toe,4,'X') @ base
        axis = foot.to_3x3().row[2].copy()
        sole = min(axis.dot(v.co) for v in obj.data.vertices)
        x = min(abs(base.translation.x),self.stance)
        foot.translation = (side*x, -.012-self.span*reach,
                            -sole + self.clearance*(0,0,0,0,0,.64,1,.55)[k])
        self.feet[side] = foot
        return foot


def walk_cycle(character, folder, camera):
    cycle = [Step(character, i) for i in range(8)]
    # Fraction of the orthographic width travelled in one complete stride.
    (folder/'walk_span.txt').write_text(str(4*cycle[0].span/camera.data.ortho_scale))
    return cycle
