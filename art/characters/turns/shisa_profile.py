"""Shisa's head, flame-shaped side locks and the small curl on the rump."""
from math import exp, sqrt, copysign
from mathutils import Matrix, Vector


def eyebrow(paint, stroke, ink, orange, x, eye_z, side, profile=False):
    """Project one curled brow onto the forehead, with a swept outer point."""
    width = .74 if profile else 1
    def place(u, v):
        return (x + side*width*u, eye_z+v)

    # The high inner arch folds into a shorter outer lobe. The point turns
    # back inwards before the lower edge reaches the top of the eye.
    contour = [
        ((.029,.248),(-.03,.33),(-.132,.278),(-.122,.185)),
        ((-.122,.185),(-.115,.098),(-.033,.060),(.047,.091)),
        ((.047,.091),(.114,.121),(.108,.191),(.207,.168)),
        ((.207,.168),(.173,.261),(.085,.290),(.029,.248)),
    ]
    edge = []
    for a, b, c, d in contour:
        for step in range(20):
            t = step/20
            weights = ((1-t)**3, 3*(1-t)**2*t, 3*(1-t)*t*t, t**3)
            edge.append(tuple(sum(w*v for w, v in zip(weights, coords)) for coords in zip(a,b,c,d)))
    # Concentric rings sit on the curved face even when viewed from 45 degrees.
    center = (.018,.191)
    for color, sx, sy, depth in ((ink,1,1,.021), (orange,.81,.77,.035)):
        vertices = [place(*center)]
        triangles = []
        for ring in range(1, 6):
            start = len(vertices)
            for j, (u,v) in enumerate(edge):
                vertices.append(place(center[0]+(u-center[0])*sx*ring/5,
                                      center[1]+(v-center[1])*sy*ring/5))
                a, b = start+j, start+(j+1)%len(edge)
                if ring == 1:
                    triangles.append((0,a,b))
                else:
                    triangles.extend(((a-len(edge),a,b), (a-len(edge),b,b-len(edge))))
        paint('Brow',color,vertices,triangles,depth)
    # Follow the re-entrant edge rather than closing the tip with a straight line.
    stroke('Brow', ink, [place(*point) for point in contour[2]], .010, .046)
    stroke('Brow', ink, [place(.034,.248),place(.019,.232),place(.021,.207),place(.034,.196)], .012, .049)



def shape(head):
    # Keep one continuous surface through the cheeks, shoulders and belly.
    for v in head.data.vertices:
        x, y, z = v.co
        r = sqrt(x*x+(y/.90)**2)
        if z > 1.73:
            z += min(1, (z-1.73)/.09)*(1.94-.675*r*r-z)
        if z < .23:
            z += min(1, (.23-z)/.058)*(.101+.513*r*r-z)
        dome = sqrt(max(0, 1-((z-1.21)/.73)**2))
        mix = max(0, min(1, (z-.74)/.45))
        mix = mix*mix*(3-2*mix)
        waist = exp(-((z-.743)/.19)**2)
        scale = 1.107+.088*waist
        v.co.x = x*((1-mix)*scale + mix*.881*dome/max(.0001,r))
        v.co.y = y*((1-mix)*(1.035+.075*waist) + mix*.736*dome/max(.0001,r*.9))
        v.co.z = z
    head.data.update()


def ear(obj):
    def fold(v):
        # The inner crease follows the same upward fold as the cream shell.
        rise = max(0, (v.z-1.59)/.245)
        v.x = copysign(.576 + (abs(v.x)-.424)*1.15 + .121*(rise-.54), v.x)
        v.z = 1.723 + .274*rise + .041*exp(-((abs(v.x)-.536)/.109)**2)*rise
        v.y *= 1.14
    if obj.type == 'CURVE':
        obj.data.bevel_depth = .014
        for p in obj.data.splines[0].bezier_points:
            fold(p.co)
            p.co.y -= .018
    else:
        for v in obj.data.vertices:
            fold(v.co)
        obj.data.update()


def mane(obj, crease):
    side = 1 if obj.location.x > 0 else -1
    tier = round((1.5-obj.location.z)/.215)
    # All views share the same lock. The flame tapers toward its turned tip.
    def lock(u, a, h):
        tip = max(0, u)**6
        radius = (.769, .86, .8)[tier] + .188*u + .032*tip
        z = 1.565-.302*tier+.183*h+(.152, .003, -.114)[tier]*tip
        return Vector((side*radius, .044+.207*a-.047*h, z))

    obj.scale = (1, 1, 1)
    obj.rotation_euler = (0, 0, 0)
    obj.location = lock(0, 0, 0)
    for v in obj.data.vertices:
        x, y, z = v.co
        v.co = lock(x*side, y, z)-obj.location
    obj.data.update()
    for front in (-1, 1):
        path = [lock(u, front*(sqrt(1-u*u-h*h)+.034), h) for u, h in
                ((-.11,-.187),(.104,.011),(.319,.059),(.519,.008))]
        crease('Mane curl', path, .014)


def curled_tail(obj, crease, tail):
    # Root on the midline. A foreshortened tuft is visible from behind.
    tail.append(obj)
    obj.scale = (1, 1, 1)
    obj.rotation_euler = (0, 0, 0)
    if obj.name.startswith('Curled tail stem'):
        obj.location = (0, .575, .272)
        for v in obj.data.vertices:
            u, a, h = v.co
            v.co = (.053*u, .184*a, .055*h+.052*a*a)
    else:
        obj.location = (0, .722, .319)
        def tip(x, y, z):
            flick = max(0, -.545*x+.58*y+.591*z)**7
            return obj.location+Vector((.164*x-.064*flick, .168*y+.069*flick, .143*z+.088*flick))
        for v in obj.data.vertices:
            v.co = tip(*v.co)-obj.location
        path = [tip(x, sqrt(1-x*x-z*z)+.03, z) for x,z in
                ((-.56,-.41),(-.33,-.12),(.04,.032),(.414,-.101))]
        tail.append(crease('Tail rear', path, .013))
        for side in (-1, 1):
            path = [tip(side*(sqrt(1-y*y-z*z)+.02),y,z) for y,z in
                    ((-.403,-.245),(-.21,-.036),(.04,.046),(.307,.169))]
            tail.append(crease('Tail fold', path, .013))
    obj.data.update()


def sculpt(body, groups, ball, crease, skin):
    for obj in list(body.children):
        if obj.name.startswith('Orange mane curl'):
            orange = obj.data.materials[0]
            groups[obj] = 'temples'
        if obj.name.startswith('Mane curl'):
            groups[obj] = 'mane folds'
        if obj.name.startswith('Tail rear'):
            groups[obj] = 'rear curl'
        if obj.name.startswith('Tail fold'):
            groups[obj] = 'flank curl'
        if obj.name.startswith('SmileProfile'):
            obj.location.y -= .014
        if obj.name.startswith(('Pointed folded ear', 'Inner fold of ear')):
            groups[obj] = 'paired ears'
            tip = obj.data.vertices[0] if obj.type == 'MESH' else obj.data.splines[0].bezier_points[0]
            side = -1 if tip.co.x < 0 else 1
            ear = obj.copy()
            obj.users_collection[0].objects.link(ear)
            pivot = Vector((side*.59, .02, 1.83))
            ear.matrix_basis = (Matrix.Translation((side*.59, .006, 1.953))
                                @ Matrix.Rotation(side*1.07, 4, 'Z')
                                @ Matrix.Rotation(-side*.482, 4, 'Y')
                                @ Matrix.Translation(-pivot) @ obj.matrix_basis)
            groups[ear] = 'near ear E' if side < 0 else 'near ear W'
    # In profile the three overlapping locks wrap towards the nape.
    for side, direction in ((-1, 'E'), (1, 'W')):
        group = 'side locks ' + direction
        for tier, y in enumerate((.280, .291, .266)):
            center = Vector((side*.806, y, 1.647-.329*tier))
            lobe = ball('Temple lock', center, (1, 1, 1), orange, group)

            def shape(u, a, h):
                # A rounded inner scroll and a turned tip on the rear edge.
                tip = max(0, .929*a+.37*h)**22
                return Vector((side*.213*u, .178*a+.049*tip-.001*h,
                               .19*h+.059*tip+.005*a))

            for v in lobe.data.vertices:
                u, a, h = v.co
                v.co = shape(side*u, a, h)
            lobe.data.update()
            def mark(path):
                points = [center + shape(sqrt(max(0, 1-a*a-h*h))+.19, a, h) for a,h in path]
                groups[crease('Temple fold', points, .013)] = group
            mark(((-.956,-.133),(-.766,.08),(-.514,.098),(-.33,-.014)))
            if tier < 2:
                mark(((-.536,-.792),(-.31,-.843),(.064,-.901),(.38,-.838),(.643,-.741)))
    ball('Muzzle', (0,-.702,1.077), (.109,.079,.058), skin, 'short muzzle')


def turn(prop, direction, profile):
    prop('near ear ' + direction if profile else 'paired ears')
    prop('rear curl' if direction.startswith('N') else 'flank curl')
    if profile:
        prop('side locks ' + direction)
        prop('short muzzle')
    else:
        prop('temples')
        prop('mane folds')


def paw(side, hands):
    shoulder = Vector((side*.603, -.172, .719))
    hand = Vector((side*.738, -.221, .556))
    if hands:
        reach = hands[side]
        hand.y += .74*(reach.y+.275)
        hand.z += .61*(reach.z-.51)
    return shoulder, hand
