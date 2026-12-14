"""Orthographic sculpture in the supplied pose grid. Positive depth recedes."""
import math
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'characters'))
from armor_staff.build import finish, INK


def xyz(x, y, d):
    return Vector((x, -y, -d))


def attach(name, data, at, parent):
    ob = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = parent
    # Authored values always describe the neutral pose, even after keying parents.
    ob.location = at - Vector(parent["pivot"]) if parent else at
    ob["pivot"] = tuple(at)
    return ob


def group(name, x, y, d, parent=None):
    pivot = attach(name, None, xyz(x, y, d), parent)
    pivot.empty_display_size = 6
    return pivot


def pose(obj, frame, dx=0, dy=0, dd=0, tilt=0, yaw=0, pitch=0, sx=1, sy=1, sd=1):
    origin = Vector(obj["pivot"])
    if obj.parent:
        origin -= Vector(obj.parent["pivot"])
    obj.location = origin + xyz(dx, dy, dd)
    obj.rotation_euler = tuple(map(math.radians, (pitch, yaw, -tilt)))
    obj.scale = (sx, sy, sd)
    for key in ("location", "rotation_euler", "scale"):
        obj.keyframe_insert(key, frame=frame)


def surface(name, vertices, faces, at, color, parent, ink, bevel=0):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([xyz(*v) - at for v in vertices], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=4, clamp_overlap=True)
    bm.to_mesh(mesh)
    bm.free()
    for polygon in mesh.polygons:
        polygon.use_smooth = not bevel or len(polygon.vertices) <= 4
    mesh.update()
    mesh.materials.append(finish(color))
    ob = attach(name, mesh, at, parent)
    if ink:
        hull = mesh.copy()
        hull.materials[0] = finish("outline")
        for v, base in zip(hull.vertices, mesh.vertices):
            v.co += base.normal * ink
        hull.update()
        edge = attach(name + " · ink", hull, at, ob)
        edge.hide_set(True)
    return ob


def lathe(rows):
    n = len(rows[0])
    end = (len(rows)-1) * n
    faces = [tuple(range(n)), tuple(range(end, end+n))]
    for offset in range(0, end, n):
        for i in range(n):
            a, b = offset+i, offset+(i+1)%n
            faces.append((a, b, b+n, a+n))
    return [point for row in rows for point in row], faces


def oval(name, x, y, d, rx, ry, rd, color, tilt=0, parent=None, ink=3):
    r = math.radians(tilt)
    c, s = math.cos(r), math.sin(r)
    rows = []
    steps = 16 if max(rx, ry, rd) < 10 else 32
    for i in range(steps//2+1):
        a = min(math.pi - .005, max(.005, 2*math.pi*i/steps))
        row = []
        for j in range(steps):
            b = 2*math.pi*j / steps
            u, v = rx * math.sin(a) * math.cos(b), ry * math.cos(a)
            row.append((x+c*u-s*v, y+s*u+c*v, d+rd*math.sin(a)*math.sin(b)))
        rows.append(row)
    return surface(name, *lathe(rows), xyz(x,y,d), color, parent, ink)


def panel(name, points, d, depth, color, bevel=2, parent=None, ink=3):
    n = len(points)
    vertices = [(x,y,z) for z in [d,d+depth] for x,y in points]
    faces = [tuple(range(n)), tuple(range(n,n*2))]
    faces += [(i,(i+1)%n,(i+1)%n+n,n+i) for i in range(n)]
    at = sum((xyz(*v) for v in vertices),Vector()) / len(vertices)
    return surface(name, vertices, faces, at, color, parent, ink, bevel)


def sweep(name, rings, color, parent=None, ink=3):
    # Each section follows the local tangent, with independent profile and depth.
    samples = []
    for i in range(len(rings)-1):
        a,b,c,d = [rings[max(0,min(j,len(rings)-1))] for j in range(i-1,i+3)]
        for t in (0,.25,.5,.75):
            samples.append(tuple(.5*(2*v + t*(w-u + t*(2*u-5*v+4*w-z + t*(3*v-u-3*w+z))))
                                 for u,v,w,z in zip(a,b,c,d)))
    samples.append(rings[-1])
    rows = []
    for i, (x,y,d,r,depth) in enumerate(samples):
        lo, hi = samples[max(i-1,0)], samples[min(i+1,len(samples)-1)]
        normal = Vector((lo[1]-hi[1], hi[0]-lo[0])).normalized()
        row = []
        for j in range(28):
            a = math.tau*j/28
            u,v = normal * (max(.03,r)*math.cos(a))
            row.append((x+u,y+v,d+max(.03,depth)*math.sin(a)))
        rows.append(row)
    at = sum((xyz(*p[:3]) for p in rings),Vector()) / len(rings)
    return surface(name, *lathe(rows), at, color, parent, ink)


def stroke(name, points, color=INK, width=4, parent=None, ink=0):
    at = sum((xyz(*p) for p in points),Vector()) / len(points)
    data = bpy.data.curves.new(name, type="CURVE")
    data.dimensions = "3D"
    data.bevel_depth = width/2
    data.bevel_resolution = 3
    data.use_fill_caps = True
    spline = data.splines.new("BEZIER")
    spline.bezier_points.add(len(points)-1)
    for p, v in zip(spline.bezier_points,points):
        p.co = xyz(*v) - at
        p.handle_left_type = p.handle_right_type = "AUTO"
    data.materials.append(finish(color))
    obj = attach(name, data, at, parent)
    if ink:
        shell = data.copy()
        shell.bevel_depth += ink
        shell.materials[0] = finish("outline")
        edge = attach(name + " · ink", shell, at, obj)
        edge.hide_set(True)
    for v in [points[0],points[-1]]:
        oval(name + " cap", *v, width/2,width/2,width/2, color, parent=obj, ink=ink)
    return obj
