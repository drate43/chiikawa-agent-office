"""Local deformations of the supplied cast. Unseen backs are reconstructed."""
import math
from mathutils import Vector, Matrix, geometry


def claw(o, side):
    # The cleft crosses the entire shell, so the two lobes remain visible on a turn.
    o.location = (.513*side, -.018, 1.836)
    o.scale = (.245, .188, .268)
    o.rotation_euler.y = side*.186
    for v in o.data.vertices:
        x, y, z = v.co
        u = side*x
        cleft = math.exp(-((u-.108+.116*y)/.235)**2)
        v.co.x *= 1+.172*z
        v.co.y = y*(1-.18*max(0,z)**2)+.284*u
        v.co.z -= (.443*cleft+.107*u)*max(0,z)**1.38
    o.data.update()


def toe_pad(foot):
    # A flat landing plane with a soft division between the three little toes.
    foot.data=foot.data.copy()
    for v in foot.data.vertices:
        if v.co.z<0:
            v.co.z=-min(1,(-v.co.z)**.45)+.205*math.exp(-((abs(v.co.x)-.303)/.132)**2)*min(1,-v.co.z*2)
        v.co.x*=1.08-.138*v.co.z
    foot.data.update()


def paw_tips(mesh):
    # Carry the scalloped edge through the skin and its line, including the wrist turn.
    for v in mesh.vertices:
        x,y,z=v.co
        if z>0:
            v.co.z += min(1,z/.045)*(.015*math.exp(-((abs(x)-.061)/.019)**2)-.024*math.exp(-((abs(x)-.031)/.013)**2))
    mesh.update()


def tail_motion(c,w,b,name):
    if c=='shisa':
        anchor = Vector((0,.415,.314))
        rotation = Matrix.Rotation(.049*w if name=='walk' else 0,4,'Z')
    else:
        anchor = Vector((.28,.59,.46))
        # A small counter-swing follows the footfall instead of adding to the roll.
        if name=='walk':
            sway = -.031-.06*w
        elif name=='momonga_v1_tail':
            sway = .026+.158*w-.079*b
        elif name in ('eating','ramen_dining','momonga_v1_ramen'):
            # The fan drops back while the paws bring the dish up.
            sway = .18+.068*b
        else:
            sway = 0
        rotation = Matrix.Rotation(sway,4,'Y')
    return Matrix.Translation(anchor) @ rotation @ Matrix.Translation(-anchor)


def inner_curl(plume):
    # Wrap the curl around the front and rear of the fan.
    for side in (-1,1):
        line = []
        for i in range(30):
            t = i/29
            angle = -1.06 + .55*t
            r = .361-.066*t
            x = .772 + r*math.sin(angle)
            z = 1.704 + r*math.cos(angle)
            hit,p,n,_ = plume.ray_cast(Vector((x,3*side,z)),Vector((0,-side,0)))
            if hit:
                line.append(p+.004*n)
        if len(line)>3:
            yield line


def plume_marks(plume, angle, *, full_rim=False):
    # Measure along the outer arc, including the crest. Strokes turn with the
    # contour and wrap across both sides of the same mesh.
    a = math.radians(angle)
    rim = Vector((math.cos(a),-math.sin(a),0))
    if angle >= 45:
        rim.negate()
    depth = Vector((-rim.y,rim.x,0))
    up = Vector((0,0,1))
    verts = [v.co.copy() for v in plume.data.vertices]
    projected = [Vector((v.dot(rim),v.z)) for v in verts]
    hull = geometry.convex_hull_2d(projected)
    first = min(range(len(hull)), key=lambda i: projected[hull[i]].y)
    hull = hull[first:]+hull[:first]
    if projected[hull[1]].x < projected[hull[-1]].x:
        hull = hull[:1]+hull[:0:-1]
    if full_rim:
        hull.append(hull[0])
    arc = [projected[i] for i in hull]
    peak = max(range(len(arc)), key=lambda i: arc[i].y)
    lengths = [0]
    for p,q in zip(arc,arc[1:]):
        lengths.append(lengths[-1]+(q-p).length)
    # Shorter at the root, broader strokes on the high, soft fan.
    count = 20 if full_rim else 16
    for i in range(count):
        if full_rim:
            d = (i+.45)*lengths[-1]/count + .016*math.sin(i*2.17)
        else:
            d = .46 + i*(lengths[peak]+.24)/15 + .027*math.sin(i*2.17)
        j = next(n for n,l in enumerate(lengths) if l>d)
        f = (d-lengths[j-1])/(lengths[j]-lengths[j-1])
        edge = verts[hull[j-1]].lerp(verts[hull[j]],f)
        dx,dz = (arc[j]-arc[j-1]).normalized()
        inward = -dz*rim + dx*up
        tangent = dx*rim + dz*up
        size = .092 + .068*min(i/9,1) + .026*math.sin(i*2.13)
        if full_rim:
            size = .062 + .060*min(1,(edge.z-.15)/.66) + .012*math.sin(i*2.13)
        sides = []
        for eye in (-depth,depth):
            stroke = []
            for step in range(1,8):
                u = step/7
                bend = (.024 if full_rim else .048)*u*u - .042*u*math.cos(i)
                origin = edge + size*u*inward + bend*tangent
                hit,point,normal,_ = plume.ray_cast(origin+3*eye,-eye)
                if hit:
                    stroke.append(point+.005*normal)
            sides.append(stroke)
        line = sides[0][::-1] + [edge] + sides[1]
        if len(line)>3:
            yield line
